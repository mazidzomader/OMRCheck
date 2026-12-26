import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/app_settings.dart';
import 'data/exam_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await AppSettings.load();
  final repo = ExamRepository(await SqliteStore.open());
  await repo.load();
  // Someone who already has exams doesn't need the introduction.
  if (!settings.onboarded && repo.exams.isNotEmpty) await settings.setOnboarded();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: repo),
      ],
      child: const OmrCheckApp(),
    ),
  );
}
