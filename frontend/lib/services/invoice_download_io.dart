import 'dart:io';
import 'package:path_provider/path_provider.dart';

Future<String> downloadInvoiceFileImpl({
  required String fileName,
  required List<int> bytes,
  String? mimeType,
}) async {
  final safeFileName = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  
  Directory? downloadsDir;
  if (Platform.isAndroid) {
    // On Android, we try to get the public Downloads directory if possible,
    // otherwise we use the app's external storage directory which is always writable.
    downloadsDir = await getExternalStorageDirectory();
  } else {
    downloadsDir = await getDownloadsDirectory();
  }

  // Final fallback to documents directory
  downloadsDir ??= await getApplicationDocumentsDirectory();

  final file = File('${downloadsDir.path}${Platform.pathSeparator}$safeFileName');
  await file.writeAsBytes(bytes);
  return file.path;
}
