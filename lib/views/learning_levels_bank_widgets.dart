import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../machine_structure/machine_lessons.dart';
import '../models/question.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'exercise_view.dart';
import 'fx.dart';

/// One practice item flattened out of its level, so the bank can list and
/// filter exercises instead of repeating the guided level cards.
class Exercise {
  const Exercise({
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

/// A single tappable row in the levels bank that opens its exercise directly.
class ExerciseRow extends StatelessWidget {
  const ExerciseRow({super.key, required this.exercise});

  final Exercise exercise;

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

class FilterLabel extends StatelessWidget {
  const FilterLabel({super.key, required this.text, required this.color});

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
class BankFilterChip extends StatelessWidget {
  const BankFilterChip({
    super.key,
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
