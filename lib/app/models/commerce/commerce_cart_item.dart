// lib/app/models/commerce/commerce_cart_item.dart
//
// آیتم عمومی سبد خرید (فقط State موقت Frontend — هیچ جدول سبد در Backend نیست).
// قیمت اینجا صرفاً نمایشی است؛ مبلغ معتبر از Order Preview سرور می‌آید.

class CommerceCartItem {
  static const String typeCourse = 'COURSE';
  static const String typeTest = 'TEST';

  final String itemType; // COURSE | TEST
  final int referenceId;
  final String title;
  final String? thumbnail;
  final int displayPrice; // تومان — نمایشی، authoritative نیست
  final int quantity; // دوره/آزمون همیشه ۱
  final Map<String, dynamic> metadata;

  const CommerceCartItem({
    required this.itemType,
    required this.referenceId,
    required this.title,
    this.thumbnail,
    this.displayPrice = 0,
    this.quantity = 1,
    this.metadata = const {},
  });

  String get key => '$itemType:$referenceId';

  static String keyOf(String itemType, int referenceId) =>
      '$itemType:$referenceId';

  String get typeLabel {
    if (isTest) return 'آزمون';
    // باگ ۳۹ — برچسب واقعی نوع دوره (کارگاه/حضوری/…) اگر هنگام افزودن ذخیره شده.
    final courseType = metadata['course_type_label']?.toString().trim() ?? '';
    if (itemType == 'COURSE' && courseType.isNotEmpty) return courseType;
    return switch (itemType) {
      'COURSE' => 'دوره',
      'TEST' => 'آزمون',
      _ => itemType,
    };
  }

  bool get isCourse => itemType == typeCourse;
  bool get isTest => itemType == typeTest;

  CommerceCartItem copyWith({int? displayPrice, Map<String, dynamic>? metadata}) =>
      CommerceCartItem(
        itemType: itemType,
        referenceId: referenceId,
        title: title,
        thumbnail: thumbnail,
        displayPrice: displayPrice ?? this.displayPrice,
        quantity: quantity,
        metadata: metadata ?? this.metadata,
      );

  Map<String, dynamic> toJson() => {
        'item_type': itemType,
        'reference_id': referenceId,
        'title': title,
        'thumbnail': thumbnail,
        'display_price': displayPrice,
        'quantity': quantity,
        'metadata': metadata,
      };

  factory CommerceCartItem.fromJson(Map<String, dynamic> j) =>
      CommerceCartItem(
        itemType: (j['item_type'] ?? '').toString(),
        referenceId: (j['reference_id'] as num?)?.toInt() ?? 0,
        title: (j['title'] ?? '').toString(),
        thumbnail: j['thumbnail']?.toString(),
        displayPrice: (j['display_price'] as num?)?.toInt() ?? 0,
        quantity: (j['quantity'] as num?)?.toInt() ?? 1,
        metadata: j['metadata'] is Map<String, dynamic>
            ? Map<String, dynamic>.from(j['metadata'] as Map)
            : const {},
      );
}
