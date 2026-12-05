import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/omr/sheet_config.dart';
import '../../data/exam_repository.dart';
import '../../data/exam_stats.dart';
import '../theme/app_theme.dart';
import '../widgets/answer_grid.dart';
import '../widgets/common.dart';

/// A saved student result: score breakdown and editable answers.
class ResultDetailScreen extends StatelessWidget {
  const ResultDetailScreen({super.key, required this.examId, required this.resultId});

  final String examId;
  final String resultId;

  Future<void> _editIdentity(BuildContext context) async {
    final repo = context.read<ExamRepository>();
    final r = repo.resultsFor(examId).firstWhere((r) => r.id == resultId);
    final id = TextEditingController(text: r.studentId);
    final name = TextEditingController(text: r.studentName);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Student'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: id,
              decoration: const InputDecoration(labelText: 'Roll / ID'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      await repo.upsertResult(r.copyWith(studentId: id.text.trim(), studentName: name.text.trim(), edited: true));
    }
    id.dispose();
    name.dispose();
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this result?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      Navigator.of(context).pop();
      await context.read<ExamRepository>().deleteResult(resultId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exam = repo.examById(examId);
    final matches = repo.resultsFor(examId).where((r) => r.id == resultId);
    if (exam == null || matches.isEmpty) return const Scaffold(body: SizedBox.shrink());
    final r = matches.first;
    final g = exam.gradeAnswers(r.answers, setIndex: r.setIndex);
    final t = Theme.of(context);
    final s = context.status;

    return Scaffold(
      appBar: AppBar(
        title: Text(r.studentId.isEmpty ? 'Result' : 'Roll ${r.studentId}'),
        actions: [
          IconButton(
            tooltip: 'Edit student',
            icon: const Icon(Icons.badge_outlined),
            onPressed: () => _editIdentity(context),
          ),
          IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (r.studentName.isNotEmpty) Text(r.studentName, style: t.textTheme.titleMedium),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatScore(g.score),
                        style: t.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: t.colorScheme.primary,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 6),
                        child: Text(
                          '/ ${formatScore(g.maxScore)}  ·  ${g.percent.toStringAsFixed(1)}%'
                          '${g.grade.isEmpty ? '' : '  ·  ${g.grade} · ${g.passed ? 'Pass' : 'Fail'}'}'
                          '${exam.hasSets && r.setIndex != null ? '  ·  Set ${setLabels[r.setIndex!]}' : ''}',
                          style: t.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill('${g.correct} right', color: s.correct),
                      Pill('${g.wrong} wrong', color: s.wrong),
                      if (g.multiple > 0) Pill('${g.multiple} multiple', color: s.review),
                      Pill('${g.blank} blank', color: s.blank),
                      if (r.edited) const Pill('edited by teacher', icon: Icons.edit_outlined),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SectionHeader('Answers — tap to correct'),
          Card(
            child: AnswerGrid(
              optionCount: exam.config.optionCount,
              values: r.answers,
              outcomes: g.outcomes,
              keyForHint: exam.keyFor(r.setIndex),
              multipleValue: answerMultiple,
              onChanged: (q, v) {
                final answers = [...r.answers]..[q] = v < 0 ? answerBlank : v;
                repo.upsertResult(r.copyWith(answers: answers, edited: true));
              },
            ),
          ),
        ],
      ),
    );
  }
}
