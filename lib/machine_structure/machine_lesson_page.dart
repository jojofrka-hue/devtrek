import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';
import 'machine_lessons.dart';

/// A machine-structure lesson: prose sections, a glossary, then a quiz that
/// reveals the answer key and explanation as soon as each question is answered.
class MachineLessonPage extends StatefulWidget {
  const MachineLessonPage({super.key, required this.lesson});

  final MachineLesson lesson;

  @override
  State<MachineLessonPage> createState() => _MachineLessonPageState();
}

class _MachineLessonPageState extends State<MachineLessonPage> {
  /// Question index -> chosen option. A key's presence is what marks a question
  /// as answered, so clearing the map is the only reset the quiz needs.
  final Map<int, int> _answers = {};

  bool get _quizDone => _answers.length == widget.lesson.quiz.length;

  int get _correct {
    var count = 0;
    for (final (index, quiz) in widget.lesson.quiz.indexed) {
      if (_answers[index] == quiz.correctIndex) count++;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lesson = widget.lesson;

    return Scaffold(
      appBar: AppBar(title: Text(lesson.title(s.isArabic))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          _Banner(
            color: blue,
            child: Text(
              lesson.summary(s.isArabic),
              style: const TextStyle(fontSize: 14.5, height: 1.6),
            ),
          ),
          const SizedBox(height: 18),
          ..._sections(s),
          ..._glossary(s),
          ..._quiz(s),
        ],
      ),
    );
  }

  List<Widget> _sections(AppStrings s) {
    final arabic = s.isArabic;
    return [
      for (final section in widget.lesson.sections) ...[
        Text(
          section.heading(arabic),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          section.body(arabic),
          style: const TextStyle(fontSize: 14.5, height: 1.7),
        ),
        if (section.code != null) ...[
          const SizedBox(height: 10),
          codeBox(section.code!, fontSize: 13.5),
        ],
        const SizedBox(height: 18),
      ],
    ];
  }

  List<Widget> _glossary(AppStrings s) => [
    Text(
      s.t('machineTerms'),
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
    ),
    const SizedBox(height: 10),
    for (final term in widget.lesson.terms)
      _TermCard(term: term, arabic: s.isArabic),
    const SizedBox(height: 14),
  ];

  List<Widget> _quiz(AppStrings s) {
    final palette = desktopPalette(context);
    final arabic = s.isArabic;
    return [
      Text(
        s.t('machineQuiz'),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
      for (final (question, quiz) in widget.lesson.quiz.indexed) ...[
        Text(
          '${question + 1}. ${quiz.question(arabic)}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        for (final (option, label) in quiz.options(arabic).indexed)
          _OptionButton(
            label: label,
            state: _optionState(quiz, question, option, palette),
            onTap: _answers.containsKey(question)
                ? null
                : () => setState(() => _answers[question] = option),
          ),
        if (_answers.containsKey(question))
          ..._explanation(quiz.explanation(arabic), s, palette),
        const SizedBox(height: 16),
      ],
      if (_quizDone) ..._result(s, widget.lesson.quiz.length),
    ];
  }

  /// Once answered, the right option is marked green and only the user's wrong
  /// pick turns red; untouched options stay neutral so the key reads at a glance.
  ({Color border, Color background, IconData? trailing}) _optionState(
    MachineQuiz quiz,
    int question,
    int option,
    DesktopPalette palette,
  ) {
    final neutral = (
      border: palette.cardBorder,
      background: palette.card,
      trailing: null as IconData?,
    );
    if (!_answers.containsKey(question)) return neutral;
    if (option == quiz.correctIndex) {
      return (
        border: green,
        background: _tint(palette, green),
        trailing: Icons.check_circle_rounded,
      );
    }
    if (_answers[question] == option) {
      return (
        border: red,
        background: _tint(palette, red),
        trailing: Icons.cancel_rounded,
      );
    }
    return neutral;
  }

  static Color _tint(DesktopPalette palette, Color color) =>
      Color.alphaBlend(color.withValues(alpha: 0.15), palette.card);

  /// Returned as a list so the spacing stays part of the answered branch.
  List<Widget> _explanation(
    String explanation,
    AppStrings s,
    DesktopPalette palette,
  ) => [
    const SizedBox(height: 4),
    Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.sidebar,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '${s.t('explanationLabel')} $explanation',
        style: const TextStyle(fontSize: 13, height: 1.5),
      ),
    ),
  ];

  List<Widget> _result(AppStrings s, int total) => [
    _Banner(
      color: green,
      child: Text(
        '${s.t('machineQuizResult')}: $_correct/$total',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),
    const SizedBox(height: 12),
    BigButton(
      label: s.t('machineRetry'),
      icon: Icons.refresh_rounded,
      onPressed: () => setState(_answers.clear),
    ),
  ];
}

/// Full-width tinted card shared by the lesson summary and the final score.
class _Banner extends StatelessWidget {
  const _Banner({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: 0.15), palette.card),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }
}

class _TermCard extends StatelessWidget {
  const _TermCard({required this.term, required this.arabic});

  final MachineTerm term;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              term.term(arabic),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              term.definition(arabic),
              style: TextStyle(
                fontSize: 13,
                color: palette.subtle,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.state,
    required this.onTap,
  });

  final String label;
  final ({Color border, Color background, IconData? trailing}) state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: state.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: state.border, width: 2),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 14)),
              ),
              if (state.trailing != null) ...[
                const SizedBox(width: 8),
                Icon(state.trailing, color: state.border, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
