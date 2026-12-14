// lib/app/services/app_update/app_update_models.dart
//
// قرارداد نسخه روی سرور:
//   جانا → {serverAssetBase}/version.json
//   بهارنکو پلاس → {serverAssetBase}/version_admin.json

enum AppUpdateMode {
  /// فقط در پروفایل دیده شود؛ دیالوگ استارت نباشد.
  link,

  /// دیالوگ اختیاری (بعداً / الان).
  soft,

  /// دانلود خودکار سپس نصب/نوسازی (کاربر می‌تواند در soft هم دستی بزند).
  auto,

  /// بدون آپدیت نمی‌تواند ادامه دهد.
  force,
}

AppUpdateMode parseAppUpdateMode(Object? raw) {
  switch ('$raw'.trim().toLowerCase()) {
    case 'force':
    case 'required':
    case 'mandatory':
      return AppUpdateMode.force;
    case 'auto':
    case 'silent':
      return AppUpdateMode.auto;
    case 'link':
    case 'manual':
    case 'none':
      return AppUpdateMode.link;
    case 'soft':
    case 'optional':
    default:
      return AppUpdateMode.soft;
  }
}

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.platform,
    required this.versionCode,
    required this.versionName,
    required this.downloadUrl,
    required this.sizeBytes,
    required this.mode,
    required this.forceBelow,
    required this.message,
    required this.changelog,
    this.md5 = '',
    this.buildId = '',
  });

  final String platform; // android | ios | web
  final int versionCode;
  final String versionName;
  final String downloadUrl;
  final int sizeBytes;
  final AppUpdateMode mode;
  final int forceBelow;
  final String message;
  final List<String> changelog;
  final String md5;
  final String buildId;

  bool get hasDownload => downloadUrl.trim().isNotEmpty;

  factory AppUpdateInfo.fromJson(
    String platform,
    Map<String, dynamic> json, {
    required String assetBase,
  }) {
    final urlRaw = (json['apk_url'] ??
            json['ipa_url'] ??
            json['download_url'] ??
            json['url'] ??
            '')
        .toString()
        .trim();
    final url = urlRaw.isEmpty
        ? ''
        : (urlRaw.startsWith('http')
            ? urlRaw
            : '$assetBase/${urlRaw.replaceFirst(RegExp(r'^/+'), '')}');
    final changelog = <String>[];
    final rawNotes = json['changelog'] ?? json['notes'];
    if (rawNotes is List) {
      for (final n in rawNotes) {
        final t = '$n'.trim();
        if (t.isNotEmpty) changelog.add(t);
      }
    } else if (rawNotes != null) {
      final t = '$rawNotes'.trim();
      if (t.isNotEmpty) changelog.add(t);
    }
    return AppUpdateInfo(
      platform: platform,
      versionCode: _asInt(json['version_code'] ?? json['build_number']),
      versionName: (json['version_name'] ?? json['version'] ?? '').toString(),
      downloadUrl: url,
      sizeBytes: _asInt(json['apk_size_bytes'] ?? json['size_bytes'] ?? json['size']),
      mode: parseAppUpdateMode(json['mode'] ?? json['update_mode']),
      forceBelow: _asInt(json['force_below'] ?? json['min_version_code']),
      message: (json['message'] ?? json['title'] ?? '').toString().trim(),
      changelog: changelog,
      md5: (json['md5'] ?? json['hash'] ?? '').toString().trim().toLowerCase(),
      buildId: (json['build_id'] ?? json['web_build'] ?? '').toString().trim(),
    );
  }

  static int _asInt(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v'.trim()) ?? 0;
  }
}

class AppUpdateDecision {
  const AppUpdateDecision({
    required this.available,
    required this.forced,
    required this.info,
    required this.currentCode,
    required this.currentName,
  });

  final bool available;
  final bool forced;
  final AppUpdateInfo? info;
  final int currentCode;
  final String currentName;

  AppUpdateMode get effectiveMode {
    final info = this.info;
    if (info == null || !available) return AppUpdateMode.link;
    if (forced) return AppUpdateMode.force;
    return info.mode;
  }
}
