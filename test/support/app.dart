import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:omr_check/app.dart';
import 'package:omr_check/data/app_settings.dart';
import 'package:omr_check/data/exam_repository.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Starts the whole app in memory, past the introduction unless told otherwise.
Future<(ExamRepository, AppSettings)> pumpApp(
  WidgetTester tester, {
  ExamRepository? repo,
  Map<String, Object> prefs = const {'settings.onboarded': true},
  Size size = const Size(400, 2400),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues(prefs);
  final settings = await AppSettings.load();
  final r = repo ?? ExamRepository(MemoryStore());
  await r.load();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: r),
      ],
      child: const OmrCheckApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (r, settings);
}
