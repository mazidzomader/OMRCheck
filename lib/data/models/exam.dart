import '../../core/grading/answer_codes.dart';
import '../../core/grading/grader.dart';
import '../../core/omr/sheet_config.dart';

class Exam {
  Exam({
    required this.id,
    required this.name,
    required this.config,
    required this.answerKey,
    required this.createdAt,
    this.subtitle = '',
    this.marksPerCorrect = 1,
    this.negativeMark = 0,
  }) : assert(answerKey.length == config.questionCount);

  factory Exam.create({required String id, required String name, required SheetConfig config}) => Exam(
    id: id,
    name: name,
    config: config,
    answerKey: List.filled(config.questionCount, keyUnset),
    createdAt: DateTime.now(),
  );

  final String id;
  final String name;

  /// Free text printed under the title (class, subject, date…).
  final String subtitle;
  final SheetConfig config;
  final List<int> answerKey;
  final double marksPerCorrect;
  final double negativeMark;
  final DateTime createdAt;

  MarkingScheme get scheme => MarkingScheme(marksPerCorrect: marksPerCorrect, negativeMark: negativeMark);

  int get keysSet => answerKey.where((k) => k != keyUnset).length;
  bool get keyComplete => keysSet == config.questionCount;

  GradeSummary gradeAnswers(List<int> answers) => grade(answers, answerKey, scheme);

  Exam copyWith({
    String? name,
    String? subtitle,
    SheetConfig? config,
    List<int>? answerKey,
    double? marksPerCorrect,
    double? negativeMark,
  }) {
    final newConfig = config ?? this.config;
    var key = answerKey ?? this.answerKey;
    if (key.length != newConfig.questionCount) {
      key = [
        for (var i = 0; i < newConfig.questionCount; i++)
          i < key.length && key[i] < newConfig.optionCount ? key[i] : keyUnset,
      ];
    }
    return Exam(
      id: id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      config: newConfig,
      answerKey: key,
      marksPerCorrect: marksPerCorrect ?? this.marksPerCorrect,
      negativeMark: negativeMark ?? this.negativeMark,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'subtitle': subtitle,
    'config': config.toJson(),
    'answerKey': answerKey,
    'marksPerCorrect': marksPerCorrect,
    'negativeMark': negativeMark,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Exam.fromJson(Map<String, dynamic> j) => Exam(
    id: j['id'] as String,
    name: j['name'] as String,
    subtitle: j['subtitle'] as String? ?? '',
    config: SheetConfig.fromJson(j['config'] as Map<String, dynamic>),
    answerKey: (j['answerKey'] as List).cast<int>(),
    marksPerCorrect: (j['marksPerCorrect'] as num?)?.toDouble() ?? 1,
    negativeMark: (j['negativeMark'] as num?)?.toDouble() ?? 0,
    createdAt: DateTime.parse(j['createdAt'] as String),
  );
}
