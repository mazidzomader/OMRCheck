import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/omr/sheet_config.dart';
import '../../data/exam_repository.dart';
import '../../data/exam_stats.dart';
import '../../data/results_table.dart';
import '../messages.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Score distribution and item analysis (FEATURES.md §3.7).
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key, required this.examId});
  final String examId;

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  int? _chosenSet;
  bool _byNumber = false;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exam = repo.examById(widget.examId);
    if (exam == null) return const Scaffold(body: SizedBox.shrink());
    final l = context.l;
    final results = repo.checkedResultsFor(widget.examId);
    if (results.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l.questionAnalysis)),
        body: EmptyNote(title: l.noSheetsTitle, message: l.analysisEmptyBody),
      );
    }

    final setsUsed = {for (final r in results) ?r.setIndex}.toList()..sort();
    final set = exam.hasSets ? (_chosenSet ?? setsUsed.first) : null;
    final all = ExamStats.of(exam, results);
    final stats = ExamStats.of(exam, results, setIndex: set);
    final key = exam.keyFor(set);
    final questions = _byNumber ? (stats.mostMissed..sort()) : stats.mostMissed;

    return Scaffold(
      appBar: AppBar(title: Text(l.questionAnalysis)),
      body: ListView(
        padding: EdgeInsets.only(bottom: listEnd(context)),
        children: [
          SectionTitle(l.scoreDistribution, padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 8, AppTheme.gutter, 4)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
            child: Text(l.distributionHelp, style: context.text.bodySmall),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 16, AppTheme.gutter, 0),
            child: _Distribution(counts: all.distribution, passPercent: exam.passPercent),
          ),
          SectionTitle(
            l.questions,
            trailing: TextButton(
              onPressed: () => setState(() => _byNumber = !_byNumber),
              child: Text(_byNumber ? l.orderByMissed : l.orderByNumber),
            ),
          ),
          if (exam.hasSets)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [for (final s in setsUsed) ButtonSegment(value: s, label: Text(l.setName(s)))],
                  selected: {?set},
                  onSelectionChanged: (v) => setState(() => _chosenSet = v.first),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 8),
            child: Text(l.analysisCount(stats.count), style: context.text.bodySmall),
          ),
          const Divider(),
          for (final q in questions) _QuestionRow(question: q, stats: stats, answerKey: key[q]),
        ],
      ),
    );
  }
}

/// Students per ten-percent band. Bars below the pass mark are hollow.
class _Distribution extends StatelessWidget {
  const _Distribution({required this.counts, required this.passPercent});
  final List<int> counts;
  final double passPercent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final max = counts.fold(1, (a, b) => b > a ? b : a);
    const height = 120.0;
    return Semantics(
      label: [
        for (var i = 0; i < 10; i++)
          if (counts[i] > 0) '${i * 10}–${i == 9 ? 100 : i * 10 + 9}%: ${counts[i]}',
      ].join(', '),
      excludeSemantics: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Column(
          children: [
            Container(
              height: height + 30,
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.graphite)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 10; i++)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (counts[i] > 0) Text('${counts[i]}', style: context.text.labelSmall),
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            height: height * counts[i] / max,
                            decoration: BoxDecoration(
                              color: (i + 1) * 10 <= passPercent ? c.sheet : c.ink,
                              border: counts[i] == 0 ? null : Border.all(color: c.ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                for (var i = 0; i < 10; i++) Expanded(child: Text('${i * 10}', style: context.text.labelSmall)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({required this.question, required this.stats, required this.answerKey});
  final int question;
  final ExamStats stats;
  final int answerKey;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final l = context.l;
    final rate = stats.questionCorrectRate[question]!;
    final missed = rate < 0.5;
    final counts = stats.optionCounts[question];
    final blank = stats.blankCounts[question], multiple = stats.multipleCounts[question];
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter, vertical: 12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.rule)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TitleAndAction(
              title: Text(l.questionKey(question + 1, keyLabel(answerKey)), style: t.titleSmall),
              action: Text(
                l.percentCorrect((rate * 100).round()),
                style: t.titleSmall?.copyWith(color: missed ? c.redPen : null),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 6,
              color: c.ledger,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: rate,
                heightFactor: 1,
                child: ColoredBox(color: missed ? c.redPen : c.ink),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                for (var o = 0; o < counts.length; o++)
                  Text(
                    '${optionLabels[o]} ${counts[o]}${keyAccepts(answerKey, o) ? ' ✓' : ''}',
                    style: t.bodySmall?.copyWith(
                      color: keyAccepts(answerKey, o) ? c.correct : null,
                      fontWeight: keyAccepts(answerKey, o) ? FontWeight.w600 : null,
                    ),
                  ),
                if (blank > 0) Text(l.nBlank(blank), style: t.bodySmall),
                if (multiple > 0) Text(l.nTwoMarks(multiple), style: t.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
