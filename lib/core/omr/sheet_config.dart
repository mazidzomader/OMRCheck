/// Describes the shape of an OMR answer sheet (FEATURES.md §3.1 inputs).
///
/// The same config drives both the printable sheet (PDF) and the scanner, so
/// a sheet printed by the app is always readable by the app.
class SheetConfig {
  const SheetConfig({
    required this.questionCount,
    this.optionCount = 4,
    this.idDigits = 6,
    this.hasSetCode = false,
    this.showName = true,
    this.showDate = false,
  });

  static const int minOptions = 2;
  static const int maxOptions = 5;
  static const int maxIdDigits = 10;

  /// Set/version codes A–D.
  static const int setCount = 4;

  final int questionCount;
  final int optionCount;
  final int idDigits;

  /// Prints a set/version code row (A–D) that the scanner reads.
  final bool hasSetCode;

  /// Optional write-in fields in the header (not read by the scanner).
  final bool showName;
  final bool showDate;

  bool get hasIdBlock => idDigits > 0;

  SheetConfig copyWith({
    int? questionCount,
    int? optionCount,
    int? idDigits,
    bool? hasSetCode,
    bool? showName,
    bool? showDate,
  }) {
    return SheetConfig(
      questionCount: questionCount ?? this.questionCount,
      optionCount: optionCount ?? this.optionCount,
      idDigits: idDigits ?? this.idDigits,
      hasSetCode: hasSetCode ?? this.hasSetCode,
      showName: showName ?? this.showName,
      showDate: showDate ?? this.showDate,
    );
  }

  Map<String, dynamic> toJson() => {
    'questionCount': questionCount,
    'optionCount': optionCount,
    'idDigits': idDigits,
    'hasSetCode': hasSetCode,
    'showName': showName,
    'showDate': showDate,
  };

  factory SheetConfig.fromJson(Map<String, dynamic> json) => SheetConfig(
    questionCount: json['questionCount'] as int,
    optionCount: json['optionCount'] as int? ?? 4,
    idDigits: json['idDigits'] as int? ?? 6,
    hasSetCode: json['hasSetCode'] as bool? ?? false,
    showName: json['showName'] as bool? ?? true,
    showDate: json['showDate'] as bool? ?? false,
  );

  @override
  bool operator ==(Object other) =>
      other is SheetConfig &&
      other.questionCount == questionCount &&
      other.optionCount == optionCount &&
      other.idDigits == idDigits &&
      other.hasSetCode == hasSetCode &&
      other.showName == showName &&
      other.showDate == showDate;

  @override
  int get hashCode => Object.hash(questionCount, optionCount, idDigits, hasSetCode, showName, showDate);
}

/// Labels printed above each option column and shown in the app.
const List<String> optionLabels = ['A', 'B', 'C', 'D', 'E'];

/// Set/version code labels.
const List<String> setLabels = ['A', 'B', 'C', 'D'];
