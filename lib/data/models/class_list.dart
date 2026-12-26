/// One student on a class list.
class Student {
  const Student({required this.roll, this.name = ''});

  final String roll;
  final String name;

  Map<String, dynamic> toJson() => {'roll': roll, 'name': name};
  factory Student.fromJson(Map<String, dynamic> j) =>
      Student(roll: j['roll'] as String, name: j['name'] as String? ?? '');
}

/// A class and its student list (FEATURES.md §3.6).
class ClassList {
  const ClassList({required this.id, required this.name, required this.createdAt, this.students = const []});

  final String id;
  final String name;
  final DateTime createdAt;

  /// Sorted by roll; every roll appears once.
  final List<Student> students;

  Student? studentWithRoll(String roll) {
    if (roll.isEmpty || roll.contains('?')) return null;
    final key = normalizeRoll(roll);
    for (final s in students) {
      if (normalizeRoll(s.roll) == key) return s;
    }
    return null;
  }

  ClassList copyWith({String? name, List<Student>? students}) => ClassList(
    id: id,
    name: name ?? this.name,
    createdAt: createdAt,
    students: students == null ? this.students : sortedUnique(students),
  );

  /// Sorts by roll and keeps the last entry for a repeated roll.
  static List<Student> sortedUnique(Iterable<Student> students) {
    final byRoll = <String, Student>{};
    for (final s in students) {
      final roll = s.roll.trim();
      if (roll.isEmpty) continue;
      byRoll[normalizeRoll(roll)] = Student(roll: roll, name: s.name.trim());
    }
    return byRoll.values.toList()..sort((a, b) => compareRolls(a.roll, b.roll));
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toIso8601String(),
    'students': [for (final s in students) s.toJson()],
  };

  factory ClassList.fromJson(Map<String, dynamic> j) => ClassList(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    createdAt: DateTime.parse(j['createdAt'] as String),
    students: [for (final s in (j['students'] as List?) ?? const []) Student.fromJson(s as Map<String, dynamic>)],
  );
}

/// Sheets print a fixed number of roll digits, so roll 12 is filled in as
/// 000012. Leading zeros are ignored when rolls are compared.
String normalizeRoll(String roll) {
  final t = roll.trim().toLowerCase();
  final stripped = t.replaceFirst(RegExp(r'^0+(?=.)'), '');
  return stripped;
}

/// Numeric order for number rolls, then alphabetical.
int compareRolls(String a, String b) {
  final x = BigInt.tryParse(a), y = BigInt.tryParse(b);
  if (x != null && y != null) {
    final c = x.compareTo(y);
    return c != 0 ? c : a.compareTo(b);
  }
  if (x != null) return -1;
  if (y != null) return 1;
  return a.compareTo(b);
}
