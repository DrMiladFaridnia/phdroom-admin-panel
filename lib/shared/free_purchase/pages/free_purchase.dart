// lib/app/pages/customer/free_purchase.dart
//
// میان‌بر «بدون سبد خرید» — دوره و آزمونی که قیمتش صفر است یا اشتراکِ
// کاربر زیر پوششش است، نیازی به سبد خرید و مرحلهٔ پرداخت ندارند؛
// یک لمس روی همان کارت/دکمه یعنی ثبت‌نام/خرید و دسترسی.
//
//   • دورهٔ رایگان/پوشش‌شده → POST /course/courses/{id}/enroll/
//       بکند رایگان یا پوشش اشتراک را می‌پذیرد و مالک ثبت‌نام را از توکن
//       متقاضی (CustomerToken) یا کاربر کارمند می‌خواند.
//   • آزمون رایگان/پوشش‌شده → POST /api/v1/orders/ با یک آیتم TEST
//       سفارش با payable=0 (رایگان یا با کسر پوشش اشتراک) را خودِ بکند PAID
//       می‌کند و ExamAccess را فعال می‌کند (متادیتا zero_payable)؛ پس
//       «خرید» در یک درخواست انجام می‌شود.
//
// آیتم‌های پولیِ بدون پوشش دقیقاً همان مسیر قبلی (سبد → تأیید → پرداخت)
// می‌روند؛ این فایل فقط شاخهٔ مستقیم و گارد ضدلمس‌دوبارهٔ آن است.

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_cart_item.dart';
import 'package:smart_admin_app/shared/course/models/cart_models.dart';
import 'package:smart_admin_app/shared/course/models/course_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/customer_order_service.dart';
import 'package:smart_admin_app/shared/course/services/course_service.dart';
import 'package:smart_admin_app/shared/personality_tests/pages/exam.dart';

/// نتیجهٔ ثبت‌نام مستقیم دوره (دیتای خام بکند برای به‌روزرسانی حالت صفحه).
typedef FreeEnrollResult = ({bool ok, String message, EnrollmentModel? enrollment});

class FreePurchase {
  FreePurchase._();

  /// کلید درخواست‌های در جریان — دو لمس پشت‌سرهم دو ثبت‌نام/دو سفارش نسازد.
  static final Set<String> _inFlight = <String>{};

  // ============================================================
  // 📌 قاعدهٔ «رایگان» — همان چیزی که بکند می‌پذیرد
  // ============================================================

  /// فلگ is_free یا قیمت صفر (بکند: CourseViewSet._is_free_course).
  static bool isFreeCourse(Course course) => course.isFree || course.priceInt <= 0;

  /// آزمون رایگان: فلگ is_free یا قیمت مؤثر صفر (بکند: exam_requires_purchase).
  static bool isFreeExam(Exam exam) => exam.effectivePrice <= 0;

  // ============================================================
  // 📌 دوره — ثبت‌نام مستقیم
  // ============================================================

  static Future<FreeEnrollResult> enrollCourse(
    int courseId, {
    bool viaSubscription = false,
  }) async {
    if (!_inFlight.add('course:$courseId')) {
      return (ok: false, message: 'ثبت‌نام در حال انجام است…', enrollment: null);
    }
    try {
      final result = await CourseService().enrollFree(courseId);
      if (result['success'] == true) {
        final data = result['data'];
        return (
          ok: true,
          message: viaSubscription
              ? 'ثبت‌نام با اشتراک انجام شد'
              : 'ثبت‌نام رایگان انجام شد',
          enrollment: data is EnrollmentModel ? data : null,
        );
      }
      return (
        ok: false,
        message: (result['error'] ?? 'ثبت‌نام انجام نشد').toString(),
        enrollment: null,
      );
    } catch (e) {
      return (ok: false, message: e.toString(), enrollment: null);
    } finally {
      _inFlight.remove('course:$courseId');
    }
  }

  // ============================================================
  // 📌 آزمون — خرید مستقیم (سفارش تک‌آیتمی با پرداخت صفر)
  // ============================================================

  static Future<(bool ok, String message)> purchaseExam(
    int examId, {
    required String title,
    bool viaSubscription = false,
  }) async {
    if (!_inFlight.add('exam:$examId')) {
      return (false, 'خرید در حال انجام است…');
    }
    final service = CustomerOrderService();
    try {
      final created = await service.create(
        items: [
          OrderItemPayload(
            itemType: CommerceCartItem.typeTest,
            referenceId: examId,
            quantity: 1,
          ),
        ],
        notes: viaSubscription
            ? 'خرید با اشتراک آزمون «$title»'
            : 'خرید مستقیم آزمون رایگان «$title»',
      );
      if (created.needsPayment) {
        // سرور مبلغ را صفر ندید (قیمت لحظهٔ سرور با نمایش فرق کرده) →
        // سفارش را می‌بندیم تا معلق نماند؛ کاربر مسیر سبد خرید را می‌رود.
        await _silentlyCancel(service, created.order.id);
        return (false, 'این آزمون رایگان نیست؛ لطفاً از سبد خرید خرید کنید.');
      }
      return (true, viaSubscription ? 'آزمون با اشتراک فعال شد' : 'آزمون رایگان فعال شد');
    } on CommerceApiException catch (e) {
      return (false, e.message);
    } catch (e) {
      return (false, e.toString());
    } finally {
      _inFlight.remove('exam:$examId');
    }
  }

  static Future<void> _silentlyCancel(
    CustomerOrderService service,
    int orderId,
  ) async {
    try {
      await service.cancel(orderId, reason: 'FREE_EXAM_PAYMENT_MISMATCH');
    } catch (_) {
      // لغو نشد هم مانع پیام بعدی نیست؛ سرور با زمان انقضا پاکش می‌کند.
    }
  }
}
