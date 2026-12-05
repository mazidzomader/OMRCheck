import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/exam_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = ExamRepository(await SqliteStore.open());
  await repo.load();
  runApp(ChangeNotifierProvider.value(value: repo, child: const OmrCheckApp()));
}
