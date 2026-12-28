import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Shares CSV bytes directly (used on Web where `dart:io` is unavailable).
Future<void> shareCsvContent({
  required String csvContent,
  required String fileName,
  required String shareText,
}) async {
  final bytes = Uint8List.fromList(utf8.encode(csvContent));
  await Share.shareXFiles(
    [XFile.fromData(bytes, mimeType: 'text/csv', name: fileName)],
    text: shareText,
  );
}
