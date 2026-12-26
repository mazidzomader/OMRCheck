import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/exam_repository.dart';
import '../../data/models/exam.dart';
import '../../data/models/student_result.dart';
import '../messages.dart';
import '../widgets/common.dart';
import 'review_screen.dart';

/// Sheets that need the teacher's eye before they count (FEATURES.md §3.5).
class ReviewQueueScreen extends StatelessWidget {
  const ReviewQueueScreen({super.key, required this.examId});
  final String examId;

  /// Opens sheets one after another until the queue is empty or the teacher stops.
  Future<void> _check(BuildContext context, Exam exam, StudentResult first) async {
    final repo = context.read<ExamRepository>();
    final total = repo.pendingResultsFor(examId).length;
    final skipped = <String>{};
    StudentResult? current = first;
    var n = 0;
    while (current != null) {
      n++;
      final image = await repo.sheetImage(current.id);
      if (!context.mounted) return;
      final next = await push<bool>(
        context,
        ReviewScreen(exam: exam, input: ReviewInput.fromQueue(exam, current, image), position: (n, total)),
      );
      if (!context.mounted) return;
      if (next != true) break;
      skipped.add(current.id);
      current = repo.pendingResultsFor(examId).where((r) => !skipped.contains(r.id)).firstOrNull;
    }
    if (context.mounted && repo.pendingResultsFor(examId).isEmpty) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ExamRepository>();
    final exam = repo.examById(examId);
    if (exam == null) return const Scaffold(body: SizedBox.shrink());
    final l = context.l;
    final queue = repo.pendingResultsFor(examId);
    return Scaffold(
      appBar: AppBar(title: Text(l.sheetsToCheck)),
      body: queue.isEmpty
          ? EmptyNote(title: l.queueEmptyTitle, message: l.queueEmptyBody)
          : ListView.builder(
              itemCount: queue.length,
              itemBuilder: (context, i) {
                final r = queue[i];
                final name = repo.studentName(exam, r);
                final reasons = repo.reviewReasons(exam, r);
                return RegisterRow(
                  title: name.isEmpty ? l.rollName(r.studentId) : name,
                  subtitle: name.isEmpty ? null : l.rollName(r.studentId),
                  note: reasons.isEmpty ? null : CheckNote(reasons.map(l.reviewReason).join('. ')),
                  onTap: () => _check(context, exam, r),
                );
              },
            ),
      bottomNavigationBar: queue.isEmpty
          ? null
          : BottomBar(
              child: FilledButton(
                onPressed: () => _check(context, exam, queue.first),
                child: Text(l.checkNSheets(queue.length)),
              ),
            ),
    );
  }
}
