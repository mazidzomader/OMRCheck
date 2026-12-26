import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Shares a file through the system share sheet. It is written to the temp
/// folder first, which every share target can read; on web it downloads.
Future<void> shareBytesFile(
  BuildContext context, {
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  final XFile file;
  if (kIsWeb) {
    file = XFile.fromData(bytes, name: fileName, mimeType: mimeType);
  } else {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}${Platform.pathSeparator}$fileName');
    await f.writeAsBytes(bytes, flush: true);
    file = XFile(f.path, mimeType: mimeType, name: fileName);
  }
  await SharePlus.instance.share(
    ShareParams(files: [file], fileNameOverrides: [fileName], subject: fileName, sharePositionOrigin: origin),
  );
}

/// [s] without the characters file systems reject. Bangla and other letters stay.
String safeFileName(String s, {required String fallback}) {
  final cleaned = s.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ').trim().replaceAll(RegExp(r'\s+'), '_');
  final short = cleaned.length > 60 ? String.fromCharCodes(cleaned.runes.take(60)) : cleaned;
  return short.isEmpty ? fallback : short;
}
