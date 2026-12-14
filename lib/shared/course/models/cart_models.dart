// lib/app/models/course/cart_models.dart
//
// مدل‌های سبد خرید / سفارش / پرداخت LMS — هم‌راستا با بک‌اند Django
// (course/api/serializers/cart.py, order.py, payment.py)
//
// Contract بک‌اند:
//   - CartSerializer: {id, status, items[], subtotal(رشته), discount_amount,
//     tax_amount(رشته), total_amount(رشته), currency, session_key}
//   - CartItemSerializer: {id, course, course_title, course_slug, course_is_free,
//     cover_image, quantity, unit_price(رشته)}
//   - Checkout: {order_id, order_number, status, total_amount(رشته), currency,
//     payment: {id, status, payment_url}|null, enrollments: [...]|null}
//   - PaymentDetail: {id, order_number, amount(رشته), status, gateway,
//     tracking_code, paid_at, failure_reason}

// ============================================================
// 🛒 CartItem
// ============================================================

class CartItemModel {
  final int id;
  final int? cart;
  final String itemType; // course / exam
  final int courseId;
  final String courseTitle;
  final String courseSlug;
  final bool courseIsFree;
  final String? coverImage;
  final int? examId;
  final String? examTitle;
  final bool? examIsFree;
  final String? examPrice;
  final int quantity;
  final String unitPrice; // رشته Decimal

  const CartItemModel({
    required this.id,
    this.cart,
    this.itemType = 'course',
    required this.courseId,
    required this.courseTitle,
    required this.courseSlug,
    this.courseIsFree = false,
    this.coverImage,
    this.examId,
    this.examTitle,
    this.examIsFree,
    this.examPrice,
    this.quantity = 1,
    this.unitPrice = '0',
  });

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    final itemType = (json['item_type'] ?? 'course').toString();
    return CartItemModel(
      id: _toInt(json['id']) ?? 0,
      cart: _toInt(json['cart']),
      itemType: itemType,
      courseId: _toInt(json['course']) ?? 0,
      courseTitle: (json['course_title'] ?? '').toString(),
      courseSlug: (json['course_slug'] ?? '').toString(),
      courseIsFree: _toBool(json['course_is_free']),
      coverImage: json['cover_image']?.toString(),
      examId: _toInt(json['exam_id_field']),
      examTitle: json['exam_title']?.toString(),
      examIsFree: json['exam_is_free'] == null ? null : _toBool(json['exam_is_free']),
      examPrice: json['exam_price']?.toString(),
      quantity: _toInt(json['quantity']) ?? 1,
      unitPrice: (json['unit_price'] ?? '0').toString(),
    );
  }

  bool get isExam => itemType == 'exam';
  String get displayTitle => isExam ? (examTitle ?? '') : courseTitle;
  int get unitPriceInt => num.tryParse(unitPrice)?.toInt() ?? 0;
}

// ============================================================
// 🛒 Cart
// ============================================================

class CartModel {
  final int id;
  final String status; // active/converted/abandoned
  final List<CartItemModel> items;
  final String subtotal; // رشته
  final String discountAmount; // رشته
  final String taxAmount; // رشته
  final String totalAmount; // رشته
  final String currency;
  final String? sessionKey;

  const CartModel({
    required this.id,
    this.status = 'active',
    this.items = const [],
    this.subtotal = '0',
    this.discountAmount = '0',
    this.taxAmount = '0',
    this.totalAmount = '0',
    this.currency = 'IRT',
    this.sessionKey,
  });

  factory CartModel.fromJson(Map<String, dynamic> json) {
    return CartModel(
      id: _toInt(json['id']) ?? 0,
      status: (json['status'] ?? 'active').toString(),
      items: _toList(json['items'], CartItemModel.fromJson),
      subtotal: (json['subtotal'] ?? '0').toString(),
      discountAmount: (json['discount_amount'] ?? '0').toString(),
      taxAmount: (json['tax_amount'] ?? '0').toString(),
      totalAmount: (json['total_amount'] ?? '0').toString(),
      currency: (json['currency'] ?? 'IRT').toString(),
      sessionKey: json['session_key']?.toString(),
    );
  }

  int get itemCount => items.length;
  int get totalAmountInt => num.tryParse(totalAmount)?.toInt() ?? 0;
  bool get isEmpty => items.isEmpty;
  bool hasCourse(int courseId) => items.any((i) => !i.isExam && i.courseId == courseId);
  bool hasExam(int examId) => items.any((i) => i.isExam && i.examId == examId);
}

// ============================================================
// 🧾 Order
// ============================================================

class OrderModel {
  final int id;
  final String orderNumber;
  final String status; // pending/paid/cancelled/...
  final String subtotal;
  final String discountAmount;
  final String taxAmount;
  final String totalAmount;
  final String currency;
  final int itemsCount;
  final DateTime? createdAt;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.status,
    this.subtotal = '0',
    this.discountAmount = '0',
    this.taxAmount = '0',
    this.totalAmount = '0',
    this.currency = 'IRT',
    this.itemsCount = 0,
    this.createdAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: _toInt(json['id']) ?? 0,
      orderNumber: (json['order_number'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      subtotal: (json['subtotal'] ?? '0').toString(),
      discountAmount: (json['discount_amount'] ?? '0').toString(),
      taxAmount: (json['tax_amount'] ?? '0').toString(),
      totalAmount: (json['total_amount'] ?? '0').toString(),
      currency: (json['currency'] ?? 'IRT').toString(),
      itemsCount: _toInt(json['items_count']) ?? 0,
      createdAt: _toDate(json['created_at']),
    );
  }

  String get statusLabel {
    switch (status) {
      case 'paid':
        return 'پرداخت‌شده';
      case 'cancelled':
        return 'لغوشده';
      case 'expired':
        return 'منقضی';
      case 'refunded':
        return 'بازپرداخت‌شده';
      default:
        return 'در انتظار پرداخت';
    }
  }
}

// ============================================================
// 🧾 OrderItem (در جزئیات سفارش)
// ============================================================

class OrderItemModel {
  final int id;
  final int? courseId;
  final String courseTitle;
  final String unitPrice;
  final String discountAmount;
  final String finalPrice;

  const OrderItemModel({
    required this.id,
    this.courseId,
    required this.courseTitle,
    this.unitPrice = '0',
    this.discountAmount = '0',
    this.finalPrice = '0',
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: _toInt(json['id']) ?? 0,
      courseId: _toInt(json['course_id']),
      courseTitle: (json['course_title'] ?? '').toString(),
      unitPrice: (json['unit_price'] ?? '0').toString(),
      discountAmount: (json['discount_amount'] ?? '0').toString(),
      finalPrice: (json['final_price'] ?? '0').toString(),
    );
  }

  int get finalPriceInt => num.tryParse(finalPrice)?.toInt() ?? 0;
}

// ============================================================
// 💳 CheckoutResult — پاسخ POST orders/checkout/
// ============================================================

class CheckoutResultModel {
  final int orderId;
  final String orderNumber;
  final String status;
  final String totalAmount;
  final String currency;
  final int? paymentId;
  final String? paymentStatus;
  final String? paymentUrl;
  final List<int> enrolledCourseIds;
  final List<int> skippedCourseIds;

  const CheckoutResultModel({
    required this.orderId,
    required this.orderNumber,
    required this.status,
    this.totalAmount = '0',
    this.currency = 'IRT',
    this.paymentId,
    this.paymentStatus,
    this.paymentUrl,
    this.enrolledCourseIds = const [],
    this.skippedCourseIds = const [],
  });

  factory CheckoutResultModel.fromJson(Map<String, dynamic> json) {
    final payment = json['payment'];
    final enrollments = json['enrollments'];
    final skipped = json['skipped_course_ids'];
    return CheckoutResultModel(
      orderId: _toInt(json['order_id']) ?? 0,
      orderNumber: (json['order_number'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      totalAmount: (json['total_amount'] ?? '0').toString(),
      currency: (json['currency'] ?? 'IRT').toString(),
      paymentId: payment is Map ? _toInt(payment['id']) : null,
      paymentStatus: payment is Map ? payment['status']?.toString() : null,
      paymentUrl: payment is Map ? payment['payment_url']?.toString() : null,
      enrolledCourseIds: enrollments is List
          ? enrollments
              .whereType<Map<String, dynamic>>()
              .map((e) => _toInt(e['course_id']) ?? 0)
              .where((id) => id > 0)
              .toList()
          : const [],
      skippedCourseIds: skipped is List
          ? skipped.map((e) => _toInt(e) ?? 0).where((id) => id > 0).toList()
          : const [],
    );
  }

  /// سفارش پولی با پرداخت در انتظار
  bool get needsPayment => paymentId != null && paymentStatus == 'pending';

  int get totalAmountInt => num.tryParse(totalAmount)?.toInt() ?? 0;
}

// ============================================================
// 💳 PaymentModel — پاسخ verify
// ============================================================

class PaymentModel {
  final int id;
  final String? orderNumber;
  final String amount;
  final String status; // pending/processing/successful/failed/...
  final String gateway;
  final String? trackingCode;
  final String? failureReason;
  final DateTime? paidAt;

  const PaymentModel({
    required this.id,
    this.orderNumber,
    this.amount = '0',
    required this.status,
    this.gateway = 'fake',
    this.trackingCode,
    this.failureReason,
    this.paidAt,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: _toInt(json['id']) ?? 0,
      orderNumber: json['order_number']?.toString(),
      amount: (json['amount'] ?? '0').toString(),
      status: (json['status'] ?? 'pending').toString(),
      gateway: (json['gateway'] ?? 'fake').toString(),
      trackingCode: json['tracking_code']?.toString(),
      failureReason: json['failure_reason']?.toString(),
      paidAt: _toDate(json['paid_at']),
    );
  }

  bool get isSuccessful => status == 'successful';
}

// ============================================================
// 🎓 Enrollment (+ پیشرفت دوره/ویدئو)
// ============================================================

class EnrollmentModel {
  final int id;
  final int? userId;
  final String? username;
  final String? fullName;
  final int? courseId;
  final String? courseTitle;
  final String? courseSlug;
  final String? coverImage;
  final String? instructorName;
  /// باگ ۳۴ — تعداد جلسهٔ فعال سرفصل (جدا از progress.total_items).
  final int lessonsCount;
  final String status;
  final DateTime? enrolledAt;
  final DateTime? completedAt;
  final DateTime? expiresAt;
  final int totalItems;
  final int completedItems;
  final double progressPercent;

  /// فیلدهای EnrollmentDetailSerializer — فقط در GET enrollments/{id}/
  final int? orderItemId;
  final DateTime? startedAt;
  final DateTime? lastAccessedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const EnrollmentModel({
    required this.id,
    this.userId,
    this.username,
    this.fullName,
    this.courseId,
    this.courseTitle,
    this.courseSlug,
    this.coverImage,
    this.instructorName,
    this.lessonsCount = 0,
    this.status = 'active',
    this.enrolledAt,
    this.completedAt,
    this.expiresAt,
    this.totalItems = 0,
    this.completedItems = 0,
    this.progressPercent = 0,
    this.orderItemId,
    this.startedAt,
    this.lastAccessedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory EnrollmentModel.fromJson(Map<String, dynamic> json) {
    // EnrollmentListSerializer (progress تو در تو) یا EnrollmentDetailSerializer
    final progress = json['progress'];
    final hasProgress = progress is Map;
    return EnrollmentModel(
      id: _toInt(json['id']) ?? 0,
      userId: _toInt(json['user']),
      username: json['username']?.toString(),
      fullName: (json['full_name']?.toString() ?? '').isEmpty
          ? null
          : json['full_name'].toString(),
      courseId: _toInt(json['course']),
      courseTitle: json['course_title']?.toString(),
      courseSlug: json['course_slug']?.toString(),
      coverImage: json['cover_image']?.toString(),
      instructorName: (json['instructor_name']?.toString() ?? '').isEmpty
          ? null
          : json['instructor_name'].toString(),
      lessonsCount: _toInt(json['lessons_count']) ?? 0,
      status: (json['status'] ?? 'active').toString(),
      enrolledAt: _toDate(json['enrolled_at']),
      completedAt: _toDate(json['completed_at']),
      expiresAt: _toDate(json['expires_at']),
      totalItems: hasProgress
          ? (_toInt(progress['total_items']) ?? 0)
          : _toInt(json['total_items']) ?? 0,
      completedItems: hasProgress
          ? (_toInt(progress['completed_items']) ?? 0)
          : _toInt(json['completed_items']) ?? 0,
      progressPercent: hasProgress
          ? _toDouble(progress['progress_percent'])
          : _toDouble(json['progress_percent']),
      orderItemId: _toInt(json['order_item']),
      startedAt: _toDate(hasProgress ? progress['started_at'] : json['started_at']),
      lastAccessedAt: _toDate(
        hasProgress ? progress['last_accessed_at'] : json['last_accessed_at'],
      ),
      createdAt: _toDate(json['created_at']),
      updatedAt: _toDate(json['updated_at']),
    );
  }

  bool get isActive => status == 'active';
  bool get isCompleted => status == 'completed';

  /// الحاق فیلدهای گمشدهٔ یک منبع با منبع دیگر.
  /// `EnrollmentDetailSerializer` نام کاربر/عنوان دوره/کاور را برنمی‌گرداند،
  /// پس هنگام نمایش جزئیات، مقادیر ردیف لیست به‌عنوان fallback نگه داشته
  /// می‌شوند تا دیالوگ هیچ‌گاه بدون نام کاربر یا عنوان دوره نماند.
  EnrollmentModel copyWithFallback(EnrollmentModel other) {
    return EnrollmentModel(
      id: id != 0 ? id : other.id,
      userId: userId ?? other.userId,
      username: username ?? other.username,
      fullName: fullName ?? other.fullName,
      courseId: courseId ?? other.courseId,
      courseTitle: courseTitle ?? other.courseTitle,
      courseSlug: courseSlug ?? other.courseSlug,
      coverImage: coverImage ?? other.coverImage,
      instructorName: instructorName ?? other.instructorName,
      lessonsCount: lessonsCount > 0 ? lessonsCount : other.lessonsCount,
      status: status,
      enrolledAt: enrolledAt ?? other.enrolledAt,
      completedAt: completedAt ?? other.completedAt,
      expiresAt: expiresAt ?? other.expiresAt,
      totalItems: totalItems,
      completedItems: completedItems,
      progressPercent: progressPercent,
      orderItemId: orderItemId ?? other.orderItemId,
      startedAt: startedAt ?? other.startedAt,
      lastAccessedAt: lastAccessedAt ?? other.lastAccessedAt,
      createdAt: createdAt ?? other.createdAt,
      updatedAt: updatedAt ?? other.updatedAt,
    );
  }

  String get statusLabel {
    switch (status) {
      case 'completed':
        return 'تکمیل‌شده';
      case 'pending':
        return 'در انتظار';
      case 'cancelled':
        return 'لغوشده';
      case 'expired':
        return 'منقضی';
      default:
        return 'در حال یادگیری';
    }
  }
}

// ============================================================
// 🧪 ExamAccess — دسترسی آزمون کاربر
// ============================================================

class ExamAccessModel {
  final int id;
  final int testId;
  final String title;
  final String examType;
  final String description;
  final bool isFree;
  final String? image;
  final String accessStatus;
  final String accessStatusLabel;
  final bool canStart;
  final String cta;
  final DateTime? purchasedAt;
  final DateTime? accessUntil;
  final int? attemptLimit;
  final int usedAttempts;
  final int? remainingAttempts;
  final Map<String, dynamic>? latestAttempt;
  final String latestResultStatus;

  const ExamAccessModel({
    required this.id,
    required this.testId,
    required this.title,
    this.examType = '',
    this.description = '',
    this.isFree = false,
    this.image,
    this.accessStatus = 'GRANTED',
    this.accessStatusLabel = '',
    this.canStart = true,
    this.cta = 'start',
    this.purchasedAt,
    this.accessUntil,
    this.attemptLimit,
    this.usedAttempts = 0,
    this.remainingAttempts,
    this.latestAttempt,
    this.latestResultStatus = '',
  });

  factory ExamAccessModel.fromJson(Map<String, dynamic> json) {
    return ExamAccessModel(
      id: _toInt(json['id']) ?? 0,
      testId: _toInt(json['test_id']) ?? 0,
      title: (json['title'] ?? '').toString(),
      examType: (json['exam_type'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      isFree: _toBool(json['is_free']),
      image: json['image']?.toString(),
      accessStatus: (json['access_status'] ?? 'GRANTED').toString(),
      accessStatusLabel: (json['access_status_label'] ?? '').toString(),
      canStart: _toBool(json['can_start']),
      cta: (json['cta'] ?? 'start').toString(),
      purchasedAt: _toDate(json['purchased_at']),
      accessUntil: _toDate(json['access_until']),
      attemptLimit: _toInt(json['attempt_limit']),
      usedAttempts: _toInt(json['used_attempts']) ?? 0,
      remainingAttempts: _toInt(json['remaining_attempts']),
      latestAttempt: json['latest_attempt'] is Map
          ? Map<String, dynamic>.from(json['latest_attempt'])
          : null,
      latestResultStatus: (json['latest_result_status'] ?? '').toString(),
    );
  }

  bool get isCompleted => accessStatus == 'COMPLETED';
  bool get isInProgress => accessStatus == 'IN_PROGRESS';
  bool get isGranted => accessStatus == 'GRANTED';

  /// نتیجهٔ ثبت‌شده حتی اگر وضعیت دسترسی هنوز GRANTED مانده باشد.
  bool get showsResult =>
      isCompleted || cta == 'result' || latestResultStatus == 'COMPLETED';

  String get primaryActionLabel {
    if (showsResult) return 'مشاهده نتیجه';
    if (cta == 'continue' || cta == 'resume' || isInProgress) {
      return 'ادامه آزمون';
    }
    return 'شروع آزمون';
  }
}

// ============================================================
// 📺 VideoProgress — دقیقه تماشاشده
// ============================================================

class VideoProgressModel {
  final int id;
  final int? enrollmentId;
  final int? syllabusFileId;
  final int lastPosition;
  final int duration; // ثانیه
  final int watchedSeconds;
  final double progressPercent;
  final bool isStarted;
  final bool isCompleted;

  const VideoProgressModel({
    required this.id,
    this.enrollmentId,
    this.syllabusFileId,
    this.lastPosition = 0,
    this.duration = 0,
    this.watchedSeconds = 0,
    this.progressPercent = 0,
    this.isStarted = false,
    this.isCompleted = false,
  });

  factory VideoProgressModel.fromJson(Map<String, dynamic> json) {
    return VideoProgressModel(
      id: _toInt(json['id']) ?? 0,
      enrollmentId: _toInt(json['enrollment']),
      syllabusFileId: _toInt(json['syllabus_file']),
      lastPosition: _toInt(json['last_position']) ?? 0,
      duration: _toInt(json['duration']) ?? 0,
      watchedSeconds: _toInt(json['watched_seconds']) ?? 0,
      progressPercent: _toDouble(json['progress_percent']),
      isStarted: _toBool(json['is_started']),
      isCompleted: _toBool(json['is_completed']),
    );
  }

  /// دقیقه تماشاشده (for display)
  int get watchedMinutes => (watchedSeconds / 60).round();
}

// ============================================================
// 🔧 Helpers
// ============================================================

int? _toInt(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString());
}

bool _toBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  return v?.toString() == 'true' || v?.toString() == 'True';
}

double _toDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

DateTime? _toDate(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

List<T> _toList<T>(dynamic v, T Function(Map<String, dynamic>) fromJson) {
  if (v is List) {
    return v.whereType<Map<String, dynamic>>().map(fromJson).toList();
  }
  return const [];
}
