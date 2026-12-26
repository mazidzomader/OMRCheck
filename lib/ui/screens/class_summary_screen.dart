import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/omr/sheet_config.dart';
import '../../data/exam_repository.dart';
import '../../data/insights.dart';
import '../../data/results_table.dart';
import '../../l10n/app_localizations.dart';
import '../messages.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// How the class did, in plain sentences (FEATURES.md §3.7). Every sentence
/// comes from a rule in insights.dart; nothing is guessed.
class ClassSummaryScreen extends StatelessWidget {
  const ClassSummaryScreen({super.key, required this.examId});
  final String examId;

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exam = repo.examById(examId);
    if (exam == null) return const Scaffold(body: SizedBox.shrink());
    final l = context.l;
    final insights = buildInsights(exam, repo.checkedResultsFor(examId));
    return Scaffold(
      appBar: AppBar(title: Text(l.classSummaryInWords)),
      body: insights.isEmpty
          ? EmptyNote(title: l.summaryEmptyTitle, message: l.summaryEmptyBody(minSheetsForInsights))
          : ListView(
              padding: EdgeInsets.fromLTRB(AppTheme.gutter, 4, AppTheme.gutter, listEnd(context)),
              children: [
                Text(l.examName(exam), style: context.text.bodySmall),
                const SizedBox(height: 16),
                for (final (i, s) in insights.indexed) ...[
                  // With set codes, the question findings are grouped by set.
                  if (_setOf(s) case final set? when i == 0 || _setOf(insights[i - 1]) != set)
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 8),
                      child: Semantics(header: true, child: Text(l.setName(set), style: context.text.titleMedium)),
                    ),
                  Text(
                    sentence(l, s),
                    style: i == 0 ? context.text.titleMedium : context.text.bodyLarge?.copyWith(height: 1.5),
                  ),
                  SizedBox(height: _setOf(s) == null ? 16 : 12),
                ],
              ],
            ),
    );
  }

  /// "Questions 4, 9 and 12", counted from 1.
  static String _list(AppLocalizations l, List<int> questions) {
    final n = [for (final q in questions) '${q + 1}'];
    return n.length == 1 ? n.single : l.listAnd(n.sublist(0, n.length - 1).join(', '), n.last);
  }

  static int? _setOf(Insight s) => s is QuestionInsight ? s.setIndex : null;

  static String sentence(AppLocalizations l, Insight s) {
    return switch (s) {
      OverviewInsight() => l.insightOverview(s.count, s.averagePercent, s.passed),
      MiddleHalfInsight() => l.insightMiddle(s.low, s.high),
      NearPassInsight() => l.insightNearPass(s.count, s.withinPercent),
      SectionInsight() => l.insightSections(s.best, s.bestPercent, s.weakest, s.weakestPercent),
      HardQuestionsInsight() =>
        s.total > s.questions.length
            ? l.insightHardMany(s.total, _list(l, s.questions))
            : l.insightHard(s.total, _list(l, [...s.questions]..sort())),
      PopularWrongInsight() => l.insightPopularWrong(
        s.question + 1,
        s.percent,
        optionLabels[s.option],
        keyLabel(s.key),
      ),
      BlankQuestionsInsight() => l.insightBlank(s.questions.length, _list(l, s.questions)),
      EasyQuestionsInsight() => l.insightEasy(s.count),
    };
  }
}
