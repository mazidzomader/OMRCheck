import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/grading/grader.dart';
import '../../core/omr/fill_classifier.dart';
import '../../core/omr/sheet_config.dart';
import '../../core/omr/sheet_layout.dart';
import '../../data/exam_repository.dart';
import '../../data/models/exam.dart';
import '../../data/models/saved_sheet.dart';
import '../messages.dart';
import '../scan_flow.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/key_grid.dart';
import '../widgets/sheet_bubbles.dart';
import '../widgets/sheet_live_preview.dart';
import 'printed_sheets_screen.dart';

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

  /// The layout of a sheet the app didn't print; null for the app's own.
  SheetTemplate? _printed;
  late List<List<int>> _keys;
  late List<Section> _sections;
  String? _classId;
  int _keySet = 0;
  Set<int> _keyFlags = {};

  /// Rebuilds the sheet menu when a choice is taken back.
  int _choice = 0;

  bool get _isNew => widget.exam == null;

  int get _questionCount => int.tryParse(_questions.text) ?? 0;
  int get _maxQuestions =>
      _printed?.config.questionCount ??
      SheetLayout.maxQuestionsFor(_options, hasId: _idDigits > 0, hasSetCode: _hasSet);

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
    if (e != null && !e.template.isOwnSheet) _printed = e.template;
    _keys = [
      for (final k in e?.keys ?? const <List<int>>[]) [...k],
    ];
    _sections = [...?e?.sections];
    _classId = e?.classId;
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

  void _usePrinted(SheetTemplate? t) => _update(() {
    _printed = t;
    _keyFlags = {};
    // Back on the app's own sheet, the name field is on by default again.
    _showName = t?.config.showName ?? true;
    if (t == null) return;
    _questions.text = '${t.config.questionCount}';
    _options = t.config.optionCount;
    _idDigits = t.config.idDigits;
    _hasSet = t.config.hasSetCode;
    _showDate = t.config.showDate;
  });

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
    if (_questions.text.isEmpty || _questionCount < 1) return context.l.errOneQuestion;
    if (_questionCount > _maxQuestions) return context.l.errTooManyQuestions(_maxQuestions);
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
    final result = await scanOneSheet(context, _template);
    if (result == null || !mounted) return;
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
    showMessage(context, _keyFlags.isEmpty ? context.l.keyRead : context.l.keyReadUnclear(_keyFlags.length));
  }

  /// The saved layout while the sheet is unchanged, so a master sheet printed
  /// by an earlier version still reads.
  SheetTemplate get _template {
    final e = widget.exam;
    if (_printed != null) return _printed!;
    return e != null && e.template.isOwnSheet && e.config == _config ? e.template : SheetLayout(_config).template;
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
    final e = widget.exam;
    final template = _template;
    final sheetChanged = e != null && (e.config != config || !identical(e.template.picture, template.picture));
    if (sheetChanged && repo.resultsFor(widget.exam!.id).isNotEmpty) {
      final l = context.l;
      final ok = await confirm(context, title: l.changeLayoutTitle, body: l.changeLayoutBody, action: l.change);
      if (!ok) return;
    }
    final base = widget.exam ?? Exam.create(id: ExamRepository.newId(), name: '', config: config, template: template);
    final exam = base.copyWith(
      name: _name.text.trim(),
      subtitle: _subtitle.text.trim(),
      config: config,
      template: template,
      keys: _keys,
      marksPerCorrect: _parse(_marks.text),
      negativeMark: _parse(_negative.text),
      sections: _sections,
      passPercent: _parse(_pass.text),
      classId: _classId,
      clearClass: _classId == null,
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

  static const _number = TextInputType.numberWithOptions(decimal: true);
  static const _sectionPadding = EdgeInsets.only(top: 28, bottom: 12);

  List<Widget> _details(BuildContext context) {
    final l = context.l;
    final classes = context.watch<ExamRepository>().classes;
    return [
      TextField(
        controller: _name,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l.examTitleOptional, hintText: l.examTitleHint),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _subtitle,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: l.detailsOptional, hintText: l.detailsHint),
        onChanged: (_) => setState(() {}),
      ),
      if (classes.isNotEmpty) ...[
        const SizedBox(height: 16),
        DropdownButtonFormField<String?>(
          initialValue: classes.any((c) => c.id == _classId) ? _classId : null,
          isExpanded: true,
          style: context.text.bodyLarge,
          decoration: InputDecoration(labelText: l.classOptional),
          items: [
            DropdownMenuItem(value: null, child: Text(l.none)),
            for (final c in classes)
              DropdownMenuItem(
                value: c.id,
                child: Text(c.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => setState(() => _classId = v),
        ),
      ],
    ];
  }

  static bool _same(SheetTemplate a, SheetTemplate b) =>
      a.picture!.name == b.picture!.name && listEquals(a.picture!.jpg, b.picture!.jpg);

  /// Which sheet the students fill in: the app's own, or one set up from a photo.
  Widget _sheetChoice(BuildContext context) {
    final l = context.l;
    final saved = context.watch<ExamRepository>().sheets;
    final printed = _printed;
    SavedSheet? current;
    if (printed != null) {
      for (final s in saved) {
        if (_same(s.template, printed)) current = s;
      }
    }
    // The exam keeps its layout after the saved sheet has been deleted.
    const ownCopy = 'copy', another = 'add';
    final value = printed == null ? null : (current?.id ?? ownCopy);
    return DropdownButtonFormField<String?>(
      key: ValueKey((value, saved.length, _choice)),
      initialValue: value,
      isExpanded: true,
      style: context.text.bodyLarge,
      decoration: InputDecoration(labelText: l.sheetUsed),
      items: [
        DropdownMenuItem(value: null, child: Text(l.sheetFromApp)),
        if (value == ownCopy) DropdownMenuItem(value: ownCopy, child: Text(printed!.picture!.name)),
        for (final s in saved)
          DropdownMenuItem(
            value: s.id,
            child: Text(s.name, overflow: TextOverflow.ellipsis),
          ),
        DropdownMenuItem(value: another, child: Text(l.sheetAnother)),
      ],
      onChanged: (v) async {
        if (v == value) return;
        if (v == another) {
          final added = await addPrintedSheet(context);
          if (!mounted) return;
          // Without a new sheet, the choice goes back to what it was.
          added == null ? setState(() => _choice++) : _usePrinted(added.template);
        } else {
          _usePrinted(v == null ? null : saved.firstWhere((s) => s.id == v).template);
        }
      },
    );
  }

  List<Widget> _sheet(BuildContext context) {
    final l = context.l;
    final printed = _printed;
    if (printed != null) {
      return [
        _sheetChoice(context),
        const SizedBox(height: 12),
        Text(sheetFacts(l, printed.config), style: context.text.bodyMedium),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: PrintedSheetPreview(printed)),
        ),
      ];
    }
    return [
      _sheetChoice(context),
      const SizedBox(height: 20),
      TextField(
        controller: _questions,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
        decoration: InputDecoration(
          labelText: l.numberOfQuestions,
          helperText: l.maxQuestions(_maxQuestions),
          errorText: _questionError,
          errorMaxLines: 3,
        ),
        onChanged: (_) => _update(() {}),
      ),
      const SizedBox(height: 20),
      Text(l.optionsPerQuestion, style: context.text.labelLarge),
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
      const SizedBox(height: 20),
      DropdownButtonFormField<int>(
        initialValue: _idDigits,
        isExpanded: true,
        style: context.text.bodyLarge,
        decoration: InputDecoration(labelText: l.rollDigits),
        items: [
          for (var d = 0; d <= SheetConfig.maxIdDigits; d++)
            DropdownMenuItem(value: d, child: Text(d == 0 ? l.none : l.nDigits(d))),
        ],
        onChanged: (v) => _update(() => _idDigits = v ?? _idDigits),
      ),
      const SizedBox(height: 8),
      _switch(l.setCodeAtoD, _hasSet, (v) => _hasSet = v, subtitle: l.setCodeHelp),
      _switch(l.nameField, _showName, (v) => _showName = v),
      _switch(l.dateField, _showDate, (v) => _showDate = v),
      const SizedBox(height: 12),
      Text(l.preview, style: context.text.labelLarge),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SheetLivePreview(
            config: _configValid ? _config : null,
            title: _name.text.trim(),
            subtitle: _subtitle.text.trim(),
          ),
        ),
      ),
    ];
  }

  List<Widget> _marking(BuildContext context) {
    final l = context.l;
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: _marks,
              keyboardType: _number,
              decoration: InputDecoration(
                labelText: l.marksPerCorrect,
                errorText: _marksValid ? null : l.errAboveZero,
                errorMaxLines: 2,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _negative,
              keyboardType: _number,
              decoration: InputDecoration(
                labelText: l.negativePerWrong,
                helperText: l.negativeHint,
                errorText: _negativeValid ? null : l.errZeroOrMore,
                errorMaxLines: 2,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _pass,
        keyboardType: _number,
        decoration: InputDecoration(
          labelText: l.passMark,
          helperText: l.gradesHelp([for (final b in defaultGradeBands) '${b.label} ${_num(b.minPercent)}'].join(', ')),
          helperMaxLines: 3,
          errorText: _passValid ? null : l.errPercent,
        ),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 20),
      TitleAndAction(
        title: Text(l.sections, style: context.text.labelLarge),
        action: TextButton(onPressed: _configValid ? () => _editSection() : null, child: Text(l.addSection)),
      ),
      if (_sections.isEmpty) Text(l.sectionsHelp, style: context.text.bodySmall),
      for (var i = 0; i < _sections.length; i++)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            _sections[i].name.isEmpty ? l.questionsRange(_sections[i].from, _sections[i].to) : _sections[i].name,
          ),
          subtitle: Text(
            _sections[i].to > _questionCount
                ? l.errSectionRange(_questionCount)
                : l.sectionLine(_sections[i].from, _sections[i].to, _num(_sections[i].marks)),
            style: context.text.bodySmall?.copyWith(
              color: _sections[i].to > _questionCount ? context.colors.redPen : null,
            ),
          ),
          onTap: () => _editSection(i),
          trailing: IconButton(
            tooltip: l.removeSection,
            icon: const Icon(Symbols.close, size: 20),
            onPressed: () => setState(() => _sections.removeAt(i)),
          ),
        ),
    ];
  }

  Widget _answerKey(BuildContext context) {
    final l = context.l;
    final set = _keys[_keySet].where(keyIsSet).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.keyProgress(set, _configValid ? _questionCount : 0), style: context.text.labelLarge),
              const SizedBox(height: 4),
              Text(l.keyHelp, style: context.text.bodySmall),
              if (_hasSet && _configValid)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      for (var s = 0; s < SheetConfig.setCount; s++) ButtonSegment(value: s, label: Text(l.setName(s))),
                    ],
                    selected: {_keySet},
                    onSelectionChanged: (v) => setState(() {
                      _keySet = v.first;
                      _keyFlags = {};
                    }),
                  ),
                ),
              if (_keyFlags.isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 12), child: CheckNote(l.keyUnclear)),
              const SizedBox(height: 12),
            ],
          ),
        ),
        const Divider(),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    Widget block(List<Widget> children) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
    return Scaffold(
      appBar: AppBar(title: Text(_isNew ? l.newExam : l.examSettings)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            block(_details(context)),
            const SizedBox(height: 28),
            const Divider(),
            block([SectionTitle(l.answerSheet, padding: _sectionPadding), ..._sheet(context)]),
            const SizedBox(height: 28),
            const Divider(),
            block([SectionTitle(l.marking, padding: _sectionPadding), ..._marking(context)]),
            const SizedBox(height: 28),
            Divider(key: _keySectionKey),
            SectionTitle(
              l.answerKey,
              padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 20, 8, 4),
              trailing: TextButton(onPressed: _configValid ? _scanKey : null, child: Text(l.scanMaster)),
            ),
            _answerKey(context),
          ],
        ),
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(onPressed: _canSave ? _save : null, child: Text(_isNew ? l.createExam : l.saveChanges)),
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
      title: Text(widget.section == null ? context.l.addSection : context.l.editSection),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              decoration: InputDecoration(labelText: context.l.nameOptional),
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
                    decoration: InputDecoration(labelText: context.l.fromQuestion),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _to,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                    decoration: InputDecoration(labelText: context.l.toQuestion),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _marks,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: context.l.marksPerCorrect),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.cancel)),
        FilledButton(
          onPressed: _value == null ? null : () => Navigator.pop(context, _value),
          child: Text(context.l.done),
        ),
      ],
    );
  }
}
