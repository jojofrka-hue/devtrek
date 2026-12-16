import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../machine_structure/machine_lessons.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'fx.dart';

/// The active track's hero card: a progress ring, the track name and a
/// continue-learning action.
class TrackHero extends StatelessWidget {
  const TrackHero({
    super.key,
    required this.track,
    required this.services,
    required this.onContinue,
  });

  final DevTrekTrack track;
  final AppServices services;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return HoverScale(
      glow: track.color,
      radius: 20,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: _frame(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ProgressRow(track: track, services: services),
            const SizedBox(height: 16),
            ContinueButton(onContinue: onContinue),
          ],
        ),
      ),
    );
  }

  BoxDecoration _frame() => BoxDecoration(
    gradient: LinearGradient(
      colors: [
        track.color.withValues(alpha: 0.18),
        green.withValues(alpha: 0.07),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: track.color.withValues(alpha: 0.4), width: 1.5),
  );
}

/// Ring showing how much of the track is finished, next to its star count.
class ProgressRow extends StatelessWidget {
  const ProgressRow({super.key, required this.track, required this.services});

  final DevTrekTrack track;
  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    final moduleCount = track.moduleCount(services);
    final done = track.completedCount(services);
    final stars = track.starsCount(services);

    return Row(
      children: [
        AnimatedRing(
          value: moduleCount == 0 ? 0 : done / moduleCount,
          color: track.color,
          background: palette.track,
          size: 54,
          stroke: 5,
          center: Icon(track.icon, color: track.color, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('yourTrack'),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: palette.subtle,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.t('track_${track.name}'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                // Three stars are possible per module, which is why the star
                // total is scaled by the module count rather than shown alone.
                '$done/$moduleCount ${s.t('modulesDone')}'
                '  •  $stars/${moduleCount * 3} ${s.t('stars')}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: green,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Primary action that jumps back into the guided learning path.
class ContinueButton extends StatelessWidget {
  const ContinueButton({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      onPressed: onContinue,
      icon: const Icon(Icons.school_rounded, size: 18),
      label: Text(
        context.s.t('continueLearning'),
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// Compact progress summary: today's goal on one side, the most recent
/// activity on the other. Replaces the module grid, which lives in Learning.
class DailyGoalCard extends StatelessWidget {
  const DailyGoalCard({
    super.key,
    required this.track,
    required this.services,
    required this.onOpenLearning,
  });

  final DevTrekTrack track;
  final AppServices services;
  final VoidCallback onOpenLearning;

  /// Below this width the two halves stack: the goal ring plus its two lines and
  /// the recent-activity lines cannot both stay on one row.
  static const double _splitWidth = 560;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpenLearning,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.cardBorder, width: 1.5),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) =>
                constraints.maxWidth < _splitWidth
                ? _stacked(context, palette)
                : _sideBySide(context, palette),
          ),
        ),
      ),
    );
  }

  Widget _stacked(BuildContext context, DesktopPalette palette) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _goalSide(context),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Divider(height: 1, color: palette.cardBorder),
      ),
      _recentSide(context),
    ],
  );

  Widget _sideBySide(BuildContext context, DesktopPalette palette) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(child: _goalSide(context)),
      Container(
        width: 1,
        height: 62,
        margin: const EdgeInsets.symmetric(horizontal: 18),
        color: palette.cardBorder,
      ),
      Expanded(child: _recentSide(context)),
    ],
  );

  Widget _goalSide(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    final reached = services.streak.activeToday;
    final goalColor = reached ? green : amber;

    return Row(
      children: [
        AnimatedRing(
          value: reached ? 1 : 0,
          color: goalColor,
          background: palette.track,
          size: 46,
          stroke: 4,
          center: Icon(
            reached ? Icons.check_rounded : Icons.flag_rounded,
            color: goalColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SummaryLabel(text: s.t('dailyGoal'), color: palette.subtle),
              const SizedBox(height: 4),
              Text(
                reached ? s.t('dailyGoalDone') : s.t('dailyGoalPending'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${services.streak.current} ${s.t('streakDays')}',
                style: TextStyle(fontSize: 11.5, color: goalColor),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _recentSide(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    final due = services.review.dueCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SummaryLabel(text: s.t('recentActivity'), color: palette.subtle),
        const SizedBox(height: 4),
        Text(
          '${s.t('lastCompleted')}: ${_lastTitle(s)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(
              due > 0 ? Icons.replay_rounded : Icons.done_all_rounded,
              size: 15,
              color: due > 0 ? amber : green,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                due > 0 ? '$due ${s.t('reviewDue')}' : s.t('reviewAllDone'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: palette.subtle),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Scans backwards for the newest starred module. Modules come from the
  /// installed course when there is one, otherwise from the built-in machine
  /// lessons, whose indices the track shares with it.
  String _lastTitle(AppStrings s) {
    final ar = s.isArabic;
    final course = track.course(services);
    for (var index = track.moduleCount(services) - 1; index >= 0; index--) {
      if (services.progress.starsFor(track.courseId, index) <= 0) continue;
      return course == null
          ? machineLessons[index].title(ar)
          : course.levels[index].titleFor(ar);
    }
    return s.t('noActivityYet');
  }
}

/// A small uppercase, letter-spaced label used above summary values.
class SummaryLabel extends StatelessWidget {
  const SummaryLabel({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
        color: color,
      ),
    );
  }
}
