import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/exam_repository.dart';
import '../../data/exam_stats.dart';
import '../../data/models/class_list.dart';
import '../../data/models/exam.dart';
import '../export_flow.dart';
import '../messages.dart';
import '../scan_flow.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'analysis_screen.dart';
import 'class_summary_screen.dart';
import 'exam_editor_screen.dart';
import 'missing_students_screen.dart';
import 'result_detail_screen.dart';
import 'review_queue_screen.dart';
import 'sheet_preview_screen.dart';

enum _Sort { roll, score, recent }

/// One exam: summary figures, then the results register.
class ExamDetailScreen extends StatefulWidget {
  const ExamDetailScreen({super.key, required this.examId});
  final String examId;

  @override
  State<ExamDetailScreen> createState() => _ExamDetailScreenState();
}

class _ExamDetailScreenState extends State<ExamDetailScreen> {
  _Sort _sort = _Sort.roll;
  String _query = '';

  Future<void> _mark(Exam exam) async {
    if (!exam.keyComplete) {
      final l = context.l;
      final go = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.keyIncompleteTitle),
          content: Text(l.keyIncompleteBody(exam.config.questionCount - exam.keysSet)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l.markAnyway)),
            FilledButton(onPressed: () => Navigator.pop(context, false), child: Text(l.finishKey)),
          ],
        ),
      );
      if (go == null || !mounted) return;
      if (!go) return _edit(exam, focusKey: true);
    }
    if (mounted) await markSheets(context, exam);
  }

  void _edit(Exam exam, {bool focusKey = false}) =>
      push<void>(context, ExamEditorScreen(exam: exam, focusKey: focusKey));

  Future<void> _delete(Exam exam) async {
    final l = context.l;
    final go = await confirm(
      context,
      title: l.deleteExamTitle(l.examName(exam)),
      body: l.deleteExamBody,
      action: l.delete,
      destructive: true,
    );
    if (!go || !mounted) return;
    final repo = context.read<ExamRepository>();
    Navigator.of(context).pop();
    await repo.deleteExam(exam.id);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exam = repo.examById(widget.examId);
    if (exam == null) return const Scaffold(body: SizedBox.shrink());
    final l = context.l;
    final results = repo.checkedResultsFor(exam.id);
    final waiting = repo.pendingResultsFor(exam.id).length;
    final cls = repo.classById(exam.classId);
    final missing = repo.missingStudents(exam).length;
    final stats = ExamStats.of(exam, results);
    final marked = stats.count > 0;

    final q = _query.trim().toLowerCase();
    final rows =
        [for (final r in results) (result: r, grade: exam.gradeResult(r), name: repo.studentName(exam, r))]
            .where((e) => q.isEmpty || e.result.studentId.contains(q) || e.name.toLowerCase().contains(q))
            .toList()
          ..sort(
            (a, b) => switch (_sort) {
              _Sort.roll => compareRolls(a.result.studentId, b.result.studentId),
              _Sort.score => b.grade.score.compareTo(a.grade.score),
              _Sort.recent => b.result.scannedAt.compareTo(a.result.scannedAt),
            },
          );

    final details = [exam.subtitle, if (cls != null && cls.name != exam.subtitle) cls.name].where((s) => s.isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.examName(exam)),
        actions: [
          PopupMenuButton<VoidCallback>(
            icon: const Icon(Symbols.more_vert),
            onSelected: (f) => f(),
            itemBuilder: (_) => [
              PopupMenuItem(value: () => _edit(exam), child: Text(l.examSettings)),
              PopupMenuItem(
                value: () => push<void>(context, AnalysisScreen(examId: exam.id)),
                child: Text(l.questionAnalysis),
              ),
              PopupMenuItem(
                value: () => push<void>(context, ClassSummaryScreen(examId: exam.id)),
                child: Text(l.classSummaryInWords),
              ),
              PopupMenuItem(value: () => _delete(exam), child: Text(l.deleteExam)),
            ],
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (details.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(details.join(' · '), style: context.text.bodySmall),
                      ),
                    if (marked)
                      FigureRow([
                        Figure(value: '${stats.count}', label: l.figureMarked),
                        Figure(
                          value: '${formatAverage(stats.average)}/${formatScore(stats.maxScore)}',
                          label: l.average,
                        ),
                        Figure(value: formatScore(stats.highest), label: l.highest),
                        Figure(value: formatScore(stats.lowest), label: l.lowest),
                        Figure(value: '${stats.passRate.round()}%', label: l.passRate),
                      ]),
                  ],
                ),
              ),
              const Divider(),
              if (waiting > 0)
                RegisterRow(
                  title: l.nSheetsToCheck(waiting),
                  subtitle: l.notCountedYet,
                  leading: Icon(Symbols.flag, color: context.colors.ochre),
                  onTap: () => push<void>(context, ReviewQueueScreen(examId: exam.id)),
                ),
              if (!exam.keyComplete)
                RegisterRow(
                  title: exam.hasSets ? l.keysIncomplete : l.keyProgress(exam.keysSet, exam.config.questionCount),
                  subtitle: l.finishKeyHelp,
                  leading: Icon(Symbols.flag, color: context.colors.ochre),
                  onTap: () => _edit(exam, focusKey: true),
                ),
              if (cls != null && missing > 0 && (marked || waiting > 0))
                RegisterRow(
                  title: l.nMissing(missing),
                  subtitle: l.missingHelp(cls.name),
                  leading: const Icon(Symbols.groups),
                  onTap: () => push<void>(context, MissingStudentsScreen(examId: exam.id)),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                child: Wrap(
                  children: [
                    TextButton.icon(
                      onPressed: () => _edit(exam, focusKey: true),
                      icon: const Icon(Symbols.key),
                      label: Text(l.answerKey),
                    ),
                    if (exam.template.isOwnSheet)
                      TextButton.icon(
                        onPressed: () => push<void>(context, SheetPreviewScreen(exam: exam)),
                        icon: const Icon(Symbols.print),
                        label: Text(l.printSheets),
                      ),
                    TextButton.icon(
                      onPressed: () => exportResults(context, exam),
                      icon: const Icon(Symbols.ios_share),
                      label: Text(l.export),
                    ),
                  ],
                ),
              ),
              const Divider(),
              if (marked)
                SectionTitle(
                  l.results,
                  padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 16, 8, 0),
                  trailing: PopupMenuButton<_Sort>(
                    tooltip: l.sort,
                    initialValue: _sort,
                    onSelected: (s) => setState(() => _sort = s),
                    icon: const Icon(Symbols.sort),
                    itemBuilder: (_) => [
                      PopupMenuItem(value: _Sort.roll, child: Text(l.sortRoll)),
                      PopupMenuItem(value: _Sort.score, child: Text(l.sortScore)),
                      PopupMenuItem(value: _Sort.recent, child: Text(l.sortRecent)),
                    ],
                  ),
                )
              else if (waiting == 0)
                EmptyNote(title: l.noSheetsTitle, message: l.noSheetsBody),
              if (results.length > 8)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 4, AppTheme.gutter, 12),
                  child: TextField(
                    decoration: InputDecoration(prefixIcon: const Icon(Symbols.search), hintText: l.searchResults),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
            ],
          ),
          SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, i) {
              final (:result, :grade, :name) = rows[i];
              final roll = l.rollName(result.studentId);
              return RegisterRow(
                title: name.isEmpty ? roll : name,
                subtitle: [
                  if (name.isNotEmpty) roll,
                  if (exam.hasSets) l.setName(result.setIndex!),
                  l.countsLine(grade.correct, grade.wrong + grade.multiple, grade.blank),
                ].join(' · '),
                trailing: '${formatScore(grade.score)}/${formatScore(grade.maxScore)}',
                trailingNote: grade.grade.isEmpty ? null : '${grade.grade} · ${l.passFail(grade.passed)}',
                onTap: () => push<void>(context, ResultDetailScreen(examId: exam.id, resultId: result.id)),
              );
            },
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(onPressed: () => _mark(exam), child: Text(l.markSheets)),
      ),
    );
  }
}
