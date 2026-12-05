/// Describes the shape of an OMR answer sheet: how many questions it has,
/// how many options per question and how many roll/ID digits it carries.
///
/// The same config drives both the printable sheet (PDF) and the scanner, so
/// a sheet printed by the app is always readable by the app.
class SheetConfig {
  const SheetConfig({required this.questionCount, this.optionCount = 4, this.idDigits = 6});

  static const int minOptions = 2;
  static const int maxOptions = 5;
  static const int maxIdDigits = 10;

  final int questionCount;
  final int optionCount;
  final int idDigits;

  bool get hasIdBlock => idDigits > 0;

  SheetConfig copyWith({int? questionCount, int? optionCount, int? idDigits}) {
    return SheetConfig(
      questionCount: questionCount ?? this.questionCount,
      optionCount: optionCount ?? this.optionCount,
      idDigits: idDigits ?? this.idDigits,
    );
  }

  Map<String, dynamic> toJson() => {'questionCount': questionCount, 'optionCount': optionCount, 'idDigits': idDigits};

  factory SheetConfig.fromJson(Map<String, dynamic> json) => SheetConfig(
    questionCount: json['questionCount'] as int,
    optionCount: json['optionCount'] as int? ?? 4,
    idDigits: json['idDigits'] as int? ?? 6,
  );

  @override
  bool operator ==(Object other) =>
      other is SheetConfig &&
      other.questionCount == questionCount &&
      other.optionCount == optionCount &&
      other.idDigits == idDigits;

  @override
  int get hashCode => Object.hash(questionCount, optionCount, idDigits);
}

/// Labels printed above each option column and shown in the app.
const List<String> optionLabels = ['A', 'B', 'C', 'D', 'E'];
