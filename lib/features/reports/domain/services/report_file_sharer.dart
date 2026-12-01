import 'dart:typed_data';

abstract interface class ReportFileSharer {
  Future<void> sharePdf({required Uint8List bytes, required String fileName});
}
