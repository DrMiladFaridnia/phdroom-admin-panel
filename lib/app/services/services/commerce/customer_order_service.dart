// lib/app/services/services/commerce/customer_order_service.dart
// سرویس مشتری سفارش/پرداخت: preview، create، لیست (pagination سرور)،
// جزئیات، لغو؛ و payment create/status.
// قیمت، تخفیف، کسر کیف‌پول و نتیجه پرداخت صرفاً از سرور (§19/#55).

import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_cart_item.dart';
import 'package:smart_admin_app/shared/_host/app/models/commerce/commerce_models.dart';
import 'package:smart_admin_app/shared/_host/app/services/services/commerce/commerce_base_service.dart';

/// آیتم سفارش برای preview/create — payload دقیق سرویس Order بک‌اند.
class OrderItemPayload {
  final String itemType; // COURSE|TEST|SUBSCRIPTION|ADDON|WALLET_TOPUP|SERVICE
  final int referenceId;
  final int quantity;
  final int? amount; // فقط SERVICE / WALLET_TOPUP
  final Map<String, dynamic>? metadata;

  const OrderItemPayload({
    required this.itemType,
    this.referenceId = 0,
    this.quantity = 1,
    this.amount,
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
        'item_type': itemType,
        'reference_id': referenceId,
        'quantity': quantity,
        if (amount != null) 'amount': amount,
        if (metadata != null) 'metadata': metadata,
      };
}

class CustomerOrderService extends CommerceBaseService {
  static const _base = 'api/v1/orders/';
  static const _payments = 'api/v1/payments/';

  Future<PricingModel> preview({
    required List<OrderItemPayload> items,
    String? coupon,
    int? walletAmount,
  }) async {
    try {
      final r = await dio.post('${_base}preview/', data: {
        'items': items.map((e) => e.toJson()).toList(),
        if (coupon?.isNotEmpty ?? false) 'coupon': coupon,
        if (walletAmount != null) 'wallet_amount': walletAmount,
      });
      return PricingModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  /// ساخت سفارش — پاسخ Order + payment_id/payment_url (در صورت باقیمانده).
  /// `gateway` اختیاری — کد درگاه باید از [paymentMethods] انتخاب شود،
  /// نه مقدار hardcode شده (§30/#33).
  Future<OrderCreatedResult> create({
    required List<OrderItemPayload> items,
    String? coupon,
    int? walletAmount,
    String? notes,
    String? gateway,
    String? returnUrl,
  }) async {
    try {
      final r = await dio.post(_base, data: {
        'items': items.map((e) => e.toJson()).toList(),
        if (coupon?.isNotEmpty ?? false) 'coupon': coupon,
        if (walletAmount != null) 'wallet_amount': walletAmount,
        if (notes?.isNotEmpty ?? false) 'notes': notes,
        if (gateway?.isNotEmpty ?? false) 'gateway': gateway,
        if (returnUrl?.isNotEmpty ?? false) 'return_url': returnUrl,
      });
      return OrderCreatedResult.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<Paged<OrderModel>> list({int page = 1, String? status}) async {
    try {
      final r = await dio.get('${_base}list/', queryParameters: {
        'page': page,
        if (status?.isNotEmpty ?? false) 'status': status,
      });
      return Paged.fromJson(r.data, OrderModel.fromJson);
    } catch (e) {
      fail(e);
    }
  }

  Future<OrderModel> detail(int id) async {
    try {
      final r = await dio.get('$_base$id/');
      return OrderModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<OrderModel> cancel(int id, {String? reason}) async {
    try {
      final r = await dio.post('$_base$id/cancel/',
          data: {if (reason?.isNotEmpty ?? false) 'reason': reason});
      return OrderModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  // ---------------- «آیا قبلاً خریده؟» ----------------
  /// کلید «TYPE:ref» آیتم‌هایی که خریدار همین حالا در دسترس دارد (§9/#11).
  /// منبعش همان جایی است که بک‌اند خرید تکراری را از آن رد می‌کند:
  /// Enrollment با وضعیت اشغال‌کننده ظرفیت، و ExamAccess لغوشده‌نشده.
  /// مهمان و خطای شبکه بی‌صدا مجموعهٔ خالی می‌گیرند — این فقط سبد را تمیز می‌کند.
  Future<Set<String>> purchasedItemKeys() async {
    final keys = <String>{};
    keys.addAll(await _ownedCourseKeys());
    keys.addAll(await _ownedTestKeys());
    return keys;
  }

  // وضعیت Enrollment در API حروف کوچک است (active/pending/completed).
  static const _occupyingEnrollmentStatuses = {'pending', 'active', 'completed'};

  int? _courseRef(dynamic raw) {
    if (raw is num) return raw.toInt();
    if (raw is Map) {
      final id = raw['id'];
      if (id is num) return id.toInt();
    }
    return int.tryParse(raw?.toString() ?? '');
  }

  Future<Set<String>> _ownedCourseKeys() async {
    final keys = <String>{};
    try {
      await for (final row in _pages('course/enrollments/')) {
        // باگ ۴۱ — مقایسهٔ قبلی با PENDING/ACTIVE هرگز جور نمی‌شد.
        final courseId = _courseRef(row['course']);
        final status = row['status']?.toString().toLowerCase();
        if (courseId == null || status == null) continue;
        if (_occupyingEnrollmentStatuses.contains(status)) {
          keys.add(CommerceCartItem.keyOf(
              CommerceCartItem.typeCourse, courseId));
        }
      }
    } catch (_) {}
    return keys;
  }

  Future<Set<String>> _ownedTestKeys() async {
    final keys = <String>{};
    try {
      await for (final row in _pages('personality-tests/access/',
          query: const {'page_size': 100})) {
        final testId = (row['test_id'] as num?)?.toInt();
        if (testId == null) continue;
        if (row['access_status']?.toString() == 'REVOKED') continue;
        keys.add('TEST:$testId');
      }
    } catch (_) {}
    return keys;
  }

  /// صفحات یک لیست pagination‌شده را یکی‌یکی بیرون می‌دهد (سقف ۵ صفحه).
  Stream<Map<String, dynamic>> _pages(String path,
      {Map<String, dynamic> query = const {}}) async* {
    var page = 1;
    while (page <= 5) {
      final r = await dio.get(path,
          queryParameters: {'page': page, ...query});
      // envelope پروژه: {success, data: {results, total_pages}} — و بعضی
      // interceptorها یک لایه را قبلاً باز کرده‌اند؛ هر دو شکل پذیرفته می‌شود.
      var payload = r.data;
      if (payload is Map<String, dynamic> &&
          !payload.containsKey('results') &&
          payload['data'] is Map<String, dynamic>) {
        payload = payload['data'];
      }
      if (payload is! Map<String, dynamic>) return;
      final results = payload['results'];
      if (results is List) {
        for (final row in results) {
          if (row is Map<String, dynamic>) yield row;
        }
      }
      final totalPages = (payload['total_pages'] as num?)?.toInt() ?? 1;
      if (page >= totalPages) return;
      page++;
    }
  }

  // ---------------- Payments ----------------
  /// درگاه‌های فعال — سرور تصمیم می‌گیرد کدام درگاه در این محیط است؛
  /// فرانت هیچ کدی را hardcode نمی‌کند (§30/#33).
  Future<List<PaymentMethodModel>> paymentMethods() async {
    try {
      final r = await dio.get('${_payments}methods/');
      final data = unwrap(r);
      final list = data is Map<String, dynamic>
          ? (data['methods'] as List? ?? const [])
          : (data as List? ?? const []);
      return list
          .map((e) => PaymentMethodModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      fail(e);
    }
  }

  /// §30/#33 — درگاه را سرور معرفی می‌کند: اولین روش فعال از
  /// `GET /payments/methods/`؛ با خطا یا فهرست خالی null تا سرور خودش
  /// پیش‌فرض را انتخاب کند.
  Future<String?> defaultGatewayCode() async {
    try {
      final methods = await paymentMethods();
      return methods.isEmpty ? null : methods.first.code;
    } catch (_) {
      return null;
    }
  }

  Future<OrderPaymentResult> initiatePayment({
    required int orderId,
    int? amount,
    String? gateway,
    String? returnUrl,
  }) async {
    try {
      final r = await dio.post('${_payments}create/', data: {
        'order_id': orderId,
        if (amount != null) 'amount': amount,
        if (gateway?.isNotEmpty ?? false) 'gateway': gateway,
        if (returnUrl?.isNotEmpty ?? false) 'return_url': returnUrl,
      });
      return OrderPaymentResult.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }

  Future<PaymentStatusModel> paymentStatus(int paymentId) async {
    try {
      final r = await dio.get('${_payments}$paymentId/status/');
      return PaymentStatusModel.fromJson(unwrap(r) as Map<String, dynamic>);
    } catch (e) {
      fail(e);
    }
  }
}

/// پاسخ POST /orders/ — Order + اطلاعات پرداخت چسبانده‌شده توسط سرور.
class OrderCreatedResult {
  final OrderModel order;
  final int? paymentId;
  final String paymentUrl;

  const OrderCreatedResult({
    required this.order,
    this.paymentId,
    this.paymentUrl = '',
  });

  bool get needsPayment => paymentId != null && paymentUrl.isNotEmpty;

  factory OrderCreatedResult.fromJson(Map<String, dynamic> j) =>
      OrderCreatedResult(
        order: OrderModel.fromJson(j),
        paymentId: j['payment_id'] is num
            ? (j['payment_id'] as num).toInt()
            : null,
        paymentUrl: j['payment_url']?.toString() ?? '',
      );
}
