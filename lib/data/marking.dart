import '../core/grading/answer_codes.dart';
import '../core/omr/fill_classifier.dart';
import '../core/omr/scan_result.dart';
import 'exam_repository.dart';
import 'models/exam.dart';
import 'models/student_result.dart';

/// Questions the teacher should look at: unclear marks, or more than one mark.
Set<int> unclearQuestions(ScanResult scan) => {
  for (var i = 0; i < scan.questions.length; i++)
    if (scan.questions[i].needsReview || scan.questions[i].status == ReadStatus.multiple) i,
};

/// Roll digits that couldn't be read with certainty.
Set<int> unclearDigits(ScanResult scan) => {
  for (var i = 0; i < scan.idDigits.length; i++)
    if (scan.idDigits[i].needsReview || scan.idDigits[i].status != ReadStatus.single) i,
};

enum BatchStatus { saved, toCheck, sameSheet }

/// What happened to one sheet in batch mode.
class BatchOutcome {
  const BatchOutcome(this.status, this.result);
  final BatchStatus status;
  final StudentResult result;
}

/// Batch mode (FEATURES.md §3.2): saves a sheet without stopping. A sheet that
/// read clearly counts at once; anything uncertain waits in the review queue.
///
/// [previous] is the sheet marked just before; seeing the same one again (still
/// lying under the camera) changes nothing.
Future<BatchOutcome> saveBatchScan(
  ExamRepository repo,
  Exam exam,
  ScanResult scan, {
  StudentResult? previous,
  bool keepAllImages = true,
}) async {
  final uncertainRoll = unclearDigits(scan);
  // A digit read with low confidence is shown as '?', so it can't silently
  // give one student's marks to another.
  final roll = [
    for (var i = 0; i < scan.idDigits.length; i++) uncertainRoll.contains(i) ? '?' : '${scan.idDigits[i].selected}',
  ].join();
  final setCode = scan.setCode;
  final draft = StudentResult(
    id: ExamRepository.newId(),
    examId: exam.id,
    studentId: roll,
    answers: scan.answers,
    setIndex: exam.hasSets && setCode != null && !setCode.needsReview ? scan.setIndex : null,
    scannedAt: DateTime.now(),
    flagged: unclearQuestions(scan).toList()..sort(),
  );
  if (previous != null && _sameSheet(previous, draft)) return BatchOutcome(BatchStatus.sameSheet, previous);

  final result = draft.copyWith(pending: repo.reviewReasons(exam, draft).isNotEmpty);
  await repo.upsertResult(result, sheetJpg: keepAllImages || result.pending ? scan.sheetImageJpg : null);
  return BatchOutcome(result.pending ? BatchStatus.toCheck : BatchStatus.saved, result);
}

/// Two photos of one sheet can differ in a doubtful mark, so nearly equal
/// answers with the same roll and set count as the same sheet.
bool _sameSheet(StudentResult a, StudentResult b) {
  if (a.examId != b.examId || a.studentId != b.studentId || a.setIndex != b.setIndex) return false;
  if (a.answers.length != b.answers.length || a.answers.every((x) => x == answerBlank)) return false;
  var different = 0;
  for (var i = 0; i < a.answers.length; i++) {
    if (a.answers[i] != b.answers[i]) different++;
  }
  // Without a roll the answers are all there is, so they must match exactly.
  return different <= (a.studentId.isEmpty ? 0 : a.answers.length ~/ 50);
}
