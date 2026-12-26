import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/grading/answer_codes.dart';
import '../../core/omr/fill_classifier.dart';
import '../../core/omr/scan_result.dart';
import '../../core/omr/sheet_config.dart';
import '../../core/omr/sheet_layout.dart';
import '../../data/app_settings.dart';
import '../../data/exam_repository.dart';
import '../../data/exam_stats.dart';
import '../../data/marking.dart';
import '../../data/models/class_list.dart';
import '../../data/models/exam.dart';
import '../../data/models/student_result.dart';
import '../messages.dart';
import '../theme/app_theme.dart';
import '../widgets/answer_grid.dart';
import '../widgets/common.dart';
import '../widgets/sheet_overlay.dart';

/// What was read from one sheet: a fresh scan, or one from the review queue.
class ReviewInput {
  const ReviewInput({
    required this.template,
    required this.answers,
    required this.idDigits,
    this.sheetJpg,
    this.setIndex,
    this.flagged = const {},
    this.flaggedDigits = const {},
    this.marked = const {},
    this.queued,
  });

  factory ReviewInput.fromScan(ScanResult scan) => ReviewInput(
    template: scan.template,
    sheetJpg: scan.sheetImageJpg,
    answers: scan.answers,
    idDigits: [for (final d in scan.idDigits) d.status == ReadStatus.single ? d.selected : null],
    setIndex: scan.setIndex,
    flagged: unclearQuestions(scan),
    flaggedDigits: unclearDigits(scan),
    marked: {
      for (var q = 0; q < scan.questions.length; q++)
        for (var o = 0; o < scan.questions[q].fills.length; o++)
          if (scan.questions[q].fills[o] >= scan.threshold) (q, o),
    },
  );

  factory ReviewInput.fromQueue(Exam exam, StudentResult r, Uint8List? sheetJpg) {
    final n = exam.config.idDigits;
    // Rolls edited by hand may be shorter than the grid.
    final roll = r.studentId.padLeft(n, '0');
    return ReviewInput(
      template: exam.template,
      sheetJpg: sheetJpg,
      answers: r.answers,
      idDigits: [for (var i = 0; i < n; i++) i < roll.length ? int.tryParse(roll[i]) : null],
      setIndex: r.setIndex,
      flagged: r.flagged.toSet(),
      flaggedDigits: {
        for (var i = 0; i < n; i++)
          if (i < roll.length && roll[i] == '?') i,
      },
      queued: r,
    );
  }

  final SheetTemplate template;

  /// Null when the photo wasn't kept (e.g. after restoring a backup).
  final Uint8List? sheetJpg;
  final List<int> answers;
  final List<int?> idDigits;
  final int? setIndex;
  final Set<int> flagged;
  final Set<int> flaggedDigits;
  final Set<(int, int)> marked;

  /// The saved result, when this sheet comes from the review queue.
  final StudentResult? queued;
}

/// Shows what was read, lets the teacher fix it, and saves the result.
/// Pops with `true` when the teacher wants the next sheet.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.exam, required this.input, this.position});

  final Exam exam;
  final ReviewInput input;

  /// Which sheet this is, when several are checked in a row.
  final (int, int)? position;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this, initialIndex: _in.sheetJpg == null ? 1 : 0);
  late List<int> _answers = _in.answers;
  late int? _set = _in.setIndex;
  late List<int?> _id = _in.idDigits;
  late final _roll = TextEditingController(text: _in.queued?.studentId ?? _digits);
  late final _name = TextEditingController(text: _in.queued?.studentName ?? '');
  late Set<int> _flagged = _in.flagged;
  late Set<int> _flaggedId = _in.flaggedDigits;
  late bool _edited = _in.queued?.edited ?? false;
  bool _touched = false;
  bool _saving = false;

  ReviewInput get _in => widget.input;
  bool get _hasIdBlock => widget.exam.config.hasIdBlock;
  String get _digits => _id.map((d) => d == null ? '?' : '$d').join();
  bool get _isLast => widget.position != null && widget.position!.$1 == widget.position!.$2;

  @override
  void dispose() {
    _tabs.dispose();
    _roll.dispose();
    _name.dispose();
    super.dispose();
  }

  void _change(VoidCallback f) => setState(() {
    f();
    _edited = _touched = true;
  });

  void _setAnswer(int q, int value) => _change(() {
    _answers = [..._answers]..[q] = value;
    _flagged = {..._flagged}..remove(q);
  });

  void _onBubbleTap({required BubbleKind kind, required int group, required int index}) {
    switch (kind) {
      case BubbleKind.set:
        _change(() => _set = index);
      case BubbleKind.id:
        _change(() {
          _id = [..._id]..[group] = _id[group] == index ? null : index;
          _flaggedId = {..._flaggedId}..remove(group);
          _roll.text = _digits;
        });
      case BubbleKind.question:
        _setAnswer(group, _answers[group] == index ? answerBlank : index);
    }
  }

  void _onRollTyped(String v) => _change(() {
    final n = _id.length;
    final padded = v.padLeft(n, '0');
    _id = [for (var i = 0; i < n; i++) i < padded.length ? int.tryParse(padded[i]) : null];
    _flaggedId = {};
  });

  Future<void> _save({required bool next}) async {
    final repo = context.read<ExamRepository>();
    final keepImage = !context.read<AppSettings>().lowEndMode;
    final l = context.l;
    final exam = widget.exam;
    final roll = _hasIdBlock ? _roll.text.trim() : (_in.queued?.studentId ?? '');
    if (_hasIdBlock && (roll.isEmpty || roll.contains('?'))) {
      final go = await confirm(context, title: l.rollIncomplete, body: l.rollIncompleteBody, action: l.saveAnyway);
      if (!go || !mounted) return;
    }
    if (exam.hasSets && _set == null) {
      await inform(context, title: l.reasonSet, body: l.chooseSetBody);
      return;
    }
    final id = _in.queued?.id ?? ExamRepository.newId();
    final existing = repo.resultWithStudentId(exam.id, roll, exceptId: id);
    if (existing != null) {
      final go = await confirm(context, title: l.duplicateTitle(roll), body: l.duplicateBody, action: l.replace);
      if (!go || !mounted) return;
    }
    setState(() => _saving = true);
    final result = StudentResult(
      id: id,
      examId: exam.id,
      studentId: roll,
      studentName: _name.text.trim(),
      answers: _answers,
      setIndex: exam.hasSets ? _set : null,
      scannedAt: _in.queued?.scannedAt ?? DateTime.now(),
      edited: _edited,
    );
    if (existing != null) await repo.deleteResult(existing.id);
    await repo.upsertResult(result, sheetJpg: keepImage && _in.queued == null ? _in.sheetJpg : null);
    if (!keepImage && _in.queued != null) await repo.deleteSheetImage(id);
    if (!mounted) return;
    final g = exam.gradeResult(result);
    showMessage(context, l.savedResult(l.rollName(roll), '${formatScore(g.score)}/${formatScore(g.maxScore)}'));
    Navigator.of(context).pop(next);
  }

  Future<void> _deleteSheet() async {
    final go = await confirm(
      context,
      title: context.l.deleteSheetTitle,
      body: context.l.deleteSheetBody,
      action: context.l.delete,
      destructive: true,
    );
    if (!go || !mounted) return;
    await context.read<ExamRepository>().deleteResult(_in.queued!.id);
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _leave() async {
    // A queued sheet is already saved; leaving it untouched loses nothing.
    final go =
        (_in.queued != null && !_touched) ||
        await confirm(
          context,
          title: context.l.discardTitle,
          body: _in.queued == null ? context.l.discardBody : context.l.discardChangesBody,
          action: context.l.discard,
        );
    if (go && mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final exam = widget.exam;
    final repo = context.watch<ExamRepository>();
    final g = exam.gradeAnswers(_answers, setIndex: _set);
    final key = exam.keyFor(_set);
    final cls = repo.classById(exam.classId);
    final roll = _roll.text.trim();
    final student = cls?.studentWithRoll(roll);
    final toCheck = _flagged.length + _flaggedId.length;
    final position = widget.position;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.checkAndSave),
          actions: [
            if (position != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
                child: Center(child: Text(l.nOfTotal(position.$1, position.$2), style: context.text.labelMedium)),
              ),
            if (_in.queued != null)
              IconButton(tooltip: l.deleteSheet, icon: const Icon(Symbols.delete), onPressed: _deleteSheet),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppTheme.gutter, 4, AppTheme.gutter, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ScoreLine(
                      score: formatScore(g.score),
                      outOf: formatScore(g.maxScore),
                      note: exam.hasSets && _set == null
                          ? null
                          : (g.grade.isEmpty ? null : '${g.grade} · ${l.passFail(g.passed)}'),
                    ),
                    const SizedBox(height: 4),
                    OutcomeLine(correct: g.correct, wrong: g.wrong + g.multiple, blank: g.blank),
                    if (toCheck > 0)
                      Padding(padding: const EdgeInsets.only(top: 8), child: CheckNote(l.nNeedChecking(toCheck))),
                    if (exam.hasSets) ...[
                      const SizedBox(height: 12),
                      _SetChooser(value: _set, onChanged: (v) => _change(() => _set = v)),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_hasIdBlock) ...[
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: _roll,
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9?]'))],
                              onChanged: _onRollTyped,
                              decoration: InputDecoration(labelText: l.roll),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            onChanged: (_) => _touched = true,
                            decoration: student == null || student.name.isEmpty
                                ? InputDecoration(labelText: l.nameOptional)
                                : InputDecoration(
                                    // The name comes from the class list; typing replaces it.
                                    labelText: l.name,
                                    hintText: student.name,
                                    floatingLabelBehavior: FloatingLabelBehavior.always,
                                  ),
                          ),
                        ),
                      ],
                    ),
                    if (cls != null && _hasIdBlock && roll.isNotEmpty && !roll.contains('?') && student == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: CheckNote(l.rollNotInClass(normalizeRoll(roll), cls.name)),
                      ),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabsHeader(
                TabBar(
                  controller: _tabs,
                  tabs: [
                    Tab(text: l.sheet),
                    Tab(text: l.answers),
                  ],
                ),
                context.colors.paper,
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabs,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              ColoredBox(
                color: context.colors.ledger,
                child: _in.sheetJpg == null
                    ? EmptyNote(title: l.noPhotoTitle, message: l.noPhotoBody)
                    : SheetOverlay(
                        template: _in.template,
                        imageJpg: _in.sheetJpg!,
                        answers: _answers,
                        idDigits: _id,
                        setIndex: _set,
                        answerKey: exam.hasSets && _set == null ? null : key,
                        flaggedQuestions: _flagged,
                        flaggedIdDigits: _flaggedId,
                        markedBubbles: _in.marked,
                        onTap: _onBubbleTap,
                      ),
              ),
              AnswerGrid(
                optionCount: exam.config.optionCount,
                answers: _answers,
                answerKey: key,
                outcomes: g.outcomes,
                flagged: _flagged,
                onChanged: _setAnswer,
              ),
            ],
          ),
        ),
        bottomNavigationBar: BottomBar(
          child: Row(
            children: [
              if (!_isLast) ...[
                Expanded(
                  child: OutlinedButton(onPressed: _saving ? null : () => _save(next: false), child: Text(l.save)),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _saving ? null : () => _save(next: true),
                  child: Text(_isLast ? l.save : l.saveAndNext),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "31 / 40    A · Pass", the score in large serif figures.
class ScoreLine extends StatelessWidget {
  const ScoreLine({super.key, required this.score, required this.outOf, this.note});
  final String score;
  final String outOf;
  final String? note;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.end,
    spacing: 20,
    children: [
      Text.rich(
        TextSpan(
          text: score,
          style: context.text.displaySmall,
          children: [
            TextSpan(
              text: ' / $outOf',
              style: context.text.titleMedium?.copyWith(color: context.colors.textMuted),
            ),
          ],
        ),
      ),
      if (note != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(note!, style: context.text.titleSmall),
        ),
    ],
  );
}

class _SetChooser extends StatelessWidget {
  const _SetChooser({required this.value, required this.onChanged});
  final int? value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    runSpacing: 8,
    children: [
      Text(context.l.setCode, style: context.text.labelLarge),
      SegmentedButton<int>(
        emptySelectionAllowed: true,
        showSelectedIcon: false,
        segments: [for (var i = 0; i < SheetConfig.setCount; i++) ButtonSegment(value: i, label: Text(setLabels[i]))],
        selected: {?value},
        onSelectionChanged: (v) {
          if (v.isNotEmpty) onChanged(v.first);
        },
      ),
      if (value == null) CheckNote(context.l.setNotRead),
    ],
  );
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  _TabsHeader(this.tabs, this.background);
  final TabBar tabs;
  final Color background;

  @override
  double get minExtent => tabs.preferredSize.height;
  @override
  double get maxExtent => tabs.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      ColoredBox(color: background, child: tabs);

  @override
  bool shouldRebuild(_TabsHeader old) => old.background != background || old.tabs != tabs;
}
