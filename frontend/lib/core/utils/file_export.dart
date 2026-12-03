import 'file_export_stub.dart'
    if (dart.library.html) 'file_export_web.dart'
    if (dart.library.io) 'file_export_io.dart';

Future<String> downloadExportFile({
  required String fileName,
  required List<int> bytes,
  String? mimeType,
}) {
  return downloadExportFileImpl(fileName: fileName, bytes: bytes, mimeType: mimeType);
}
