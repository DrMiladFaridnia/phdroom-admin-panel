// lib/app/services/app_update/app_update_service.dart
//
// آپدیت اپ/وب از version.json روی سرور اَسِت‌ها.
// اندروید: دانلود APK با پیشرفت + نصب
// وب: تشخیص build تازه + نوسازی صفحه
// iOS: لینک IPA

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/utils/platform_mode.dart';
import 'package:smart_admin_app/app/services/app_update/app_update_installer_stub.dart'
    if (dart.library.io) 'app_update_installer_io.dart' as installer;
import 'package:smart_admin_app/app/services/app_update/app_update_models.dart';

class AppUpdateProgress {
  const AppUpdateProgress({
    required this.received,
    required this.total,
    required this.fraction,
  });

  final int received;
  final int total;
  final double fraction;

  String get receivedLabel => mb(received);
  String get totalLabel => total > 0 ? mb(total) : '—';

  static String mb(int bytes) {
    final m = bytes / (1024 * 1024);
    if (m >= 10) return '${m.toStringAsFixed(0)} مگابایت';
    return '${m.toStringAsFixed(1)} مگابایت';
  }
}

class AppUpdateService extends ChangeNotifier {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  static const _prefsSkipPrefix = 'admin_app_update_skip_code_';
  static const _prefsLastPrompt = 'admin_app_update_last_prompt_ms';

  /// با هر دیپلوی وب عوض شود: `--dart-define=WEB_BUILD_ID=20261113b`
  static const webBuildId = String.fromEnvironment(
    'WEB_BUILD_ID',
    defaultValue: 'local-dev',
  );

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 45),
      responseType: ResponseType.json,
      validateStatus: (s) => s != null && s >= 200 && s < 400,
    ),
  );

  AppUpdateDecision? _last;
  AppUpdateDecision? get lastDecision => _last;

  bool _checking = false;
  bool get checking => _checking;

  bool _downloading = false;
  bool get downloading => _downloading;

  AppUpdateProgress? _progress;
  AppUpdateProgress? get progress => _progress;

  String? _error;
  String? get error => _error;

  /// مانیفست جدا از جانا: بهارنکو پلاس → version_admin.json
  static const manifestFile = String.fromEnvironment(
    'VERSION_MANIFEST',
    defaultValue: 'version_admin.json',
  );

  String get manifestUrl =>
      '${AppConfig.serverAssetBase.replaceAll(RegExp(r'/+$'), '')}/$manifestFile';

  Future<AppUpdateDecision> check({bool forceNetwork = true}) async {
    _checking = true;
    _error = null;
    notifyListeners();
    try {
      final pkg = await PackageInfo.fromPlatform();
      final currentCode = int.tryParse(pkg.buildNumber) ?? 0;
      final currentName = pkg.version;
      final platform = _platformKey();

      final resp = await _dio.get<dynamic>(
        manifestUrl,
        options: Options(
          headers: forceNetwork
              ? const {
                  'Cache-Control': 'no-cache',
                  'Pragma': 'no-cache',
                }
              : null,
        ),
      );
      final root = _asMap(resp.data);
      final platformMap = _asMap(root[platform]);
      if (platformMap.isEmpty) {
        _last = AppUpdateDecision(
          available: false,
          forced: false,
          info: null,
          currentCode: currentCode,
          currentName: currentName,
        );
        return _last!;
      }

      final info = AppUpdateInfo.fromJson(
        platform,
        platformMap,
        assetBase: AppConfig.serverAssetBase.replaceAll(RegExp(r'/+$'), ''),
      );

      final available =
          kIsWeb ? _webHasUpdate(info) : info.versionCode > currentCode;

      final forced = available &&
          (info.mode == AppUpdateMode.force ||
              (info.forceBelow > 0 && currentCode < info.forceBelow));

      _last = AppUpdateDecision(
        available: available,
        forced: forced,
        info: info,
        currentCode: currentCode,
        currentName: currentName,
      );
      return _last!;
    } catch (_) {
      _error = 'بررسی نسخه انجام نشد';
      _last = const AppUpdateDecision(
        available: false,
        forced: false,
        info: null,
        currentCode: 0,
        currentName: '',
      );
      return _last!;
    } finally {
      _checking = false;
      notifyListeners();
    }
  }

  bool _webHasUpdate(AppUpdateInfo info) {
    final remote = info.buildId;
    if (remote.isEmpty) return false;
    return remote != webBuildId;
  }

  String _platformKey() {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return 'android';
    }
  }

  Future<bool> shouldPrompt(AppUpdateDecision decision) async {
    if (!decision.available || decision.info == null) return false;
    final mode = decision.effectiveMode;
    if (mode == AppUpdateMode.link) return false;
    if (decision.forced || mode == AppUpdateMode.force || mode == AppUpdateMode.auto) {
      return true;
    }

    final prefs = await SharedPreferences.getInstance();
    final code = decision.info!.versionCode;
    if ((prefs.getInt('$_prefsSkipPrefix$code') ?? 0) == code) return false;
    final last = prefs.getInt(_prefsLastPrompt) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - last < const Duration(hours: 6).inMilliseconds) return false;
    return true;
  }

  Future<void> markSkipped(AppUpdateInfo info) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_prefsSkipPrefix${info.versionCode}', info.versionCode);
    await markPrompted();
  }

  Future<void> markPrompted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _prefsLastPrompt,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<bool> applyUpdate(AppUpdateInfo info) async {
    _error = null;
    if (kIsWeb) {
      final stamp = info.buildId.isEmpty
          ? DateTime.now().millisecondsSinceEpoch.toString()
          : info.buildId;
      final uri = Uri.base.replace(
        queryParameters: {
          ...Uri.base.queryParameters,
          'v': stamp,
        },
      );
      return launchUrl(uri, webOnlyWindowName: '_self');
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      if (!info.hasDownload) {
        _error = 'لینک نسخهٔ iOS تنظیم نشده';
        notifyListeners();
        return false;
      }
      return launchUrl(
        Uri.parse(info.downloadUrl),
        mode: LaunchMode.externalApplication,
      );
    }

    if (!isNativeApp || defaultTargetPlatform != TargetPlatform.android) {
      if (info.hasDownload) {
        return launchUrl(
          Uri.parse(info.downloadUrl),
          mode: LaunchMode.externalApplication,
        );
      }
      return false;
    }

    return _downloadAndInstallApk(info);
  }

  Future<bool> _downloadAndInstallApk(AppUpdateInfo info) async {
    if (!info.hasDownload) {
      _error = 'آدرس فایل آپدیت خالی است';
      notifyListeners();
      return false;
    }
    _downloading = true;
    _progress = AppUpdateProgress(
      received: 0,
      total: info.sizeBytes,
      fraction: 0,
    );
    notifyListeners();

    try {
      final path = await installer.downloadApkToTemp(
        url: info.downloadUrl,
        fileName: 'hatef-update-${info.versionCode}.apk',
        onProgress: (received, total) {
          final t = total > 0 ? total : info.sizeBytes;
          _progress = AppUpdateProgress(
            received: received,
            total: t > 0 ? t : received,
            fraction: t > 0 ? (received / t).clamp(0.0, 1.0) : 0.0,
          );
          notifyListeners();
        },
      );
      if (path == null) {
        _error = 'فایل آپدیت ناقص دانلود شد';
        return false;
      }
      final ok = await installer.installDownloadedApk(path);
      if (!ok) {
        _error =
            'نصب‌کننده باز نشد — در تنظیمات اندروید «نصب از منابع ناشناس» را برای جانا فعال کنید';
      }
      return ok;
    } catch (_) {
      _error = 'دانلود آپدیت ناموفق بود';
      return false;
    } finally {
      _downloading = false;
      notifyListeners();
    }
  }

  Map<String, dynamic> _asMap(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v));
    }
    return const {};
  }
}
