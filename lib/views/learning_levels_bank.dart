import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../machine_structure/machine_lessons.dart';
import '../models/course.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'learning_levels_bank_widgets.dart';

/// The "Levels Bank" tab of the learning view.
///
/// Where the guided path presents one card per module, the bank flattens the
/// whole track into single-question rows and lets the student filter them by
/// challenge type and difficulty. The two filters live here because nothing
/// outside this tab reads them.
class LevelsBank extends StatefulWidget {
  const LevelsBank({super.key, required this.track});

  final DevTrekTrack track;

  @override
  State<LevelsBank> createState() => _LevelsBankState();
}

class _LevelsBankState extends State<LevelsBank> {
  ModuleDifficulty? _difficulty;
  ChallengeType? _challengeType;

  @override
  void didUpdateWidget(covariant LevelsBank oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track != widget.track) _resetFilters();
  }

  void _resetFilters() => setState(() {
    _difficulty = null;
    _challengeType = null;
  });

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    final palette = desktopPalette(context);
    final services = context.services;
    final course = widget.track.course(services);
    final count = widget.track.moduleCount(services);
    final filtered = _matching(_exercises(course, count, ar));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          ar
              ? 'كل تمارين المسار في مكان واحد — صفِّ حسب النوع أو الصعوبة وابدأ أي تمرين مباشرة.'
              : 'Every exercise in this track — filter by type or difficulty and jump straight in.',
          style: TextStyle(color: palette.subtle, height: 1.5),
        ),
        const SizedBox(height: 16),
        ..._filterGroup<ChallengeType?>(
          palette,
          label: ar ? 'نوع التحدي' : 'CHALLENGE TYPE',
          options: [null, ...ChallengeType.values],
          isSelected: (type) => _challengeType == type,
          chip: (type, selected) => BankFilterChip(
            color: type?.color ?? palette.subtle,
            icon: type?.icon,
            label: type?.label(ar) ?? _allLabel(ar),
            tooltip: type?.description(ar),
            selected: selected,
            onTap: () => setState(() => _challengeType = type),
          ),
        ),
        ..._filterGroup<ModuleDifficulty?>(
          palette,
          label: ar ? 'الصعوبة' : 'DIFFICULTY',
          options: [null, ...ModuleDifficulty.values],
          isSelected: (difficulty) => _difficulty == difficulty,
          chip: (difficulty, selected) => BankFilterChip(
            color: difficulty?.color ?? palette.subtle,
            icon: difficulty?.icon,
            label: difficulty?.label(ar) ?? _allLabel(ar),
            selected: selected,
            onTap: () => setState(() => _difficulty = difficulty),
          ),
        ),
        ..._results(context, filtered, ar, palette),
      ],
    );
  }

  static String _allLabel(bool ar) => ar ? 'الكل' : 'All';

  /// One filter row: its label, then a chip per option. `null` means "all".
  List<Widget> _filterGroup<T>(
    DesktopPalette palette, {
    required String label,
    required List<T> options,
    required bool Function(T) isSelected,
    required Widget Function(T, bool) chip,
  }) {
    return [
      FilterLabel(text: label, color: palette.subtle),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in options) chip(option, isSelected(option)),
        ],
      ),
      const SizedBox(height: 16),
    ];
  }

  List<Exercise> _matching(List<Exercise> all) => [
    for (final exercise in all)
      if ((_difficulty == null || exercise.difficulty == _difficulty) &&
          (_challengeType == null || exercise.type == _challengeType))
        exercise,
  ];

  List<Widget> _results(
    BuildContext context,
    List<Exercise> filtered,
    bool ar,
    DesktopPalette palette,
  ) {
    if (filtered.isEmpty) {
      return [
        Text(
          ar
              ? 'لا توجد تحديات تطابق التصفية.'
              : 'No challenges match these filters.',
        ),
        TextButton(
          onPressed: _resetFilters,
          child: Text(ar ? 'إعادة ضبط التصفية' : 'Reset filters'),
        ),
      ];
    }
    final s = context.s;
    return [
      Text(
        '${filtered.length} '
        '${s.t(filtered.length == 1 ? 'exercise' : 'exercises')}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: palette.subtle,
        ),
      ),
      const SizedBox(height: 10),
      for (final exercise in filtered)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ExerciseRow(exercise: exercise),
        ),
    ];
  }

  /// Flattens the track into bank rows.
  ///
  /// Difficulty comes from a module's position on the path rather than from its
  /// content, so it is derived once per module and shared by every question in it.
  List<Exercise> _exercises(Course? course, int count, bool ar) =>
      course == null
      ? _machineExercises(count, ar)
      : _courseExercises(course, count, ar);

  List<Exercise> _machineExercises(int count, bool ar) {
    final exercises = <Exercise>[];
    for (var i = 0; i < count; i++) {
      final lesson = machineLessons[i];
      // A lesson that drills memory is filed under memory; the rest of its quiz
      // rows are comprehension questions about the same material.
      final type = machineChallengeTypes(lesson).contains(ChallengeType.memory)
          ? ChallengeType.memory
          : ChallengeType.understanding;
      final difficulty = difficultyOfIndex(i, count);
      for (final quiz in lesson.quiz) {
        exercises.add(
          Exercise(
            title: quiz.question(ar),
            sourceTitle: lesson.title(ar),
            type: type,
            difficulty: difficulty,
            courseId: machineCourseId,
            quiz: quiz,
          ),
        );
      }
    }
    return exercises;
  }

  List<Exercise> _courseExercises(Course course, int count, bool ar) {
    final exercises = <Exercise>[];
    for (var i = 0; i < count; i++) {
      final level = course.levels[i];
      final difficulty = difficultyOfIndex(i, count);
      for (final question in level.questions) {
        exercises.add(
          Exercise(
            title: question.promptFor(ar),
            sourceTitle: level.titleFor(ar),
            type: typeOfQuestion(question),
            difficulty: difficulty,
            courseId: course.id,
            question: question,
          ),
        );
      }
    }
    return exercises;
  }
}
