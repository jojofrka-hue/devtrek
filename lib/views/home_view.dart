import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../machine_structure/machine_lessons.dart';
import '../screens/bug_hunt_page.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'desktop_theme.dart';
import 'desktop_widgets.dart';
import 'devtrek_track.dart';
import 'fx.dart';

/// Desktop dashboard: greeting, headline counters, the active track's progress
/// and the two lab tools.
class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.track,
    required this.onOpenLearning,
    required this.onOpenPlayground,
    required this.onOpenSettings,
  });

  final DevTrekTrack track;
  final VoidCallback onOpenLearning;
  final VoidCallback onOpenPlayground;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final s = context.s;

    return SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          services.progress,
          services.profile,
          services.streak,
          services.review,
          services.settings,
        ]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 32),
          children: [
            _Greeting(services: services, onOpenSettings: onOpenSettings),
            const SizedBox(height: 18),
            _ProgressPills(services: services),
            const SizedBox(height: 22),
            _TrackHero(
              track: track,
              services: services,
              onContinue: onOpenLearning,
            ),
            const SizedBox(height: 16),
            _DailyGoalCard(
              track: track,
              services: services,
              onOpenLearning: onOpenLearning,
            ),
            const SizedBox(height: 28),
            SectionHeading(title: s.t('toolsSections')),
            _ToolsSection(onOpenPlayground: onOpenPlayground),
          ],
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.services, required this.onOpenSettings});

  final AppServices services;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    final rank = s.t('rank_${services.progress.rankIndex}');

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                devTrekBrand,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_welcome(s, services.profile.name)}'
                '  •  ${s.t('rank')}: $rank',
                style: TextStyle(fontSize: 13, color: palette.subtle),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: s.t('settingsTitle'),
          icon: const Icon(Icons.settings_outlined),
          onPressed: onOpenSettings,
        ),
      ],
    );
  }

  /// `{name}` is substituted at render time so each locale can place the
  /// placeholder wherever its sentence needs it.
  static String _welcome(AppStrings s, String name) => name.trim().isEmpty
      ? s.t('welcomeBack')
      : s.t('welcomeName').replaceAll('{name}', name);
}

class _ProgressPills extends StatelessWidget {
  const _ProgressPills({required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    final progress = services.progress;
    final streak = services.streak;
    final palette = desktopPalette(context);

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        StatPill(
          icon: Icons.bolt,
          text: '${progress.totalXp} XP',
          color: amber,
        ),
        StatPill(
          icon: Icons.local_fire_department,
          text: '${streak.current}',
          // A stalled streak goes grey so a stale count cannot read as active.
          color: streak.activeToday ? const Color(0xFFFF7A00) : palette.subtle,
        ),
        StatPill(
          icon: Icons.star_rounded,
          text: '${progress.totalStars}',
          color: const Color(0xFFF5A623),
        ),
      ],
    );
  }
}

class _ToolsSection extends StatelessWidget {
  const _ToolsSection({required this.onOpenPlayground});

  final VoidCallback onOpenPlayground;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.cardBorder, width: 1),
      ),
      child: ResponsiveGrid(
        maxColumns: 2,
        itemExtent: 124 * MediaQuery.textScalerOf(context).scale(1),
        spacing: 16,
        children: [
          ToolCard(
            icon: Icons.terminal_rounded,
            title: s.t('playgroundTitle'),
            subtitle: s.t('playgroundSubtitle'),
            color: green,
            onTap: onOpenPlayground,
          ),
          ToolCard(
            icon: Icons.bug_report_outlined,
            title: s.t('bugHuntTitle'),
            subtitle: s.t('bugHuntSubtitle'),
            color: red,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BugHuntPage()),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackHero extends StatelessWidget {
  const _TrackHero({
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
            _ProgressRow(track: track, services: services),
            const SizedBox(height: 16),
            _ContinueButton(onContinue: onContinue),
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
class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.track, required this.services});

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

class _ContinueButton extends StatelessWidget {
  const _ContinueButton({required this.onContinue});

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
class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({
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
              _SummaryLabel(text: s.t('dailyGoal'), color: palette.subtle),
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
        _SummaryLabel(text: s.t('recentActivity'), color: palette.subtle),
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

class _SummaryLabel extends StatelessWidget {
  const _SummaryLabel({required this.text, required this.color});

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
