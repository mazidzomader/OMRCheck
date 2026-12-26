import 'dart:typed_data';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/exam_repository.dart';
import '../../data/exam_stats.dart';
import '../../data/models/exam.dart';
import '../../data/models/student_result.dart';
import '../export_flow.dart';
import '../messages.dart';
import '../theme/app_theme.dart';
import '../widgets/answer_grid.dart';
import '../widgets/common.dart';
import '../widgets/sheet_overlay.dart';
import 'review_screen.dart' show ScoreLine;

/// A saved student result: score, answers and the marked sheet.
class ResultDetailScreen extends StatefulWidget {
  const ResultDetailScreen({super.key, required this.examId, required this.resultId});

  final String examId;
  final String resultId;

  @override
  State<ResultDetailScreen> createState() => _ResultDetailScreenState();
}

class _ResultDetailScreenState extends State<ResultDetailScreen> {
  late final Future<Uint8List?> _sheet = context.read<ExamRepository>().sheetImage(widget.resultId);

  Future<void> _editStudent(StudentResult r) async {
    final repo = context.read<ExamRepository>();
    final updated = await showDialog<StudentResult>(
      context: context,
      builder: (_) => _StudentDialog(result: r),
    );
    if (updated == null || !mounted) return;
    if (repo.resultWithStudentId(r.examId, updated.studentId, exceptId: r.id) != null) {
      await inform(context, title: context.l.duplicateTitle(updated.studentId), body: context.l.duplicateEditBody);
      return;
    }
    await repo.upsertResult(updated);
  }

  Future<void> _delete() async {
    final go = await confirm(context, title: context.l.deleteResultTitle, action: context.l.delete, destructive: true);
    if (!go || !mounted) return;
    final repo = context.read<ExamRepository>();
    Navigator.of(context).pop();
    await repo.deleteResult(widget.resultId);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exam = repo.examById(widget.examId);
    final r = repo.resultById(widget.resultId);
    if (exam == null || r == null) return const Scaffold(body: SizedBox.shrink());
    final l = context.l;
    final g = exam.gradeResult(r);
    final name = repo.studentName(exam, r);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(name.isNotEmpty ? name : l.rollName(r.studentId)),
          actions: [
            IconButton(
              tooltip: l.reportCard,
              icon: const Icon(Symbols.description),
              onPressed: () => shareReportCards(context, exam, [r]),
            ),
            PopupMenuButton<VoidCallback>(
              icon: const Icon(Symbols.more_vert),
              onSelected: (f) => f(),
              itemBuilder: (_) => [
                PopupMenuItem(value: () => _editStudent(r), child: Text(l.editStudent)),
                PopupMenuItem(value: _delete, child: Text(l.deleteResult)),
              ],
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_details(context, exam, r, name), style: context.text.bodySmall),
                  const SizedBox(height: 8),
                  ScoreLine(
                    score: formatScore(g.score),
                    outOf: formatScore(g.maxScore),
                    note: [
                      '${g.percent.toStringAsFixed(1)}%',
                      if (g.grade.isNotEmpty) '${g.grade} · ${l.passFail(g.passed)}',
                    ].join(' · '),
                  ),
                  const SizedBox(height: 4),
                  OutcomeLine(correct: g.correct, wrong: g.wrong + g.multiple, blank: g.blank),
                ],
              ),
            ),
            TabBar(
              tabs: [
                Tab(text: l.answers),
                Tab(text: l.sheet),
              ],
            ),
            Expanded(
              child: TabBarView(
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  AnswerGrid(
                    optionCount: exam.config.optionCount,
                    answers: r.answers,
                    answerKey: exam.keyFor(r.setIndex),
                    outcomes: g.outcomes,
                    padding: EdgeInsets.only(bottom: listEnd(context)),
                    onChanged: (q, v) => repo.upsertResult(r.copyWith(answers: [...r.answers]..[q] = v, edited: true)),
                  ),
                  FutureBuilder(
                    future: _sheet,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) return const SizedBox.shrink();
                      if (snap.data == null) {
                        return SingleChildScrollView(
                          child: EmptyNote(title: l.noPhotoTitle, message: l.noPhotoBody),
                        );
                      }
                      return ColoredBox(
                        color: context.colors.ledger,
                        child: SheetOverlay(
                          template: exam.template,
                          imageJpg: snap.data!,
                          answers: r.answers,
                          idDigits: [
                            for (final ch in r.studentId.padLeft(exam.config.idDigits, '0').split('')) int.tryParse(ch),
                          ],
                          setIndex: r.setIndex,
                          answerKey: exam.keyFor(r.setIndex),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _details(BuildContext context, Exam exam, StudentResult r, String name) {
    final l = context.l;
    return [
      if (name.isNotEmpty) l.rollName(r.studentId),
      if (exam.hasSets && r.setIndex != null) l.setName(r.setIndex!),
      if (r.edited) l.editedByTeacher,
    ].join(' · ');
  }
}

class _StudentDialog extends StatefulWidget {
  const _StudentDialog({required this.result});
  final StudentResult result;

  @override
  State<_StudentDialog> createState() => _StudentDialogState();
}

class _StudentDialogState extends State<_StudentDialog> {
  late final _roll = TextEditingController(text: widget.result.studentId);
  late final _name = TextEditingController(text: widget.result.studentName);

  @override
  void dispose() {
    _roll.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.l.editStudent),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          TextField(
            controller: _roll,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: context.l.roll),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: context.l.name),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.cancel)),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          widget.result.copyWith(studentId: _roll.text.trim(), studentName: _name.text.trim(), edited: true),
        ),
        child: Text(context.l.save),
      ),
    ],
  );
}
