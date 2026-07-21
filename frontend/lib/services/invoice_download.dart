import 'invoice_download_stub.dart'
    if (dart.library.html) 'invoice_download_web.dart'
    if (dart.library.io) 'invoice_download_io.dart';

Future<String> downloadInvoiceFile({
  required String fileName,
  required String content,
}) {
  return downloadInvoiceFileImpl(fileName: fileName, content: content);
}
