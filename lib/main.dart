import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/exam_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = ExamRepository(SharedPrefsStore())..load();
  runApp(ChangeNotifierProvider.value(value: repo, child: const OmrCheckApp()));
}
