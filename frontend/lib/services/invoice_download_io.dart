import 'dart:io';

Future<String> downloadInvoiceFileImpl({
  required String fileName,
  required String content,
}) async {
  final safeFileName = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  final downloadsDir = _downloadsDirectory();
  final file = File(
    '${downloadsDir.path}${Platform.pathSeparator}$safeFileName',
  );

  await file.writeAsString(content);
  return file.path;
}

Directory _downloadsDirectory() {
  final home =
      Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  if (home != null && home.isNotEmpty) {
    final downloads = Directory('$home${Platform.pathSeparator}Downloads');
    if (downloads.existsSync()) return downloads;
  }

  return Directory.current;
}
