import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Writes CSV content to a temporary file and opens the native share sheet.
Future<void> shareCsvContent({
  required String csvContent,
  required String fileName,
  required String shareText,
}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsString(csvContent);

  await Share.shareXFiles(
    [XFile(file.path, mimeType: 'text/csv')],
    text: shareText,
  );
}
