import 'dart:io';
import 'package:path_provider/path_provider.dart';

Future<String> downloadExportFileImpl({
  required String fileName,
  required List<int> bytes,
  String? mimeType,
}) async {
  final safeFileName = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

  Directory? downloadsDir;
  if (Platform.isAndroid) {
    downloadsDir = await getExternalStorageDirectory();
  } else {
    downloadsDir = await getDownloadsDirectory();
  }

  downloadsDir ??= await getApplicationDocumentsDirectory();

  final file = File('${downloadsDir.path}${Platform.pathSeparator}$safeFileName');
  await file.writeAsBytes(bytes);
  return file.path;
}
