import '../../core/grading/answer_codes.dart';
import '../../core/grading/grader.dart';
import '../../core/omr/sheet_config.dart';
import '../../core/omr/sheet_layout.dart';
import 'student_result.dart';

class Exam {
  Exam({
    required this.id,
    required this.name,
    required this.config,
    required this.keys,
    required this.createdAt,
    SheetTemplate? template,
    this.subtitle = '',
    this.marksPerCorrect = 1,
    this.negativeMark = 0,
    this.sections = const [],
    this.passPercent = defaultPassPercent,
    this.gradeBands = defaultGradeBands,
    this.classId,
  }) : template = template ?? SheetLayout(config).template,
       assert(keys.length == setCountFor(config)),
       assert(keys.every((k) => k.length == config.questionCount));

  factory Exam.create({
    required String id,
    required String name,
    required SheetConfig config,
    SheetTemplate? template,
  }) =>
      Exam(id: id, name: name, config: config, template: template, keys: emptyKeys(config), createdAt: DateTime.now());

  static int setCountFor(SheetConfig c) => c.hasSetCode ? SheetConfig.setCount : 1;

  static List<List<int>> emptyKeys(SheetConfig c) => [
    for (var s = 0; s < setCountFor(c); s++) List.filled(c.questionCount, keyUnset),
  ];

  final String id;

  /// Exam title; may be empty (FEATURES.md: title is optional).
  final String name;

  /// Free text printed under the title (class, subject…).
  final String subtitle;
  final SheetConfig config;

  /// Layout template saved with the sheet; the scanner reads this geometry.
  final SheetTemplate template;

  /// One answer key per set (A–D), or a single key when the sheet has no set code.
  /// Entries are bitmasks; see answer_codes.dart.
  final List<List<int>> keys;

  final double marksPerCorrect;
  final double negativeMark;
  final List<Section> sections;
  final double passPercent;
  final List<GradeBand> gradeBands;
  final DateTime createdAt;

  /// The class sitting this exam, or null when no class list is linked.
  final String? classId;

  bool get hasName => name.trim().isNotEmpty;
  String get displayName => hasName ? name : 'Untitled exam';

  MarkingScheme get scheme => MarkingScheme(
    marksPerCorrect: marksPerCorrect,
    negativeMark: negativeMark,
    sections: sections,
    passPercent: passPercent,
    gradeBands: gradeBands,
  );

  bool get hasSets => config.hasSetCode;

  /// Key for [setIndex]; set A when the sheet has no set code or the set is unknown.
  List<int> keyFor(int? setIndex) => keys[hasSets && setIndex != null && setIndex < keys.length ? setIndex : 0];

  int keysSetIn(int set) => keys[set].where(keyIsSet).length;
  int get keysSet => [for (var s = 0; s < keys.length; s++) keysSetIn(s)].reduce((a, b) => a < b ? a : b);
  bool get keyComplete => keys.every((k) => k.every(keyIsSet));

  /// True when [r] must be checked by the teacher before it counts: it is in the
  /// review queue, or its set isn't known and so neither is its answer key.
  bool isPending(StudentResult r) => r.pending || (hasSets && r.setIndex == null);

  GradeSummary gradeResult(StudentResult r) => gradeAnswers(r.answers, setIndex: r.setIndex);

  GradeSummary gradeAnswers(List<int> answers, {int? setIndex}) => grade(answers, keyFor(setIndex), scheme);

  /// Maximum marks (same for every set unless keys differ in cancelled/unset questions).
  double get maxScore => grade(const [], keyFor(0), scheme).maxScore;

  /// A new [config] without a [template] means a sheet printed by the app.
  Exam copyWith({
    String? name,
    String? subtitle,
    SheetConfig? config,
    SheetTemplate? template,
    List<List<int>>? keys,
    double? marksPerCorrect,
    double? negativeMark,
    List<Section>? sections,
    double? passPercent,
    String? classId,
    bool clearClass = false,
  }) {
    final newConfig = config ?? this.config;
    final oldKeys = keys ?? this.keys;
    final n = newConfig.questionCount;
    final fitted = [
      for (var s = 0; s < setCountFor(newConfig); s++)
        [
          for (var i = 0; i < n; i++)
            s < oldKeys.length && i < oldKeys[s].length ? _fit(oldKeys[s][i], newConfig.optionCount) : keyUnset,
        ],
    ];
    return Exam(
      id: id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      config: newConfig,
      template: template ?? (newConfig == this.config ? this.template : null),
      keys: fitted,
      marksPerCorrect: marksPerCorrect ?? this.marksPerCorrect,
      negativeMark: negativeMark ?? this.negativeMark,
      sections: sections ?? this.sections,
      passPercent: passPercent ?? this.passPercent,
      gradeBands: gradeBands,
      createdAt: createdAt,
      classId: clearClass ? null : (classId ?? this.classId),
    );
  }

  /// Drops accepted options that no longer exist after the option count shrinks.
  static int _fit(int k, int options) {
    if (k <= 0) return k;
    final m = k & ((1 << options) - 1);
    return m;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'subtitle': subtitle,
    'config': config.toJson(),
    'template': template.toJson(),
    'keys': keys,
    'marksPerCorrect': marksPerCorrect,
    'negativeMark': negativeMark,
    'sections': [for (final s in sections) s.toJson()],
    'passPercent': passPercent,
    'gradeBands': [for (final b in gradeBands) b.toJson()],
    'createdAt': createdAt.toIso8601String(),
    'classId': ?classId,
  };

  factory Exam.fromJson(Map<String, dynamic> j) {
    final config = SheetConfig.fromJson(j['config'] as Map<String, dynamic>);
    final List<List<int>> keys;
    if (j['keys'] != null) {
      keys = [for (final k in j['keys'] as List) (k as List).cast<int>()];
    } else {
      // Data saved before multiple keys / accepted answers.
      keys = [
        [for (final v in (j['answerKey'] as List).cast<int>()) keyFromLegacy(v)],
      ];
    }
    return Exam(
      id: j['id'] as String,
      name: j['name'] as String? ?? '',
      subtitle: j['subtitle'] as String? ?? '',
      config: config,
      template: j['template'] == null
          ? SheetLayout(config, legacy: true).template
          : SheetTemplate.fromJson(j['template'] as Map<String, dynamic>),
      keys: keys,
      marksPerCorrect: (j['marksPerCorrect'] as num?)?.toDouble() ?? 1,
      negativeMark: (j['negativeMark'] as num?)?.toDouble() ?? 0,
      sections: [for (final s in (j['sections'] as List?) ?? const []) Section.fromJson(s as Map<String, dynamic>)],
      passPercent: (j['passPercent'] as num?)?.toDouble() ?? defaultPassPercent,
      gradeBands: j['gradeBands'] == null
          ? defaultGradeBands
          : [for (final b in j['gradeBands'] as List) GradeBand.fromJson(b as Map<String, dynamic>)],
      createdAt: DateTime.parse(j['createdAt'] as String),
      classId: j['classId'] as String?,
    );
  }
}
