import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/omr/fill_classifier.dart';
import '../../core/omr/sheet_config.dart';
import '../../core/omr/sheet_layout.dart';
import '../../data/exam_repository.dart';
import '../../data/models/exam.dart';
import '../scan_flow.dart';
import '../theme/app_theme.dart';
import '../widgets/answer_grid.dart';
import '../widgets/common.dart';

/// Creates a new exam (when [exam] is null) or edits an existing one.
/// Pops with the saved [Exam].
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
  final _keySectionKey = GlobalKey();
  final _formKey = GlobalKey<FormState>();

  late int _options;
  late int _idDigits;
  late List<int> _key;
  Set<int> _keyFlags = {};

  bool get _isNew => widget.exam == null;

  int get _questionCount => int.tryParse(_questions.text) ?? 0;
  int get _maxQuestions => SheetLayout.maxQuestionsFor(_options, hasId: _idDigits > 0);

  @override
  void initState() {
    super.initState();
    final e = widget.exam;
    _name = TextEditingController(text: e?.name ?? '');
    _subtitle = TextEditingController(text: e?.subtitle ?? '');
    _questions = TextEditingController(text: '${e?.config.questionCount ?? 40}');
    _marks = TextEditingController(text: _num(e?.marksPerCorrect ?? 1));
    _negative = TextEditingController(text: _num(e?.negativeMark ?? 0));
    _options = e?.config.optionCount ?? 4;
    _idDigits = e?.config.idDigits ?? 6;
    _key = [...?e?.answerKey];
    _syncKeyLength();
    if (widget.focusKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _keySectionKey.currentContext;
        if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300));
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _subtitle, _questions, _marks, _negative]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  void _syncKeyLength() {
    final n = _questionCount.clamp(0, 200);
    _key = [for (var i = 0; i < n; i++) i < _key.length && _key[i] < _options ? _key[i] : keyUnset];
  }

  SheetConfig get _config => SheetConfig(questionCount: _questionCount, optionCount: _options, idDigits: _idDigits);

  bool get _configValid => _questionCount >= 1 && _questionCount <= _maxQuestions;

  Future<void> _scanKey() async {
    if (!_configValid) return;
    final result = await scanSheet(context, _config);
    if (result == null || !mounted) return;
    setState(() {
      _key = [for (final q in result.questions) q.status == ReadStatus.single ? q.selected! : keyUnset];
      _keyFlags = {
        for (var i = 0; i < result.questions.length; i++)
          if (result.questions[i].needsReview || result.questions[i].status != ReadStatus.single) i,
      };
    });
    final unclear = _keyFlags.length;
    showMessage(
      context,
      unclear == 0
          ? 'Answer key read from the master sheet.'
          : 'Answer key read. $unclear question${unclear == 1 ? '' : 's'} need checking (highlighted).',
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final repo = context.read<ExamRepository>();
    final config = _config;
    if (!_isNew && widget.exam!.config != config && repo.resultsFor(widget.exam!.id).isNotEmpty) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Change sheet layout?'),
          content: const Text(
            'Sheets already printed with the old layout cannot be scanned anymore, '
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
      answerKey: _key,
      marksPerCorrect: double.parse(_marks.text),
      negativeMark: double.parse(_negative.text),
    );
    await repo.upsertExam(exam);
    if (mounted) Navigator.of(context).pop(exam);
  }

  String? _validateNumber(String? v, {bool allowZero = true}) {
    final d = double.tryParse(v ?? '');
    if (d == null || d < 0 || (!allowZero && d == 0)) return 'Enter a number';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_isNew ? 'New exam' : 'Edit exam')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Exam name', hintText: 'e.g. Physics Class Test 3'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Give the exam a name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _subtitle,
              decoration: const InputDecoration(
                labelText: 'Details (optional)',
                hintText: 'Class, subject, date — printed on the sheet',
              ),
            ),
            const SectionHeader('Sheet layout'),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _questions,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: 'Questions', helperText: 'Max $_maxQuestions'),
                    onChanged: (_) => setState(_syncKeyLength),
                    validator: (_) => _configValid ? null : '1 – $_maxQuestions',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _idDigits,
                  isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Roll / ID digits', helperText: '0 = no ID block'),
                    items: [
                      for (var d = 0; d <= SheetConfig.maxIdDigits; d++)
                        DropdownMenuItem(value: d, child: Text(d == 0 ? 'None' : '$d digit${d == 1 ? '' : 's'}')),
                    ],
                    onChanged: (v) => setState(() => _idDigits = v ?? _idDigits),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Options per question', style: t.textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: [
                for (var o = SheetConfig.minOptions; o <= SheetConfig.maxOptions; o++)
                  ButtonSegment(value: o, label: Text('A–${optionLabels[o - 1]}')),
              ],
              selected: {_options},
              onSelectionChanged: (s) => setState(() {
                _options = s.first;
                _syncKeyLength();
              }),
            ),
            const SectionHeader('Marking'),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _marks,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Marks per correct'),
                    validator: (v) => _validateNumber(v, allowZero: false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _negative,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Negative per wrong', helperText: 'e.g. 0.25'),
                    validator: _validateNumber,
                  ),
                ),
              ],
            ),
            SectionHeader(
              'Answer key  ·  ${_key.where((k) => k != keyUnset).length}/${_key.length} set',
              key: _keySectionKey,
              trailing: TextButton.icon(
                onPressed: _configValid ? _scanKey : null,
                icon: const Icon(Icons.document_scanner_outlined, size: 18),
                label: const Text('Scan master sheet'),
              ),
            ),
            if (_keyFlags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Highlighted rows were unclear on the master sheet — please check them.',
                  style: t.textTheme.bodySmall?.copyWith(color: context.status.review),
                ),
              ),
            if (_configValid)
              Card(
                child: AnswerGrid(
                  optionCount: _options,
                  values: _key,
                  flagged: _keyFlags,
                  onChanged: (q, v) => setState(() {
                    _key[q] = v < 0 ? keyUnset : v;
                    _keyFlags.remove(q);
                  }),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: Text(_isNew ? 'Create exam' : 'Save changes'),
          ),
        ),
      ),
    );
  }
}
