import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/exam_repository.dart';
import '../../data/exam_stats.dart';
import '../../data/models/exam.dart';
import '../backup_flow.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'exam_detail_screen.dart';
import 'exam_editor_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _newExam(BuildContext context) async {
    final created = await Navigator.of(context).push<Exam>(MaterialPageRoute(builder: (_) => const ExamEditorScreen()));
    if (created != null && context.mounted) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ExamDetailScreen(examId: created.id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exams = repo.exams;
    final t = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.radio_button_checked, color: t.colorScheme.primary),
            const SizedBox(width: 8),
            const Text('OMRCheck', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'How it works',
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutScreen())),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (v) => switch (v) {
              'backup' => backUpData(context),
              'restore' => restoreData(context),
              _ => null,
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'backup',
                child: ListTile(leading: Icon(Icons.save_alt), title: Text('Back up data')),
              ),
              PopupMenuItem(
                value: 'restore',
                child: ListTile(leading: Icon(Icons.restore), title: Text('Restore from backup')),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: exams.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _newExam(context),
              icon: const Icon(Icons.add),
              label: const Text('New exam'),
            ),
      body: !repo.isLoaded
          ? const Center(child: CircularProgressIndicator())
          : exams.isEmpty
          ? EmptyState(
              icon: Icons.fact_check_outlined,
              title: 'Check OMR sheets with your camera',
              message:
                  'Create an exam, print its answer sheet, set the answer key, then scan each '
                  "student's sheet to grade it instantly.",
              action: FilledButton.icon(
                onPressed: () => _newExam(context),
                icon: const Icon(Icons.add),
                label: const Text('Create your first exam'),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: exams.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _ExamCard(exam: exams[i]),
            ),
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.exam});
  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final repo = context.read<ExamRepository>();
    final results = repo.resultsFor(exam.id);
    final stats = ExamStats.of(exam, results);
    final c = exam.config;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ExamDetailScreen(examId: exam.id))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exam.displayName, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                    if (exam.subtitle.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          exam.subtitle,
                          style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Pill('${c.questionCount} questions', icon: Icons.list_alt),
                        Pill('${results.length} scanned', icon: Icons.document_scanner_outlined),
                        if (!exam.keyComplete)
                          Pill(
                            'Key ${exam.keysSet}/${c.questionCount}',
                            icon: Icons.key_outlined,
                            color: context.status.review,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (results.isNotEmpty) ...[
                const SizedBox(width: 12),
                Column(
                  children: [
                    Text(
                      formatScore(stats.average),
                      style: t.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: t.colorScheme.primary,
                      ),
                    ),
                    Text('avg / ${formatScore(stats.maxScore)}', style: t.textTheme.labelSmall),
                  ],
                ),
              ],
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: t.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
