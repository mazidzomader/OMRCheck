import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/exam_repository.dart';
import '../../data/exam_stats.dart';
import '../../data/models/exam.dart';
import '../backup_flow.dart';
import '../messages.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'classes_screen.dart';
import 'exam_detail_screen.dart';
import 'exam_editor_screen.dart';
import 'settings_screen.dart';

/// The register of exams.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _newExam(BuildContext context) async {
    final created = await push<Exam>(context, const ExamEditorScreen());
    if (created != null && context.mounted) push<void>(context, ExamDetailScreen(examId: created.id));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exams = repo.exams;
    final l = context.l;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.exams),
        actions: [
          IconButton(
            tooltip: l.classes,
            icon: const Icon(Symbols.groups),
            onPressed: () => push<void>(context, const ClassesScreen()),
          ),
          PopupMenuButton<VoidCallback>(
            icon: const Icon(Symbols.more_vert),
            onSelected: (f) => f(),
            itemBuilder: (_) => [
              PopupMenuItem(value: () => push<void>(context, const SettingsScreen()), child: Text(l.settings)),
              PopupMenuItem(value: () => backUpData(context), child: Text(l.backUp)),
              PopupMenuItem(value: () => restoreData(context), child: Text(l.restore)),
              PopupMenuItem(value: () => push<void>(context, const AboutScreen()), child: Text(l.howItWorks)),
            ],
          ),
        ],
      ),
      body: !repo.isLoaded
          ? const SizedBox.shrink()
          : exams.isEmpty
          ? SingleChildScrollView(
              child: EmptyNote(title: l.noExamsTitle, message: l.noExamsBody),
            )
          : ListView.builder(
              itemCount: exams.length,
              itemBuilder: (context, i) => _ExamRow(exam: exams[i]),
            ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(onPressed: () => _newExam(context), child: Text(l.newExam)),
      ),
    );
  }
}

class _ExamRow extends StatelessWidget {
  const _ExamRow({required this.exam});
  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final l = context.l;
    final stats = ExamStats.of(exam, repo.checkedResultsFor(exam.id));
    final waiting = repo.pendingResultsFor(exam.id).length;
    final cls = repo.classById(exam.classId);
    // One status line at most: sheets waiting matter more than the key.
    final note = waiting > 0
        ? l.nSheetsToCheck(waiting)
        : (exam.keyComplete ? null : l.keyProgress(exam.keysSet, exam.config.questionCount));

    return RegisterRow(
      serifTitle: true,
      title: l.examName(exam),
      subtitle: [
        if (exam.subtitle.isNotEmpty) exam.subtitle,
        if (cls != null && cls.name != exam.subtitle) cls.name,
        l.nQuestions(exam.config.questionCount),
      ].join(' · '),
      note: note == null ? null : CheckNote(note),
      trailing: stats.count == 0 ? null : l.nMarked(stats.count),
      trailingNote: stats.count == 0
          ? null
          : l.averageShort('${formatAverage(stats.average)}/${formatScore(stats.maxScore)}'),
      onTap: () => push<void>(context, ExamDetailScreen(examId: exam.id)),
    );
  }
}
