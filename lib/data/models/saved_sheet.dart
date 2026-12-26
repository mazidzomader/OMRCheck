import '../../core/omr/sheet_layout.dart';

/// A sheet the app didn't print, laid out once by the teacher and kept for
/// later exams (FEATURES.md §5: "existing board sheets through a template builder").
class SavedSheet {
  const SavedSheet({required this.id, required this.createdAt, required this.template});

  final String id;
  final DateTime createdAt;
  final SheetTemplate template;

  String get name => template.picture?.name ?? '';

  Map<String, dynamic> toJson() => {'id': id, 'createdAt': createdAt.toIso8601String(), 'template': template.toJson()};

  factory SavedSheet.fromJson(Map<String, dynamic> j) => SavedSheet(
    id: j['id'] as String,
    createdAt: DateTime.parse(j['createdAt'] as String),
    template: SheetTemplate.fromJson(j['template'] as Map<String, dynamic>),
  );
}
