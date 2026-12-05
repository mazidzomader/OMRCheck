import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/grading/grader.dart';
import '../../core/omr/fill_classifier.dart';
import '../../core/omr/sheet_config.dart';
import '../../core/omr/sheet_layout.dart';
import '../../data/exam_repository.dart';
import '../../data/models/exam.dart';
import '../scan_flow.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/key_grid.dart';
import '../widgets/sheet_live_preview.dart';

/// Sheet generator and exam settings (FEATURES.md §3.1, §3.4).
/// Creates a new exam (when [exam] is null) or edits an existing one.
class ExamEditorScreen extends StatefulWidget {
  const ExamEditorScreen({super.key, this.exam, this.focusKey = false});

  final Exam? exam;

  /// Scroll straight to the answer key.
  final bool focusKey;

  @override
  State<ExamEditorScreen> createState() => _ExamEditorScreenState();
}

class _ExamEditorScreenState extends State<ExamEditorScreen> {
  late final TextEditingController _name;
  late final TextEditingController _subtitle;
  late final TextEditingController _questions;
  late final TextEditingController _marks;
  late final TextEditingController _negative;
  late final TextEditingController _pass;
  final _keySectionKey = GlobalKey();

  late int _options;
  late int _idDigits;
  late bool _hasSet;
  late bool _showName;
  late bool _showDate;
  late List<List<int>> _keys;
  late List<Section> _sections;
  int _keySet = 0;
  Set<int> _keyFlags = {};

  bool get _isNew => widget.exam == null;

  int get _questionCount => int.tryParse(_questions.text) ?? 0;
  int get _maxQuestions => SheetLayout.maxQuestionsFor(_options, hasId: _idDigits > 0, hasSetCode: _hasSet);

  @override
  void initState() {
    super.initState();
    final e = widget.exam;
    _name = TextEditingController(text: e?.name ?? '');
    _subtitle = TextEditingController(text: e?.subtitle ?? '');
    _questions = TextEditingController(text: '${e?.config.questionCount ?? 40}');
    _marks = TextEditingController(text: _num(e?.marksPerCorrect ?? 1));
    _negative = TextEditingController(text: _num(e?.negativeMark ?? 0));
    _pass = TextEditingController(text: _num(e?.passPercent ?? defaultPassPercent));
    _options = e?.config.optionCount ?? 4;
    _idDigits = e?.config.idDigits ?? 6;
    _hasSet = e?.config.hasSetCode ?? false;
    _showName = e?.config.showName ?? true;
    _showDate = e?.config.showDate ?? false;
    _keys = [
      for (final k in e?.keys ?? const <List<int>>[]) [...k],
    ];
    _sections = [...?e?.sections];
    _syncKeys();
    if (widget.focusKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _keySectionKey.currentContext;
        if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300));
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _subtitle, _questions, _marks, _negative, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  /// Keeps one key per set, each as long as the question count.
  void _syncKeys() {
    final n = _questionCount.clamp(0, SheetLayout.absoluteMaxQuestions);
    final sets = _hasSet ? SheetConfig.setCount : 1;
    final mask = (1 << _options) - 1;
    _keys = [
      for (var s = 0; s < sets; s++)
        [
          for (var i = 0; i < n; i++)
            s < _keys.length && i < _keys[s].length ? (_keys[s][i] > 0 ? _keys[s][i] & mask : _keys[s][i]) : keyUnset,
        ],
    ];
    if (_keySet >= sets) _keySet = 0;
  }

  SheetConfig get _config => SheetConfig(
    questionCount: _questionCount,
    optionCount: _options,
    idDigits: _idDigits,
    hasSetCode: _hasSet,
    showName: _showName,
    showDate: _showDate,
  );

  bool get _configValid => _questionCount >= 1 && _questionCount <= _maxQuestions;

  String? get _questionError {
    if (_questions.text.isEmpty || _questionCount < 1) return 'Enter at least 1 question';
    if (_questionCount > _maxQuestions) {
      return 'At most $_maxQuestions questions fit on one A4 page with these settings';
    }
    return null;
  }

  static double? _parse(String v) => double.tryParse(v.trim());
  bool get _marksValid => (_parse(_marks.text) ?? 0) > 0;
  bool get _negativeValid => (_parse(_negative.text) ?? -1) >= 0;
  bool get _passValid {
    final p = _parse(_pass.text);
    return p != null && p >= 0 && p <= 100;
  }

  bool get _sectionsValid => _sections.every((s) => s.from >= 1 && s.to >= s.from && s.to <= _questionCount);

  bool get _canSave => _configValid && _marksValid && _negativeValid && _passValid && _sectionsValid;

  void _update(VoidCallback f) => setState(() {
    f();
    _syncKeys();
  });

  Future<void> _scanKey() async {
    if (!_configValid) return;
    final template = SheetLayout(_config).template;
    final batch = await scanSheets(context, template);
    if (batch == null || !mounted) return;
    final result = batch.results.first;
    // A master sheet with a set code fills that set's key.
    final set = _hasSet ? (result.setIndex ?? _keySet) : 0;
    setState(() {
      _keySet = set;
      _keys[set] = [for (final q in result.questions) q.status == ReadStatus.single ? keyOf(q.selected!) : keyUnset];
      _keyFlags = {
        for (var i = 0; i < result.questions.length; i++)
          if (result.questions[i].needsReview || result.questions[i].status != ReadStatus.single) i,
      };
    });
    final unclear = _keyFlags.length;
    final which = _hasSet ? 'Set ${setLabels[set]} key' : 'Answer key';
    showMessage(
      context,
      unclear == 0
          ? '$which read from the master sheet.'
          : '$which read. $unclear question${unclear == 1 ? '' : 's'} need checking (highlighted).',
    );
  }

  Future<void> _editSection([int? index]) async {
    final existing = index == null ? null : _sections[index];
    final result = await showDialog<Section>(
      context: context,
      builder: (_) => _SectionDialog(section: existing, questionCount: _questionCount),
    );
    if (result == null) return;
    setState(() {
      if (index == null) {
        _sections.add(result);
      } else {
        _sections[index] = result;
      }
    });
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final repo = context.read<ExamRepository>();
    final config = _config;
    if (!_isNew && widget.exam!.config != config && repo.resultsFor(widget.exam!.id).isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Change sheet layout?'),
          content: const Text(
            'Sheets already printed with the old layout cannot be read anymore, '
            'and saved results will be adjusted to the new number of questions.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Change')),
          ],
        ),
      );
      if (ok != true) return;
    }
    final base = widget.exam ?? Exam.create(id: ExamRepository.newId(), name: '', config: config);
    final exam = base.copyWith(
      name: _name.text.trim(),
      subtitle: _subtitle.text.trim(),
      config: config,
      keys: _keys,
      marksPerCorrect: _parse(_marks.text),
      negativeMark: _parse(_negative.text),
      sections: _sections,
      passPercent: _parse(_pass.text),
    );
    await repo.upsertExam(exam);
    if (mounted) Navigator.of(context).pop(exam);
  }

  Widget _switch(String label, bool value, ValueChanged<bool> onChanged, {String? subtitle}) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: subtitle == null ? null : Text(subtitle),
    value: value,
    onChanged: (v) => _update(() => onChanged(v)),
  );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final keySetCount = _keys.isEmpty ? 0 : _keys[_keySet].where(keyIsSet).length;
    return Scaffold(
      appBar: AppBar(title: Text(_isNew ? 'New exam' : 'Edit exam')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Exam title (optional)', hintText: 'e.g. Physics class test 3'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _subtitle,
            decoration: const InputDecoration(
              labelText: 'Details (optional)',
              hintText: 'Class, subject; printed under the title',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SectionHeader('Sheet'),
          TextField(
            controller: _questions,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
            decoration: InputDecoration(
              labelText: 'Number of questions',
              helperText: 'Max $_maxQuestions with these settings',
              errorText: _questionError,
              errorMaxLines: 2,
            ),
            onChanged: (_) => _update(() {}),
          ),
          const SizedBox(height: 16),
          Text('Options per question', style: t.textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (var o = SheetConfig.minOptions; o <= SheetConfig.maxOptions; o++)
                ButtonSegment(value: o, label: Text('A–${optionLabels[o - 1]}')),
            ],
            selected: {_options},
            onSelectionChanged: (s) => _update(() => _options = s.first),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: _idDigits,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Roll / ID digits'),
            items: [
              for (var d = 0; d <= SheetConfig.maxIdDigits; d++)
                DropdownMenuItem(value: d, child: Text(d == 0 ? 'None' : '$d digit${d == 1 ? '' : 's'}')),
            ],
            onChanged: (v) => _update(() => _idDigits = v ?? _idDigits),
          ),
          const SizedBox(height: 4),
          _switch('Set code (A–D)', _hasSet, (v) => _hasSet = v, subtitle: 'One answer key per set'),
          _switch('Name field', _showName, (v) => _showName = v),
          _switch('Date field', _showDate, (v) => _showDate = v),
          const SizedBox(height: 8),
          Text('Preview', style: t.textTheme.labelLarge),
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SheetLivePreview(
                config: _configValid ? _config : null,
                title: _name.text.trim(),
                subtitle: _subtitle.text.trim(),
              ),
            ),
          ),
          const SectionHeader('Marking'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _marks,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Marks per correct',
                    errorText: _marksValid ? null : 'Enter a number above 0',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _negative,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Negative per wrong',
                    helperText: 'e.g. 0.25',
                    errorText: _negativeValid ? null : 'Enter 0 or more',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pass,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Pass mark (%)',
              helperText: 'Grades: A+ 80, A 70, A- 60, B 50, C 40, D 33, F below',
              errorText: _passValid ? null : 'Enter 0 to 100',
            ),
            onChanged: (_) => setState(() {}),
          ),
          SectionHeader(
            'Sections',
            trailing: TextButton(
              onPressed: _configValid ? () => _editSection() : null,
              child: const Text('Add section'),
            ),
          ),
          if (_sections.isEmpty)
            Text(
              'Every question is worth the same marks. Add a section to give a range of questions different marks.',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          for (var i = 0; i < _sections.length; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_sections[i].name.isEmpty ? 'Questions ${_sections[i].from}–${_sections[i].to}' : _sections[i].name),
              subtitle: Text(
                'Q${_sections[i].from}–${_sections[i].to} · ${_num(_sections[i].marks)} marks each',
                style: TextStyle(
                  color: _sections[i].to > _questionCount ? context.status.wrong : null,
                ),
              ),
              onTap: () => _editSection(i),
              trailing: IconButton(
                tooltip: 'Remove section',
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => setState(() => _sections.removeAt(i)),
              ),
            ),
          SectionHeader(
            'Answer key  ·  $keySetCount/${_configValid ? _questionCount : 0} set',
            key: _keySectionKey,
            trailing: TextButton(
              onPressed: _configValid ? _scanKey : null,
              child: const Text('Scan master sheet'),
            ),
          ),
          if (_hasSet && _configValid)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (var s = 0; s < SheetConfig.setCount; s++)
                    ButtonSegment(value: s, label: Text('Set ${setLabels[s]}')),
                ],
                selected: {_keySet},
                onSelectionChanged: (v) => setState(() {
                  _keySet = v.first;
                  _keyFlags = {};
                }),
              ),
            ),
          if (_configValid)
            Text(
              'Tap more than one option to accept several answers. Use the end button to cancel a question.',
              style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          if (_keyFlags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Highlighted rows were unclear on the master sheet. Please check them.',
                style: t.textTheme.bodySmall?.copyWith(color: context.status.review),
              ),
            ),
          const SizedBox(height: 8),
          if (_configValid)
            KeyGrid(
              optionCount: _options,
              keys: _keys[_keySet],
              flagged: _keyFlags,
              onChanged: (q, k) => setState(() {
                _keys[_keySet][q] = k;
                _keyFlags.remove(q);
              }),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: _canSave ? _save : null,
            child: Text(_isNew ? 'Create exam' : 'Save changes'),
          ),
        ),
      ),
    );
  }
}

class _SectionDialog extends StatefulWidget {
  const _SectionDialog({required this.section, required this.questionCount});
  final Section? section;
  final int questionCount;

  @override
  State<_SectionDialog> createState() => _SectionDialogState();
}

class _SectionDialogState extends State<_SectionDialog> {
  late final _name = TextEditingController(text: widget.section?.name ?? '');
  late final _from = TextEditingController(text: '${widget.section?.from ?? 1}');
  late final _to = TextEditingController(text: '${widget.section?.to ?? widget.questionCount}');
  late final _marks = TextEditingController(text: '${widget.section?.marks ?? 1}'.replaceAll(RegExp(r'\.0$'), ''));

  @override
  void dispose() {
    for (final c in [_name, _from, _to, _marks]) {
      c.dispose();
    }
    super.dispose();
  }

  Section? get _value {
    final from = int.tryParse(_from.text), to = int.tryParse(_to.text), marks = double.tryParse(_marks.text);
    if (from == null || to == null || marks == null) return null;
    if (from < 1 || to < from || to > widget.questionCount || marks <= 0) return null;
    return Section(name: _name.text.trim(), from: from, to: to, marks: marks);
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return AlertDialog(
      title: Text(widget.section == null ? 'Add section' : 'Edit section'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name (optional)'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _from,
                  keyboardType: TextInputType.number,
                  inputFormatters: digits,
                  decoration: const InputDecoration(labelText: 'From Q'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _to,
                  keyboardType: TextInputType.number,
                  inputFormatters: digits,
                  decoration: const InputDecoration(labelText: 'To Q'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _marks,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Marks per correct'),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: _value == null ? null : () => Navigator.pop(context, _value),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
