Future<bool> installDownloadedApk(String path) async => false;

Future<String?> downloadApkToTemp({
  required String url,
  required String fileName,
  required void Function(int received, int total) onProgress,
}) async =>
    null;
