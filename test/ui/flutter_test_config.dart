import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the bundled typefaces, so text in UI tests is as wide as on a phone.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const families = {
    'Source Serif 4': ['SourceSerif4-Semibold'],
    'IBM Plex Sans': ['IBMPlexSans-Regular', 'IBMPlexSans-SemiBold'],
    'Noto Serif Bengali': ['NotoSerifBengali-SemiBold'],
    'Noto Sans Bengali': ['NotoSansBengali-Regular', 'NotoSansBengali-SemiBold'],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    }
    await loader.load();
  }
  await testMain();
}
