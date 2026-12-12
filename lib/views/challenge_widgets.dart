import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/achievement.dart';
import '../theme/app_theme.dart';
import 'challenge_step.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'fx.dart';

/// The three Bloom stages shown as an explicit, animated stepper.
class StageStepper extends StatelessWidget {
  const StageStepper({
    super.key,
    required this.current,
    required this.steps,
    required this.stepIndex,
  });

  final BloomStage current;
  final List<ChallengeStep> steps;
  final int stepIndex;

  /// Done/total per stage in a single pass. Counting inside each badge would scan
  /// the whole step list three times per frame, once per stage.
  Map<BloomStage, ({int done, int total})> _tally() {
    final tally = {
      for (final stage in BloomStage.values) stage: (done: 0, total: 0),
    };
    for (var i = 0; i < steps.length; i++) {
      final count = tally[steps[i].stage];
      if (count == null) continue;
      tally[steps[i].stage] = (
        done: count.done + (i < stepIndex ? 1 : 0),
        total: count.total + 1,
      );
    }
    return tally;
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    final palette = desktopPalette(context);
    final tally = _tally();
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        for (final stage in BloomStage.values)
          _stageBadge(stage, tally[stage]!, ar, palette),
      ],
    );
  }

  Widget _stageBadge(
    BloomStage stage,
    ({int done, int total}) count,
    bool ar,
    DesktopPalette palette,
  ) {
    final active = stage == current;
    final value = count.total == 0 ? 1.0 : count.done / count.total;
    return HoverScale(
      hoverScale: 1.03,
      glow: active ? stage.color : null,
      radius: 13,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: active ? stage.color.withValues(alpha: 0.14) : palette.card,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: active ? stage.color : palette.cardBorder,
            width: active ? 2 : 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedRing(
              value: value,
              color: stage.color,
              background: palette.track,
              size: 30,
              stroke: 3.5,
              center: Icon(stage.icon, size: 15, color: stage.color),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  stage.label(ar),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: active ? stage.color : palette.subtle,
                  ),
                ),
                Text(
                  '${count.done}/${count.total}',
                  style: TextStyle(fontSize: 10.5, color: palette.subtle),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One answer of a machine-lesson quiz.
///
/// Before the check only the tapped option is tinted; after it, the correct
/// option turns green and a wrong tap turns red, which is why the answer is
/// revealed even when nothing was selected.
class QuizOptionTile extends StatelessWidget {
  const QuizOptionTile({
    super.key,
    required this.text,
    required this.selected,
    required this.revealed,
    required this.isAnswer,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final bool revealed;
  final bool isAnswer;
  final VoidCallback? onTap;

  static const double _radius = 14;

  ({Color border, Color fill}) _state(DesktopPalette palette) {
    if (revealed) {
      if (isAnswer) return _tinted(palette, green);
      if (selected) return _tinted(palette, red);
      return _plain(palette);
    }
    return selected ? _tinted(palette, blue) : _plain(palette);
  }

  ({Color border, Color fill}) _plain(DesktopPalette palette) =>
      (border: palette.cardBorder, fill: palette.card);

  ({Color border, Color fill}) _tinted(DesktopPalette palette, Color color) => (
    border: color,
    fill: Color.alphaBlend(color.withValues(alpha: 0.15), palette.card),
  );

  @override
  Widget build(BuildContext context) {
    final state = _state(desktopPalette(context));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(_radius),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: state.fill,
            borderRadius: BorderRadius.circular(_radius),
            border: Border.all(color: state.border, width: 2),
          ),
          child: Text(
            text,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

/// A glossary entry from a Structure Machine lesson.
class ConceptCard extends StatelessWidget {
  const ConceptCard({super.key, required this.term, required this.definition});

  final String term;
  final String definition;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: blue.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: blue.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              term,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 3),
            Text(
              definition,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: desktopPalette(context).subtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// XP / hearts figure on the result screen.
class ResultStatCard extends StatelessWidget {
  const ResultStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 130,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: desktopPalette(context).card,
        border: Border.all(color: color, width: 2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-width primary action on the result screen.
class ResultActionButton extends StatelessWidget {
  const ResultActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: HoverScale(
        hoverScale: 1.01,
        glow: color,
        radius: 15,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          onPressed: onPressed,
          icon: Icon(icon, color: Colors.white, size: 20),
          label: Text(
            label,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// Badges unlocked by the run that just ended.
class BadgeShelf extends StatelessWidget {
  const BadgeShelf({
    super.key,
    required this.badges,
    required this.newBadgeLabel,
    required this.titleFor,
  });

  final List<Achievement> badges;
  final String newBadgeLabel;
  final String Function(Achievement badge) titleFor;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [for (final badge in badges) _badgeChip(badge)],
    );
  }

  Widget _badgeChip(Achievement badge) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: amber.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: amber),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(badge.icon),
          const SizedBox(width: 6),
          Text(
            '$newBadgeLabel: ${titleFor(badge)}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
