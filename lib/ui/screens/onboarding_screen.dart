import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/omr/omr_engine.dart';
import '../../data/app_settings.dart';
import '../../data/exam_repository.dart';
import '../../data/mark_model.dart';
import '../../data/sample_exam.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'exam_detail_screen.dart';
import 'review_screen.dart';

/// First launch: what the app does, and a practice sheet to try it on
/// (FEATURES.md §3.8: onboarding with a sample sheet).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _reading = false;

  Future<void> _trySample(AppSettings settings) async {
    setState(() => _reading = true);
    try {
      await trySampleSheet(context);
    } finally {
      if (mounted) setState(() => _reading = false);
    }
    // Marked as seen last: it swaps this screen for the exam list, which
    // should happen underneath the practice screens.
    await settings.setOnboarded();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final settings = context.read<AppSettings>();
    Widget step(int n, String title, String body) => Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 32, child: Text('$n', style: context.text.titleLarge)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleMedium),
                const SizedBox(height: 2),
                Text(body, style: context.text.bodyMedium?.copyWith(color: context.colors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 32, AppTheme.gutter, 24),
          children: [
            Text(l.welcomeTitle, style: context.text.displaySmall),
            const SizedBox(height: 12),
            Text(l.welcomeBody, style: context.text.bodyLarge),
            const SizedBox(height: 12),
            step(1, l.welcomeStep1, l.welcomeStep1Body),
            step(2, l.welcomeStep2, l.welcomeStep2Body),
            step(3, l.welcomeStep3, l.welcomeStep3Body),
          ],
        ),
      ),
      bottomNavigationBar: BottomBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              onPressed: _reading ? null : () => _trySample(settings),
              child: Text(_reading ? l.readingSheet : l.trySample),
            ),
            const SizedBox(height: 4),
            TextButton(onPressed: _reading ? null : settings.setOnboarded, child: Text(l.startOwn)),
          ],
        ),
      ),
    );
  }
}

/// Reads the bundled sample sheet and opens it for checking. The practice exam
/// is an ordinary exam the teacher can delete afterwards.
Future<void> trySampleSheet(BuildContext context) async {
  final repo = context.read<ExamRepository>();
  final l = context.l;
  final photo = (await rootBundle.load(SampleExam.photoAsset)).buffer.asUint8List();
  final exam = SampleExam.create(id: ExamRepository.newId(), name: l.sampleExamName);
  final scan = await readSheet(ScanRequest(photo, exam.template));
  if (!context.mounted) return;
  await repo.upsertExam(exam);
  if (!context.mounted) return;
  await push<bool>(context, ReviewScreen(exam: exam, input: ReviewInput.fromScan(scan), position: const (1, 1)));
  if (!context.mounted) return;
  if (repo.checkedResultsFor(exam.id).isNotEmpty) {
    await push<void>(context, ExamDetailScreen(examId: exam.id));
  } else {
    // Left without saving: don't leave an empty practice exam behind.
    await repo.deleteExam(exam.id);
  }
}
