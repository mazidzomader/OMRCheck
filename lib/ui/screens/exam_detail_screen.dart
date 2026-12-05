import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/csv_export.dart';
import '../../data/results_pdf.dart';
import '../../data/exam_repository.dart';
import '../../data/exam_stats.dart';
import '../../data/models/exam.dart';
import '../../core/omr/sheet_config.dart';
import '../../data/models/student_result.dart';
import '../scan_flow.dart';
import '../share_util.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'analysis_screen.dart';
import 'exam_editor_screen.dart';
import 'result_detail_screen.dart';
import 'review_screen.dart';
import 'sheet_preview_screen.dart';

enum _Sort { score, id, recent }

class ExamDetailScreen extends StatefulWidget {
  const ExamDetailScreen({super.key, required this.examId});
  final String examId;

  @override
  State<ExamDetailScreen> createState() => _ExamDetailScreenState();
}

class _ExamDetailScreenState extends State<ExamDetailScreen> {
  _Sort _sort = _Sort.score;
  String _query = '';

  Future<void> _scanLoop(Exam exam) async {
    if (!exam.keyComplete) {
      final go = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.key_outlined),
          title: const Text('Answer key incomplete'),
          content: Text(
            '${exam.config.questionCount - exam.keysSet} questions have no correct answer set and '
            'will not be graded. You can scan now and finish the key later — scores update automatically.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Set key first')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Scan anyway')),
          ],
        ),
      );
      if (!mounted) return;
      if (go != true) {
        _edit(exam, focusKey: true);
        return;
      }
    }
    ScanSource? source;
    while (mounted) {
      // ignore: use_build_context_synchronously — guarded by the loop's mounted check.
      source ??= await chooseScanSource(context);
      if (source == null || !mounted) return;
      // ignore: use_build_context_synchronously — guarded above.
      final batch = await scanSheets(context, exam.template, source: source);
      if (batch == null || !mounted) return;
      final n = batch.results.length;
      for (var i = 0; i < n; i++) {
        final last = i == n - 1;
        final next = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ReviewScreen(
              exam: exam,
              scan: batch.results[i],
              position: batch.fromPdf ? 'page ${i + 1} of $n' : null,
              nextLabel: batch.fromPdf ? (last ? 'Save' : 'Save & next page') : null,
            ),
          ),
        );
        if (next != true || !mounted) return;
      }
      // A PDF is finished once every page is checked; photos keep going.
      if (batch.fromPdf) return;
    }
  }

  void _edit(Exam exam, {bool focusKey = false}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExamEditorScreen(exam: exam, focusKey: focusKey),
      ),
    );
  }

  Future<void> _export(Exam exam, List<StudentResult> results) async {
    if (results.isEmpty) {
      showMessage(context, 'Scan some sheets first.');
      return;
    }
    try {
      await shareTextFile(
        context,
        fileName: '${safeFileName(exam.displayName)}_results.csv',
        content: buildResultsCsv(exam, results),
        mimeType: 'text/csv',
      );
    } catch (e) {
      if (mounted) showMessage(context, 'Could not export: $e');
    }
  }

  Future<void> _exportPdf(Exam exam, List<StudentResult> results) async {
    if (results.isEmpty) {
      showMessage(context, 'Mark some sheets first.');
      return;
    }
    try {
      final bytes = await buildResultsPdf(exam, results);
      if (!mounted) return;
      await shareBytesFile(
        context,
        fileName: '${safeFileName(exam.displayName)}_results.pdf',
        bytes: bytes,
        mimeType: 'application/pdf',
      );
    } catch (e) {
      if (mounted) showMessage(context, 'Could not export: $e');
    }
  }

  Future<void> _showExport(Exam exam, List<StudentResult> results) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.table_view_outlined),
              title: const Text('CSV'),
              subtitle: const Text('Opens in Excel or Google Sheets'),
              onTap: () => Navigator.pop(context, 'csv'),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('PDF'),
              subtitle: const Text('Printable results list'),
              onTap: () => Navigator.pop(context, 'pdf'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'csv') await _export(exam, results);
    if (choice == 'pdf') await _exportPdf(exam, results);
  }

  Future<void> _delete(Exam exam) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${exam.displayName}"?'),
        content: const Text('The exam, its answer key and all scanned results will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    Navigator.of(context).pop();
    await context.read<ExamRepository>().deleteExam(exam.id);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exam = repo.examById(widget.examId);
    if (exam == null) return const Scaffold(body: SizedBox.shrink());
    final results = repo.resultsFor(exam.id);
    final stats = ExamStats.of(exam, results);
    final t = Theme.of(context);

    final graded = [for (final r in results) (r, exam.gradeAnswers(r.answers, setIndex: r.setIndex))];
    final q = _query.trim().toLowerCase();
    final shown =
        graded
            .where(
              (e) =>
                  q.isEmpty || e.$1.studentId.toLowerCase().contains(q) || e.$1.studentName.toLowerCase().contains(q),
            )
            .toList()
          ..sort(
            (a, b) => switch (_sort) {
              _Sort.score => b.$2.score.compareTo(a.$2.score),
              _Sort.id => a.$1.studentId.compareTo(b.$1.studentId),
              _Sort.recent => b.$1.scannedAt.compareTo(a.$1.scannedAt),
            },
          );

    return Scaffold(
      appBar: AppBar(
        title: Text(exam.displayName),
        actions: [
          IconButton(tooltip: 'Edit exam & key', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(exam)),
          PopupMenuButton<String>(
            onSelected: (v) => switch (v) {
              'print' => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SheetPreviewScreen(exam: exam))),
              'analysis' => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => AnalysisScreen(examId: exam.id))),
              'export' => _export(exam, results),
              'exportPdf' => _exportPdf(exam, results),
              'delete' => _delete(exam),
              _ => null,
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'print',
                child: ListTile(leading: Icon(Icons.print_outlined), title: Text('Print answer sheets')),
              ),
              PopupMenuItem(
                value: 'analysis',
                child: ListTile(leading: Icon(Icons.insights_outlined), title: Text('Question analysis')),
              ),
              PopupMenuItem(
                value: 'export',
                child: ListTile(leading: Icon(Icons.table_view_outlined), title: Text('Export CSV')),
              ),
              PopupMenuItem(
                value: 'exportPdf',
                child: ListTile(leading: Icon(Icons.picture_as_pdf_outlined), title: Text('Export PDF')),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Delete exam')),
              ),
            ],
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            sliver: SliverList.list(
              children: [
                if (exam.subtitle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      exam.subtitle,
                      style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
                    ),
                  ),
                _StatsRow(stats: stats),
                const SizedBox(height: 12),
                if (!exam.keyComplete)
                  Card(
                    color: context.status.review.withValues(alpha: 0.12),
                    child: ListTile(
                      leading: Icon(Icons.key_outlined, color: context.status.review),
                      title: Text(
                        exam.hasSets
                            ? 'Answer keys incomplete for some sets'
                            : 'Answer key: ${exam.keysSet} of ${exam.config.questionCount} set',
                      ),
                      subtitle: const Text('Tap to finish the key, or scan a master sheet'),
                      onTap: () => _edit(exam, focusKey: true),
                    ),
                  ),
                if (!exam.keyComplete) const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.of(context)
                                .push(MaterialPageRoute(builder: (_) => SheetPreviewScreen(exam: exam))),
                        icon: const Icon(Icons.print_outlined),
                        label: const Text('Print sheets'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showExport(exam, results),
                        icon: const Icon(Icons.ios_share),
                        label: const Text('Export'),
                      ),
                    ),
                  ],
                ),
                SectionHeader(
                  'Results (${results.length})',
                  trailing: results.isEmpty
                      ? null
                      : PopupMenuButton<_Sort>(
                          tooltip: 'Sort',
                          initialValue: _sort,
                          onSelected: (s) => setState(() => _sort = s),
                          icon: const Icon(Icons.sort, size: 20),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: _Sort.score, child: Text('Highest score')),
                            PopupMenuItem(value: _Sort.id, child: Text('Student ID')),
                            PopupMenuItem(value: _Sort.recent, child: Text('Recently scanned')),
                          ],
                        ),
                ),
                if (results.length > 5)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search by ID or name',
                        isDense: true,
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
              ],
            ),
          ),
          if (results.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.document_scanner_outlined,
                title: 'No sheets scanned yet',
                message: 'Tap "Scan sheet" and take a photo of a filled answer sheet.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
              sliver: SliverList.separated(
                itemCount: shown.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final (r, g) = shown[i];
                  final pct = g.percent;
                  final color = pct >= 80
                      ? context.status.correct
                      : pct >= 40
                      ? t.colorScheme.primary
                      : context.status.wrong;
                  return Card(
                    child: ListTile(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ResultDetailScreen(examId: exam.id, resultId: r.id),
                        ),
                      ),
                      leading: CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.15),
                        child: Text(
                          '${pct.round()}%',
                          style: t.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w700),
                        ),
                      ),
                      title: Text(
                        r.studentId.isEmpty ? 'No ID' : r.studentId,
                        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                      ),
                      subtitle: Text(
                        [
                          if (r.studentName.isNotEmpty) r.studentName,
                          [
                            if (r.setIndex != null && exam.hasSets) 'Set ${setLabels[r.setIndex!]}',
                            if (g.grade.isNotEmpty) '${g.grade} · ${g.passed ? 'Pass' : 'Fail'}',
                            '${g.correct} right · ${g.wrong + g.multiple} wrong · ${g.blank} blank',
                          ].join(' · '),
                        ].join('\n'),
                      ),
                      isThreeLine: r.studentName.isNotEmpty,
                      trailing: Text(
                        '${formatScore(g.score)}/${formatScore(g.maxScore)}',
                        style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _scanLoop(exam),
        icon: const Icon(Icons.document_scanner),
        label: const Text('Scan sheet'),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});
  final ExamStats stats;

  @override
  Widget build(BuildContext context) {
    final has = stats.count > 0;
    String v(double x) => has ? formatScore(x) : '–';
    final tiles = [
      StatTile(label: 'Scanned', value: '${stats.count}', icon: Icons.people_outline),
      StatTile(label: 'Average', value: v(stats.average), icon: Icons.functions),
      StatTile(label: 'Highest', value: v(stats.highest), icon: Icons.arrow_upward, color: context.status.correct),
      StatTile(label: 'Lowest', value: v(stats.lowest), icon: Icons.arrow_downward, color: context.status.wrong),
    ];
    final pass = Padding(
      padding: const EdgeInsets.only(top: 8),
      child: StatTile(
        label: 'Pass rate',
        value: has ? '${stats.passRate.round()}%  (${stats.passCount} of ${stats.count})' : '–',
        icon: Icons.task_alt,
      ),
    );
    Widget row(List<Widget> items) => Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: items[i])],
      ],
    );
    // Four tiles fit side by side only on wider screens; phones get a 2×2 grid.
    return LayoutBuilder(
      builder: (context, c) => Column(
        children: [
          if (c.maxWidth >= 560)
            row(tiles)
          else ...[row(tiles.sublist(0, 2)), const SizedBox(height: 8), row(tiles.sublist(2))],
          pass,
        ],
      ),
    );
  }
}
