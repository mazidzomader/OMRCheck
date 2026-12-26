import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/exam_repository.dart';
import '../messages.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Students on the class list whose sheet hasn't been marked (FEATURES.md §3.6).
class MissingStudentsScreen extends StatelessWidget {
  const MissingStudentsScreen({super.key, required this.examId});
  final String examId;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exam = repo.examById(examId);
    final cls = repo.classById(exam?.classId);
    if (exam == null || cls == null) return const Scaffold(body: SizedBox.shrink());
    final l = context.l;
    final missing = repo.missingStudents(exam);
    return Scaffold(
      appBar: AppBar(title: Text(l.missingStudents)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 12),
            child: Text(l.missingOf(missing.length, cls.students.length, cls.name), style: context.text.bodySmall),
          ),
          const Divider(),
          for (final s in missing)
            RegisterRow(
              title: s.name.isEmpty ? l.rollName(s.roll) : s.name,
              subtitle: s.name.isEmpty ? null : l.rollName(s.roll),
            ),
        ],
      ),
    );
  }
}
