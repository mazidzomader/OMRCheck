import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/omr/sheet_config.dart';
import '../../data/csv_export.dart';
import '../../data/exam_repository.dart';
import '../../data/exam_stats.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Per-question difficulty and option distribution, plus a score histogram.
class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({super.key, required this.examId});
  final String examId;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exam = repo.examById(examId);
    if (exam == null) return const Scaffold(body: SizedBox.shrink());
    final results = repo.resultsFor(examId);
    final stats = ExamStats.of(exam, results);
    final t = Theme.of(context);
    final s = context.status;

    if (results.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Question analysis')),
        body: const EmptyState(
          icon: Icons.insights_outlined,
          title: 'Nothing to analyse yet',
          message: 'Scan a few answer sheets to see which questions students found hardest.',
        ),
      );
    }

    // Score histogram in 10 buckets of percentage.
    final buckets = List<int>.filled(10, 0);
    for (final r in results) {
      final p = exam.gradeAnswers(r.answers, setIndex: r.setIndex).percent.clamp(0, 100);
      buckets[(p / 10).floor().clamp(0, 9)]++;
    }
    final maxBucket = buckets.reduce((a, b) => a > b ? a : b);

    final hardest = [
      for (var q = 0; q < exam.config.questionCount; q++)
        if (stats.questionCorrectRate[q] != null) q,
    ]..sort((a, b) => stats.questionCorrectRate[a]!.compareTo(stats.questionCorrectRate[b]!));

    return Scaffold(
      appBar: AppBar(title: const Text('Question analysis')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const SectionHeader('Score distribution'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
              child: SizedBox(
                height: 150,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 10; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (buckets[i] > 0) Text('${buckets[i]}', style: t.textTheme.labelSmall),
                              const SizedBox(height: 2),
                              Container(
                                height: maxBucket == 0 ? 0 : 100 * buckets[i] / maxBucket,
                                decoration: BoxDecoration(
                                  color: t.colorScheme.primary,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text('${i * 10}', style: t.textTheme.labelSmall),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          SectionHeader('Hardest questions first (${results.length} students)'),
          for (final q in hardest)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Q${q + 1}', style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(width: 8),
                          if (!exam.hasSets) Text('Answer ${keyLabel(exam.keys[0][q])}', style: t.textTheme.bodySmall),
                          const Spacer(),
                          Text(
                            '${(stats.questionCorrectRate[q]! * 100).round()}% correct',
                            style: t.textTheme.labelLarge?.copyWith(
                              color: stats.questionCorrectRate[q]! < 0.4 ? s.wrong : s.correct,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _OptionBar(
                        counts: stats.optionCounts[q],
                        total: results.length,
                        correct: exam.hasSets || acceptedOptions(exam.keys[0][q]).isEmpty
                            ? null
                            : acceptedOptions(exam.keys[0][q]).first,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OptionBar extends StatelessWidget {
  const _OptionBar({required this.counts, required this.total, required this.correct});
  final List<int> counts;
  final int total;
  final int? correct;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = context.status;
    return Row(
      children: [
        for (var o = 0; o < counts.length; o++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : counts[o] / total,
                      minHeight: 8,
                      color: o == correct ? s.correct : t.colorScheme.outline,
                      backgroundColor: t.colorScheme.surfaceContainerHighest,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${optionLabels[o]}  ${counts[o]}',
                    style: t.textTheme.labelSmall?.copyWith(
                      fontWeight: o == correct ? FontWeight.w700 : null,
                      color: o == correct ? s.correct : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
