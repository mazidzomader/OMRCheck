import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/omr/fill_classifier.dart';
import '../../core/omr/scan_result.dart';
import '../../core/omr/sheet_layout.dart';
import '../../data/exam_repository.dart';
import '../../data/exam_stats.dart';
import '../../data/models/exam.dart';
import '../../data/models/student_result.dart';
import '../theme/app_theme.dart';
import '../widgets/answer_grid.dart';
import '../widgets/common.dart';
import '../widgets/sheet_overlay.dart';

/// Shows what the engine read, lets the teacher fix it, and saves the result.
/// Pops with `true` when the teacher wants to scan the next sheet.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.exam, required this.scan});

  final Exam exam;
  final ScanResult scan;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> with SingleTickerProviderStateMixin {
  late final SheetLayout _layout = SheetLayout(widget.scan.config);
  late final TabController _tabs = TabController(length: 2, vsync: this);
  late List<int> _answers = widget.scan.answers;
  late List<int?> _id = [for (final d in widget.scan.idDigits) d.status == ReadStatus.single ? d.selected : null];
  late final TextEditingController _idText = TextEditingController(text: _idString);
  final _name = TextEditingController();
  late Set<int> _flagged = {
    for (var i = 0; i < widget.scan.questions.length; i++)
      if (widget.scan.questions[i].needsReview || widget.scan.questions[i].status == ReadStatus.multiple) i,
  };
  late Set<int> _flaggedId = {
    for (var i = 0; i < widget.scan.idDigits.length; i++)
      if (widget.scan.idDigits[i].needsReview || widget.scan.idDigits[i].status != ReadStatus.single) i,
  };
  late final Set<(int, int)> _marked = {
    for (var q = 0; q < widget.scan.questions.length; q++)
      for (var o = 0; o < widget.scan.questions[q].fills.length; o++)
        if (widget.scan.questions[q].fills[o] >= widget.scan.threshold) (q, o),
  };
  bool _edited = false;
  bool _saving = false;

  String get _idString => _id.map((d) => d == null ? '?' : '$d').join();

  @override
  void dispose() {
    _tabs.dispose();
    _idText.dispose();
    _name.dispose();
    super.dispose();
  }

  void _setAnswer(int q, int value) {
    setState(() {
      _answers = [..._answers]..[q] = value < 0 ? answerBlank : value;
      _flagged = {..._flagged}..remove(q);
      _edited = true;
    });
  }

  void _onBubbleTap({required bool isId, required int group, required int index}) {
    if (isId) {
      setState(() {
        _id = [..._id]..[group] = _id[group] == index ? null : index;
        _flaggedId = {..._flaggedId}..remove(group);
        _idText.text = _idString;
        _edited = true;
      });
    } else {
      _setAnswer(group, _answers[group] == index ? answerBlank : index);
    }
  }

  void _onIdTyped(String v) {
    final n = widget.scan.config.idDigits;
    setState(() {
      _id = [for (var i = 0; i < n; i++) i < v.length && RegExp(r'\d').hasMatch(v[i]) ? int.parse(v[i]) : null];
      _flaggedId = {};
      _edited = true;
    });
  }

  Future<void> _save({required bool scanNext}) async {
    final repo = context.read<ExamRepository>();
    final studentId = widget.scan.config.hasIdBlock ? _idText.text.trim() : '';
    if (studentId.contains('?')) {
      final go = await _confirm(
        'Roll / ID is incomplete',
        'Some ID digits could not be read. Fix them by tapping the ID bubbles or typing the roll, or save anyway.',
        'Save anyway',
      );
      if (go != true) return;
    }
    final existing = repo.resultWithStudentId(widget.exam.id, studentId);
    if (existing != null) {
      final go = await _confirm(
        'Roll $studentId already scanned',
        'Replace the earlier result for this student with this sheet?',
        'Replace',
      );
      if (go != true) return;
    }
    setState(() => _saving = true);
    final result = StudentResult(
      id: existing?.id ?? ExamRepository.newId(),
      examId: widget.exam.id,
      studentId: studentId,
      studentName: _name.text.trim(),
      answers: _answers,
      scannedAt: DateTime.now(),
      edited: _edited,
    );
    await repo.upsertResult(result);
    if (!mounted) return;
    final g = widget.exam.gradeAnswers(_answers);
    showMessage(
      context,
      'Saved ${studentId.isEmpty ? 'result' : studentId}: '
      '${formatScore(g.score)}/${formatScore(g.maxScore)}',
    );
    Navigator.of(context).pop(scanNext);
  }

  Future<bool?> _confirm(String title, String body, String action) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
      ],
    ),
  );

  Future<bool> _confirmDiscard() async {
    final go = await _confirm('Discard this scan?', 'The result has not been saved.', 'Discard');
    return go == true;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final exam = widget.exam;
    final g = exam.gradeAnswers(_answers);
    final s = context.status;
    final needsAttention = _flagged.length + _flaggedId.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) Navigator.of(context).pop(false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Check & save'),
          bottom: TabBar(
            controller: _tabs,
            tabs: const [
              Tab(icon: Icon(Icons.image_outlined), text: 'Sheet'),
              Tab(icon: Icon(Icons.list_alt), text: 'Answers'),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              color: t.colorScheme.surfaceContainer,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatScore(g.score),
                        style: t.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: t.colorScheme.primary,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 6),
                        child: Text('/ ${formatScore(g.maxScore)}', style: t.textTheme.titleMedium),
                      ),
                      const Spacer(),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.end,
                        children: [
                          Pill('${g.correct} right', color: s.correct),
                          Pill('${g.wrong + g.multiple} wrong', color: s.wrong),
                          Pill('${g.blank} blank', color: s.blank),
                        ],
                      ),
                    ],
                  ),
                  if (needsAttention > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 18, color: s.review),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '$needsAttention item${needsAttention == 1 ? '' : 's'} highlighted for checking. '
                              'Tap a bubble to change it.',
                              style: t.textTheme.bodySmall?.copyWith(color: s.review),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        if (widget.scan.config.hasIdBlock) ...[
                          Expanded(
                            child: TextField(
                              controller: _idText,
                              keyboardType: TextInputType.number,
                              onChanged: _onIdTyped,
                              decoration: InputDecoration(
                                isDense: true,
                                labelText: 'Roll / ID',
                                prefixIcon: Icon(
                                  Icons.badge_outlined,
                                  color: _idText.text.contains('?') ? s.review : null,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: TextField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(isDense: true, labelText: 'Name (optional)'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  Container(
                    color: t.colorScheme.surfaceContainerHighest,
                    child: SheetOverlay(
                      layout: _layout,
                      imageJpg: widget.scan.sheetImageJpg,
                      answers: _answers,
                      idDigits: _id,
                      answerKey: exam.answerKey,
                      flaggedQuestions: _flagged,
                      flaggedIdDigits: _flaggedId,
                      markedBubbles: _marked,
                      onTap: _onBubbleTap,
                    ),
                  ),
                  AnswerGrid(
                    shrinkWrap: false,
                    optionCount: exam.config.optionCount,
                    values: _answers,
                    outcomes: g.outcomes,
                    flagged: _flagged,
                    keyForHint: exam.answerKey,
                    multipleValue: answerMultiple,
                    onChanged: _setAnswer,
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => _save(scanNext: false),
                    child: const Text('Save'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : () => _save(scanNext: true),
                    icon: const Icon(Icons.document_scanner),
                    label: const Text('Save & scan next'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
