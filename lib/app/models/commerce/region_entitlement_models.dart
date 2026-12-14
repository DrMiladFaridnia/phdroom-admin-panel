// lib/app/models/commerce/region_entitlement_models.dart
// مدل‌های خواندنی endpointهای سطح منطقهٔ اشتراک (وتوی ماژول، استخر سهمیه، فضای مرکز).
// جدا از commerce_models.dart نگه داشته شده تا صفحهٔ ادمین منطقه به فایل مشترک دست نزند.

int _i(dynamic v) => switch (v) {
      int n => n,
      num n => n.toInt(),
      String n => int.tryParse(n) ?? 0,
      _ => 0,
    };

double _d(dynamic v) => switch (v) {
      num n => n.toDouble(),
      String n => double.tryParse(n) ?? _fallback(n),
      _ => 0,
    };

double _fallback(String raw) => double.tryParse(raw.replaceAll(',', '')) ?? 0;

bool _b(dynamic v) => v == true || v == 1 || v == '1' || v == 'true';

DateTime? _dt(dynamic v) => v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;

String? _nullUnlessNone(dynamic v) => v == null || v == 'null' ? null : '$v';

/// بدنهٔ پاسخ «ماژول‌های منطقه»: نام منطقه + ردیف‌های ماژول.
class RegionModulesBundle {
  const RegionModulesBundle({
    required this.regionId,
    required this.regionName,
    required this.modules,
  });

  final int regionId;
  final String regionName;
  final List<RegionModuleModel> modules;

  int get purchasedCount => modules.where((m) => m.usable).length;

  int get expiredCount => modules.where((m) => m.isExpired).length;

  factory RegionModulesBundle.fromJson(Map<String, dynamic> j) {
    final region = j['region'];
    return RegionModulesBundle(
      regionId: region is Map<String, dynamic> ? _i(region['id']) : 0,
      regionName: region is Map<String, dynamic>
          ? region['name']?.toString() ?? ''
          : '',
      modules: [
        for (final m in (j['results'] as List? ?? const []))
          if (m is Map<String, dynamic>) RegionModuleModel.fromJson(m)
      ],
    );
  }
}

/// یک ماژول ابری + وضعیت خریدش در منطقهٔ انتخابی.
class RegionModuleModel {
  const RegionModuleModel({
    required this.moduleId,
    required this.codeName,
    required this.name,
    required this.moduleType,
    required this.isPurchased,
    required this.isExpired,
    this.expireDate,
  });

  final int moduleId;
  final String codeName;
  final String name;
  final String moduleType;
  final bool isPurchased;
  final bool isExpired;
  final DateTime? expireDate;

  bool get usable => isPurchased && !isExpired;

  factory RegionModuleModel.fromJson(Map<String, dynamic> j) => RegionModuleModel(
        moduleId: _i(j['module_id']),
        codeName: j['code_name']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        moduleType: j['module_type']?.toString() ?? '',
        isPurchased: _b(j['is_purchased']),
        isExpired: _b(j['is_expired']),
        expireDate: _dt(_nullUnlessNone(j['expire_date'])),
      );
}

/// سطر تخصیص یک مرکز داخل استخر یک قابلیت.
class RegionAllocationModel {
  const RegionAllocationModel({
    required this.centerId,
    required this.center,
    required this.quantity,
    required this.used,
    required this.reserved,
    required this.remaining,
    required this.isActive,
  });

  final int centerId;
  final String center;

  /// سقف این مرکز روی این قابلیت (تعداد یا گیگ).
  final double quantity;
  final double used;
  final double reserved;
  final double remaining;
  final bool isActive;

  factory RegionAllocationModel.fromJson(Map<String, dynamic> j) =>
      RegionAllocationModel(
        centerId: _i(j['center_id']),
        center: j['center']?.toString() ?? '',
        quantity: _d(j['quantity']),
        used: _d(j['used']),
        reserved: _d(j['reserved']),
        remaining: _d(j['remaining']),
        isActive: _b(j['is_active']),
      );
}

/// خلاصهٔ استخر یک قابلیت در منطقه: خرید منطقه، تخصیص‌یافته، تخصیص‌نیافته.
class RegionPoolModel {
  const RegionPoolModel({
    required this.regionId,
    required this.feature,
    required this.purchased,
    required this.allocated,
    required this.unallocated,
    required this.centers,
  });

  final int regionId;
  final String feature;

  /// null یعنی منطقه نامحدود خریده است.
  final double? purchased;
  final double allocated;

  /// null یعنی نامحدود.
  final double? unallocated;
  final List<RegionAllocationModel> centers;

  bool get unlimited => purchased == null;

  /// سهمیهٔ دست‌نخورده؛ برای نامحدود `null`.
  double? get free => unallocated;

  factory RegionPoolModel.fromJson(Map<String, dynamic> j) {
    final rawPurchased = _nullUnlessNone(j['purchased']);
    final rawUnallocated = _nullUnlessNone(j['unallocated']);
    return RegionPoolModel(
      regionId: _i(j['region_id']),
      feature: j['feature']?.toString() ?? '',
      purchased: rawPurchased == null ? null : _d(rawPurchased),
      allocated: _d(j['allocated']),
      unallocated: rawUnallocated == null ? null : _d(rawUnallocated),
      centers: [
        for (final c in (j['centers'] as List? ?? const []))
          if (c is Map<String, dynamic>) RegionAllocationModel.fromJson(c),
      ],
    );
  }
}

/// گزارش فضای ذخیره‌سازی یک مرکز در برابر سقف اشتراکش.
class CenterStorageModel {
  const CenterStorageModel({
    required this.centerId,
    required this.centerName,
    required this.usedBytes,
    required this.filesBytes,
    required this.recordBytes,
    required this.quotaBytes,
    required this.remainingBytes,
    required this.withinQuota,
    this.measuredAt,
  });

  final int centerId;
  final String centerName;
  final int usedBytes;
  final int filesBytes;
  final int recordBytes;

  /// null یعنی فضای مرکز از سوی اشتراک کنترل نمی‌شود.
  final int? quotaBytes;
  final int? remainingBytes;
  final bool withinQuota;
  final DateTime? measuredAt;

  bool get metered => quotaBytes != null;

  /// درصد مصرف؛ null وقتی سقفی وجود ندارد.
  double? get usedRatio {
    final quota = quotaBytes;
    if (quota == null || quota <= 0) return null;
    return usedBytes / quota;
  }

  factory CenterStorageModel.fromJson(Map<String, dynamic> j) {
    final center = j['center'];
    return CenterStorageModel(
      centerId: center is Map<String, dynamic>
          ? _i(center['id'])
          : _i(j['center_id']),
      centerName: center is Map<String, dynamic>
          ? center['name']?.toString() ?? ''
          : '',
      usedBytes: _i(j['used_bytes']),
      filesBytes: _i(j['files_bytes']),
      recordBytes: _i(j['record_bytes']),
      quotaBytes: _nullUnlessNone(j['quota_bytes']) == null
          ? null
          : _i(j['quota_bytes']),
      remainingBytes: _nullUnlessNone(j['remaining_bytes']) == null
          ? null
          : _i(j['remaining_bytes']),
      withinQuota: _b(j['within_quota']),
      measuredAt: _dt(_nullUnlessNone(j['measured_at'])),
    );
  }
}
