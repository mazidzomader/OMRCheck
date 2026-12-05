import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Shares a text file (CSV etc.). On mobile/desktop the file is written to the
/// temp folder first, which every share target can read; on web it downloads.
Future<void> shareTextFile(
  BuildContext context, {
  required String fileName,
  required String content,
  required String mimeType,
}) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  final bytes = Uint8List.fromList(utf8.encode(content));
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

/// File-name-safe version of an exam name.
String safeFileName(String s) {
  final cleaned = s.trim().replaceAll(RegExp(r'[^\w\- ]+'), '').replaceAll(RegExp(r'\s+'), '_');
  return cleaned.isEmpty ? 'exam' : cleaned;
}
