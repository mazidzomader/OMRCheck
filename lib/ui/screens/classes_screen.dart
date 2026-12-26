import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/exam_repository.dart';
import '../../data/files/roster_import.dart';
import '../../data/models/class_list.dart';
import '../messages.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Register of classes (FEATURES.md §3.6).
class ClassesScreen extends StatelessWidget {
  const ClassesScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final name = await _askName(context, title: context.l.newClass);
    if (name == null || !context.mounted) return;
    final c = ClassList(id: ExamRepository.newId(), name: name, createdAt: DateTime.now());
    await context.read<ExamRepository>().upsertClass(c);
    if (context.mounted) push<void>(context, ClassScreen(classId: c.id));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final classes = context.watch<ExamRepository>().classes;
    return Scaffold(
      appBar: AppBar(title: Text(l.classes)),
      body: classes.isEmpty
          ? SingleChildScrollView(
              child: EmptyNote(title: l.noClassesTitle, message: l.noClassesBody),
            )
          : ListView(
              children: [
                for (final c in classes)
                  RegisterRow(
                    serifTitle: true,
                    title: c.name,
                    trailing: l.nStudents(c.students.length),
                    onTap: () => push<void>(context, ClassScreen(classId: c.id)),
                  ),
              ],
            ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(onPressed: () => _add(context), child: Text(l.newClass)),
      ),
    );
  }
}

/// One class and its student list.
class ClassScreen extends StatelessWidget {
  const ClassScreen({super.key, required this.classId});
  final String classId;

  Future<void> _rename(BuildContext context, ClassList c) async {
    final name = await _askName(context, title: context.l.renameClass, initial: c.name);
    if (name != null && context.mounted) await context.read<ExamRepository>().upsertClass(c.copyWith(name: name));
  }

  Future<void> _delete(BuildContext context, ClassList c) async {
    final l = context.l;
    final go = await confirm(
      context,
      title: l.deleteClassTitle(c.name),
      body: l.deleteClassBody,
      action: l.delete,
      destructive: true,
    );
    if (!go || !context.mounted) return;
    final repo = context.read<ExamRepository>();
    Navigator.of(context).pop();
    await repo.deleteClass(c.id);
  }

  Future<void> _import(BuildContext context, ClassList c) async {
    final l = context.l;
    final RosterTable table;
    try {
      final files = await FilePicker.pickFiles();
      if (files.isEmpty) return;
      table = readRoster(await files.first.readAsBytes());
    } on RosterException catch (e) {
      if (context.mounted) await inform(context, title: l.couldNotImport, body: l.rosterError(e.problem));
      return;
    } catch (_) {
      if (context.mounted) showMessage(context, l.couldNotOpenFile);
      return;
    }
    if (!context.mounted) return;
    final students = await push<List<Student>>(context, _ImportScreen(table: table));
    if (students == null || !context.mounted) return;
    final repo = context.read<ExamRepository>();
    final latest = repo.classById(c.id)!;
    await repo.upsertClass(latest.copyWith(students: [...latest.students, ...students]));
    if (context.mounted) showMessage(context, l.importedN(students.length));
  }

  Future<void> _editStudent(BuildContext context, ClassList c, [Student? s]) async {
    final result = await showDialog<_StudentEdit>(
      context: context,
      builder: (_) => _StudentDialog(student: s, others: c),
    );
    if (result == null || !context.mounted) return;
    await context.read<ExamRepository>().upsertClass(
      c.copyWith(
        students: [
          for (final x in c.students)
            if (x != s) x,
          ?result.student,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final c = context.watch<ExamRepository>().classById(classId);
    if (c == null) return const Scaffold(body: SizedBox.shrink());
    return Scaffold(
      appBar: AppBar(
        title: Text(c.name),
        actions: [
          IconButton(
            tooltip: l.addStudent,
            icon: const Icon(Symbols.person_add),
            onPressed: () => _editStudent(context, c),
          ),
          PopupMenuButton<VoidCallback>(
            icon: const Icon(Symbols.more_vert),
            onSelected: (f) => f(),
            itemBuilder: (_) => [
              PopupMenuItem(value: () => _rename(context, c), child: Text(l.renameClass)),
              PopupMenuItem(value: () => _delete(context, c), child: Text(l.deleteClass)),
            ],
          ),
        ],
      ),
      body: c.students.isEmpty
          ? SingleChildScrollView(
              child: EmptyNote(title: l.noStudentsTitle, message: l.noStudentsBody),
            )
          : ListView.builder(
              itemCount: c.students.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Container(
                    padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 0, AppTheme.gutter, 12),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: context.colors.rule)),
                    ),
                    child: Text(l.nStudents(c.students.length), style: context.text.bodySmall),
                  );
                }
                final s = c.students[i - 1];
                return RegisterRow(
                  leading: SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(72),
                    child: Text(s.roll, style: context.text.titleSmall),
                  ),
                  title: s.name.isEmpty ? l.noName : s.name,
                  onTap: () => _editStudent(context, c, s),
                );
              },
            ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(onPressed: () => _import(context, c), child: Text(l.importList)),
      ),
    );
  }
}

/// Shows what was found in the file and lets the teacher pick the columns.
class _ImportScreen extends StatefulWidget {
  const _ImportScreen({required this.table});
  final RosterTable table;

  @override
  State<_ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<_ImportScreen> {
  late RosterTable _table = widget.table;

  String _columnLabel(int c) {
    final header = _table.headerOf(c)?.trim() ?? '';
    if (header.isNotEmpty) return header;
    final sample = _table.sampleOf(c);
    return sample.isEmpty ? context.l.columnN(c + 1) : context.l.columnSample(c + 1, sample);
  }

  Widget _picker(String label, int? value, ValueChanged<int?> onChanged, {required bool optional}) =>
      DropdownButtonFormField<int?>(
        initialValue: value,
        isExpanded: true,
        style: context.text.bodyLarge,
        decoration: InputDecoration(labelText: label),
        items: [
          if (optional) DropdownMenuItem(value: null, child: Text(context.l.none)),
          for (var c = 0; c < _table.columnCount; c++)
            DropdownMenuItem(
              value: c,
              child: Text(_columnLabel(c), overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: onChanged,
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final students = _table.students;
    return Scaffold(
      appBar: AppBar(title: Text(l.importList)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 8, AppTheme.gutter, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.importHelp, style: context.text.bodyMedium),
                const SizedBox(height: 20),
                _picker(
                  l.rollColumn,
                  _table.rollColumn,
                  (v) => setState(() => _table = _table.withColumns(roll: v!, name: _table.nameColumn)),
                  optional: false,
                ),
                const SizedBox(height: 16),
                _picker(
                  l.nameColumn,
                  _table.nameColumn,
                  (v) => setState(() => _table = _table.withColumns(roll: _table.rollColumn, name: v)),
                  optional: true,
                ),
              ],
            ),
          ),
          const Divider(),
          for (final s in students.take(50))
            RegisterRow(
              leading: SizedBox(
                width: MediaQuery.textScalerOf(context).scale(72),
                child: Text(s.roll, style: context.text.titleSmall),
              ),
              title: s.name.isEmpty ? l.noName : s.name,
            ),
          if (students.length > 50)
            Padding(
              padding: const EdgeInsets.all(AppTheme.gutter),
              child: Text(l.andNMore(students.length - 50), style: context.text.bodySmall),
            ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(
          onPressed: students.isEmpty ? null : () => Navigator.of(context).pop(students),
          child: Text(l.addNStudents(students.length)),
        ),
      ),
    );
  }
}

Future<String?> _askName(BuildContext context, {required String title, String initial = ''}) => showDialog<String>(
  context: context,
  builder: (_) => _NameDialog(title: title, initial: initial),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.initial});
  final String title;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: context.l.className, hintText: context.l.classNameHint),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => name.isEmpty ? null : Navigator.pop(context, name),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.cancel)),
        FilledButton(onPressed: name.isEmpty ? null : () => Navigator.pop(context, name), child: Text(context.l.save)),
      ],
    );
  }
}

/// The edited student, or null when they were removed from the list.
class _StudentEdit {
  const _StudentEdit(this.student);
  final Student? student;
}

class _StudentDialog extends StatefulWidget {
  const _StudentDialog({required this.student, required this.others});
  final Student? student;
  final ClassList others;

  @override
  State<_StudentDialog> createState() => _StudentDialogState();
}

class _StudentDialogState extends State<_StudentDialog> {
  late final _roll = TextEditingController(text: widget.student?.roll ?? '');
  late final _name = TextEditingController(text: widget.student?.name ?? '');

  @override
  void dispose() {
    _roll.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final roll = _roll.text.trim();
    final clash = widget.others.studentWithRoll(roll);
    final taken = clash != null && clash != widget.student;
    return AlertDialog(
      title: Text(widget.student == null ? l.addStudent : l.editStudent),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            TextField(
              controller: _roll,
              autofocus: widget.student == null,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'[?\s]'))],
              decoration: InputDecoration(labelText: l.roll, errorText: taken ? l.rollTaken : null),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l.name),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.student != null)
          TextButton(
            onPressed: () => Navigator.pop(context, const _StudentEdit(null)),
            child: Text(l.remove, style: TextStyle(color: context.colors.redPen)),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: roll.isEmpty || taken
              ? null
              : () =>
                    Navigator.pop(context, _StudentEdit(Student(roll: toWesternDigits(roll), name: _name.text.trim()))),
          child: Text(l.save),
        ),
      ],
    );
  }
}
