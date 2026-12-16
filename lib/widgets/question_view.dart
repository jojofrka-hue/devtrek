import 'package:flutter/material.dart';

import '../models/question.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import 'common.dart';
import 'question_boards.dart';

/// Renders one activity (choice / order / match) and owns the answer state.
/// The parent calls [QuestionViewState.evaluate] when the learner presses CHECK.
class QuestionView extends StatefulWidget {
  const QuestionView({
    super.key,
    required this.question,
    required this.arabic,
    this.seed = 0,
    this.onChanged,
  });

  final Question question;
  final bool arabic;
  final int seed;
  final VoidCallback? onChanged;

  @override
  State<QuestionView> createState() => QuestionViewState();
}

/// Holds the answer state for one activity until the parent grades it.
///
/// Everything is index-based rather than text-based: the learner taps tiles,
/// and the widget only stores which indices they chose, so grading stays in one
/// place and the parent can read the result back without mirroring the model.
class QuestionViewState extends State<QuestionView> {
  int? _selected;

  /// Bank order, as indices into [Question.options].
  List<int> _bank = [];

  /// Placed option indices, in the order the learner tapped them.
  List<int> _placed = [];

  /// Right column order, as indices into [Question.pairs].
  List<int> _rightOrder = [];

  /// Left pair index -> right pair index. A right index is owned by at most
  /// one left tile, which `_assignTo` enforces by evicting the previous owner.
  Map<int, int> _assign = {};

  /// The left tile waiting for a partner, set by the first tap of a match.
  int? _matchLeft;
  bool _checked = false;
  bool _wasCorrect = false;

  Question get question => widget.question;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void didUpdateWidget(covariant QuestionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.question.id != widget.question.id ||
        oldWidget.seed != widget.seed) {
      _prepare();
    }
  }

  void _prepare() {
    _selected = null;
    _placed = [];
    _assign = {};
    _matchLeft = null;
    _checked = false;
    _wasCorrect = false;
    _bank = question.type == QType.order
        ? _shuffledIndices(question.options.length)
        : [];
    _rightOrder = question.type == QType.match
        ? _shuffledIndices(question.pairs.length)
        : [];
  }

  /// A shuffled `0..count-1` permutation of the item indices.
  ///
  /// Retried a few times because a random shuffle is fairly likely to hand
  /// back the identity order for small counts, which would leak the answer:
  /// the pieces would already sit in the correct sequence.
  List<int> _shuffledIndices(int count) {
    final order = List<int>.generate(count, (i) => i)..shuffle();
    for (
      var attempt = 0;
      attempt < 5 && count > 1 && _isIdentity(order);
      attempt++
    ) {
      order.shuffle();
    }
    return order;
  }

  bool _isIdentity(List<int> list) {
    for (var i = 0; i < list.length; i++) {
      if (list[i] != i) return false;
    }
    return true;
  }

  /// Whether the learner has already seen the verdict for this activity.
  bool get isChecked => _checked;

  /// The graded result; only meaningful once [isChecked] is true.
  bool get wasCorrect => _wasCorrect;

  /// Whether enough of the answer exists to grade it.
  ///
  /// Stays true after checking so the parent can keep its primary button
  /// working as a "continue" action instead of going dead.
  bool get canCheck {
    if (_checked) return true;
    switch (question.type) {
      case QType.choice:
        return _selected != null;
      case QType.order:
        return _placed.length == question.options.length;
      case QType.match:
        return _assign.length == question.pairs.length;
    }
  }

  /// Grades the current answer, paints the verdict, and reports it to the
  /// parent. Repeat calls return the first verdict so re-tapping CHECK cannot
  /// turn a wrong answer into a right one.
  bool evaluate() {
    if (_checked) return _wasCorrect;
    final correct = _evaluate();
    setState(() {
      _checked = true;
      _wasCorrect = correct;
    });
    widget.onChanged?.call();
    return correct;
  }

  bool _evaluate() {
    switch (question.type) {
      case QType.choice:
        return _selected == question.answer;
      case QType.order:
        // Compared by text, not by index: an author can list the same token
        // twice, and either copy belongs in either slot.
        for (var i = 0; i < _placed.length; i++) {
          if (question.options[_placed[i]] != question.options[i]) return false;
        }
        return true;
      case QType.match:
        for (var i = 0; i < question.pairs.length; i++) {
          if (_assign[i] != i) return false;
        }
        return true;
    }
  }

  /// The answer as the learner gave it, for the review summary and the AI
  /// tutor prompt. Match entries are keyed and sorted so the text is stable
  /// regardless of the order the pairs were tapped in.
  String chosenAnswerText() {
    switch (question.type) {
      case QType.choice:
        return _selected == null ? '' : question.options[_selected!];
      case QType.order:
        return _placed.map((i) => question.options[i]).join(' ');
      case QType.match:
        final entries = _assign.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));
        return entries
            .map(
              (e) =>
                  '${question.pairs[e.key][0]} = ${question.pairs[e.value][1]}',
            )
            .join('\n');
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          q.promptFor(widget.arabic),
          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
        if (q.code != null) ...[const SizedBox(height: 18), codeBox(q.code!)],
        const SizedBox(height: 20),
        if (q.type == QType.choice)
          for (var i = 0; i < q.options.length; i++) _optionTile(i)
        else if (q.type == QType.order)
          OrderBoard(
            options: q.options,
            bank: _bank,
            placed: _placed,
            checked: _checked,
            wasCorrect: _wasCorrect,
            arabic: widget.arabic,
            onPlace: (i) => _touch(() => _placed.add(i)),
            onRemove: (i) => _touch(() => _placed.remove(i)),
          )
        else
          MatchBoard(
            pairs: q.pairs,
            rightOrder: _rightOrder,
            assign: _assign,
            matchLeft: _matchLeft,
            checked: _checked,
            arabic: widget.arabic,
            onSelectLeft: (i) => _touch(() => _matchLeft = i),
            onAssign: _assignTo,
          ),
      ],
    );
  }

  /// Colour of one choice tile, most specific state first.
  ///
  /// After CHECK the verdict wins over the selection, so the correct option is
  /// always green even when the learner picked a different one.
  ({Color border, Color fill}) _optionState(DesktopPalette palette, int index) {
    final isSelected = _selected == index;
    if (_checked) {
      if (index == question.answer) return tinted(palette, green);
      if (isSelected) return tinted(palette, red);
      return neutralTint(palette);
    }
    return isSelected ? tinted(palette, blue) : neutralTint(palette);
  }

  Widget _optionTile(int index) {
    final palette = desktopPalette(context);
    final state = _optionState(palette, index);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _checked ? null : () => _touch(() => _selected = index),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: state.fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: state.border, width: 2),
          ),
          child: Text(
            question.options[index],
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ),
    );
  }

  void _touch(VoidCallback change) {
    setState(change);
    widget.onChanged?.call();
  }

  /// A right tile only accepts a partner while one is pending on the left.
  void _assignTo(int rightIndex) {
    final left = _matchLeft;
    if (left == null) return;
    _touch(() {
      _assign.removeWhere((key, value) => value == rightIndex);
      _assign[left] = rightIndex;
      _matchLeft = null;
    });
  }
}
