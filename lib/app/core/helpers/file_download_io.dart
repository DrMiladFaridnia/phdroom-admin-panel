import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// ذخیرهٔ مستقیم فایل در پوشهٔ «دانلودها»ی کاربر (نه temp و نه شیت اشتراک).
///
/// اندروید: `Download/Jana/` از طریق MediaStore (قابل‌مشاهده در Files).
/// دسکتاپ / iOS: زیرپوشهٔ `Jana` داخل Downloads در صورت وجود.
class FileDownload {
  FileDownload._();

  static const MethodChannel _androidChannel = MethodChannel('smart_admin/downloads');

  /// نام پوشهٔ اختصاصی اپ داخل Downloads.
  static const String appFolderName = 'Jana';

  static String successMessage([String? path]) {
    if (path != null && path.trim().isNotEmpty) {
      final p = path.trim();
      // مسیر MediaStore نسبی مثل Download/Jana/file.pdf
      if (p.contains('/$appFolderName') ||
          p.contains('\\$appFolderName') ||
          p.contains('Download')) {
        return 'فایل در پوشه دانلودها/$appFolderName ذخیره شد\n$p';
      }
      return 'فایل ذخیره شد\n$p';
    }
    return 'فایل در پوشه دانلودها/$appFolderName ذخیره شد';
  }

  static Future<String?> saveBytes(
    Uint8List bytes,
    String filename, {
    String? mimeType,
  }) async {
    if (bytes.isEmpty) return null;
    final safe = _safeName(filename);
    if (Platform.isAndroid) {
      return _saveAndroidViaBridge(bytes, safe, mimeType: mimeType);
    }

    final dir = await _downloadsDir();
    if (dir == null) return null;
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    var target = File('${dir.path}${Platform.pathSeparator}$safe');
    if (await target.exists()) {
      target = File(
        '${dir.path}${Platform.pathSeparator}${_uniqueName(safe)}',
      );
    }
    await target.writeAsBytes(bytes, flush: true);
    if (!await target.exists() || await target.length() <= 0) {
      return null;
    }
    return target.path;
  }

  static Future<String?> saveUrl(
    String url, {
    String? filename,
    Map<String, String>? headers,
    void Function(int received, int total)? onProgress,
  }) async {
    final name = _safeName(
      filename?.trim().isNotEmpty == true
          ? filename!.trim()
          : _nameFromUrl(url),
    );
    final response = await Dio().get<List<int>>(
      url,
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: true,
        receiveTimeout: const Duration(seconds: 90),
        headers: headers,
        validateStatus: (s) => s != null && s >= 200 && s < 400,
      ),
      onReceiveProgress: onProgress == null
          ? null
          : (received, total) {
              onProgress(received, total < 0 ? 0 : total);
            },
    );
    final data = response.data;
    if (data == null || data.isEmpty) return null;
    final mime = response.headers.value('content-type');
    // اگر سرور HTML خطا داد به‌جای فایل، ذخیره نکن
    if (mime != null &&
        mime.toLowerCase().contains('text/html') &&
        !name.toLowerCase().endsWith('.html')) {
      return null;
    }
    return saveBytes(Uint8List.fromList(data), name, mimeType: mime);
  }

  /// اندروید: بایت‌ها → فایل موقت → MediaStore در Download/Jana.
  static Future<String?> _saveAndroidViaBridge(
    Uint8List bytes,
    String filename, {
    String? mimeType,
  }) async {
    final tmpDir = await getTemporaryDirectory();
    final tmp = File(
      '${tmpDir.path}${Platform.pathSeparator}'
      'admin_dl_${DateTime.now().millisecondsSinceEpoch}_$filename',
    );
    try {
      await tmp.writeAsBytes(bytes, flush: true);
      if (!await tmp.exists() || await tmp.length() <= 0) return null;
      return await _invokeAndroidSave(
        tmp.path,
        filename,
        mimeType: mimeType,
        allowPermissionRetry: true,
      );
    } finally {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
    }
  }

  static Future<String?> _invokeAndroidSave(
    String path,
    String filename, {
    String? mimeType,
    required bool allowPermissionRetry,
  }) async {
    try {
      final saved = await _androidChannel.invokeMethod<String>(
        'saveToDownloads',
        <String, dynamic>{
          'path': path,
          'filename': filename,
          'mimeType': mimeType,
          'subdir': appFolderName,
        },
      );
      if (saved == null || saved.trim().isEmpty) return null;
      return saved;
    } on PlatformException catch (e) {
      if (allowPermissionRetry && e.code == 'NEEDS_STORAGE_PERMISSION') {
        final status = await Permission.storage.request();
        if (status.isGranted) {
          return _invokeAndroidSave(
            path,
            filename,
            mimeType: mimeType,
            allowPermissionRetry: false,
          );
        }
      }
      // مدیریت فضای ذخیره / MissingPlugin و غیره — null تا UI خطای واقعی بدهد
      return null;
    } catch (_) {
      return null;
    }
  }

  static String _safeName(String filename) {
    var name = filename.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    if (name.isEmpty) name = 'download.bin';
    return name;
  }

  static String _nameFromUrl(String url) {
    final uri = Uri.tryParse(url);
    final last = uri?.pathSegments.isNotEmpty == true
        ? uri!.pathSegments.last
        : '';
    if (last.contains('.')) return last;
    return 'download.bin';
  }

  static String _uniqueName(String filename) {
    final dot = filename.lastIndexOf('.');
    final stamp = DateTime.now().millisecondsSinceEpoch;
    if (dot <= 0) return '${filename}_$stamp';
    return '${filename.substring(0, dot)}_$stamp${filename.substring(dot)}';
  }

  /// پوشهٔ `Downloads/Jana` برای پلتفرم‌های غیراندروید.
  static Future<Directory?> _downloadsDir() async {
    Directory? base;
    try {
      base = await getDownloadsDirectory();
    } catch (_) {}

    if (base == null && Platform.isWindows) {
      final home = Platform.environment['USERPROFILE'];
      if (home != null && home.isNotEmpty) {
        final d = Directory('$home${Platform.pathSeparator}Downloads');
        if (await d.exists()) {
          base = d;
        } else {
          try {
            await d.create(recursive: true);
            base = d;
          } catch (_) {}
        }
      }
    }

    if (base == null && (Platform.isMacOS || Platform.isLinux)) {
      final home = Platform.environment['HOME'];
      if (home != null && home.isNotEmpty) {
        final d = Directory('$home${Platform.pathSeparator}Downloads');
        if (await d.exists()) {
          base = d;
        } else {
          try {
            await d.create(recursive: true);
            base = d;
          } catch (_) {}
        }
      }
    }

    // iOS معمولاً Downloads عمومی ندارد — Documents/Jana قابل‌دسترسی در Files است.
    if (base == null && Platform.isIOS) {
      try {
        base = await getApplicationDocumentsDirectory();
      } catch (_) {}
    }

    if (base == null) {
      try {
        base = await getApplicationDocumentsDirectory();
      } catch (_) {
        return null;
      }
    }

    final appDir = Directory(
      '${base.path}${Platform.pathSeparator}$appFolderName',
    );
    if (!await appDir.exists()) {
      await appDir.create(recursive: true);
    }
    return appDir;
  }
}

/// سازگاری با فراخوانی‌های قدیمی PDF آزمون شخصیت.
Future<String?> savePdfFile(Uint8List bytes, String filename) =>
    FileDownload.saveBytes(bytes, filename, mimeType: 'application/pdf');
