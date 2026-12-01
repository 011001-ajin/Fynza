import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/services/report_file_sharer.dart';

class ShareReportFileService implements ReportFileSharer {
  const ShareReportFileService();

  @override
  Future<void> sharePdf({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([
      XFile(file.path),
    ], subject: 'Fynza financial report');
  }
}
