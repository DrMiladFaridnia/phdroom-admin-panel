import 'dart:io';

import 'package:dio/dio.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

Future<String?> downloadApkToTemp({
  required String url,
  required String fileName,
  required void Function(int received, int total) onProgress,
}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$fileName');
  if (await file.exists()) {
    await file.delete();
  }
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 15),
      responseType: ResponseType.bytes,
      followRedirects: true,
      validateStatus: (s) => s != null && s >= 200 && s < 400,
    ),
  );
  await dio.download(
    url,
    file.path,
    options: Options(
      headers: const {
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
    ),
    onReceiveProgress: onProgress,
  );
  if (!await file.exists() || await file.length() < 1024) return null;
  return file.path;
}

Future<bool> installDownloadedApk(String path) async {
  final result = await OpenFilex.open(
    path,
    type: 'application/vnd.android.package-archive',
  );
  return result.type == ResultType.done;
}
