import 'invoice_download_stub.dart'
    if (dart.library.html) 'invoice_download_web.dart'
    if (dart.library.io) 'invoice_download_io.dart';

Future<String> downloadInvoiceFile({
  required String fileName,
  required List<int> bytes,
  String? mimeType,
}) {
  return downloadInvoiceFileImpl(fileName: fileName, bytes: bytes, mimeType: mimeType);
}
