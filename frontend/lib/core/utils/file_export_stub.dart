Future<String> downloadExportFileImpl({
  required String fileName,
  required List<int> bytes,
  String? mimeType,
}) {
  throw UnsupportedError('File download is not supported on this platform.');
}
