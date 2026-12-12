import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../machine_structure/machine_lessons.dart';
import '../models/course.dart';
import '../models/question.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'exercise_view.dart';
import 'fx.dart';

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
          chip: (type, selected) => _FilterChip(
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
          chip: (difficulty, selected) => _FilterChip(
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
      _FilterLabel(text: label, color: palette.subtle),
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

  List<_Exercise> _matching(List<_Exercise> all) => [
    for (final exercise in all)
      if ((_difficulty == null || exercise.difficulty == _difficulty) &&
          (_challengeType == null || exercise.type == _challengeType))
        exercise,
  ];

  List<Widget> _results(
    BuildContext context,
    List<_Exercise> filtered,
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
          child: _ExerciseRow(exercise: exercise),
        ),
    ];
  }

  /// Flattens the track into bank rows.
  ///
  /// Difficulty comes from a module's position on the path rather than from its
  /// content, so it is derived once per module and shared by every question in it.
  List<_Exercise> _exercises(Course? course, int count, bool ar) =>
      course == null
      ? _machineExercises(count, ar)
      : _courseExercises(course, count, ar);

  List<_Exercise> _machineExercises(int count, bool ar) {
    final exercises = <_Exercise>[];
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
          _Exercise(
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

  List<_Exercise> _courseExercises(Course course, int count, bool ar) {
    final exercises = <_Exercise>[];
    for (var i = 0; i < count; i++) {
      final level = course.levels[i];
      final difficulty = difficultyOfIndex(i, count);
      for (final question in level.questions) {
        exercises.add(
          _Exercise(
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

/// One practice item flattened out of its level, so the bank can list and
/// filter exercises instead of repeating the guided level cards.
class _Exercise {
  const _Exercise({
    required this.title,
    required this.sourceTitle,
    required this.type,
    required this.difficulty,
    required this.courseId,
    this.question,
    this.quiz,
  });

  final String title;
  final String sourceTitle;
  final ChallengeType type;
  final ModuleDifficulty difficulty;
  final String courseId;
  final Question? question;
  final MachineQuiz? quiz;
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({required this.exercise});

  final _Exercise exercise;

  void _open(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExerciseView(
          question: exercise.question,
          quiz: exercise.quiz,
          courseId: exercise.courseId,
          sourceTitle: exercise.sourceTitle,
          type: exercise.type,
          difficulty: exercise.difficulty,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final type = exercise.type;
    return HoverScale(
      hoverScale: 1.008,
      glow: type.color,
      radius: 16,
      child: Material(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _open(context),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.cardBorder, width: 1.5),
            ),
            child: Row(
              children: [
                _typeBadge(type),
                const SizedBox(width: 12),
                Expanded(child: _texts(context, palette, type)),
                const SizedBox(width: 8),
                Icon(Icons.play_arrow_rounded, color: type.color, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeBadge(ChallengeType type) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: type.color.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(type.icon, size: 19, color: type.color),
    );
  }

  /// The meta line carries the challenge type, the difficulty and the module the
  /// question came from, so a filtered list still shows where an item belongs.
  Widget _texts(
    BuildContext context,
    DesktopPalette palette,
    ChallengeType type,
  ) {
    final s = context.s;
    final difficulty = exercise.difficulty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          exercise.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              type.label(s.isArabic),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: type.color,
              ),
            ),
            Text(
              difficulty.label(s.isArabic),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: difficulty.color,
              ),
            ),
            Text(
              exercise.sourceTitle,
              style: TextStyle(fontSize: 11, color: palette.subtle),
            ),
          ],
        ),
      ],
    );
  }
}

class _FilterLabel extends StatelessWidget {
  const _FilterLabel({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
        color: color,
      ),
    );
  }
}

/// A selectable filter token. Both filter rows use it; the "all" option simply
/// passes no icon and no tooltip, which is how it reads as a reset rather than
/// as a value.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.tooltip,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final String? tooltip;

  static const double _radius = 11;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final chip = HoverScale(
      hoverScale: 1.05,
      glow: color,
      radius: _radius,
      child: InkWell(
        borderRadius: BorderRadius.circular(_radius),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.16) : palette.card,
            borderRadius: BorderRadius.circular(_radius),
            border: Border.all(
              color: selected ? color : palette.cardBorder,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: selected ? color : palette.subtle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? chip : Tooltip(message: tooltip!, child: chip);
  }
}
