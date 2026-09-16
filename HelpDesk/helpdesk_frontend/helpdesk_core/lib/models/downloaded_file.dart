class DownloadedFile {
  final List<int> bytes;
  final String fileName;
  final String contentType;

  DownloadedFile({
    required this.bytes,
    required this.fileName,
    required this.contentType,
  });
}
