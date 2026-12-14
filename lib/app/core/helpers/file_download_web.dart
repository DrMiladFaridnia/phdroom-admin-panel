import 'dart:js_interop';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:web/web.dart' as web;

/// ذخیرهٔ مستقیم در مرورگر → پوشهٔ Downloads پیش‌فرض کاربر.
class FileDownload {
  FileDownload._();

  static String successMessage([String? path]) {
    // مرورگر پوشهٔ فرعی Jana را اجبار نمی‌کند؛ فایل با پیشوند Jana_ می‌آید.
    if (path != null && path.trim().isNotEmpty) {
      return 'فایل «$path» به پوشه دانلودهای مرورگر ارسال شد';
    }
    return 'فایل به پوشه دانلودهای مرورگر ارسال شد';
  }

  static Future<String?> saveBytes(
    Uint8List bytes,
    String filename, {
    String? mimeType,
  }) async {
    if (bytes.isEmpty) return null;
    var safe = _safeName(filename);
    // پیشوند Jana تا در Downloads مرورگر قابل‌تشخیص باشد
    if (!safe.toLowerCase().startsWith('hatef_') &&
        !safe.toLowerCase().startsWith('hatef-')) {
      safe = 'Jana_$safe';
    }
    final type = (mimeType == null || mimeType.isEmpty)
        ? _mimeFromName(safe)
        : mimeType;
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: type),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = safe
      ..style.display = 'none';
    // بعضی مرورگرها بدون اتصال به DOM کلیک را نادیده می‌گیرند.
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    web.URL.revokeObjectURL(url);
    return safe;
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
    return saveBytes(Uint8List.fromList(data), name, mimeType: mime);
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

  static String _mimeFromName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.zip')) return 'application/zip';
    if (lower.endsWith('.mp3')) return 'audio/mpeg';
    if (lower.endsWith('.m4a')) return 'audio/mp4';
    if (lower.endsWith('.wav')) return 'audio/wav';
    if (lower.endsWith('.mp4')) return 'video/mp4';
    if (lower.endsWith('.doc')) return 'application/msword';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (lower.endsWith('.xls')) return 'application/vnd.ms-excel';
    if (lower.endsWith('.xlsx')) {
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    }
    return 'application/octet-stream';
  }
}

/// سازگاری با فراخوانی‌های قدیمی PDF آزمون شخصیت.
Future<String?> savePdfFile(Uint8List bytes, String filename) =>
    FileDownload.saveBytes(bytes, filename, mimeType: 'application/pdf');
