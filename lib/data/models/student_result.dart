/// One scanned answer sheet. Stores raw answers only; the score is always
/// computed from the exam's current key (see ADR-006).
class StudentResult {
  const StudentResult({
    required this.id,
    required this.examId,
    required this.studentId,
    required this.answers,
    required this.scannedAt,
    this.studentName = '',
    this.setIndex,
    this.edited = false,
    this.pending = false,
    this.flagged = const [],
  });

  final String id;
  final String examId;
  final String studentId;
  final String studentName;

  /// Option index per question, or answerBlank / answerMultiple.
  final List<int> answers;

  /// Set code (0–3 = A–D) read from the sheet; null when the sheet has none.
  final int? setIndex;
  final DateTime scannedAt;

  /// True when the teacher changed any reading during review.
  final bool edited;

  /// Waiting in the review queue (FEATURES.md §3.5). Not counted in any summary
  /// or export until the teacher has checked it.
  final bool pending;

  /// Questions (0-based) whose marks were unclear and haven't been checked.
  final List<int> flagged;

  StudentResult copyWith({
    String? studentId,
    String? studentName,
    List<int>? answers,
    int? setIndex,
    bool? edited,
    bool? pending,
    List<int>? flagged,
  }) => StudentResult(
    id: id,
    examId: examId,
    studentId: studentId ?? this.studentId,
    studentName: studentName ?? this.studentName,
    answers: answers ?? this.answers,
    setIndex: setIndex ?? this.setIndex,
    scannedAt: scannedAt,
    edited: edited ?? this.edited,
    pending: pending ?? this.pending,
    flagged: flagged ?? this.flagged,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'examId': examId,
    'studentId': studentId,
    'studentName': studentName,
    'answers': answers,
    'setIndex': setIndex,
    'scannedAt': scannedAt.toIso8601String(),
    'edited': edited,
    if (pending) 'pending': true,
    if (flagged.isNotEmpty) 'flagged': flagged,
  };

  factory StudentResult.fromJson(Map<String, dynamic> j) => StudentResult(
    id: j['id'] as String,
    examId: j['examId'] as String,
    studentId: j['studentId'] as String,
    studentName: j['studentName'] as String? ?? '',
    answers: (j['answers'] as List).cast<int>(),
    setIndex: j['setIndex'] as int?,
    scannedAt: DateTime.parse(j['scannedAt'] as String),
    edited: j['edited'] as bool? ?? false,
    pending: j['pending'] as bool? ?? false,
    flagged: ((j['flagged'] as List?) ?? const []).cast<int>(),
  );
}
