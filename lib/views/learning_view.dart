import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../machine_structure/machine_lessons.dart';
import '../models/course.dart';
import '../models/level.dart';
import '../services/app_services.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'challenge_view.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'fx.dart';
import 'learning_levels_bank.dart';

class LearningView extends StatefulWidget {
  const LearningView({super.key, required this.track});

  final DevTrekTrack track;

  @override
  State<LearningView> createState() => _LearningViewState();
}

class _LearningViewState extends State<LearningView> {
  int _tab = 0;

  // Celebration trigger: fires the confetti burst the first time XP or
  // stars grow after the view is alive (e.g. returning from a lesson).
  ProgressService? _progress;
  int? _lastXp;
  int? _lastStars;
  bool _celebrating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final progress = context.services.progress;
    if (!identical(progress, _progress)) {
      _progress?.removeListener(_onProgress);
      _progress = progress;
      progress.addListener(_onProgress);
      _lastXp = progress.totalXp;
      _lastStars = progress.totalStars;
    }
  }

  void _onProgress() {
    final progress = _progress;
    if (progress == null) return;
    final xp = progress.totalXp;
    final stars = progress.totalStars;
    final gained =
        (_lastXp != null && xp > _lastXp!) ||
        (_lastStars != null && stars > _lastStars!);
    _lastXp = xp;
    _lastStars = stars;
    if (!gained || _celebrating || !mounted) return;
    _celebrating = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ConfettiBurst.celebrate(context);
      Future.delayed(const Duration(milliseconds: 1800), () {
        if (mounted) setState(() => _celebrating = false);
      });
    });
  }

  @override
  void dispose() {
    _progress?.removeListener(_onProgress);
    super.dispose();
  }

  static const Color _starAmber = Color(0xFFF5A623);

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final ar = context.s.isArabic;
    final palette = desktopPalette(context);
    final track = widget.track;
    final course = track.course(services);
    final moduleCount = track.moduleCount(services);

    return SafeArea(
      child: ListenableBuilder(
        listenable: services.progress,
        builder: (context, _) {
          final done = track.completedCount(services);
          final stars = track.starsCount(services);
          return ListView(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 32),
            children: [
              _trackHeader(track, ar, palette),
              const SizedBox(height: 14),
              _summaryPills(services, moduleCount, done, stars),
              if (moduleCount > 0) ...[
                const SizedBox(height: 16),
                AnimatedBar(
                  value: done / moduleCount,
                  color: green,
                  background: palette.track,
                  height: 8,
                ),
              ],
              const SizedBox(height: 22),
              _tabs(ar),
              const SizedBox(height: 18),
              if (moduleCount == 0)
                _emptyState(ar, palette)
              else if (_tab == 0)
                ..._guidedModules(context, course, moduleCount)
              else
                LevelsBank(track: track),
            ],
          );
        },
      ),
    );
  }

  Widget _trackHeader(DevTrekTrack track, bool ar, DesktopPalette palette) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: track.color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(track.icon, color: track.color, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                track.label(ar),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                track.description(ar),
                style: TextStyle(fontSize: 13, color: palette.subtle),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryPills(
    AppServices services,
    int moduleCount,
    int done,
    int stars,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (moduleCount > 0) ...[
          StatPill(
            icon: Icons.check_circle_outline_rounded,
            text: '$done/$moduleCount',
            color: green,
          ),
          StatPill(
            icon: Icons.star_rounded,
            text: '$stars/${moduleCount * 3}',
            color: _starAmber,
          ),
        ],
        StatPill(
          icon: Icons.bolt,
          text: '${services.progress.totalXp} XP',
          color: amber,
        ),
      ],
    );
  }

  Widget _tabs(bool ar) {
    final entries = [
      (icon: Icons.map_rounded, label: ar ? 'المسار الموجه' : 'Guided Path'),
      (
        icon: Icons.grid_view_rounded,
        label: ar ? 'بنك المستويات' : 'Levels Bank',
      ),
    ];
    return Row(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          _TabPill(
            icon: entries[i].icon,
            label: entries[i].label,
            selected: _tab == i,
            onTap: () => setState(() => _tab = i),
          ),
        ],
      ],
    );
  }

  Widget _emptyState(bool ar, DesktopPalette palette) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.cardBorder, width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.folder_open_rounded, color: palette.subtle),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              ar
                  ? 'لا توجد وحدات في هذا المسار بعد.'
                  : 'This track has no modules yet.',
              style: TextStyle(color: palette.subtle),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _guidedModules(BuildContext context, Course? course, int count) {
    final palette = desktopPalette(context);
    final widgets = <Widget>[
      Text(
        context.s.isArabic
            ? 'اقرأ الشرح ثم افهم وطبّق وابتكر. اجتز كل مستوى لفتح المستوى التالي.'
            : 'Read, understand, apply and create. Pass each level to unlock the next.',
        style: TextStyle(color: palette.subtle, height: 1.5),
      ),
      const SizedBox(height: 16),
    ];
    for (var i = 0; i < count; i++) {
      if (i > 0) widgets.add(_flowConnector(palette));
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: course == null
              ? _MachineModuleCard(lesson: machineLessons[i], index: i)
              : _CourseModuleCard(course: course, index: i),
        ),
      );
    }
    return widgets;
  }

  /// The short vertical line that joins one guided module to the next.
  Widget _flowConnector(DesktopPalette palette) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsetsDirectional.only(start: 36),
      child: Container(width: 2, height: 18, color: palette.cardBorder),
    ),
  );
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Expanded(
      child: HoverScale(
        hoverScale: 1.015,
        glow: selected ? green : null,
        radius: 12,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: selected ? green.withValues(alpha: 0.16) : palette.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? green.withValues(alpha: 0.55)
                    : palette.cardBorder,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: selected ? green : palette.subtle),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: selected ? green : palette.subtle,
                    ),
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

class BloomChips extends StatelessWidget {
  const BloomChips({super.key, required this.counts});

  final Map<BloomStage, int> counts;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final stage in BloomStage.values)
          Tooltip(
            message:
                '${stage.fullLabel(s.isArabic)} — ${stage.description(s.isArabic)}',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: stage.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(stage.icon, size: 13, color: stage.color),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '${stage.label(s.isArabic)} ${counts[stage] ?? 0}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: stage.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Shared shell for a guided-path module card.
///
/// The two card kinds differ only in their leading badge and their detail rows;
/// the locked dimming, the tap target and the chevron are identical, so they are
/// stated once here instead of being restated per track.
class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.locked,
    required this.accent,
    required this.onTap,
    required this.leading,
    required this.details,
  });

  final bool locked;
  final Color accent;
  final VoidCallback? onTap;
  final Widget leading;
  final List<Widget> details;

  static final BorderRadius _radius = BorderRadius.circular(18);

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Opacity(
      opacity: locked ? 0.55 : 1,
      child: HoverScale(
        glow: locked ? null : accent,
        child: Material(
          color: palette.card,
          borderRadius: _radius,
          child: InkWell(
            borderRadius: _radius,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: _radius,
                border: Border.all(color: palette.cardBorder, width: 1.5),
              ),
              child: Row(
                children: [
                  leading,
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: details,
                    ),
                  ),
                  if (!locked) ...[
                    const SizedBox(width: 10),
                    Icon(Icons.chevron_right_rounded, color: palette.subtle),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CourseModuleCard extends StatelessWidget {
  const _CourseModuleCard({required this.course, required this.index});

  final Course course;
  final int index;

  void _open(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ChallengeView(course: course, levelIndex: index, guided: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final palette = desktopPalette(context);
    final level = course.levels[index];
    final stars = services.progress.starsFor(course.id, index);
    final locked = !isGuidedLevelUnlocked(services, course.id, index);
    return _ModuleCard(
      locked: locked,
      accent: green,
      onTap: locked ? null : () => _open(context),
      leading: _ring(palette, stars, locked),
      details: _details(context, palette, level, stars),
    );
  }

  /// The ring doubles as the step number, so a finished level reads as a filled
  /// circle rather than a separate badge.
  Widget _ring(DesktopPalette palette, int stars, bool locked) {
    return AnimatedRing(
      value: stars / 3,
      color: stars > 0 ? green : palette.subtle,
      background: palette.track,
      size: 44,
      stroke: 4,
      center: locked
          ? Icon(Icons.lock_rounded, size: 18, color: palette.subtle)
          : Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: stars > 0 ? green : palette.subtle,
              ),
            ),
    );
  }

  List<Widget> _details(
    BuildContext context,
    DesktopPalette palette,
    Level level,
    int stars,
  ) {
    final s = context.s;
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              level.titleFor(s.isArabic),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          starRow(stars, size: 16),
        ],
      ),
      const SizedBox(height: 3),
      Text(
        level.subtitleFor(s.isArabic),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: palette.subtle),
      ),
      const SizedBox(height: 8),
      AnimatedBar(
        value: stars / 3,
        color: green,
        background: palette.track,
        height: 6,
      ),
      const SizedBox(height: 9),
      BloomChips(counts: bloomCounts(level.questions)),
    ];
  }
}

class _MachineModuleCard extends StatelessWidget {
  const _MachineModuleCard({required this.lesson, required this.index});

  final MachineLesson lesson;
  final int index;

  void _open(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChallengeView(
          machineLesson: lesson,
          machineIndex: index,
          guided: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final palette = desktopPalette(context);
    final stars = services.progress.starsFor(machineCourseId, index);
    final locked = !isGuidedLevelUnlocked(services, machineCourseId, index);
    return _ModuleCard(
      locked: locked,
      accent: blue,
      onTap: locked ? null : () => _open(context),
      leading: _badge(palette, locked),
      details: _details(context, palette, stars),
    );
  }

  Widget _badge(DesktopPalette palette, bool locked) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: blue.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(
        locked ? Icons.lock_rounded : lesson.icon,
        size: 20,
        color: locked ? palette.subtle : blue,
      ),
    );
  }

  List<Widget> _details(
    BuildContext context,
    DesktopPalette palette,
    int stars,
  ) {
    final s = context.s;
    return [
      Row(
        children: [
          Flexible(
            child: Text(
              '${index + 1}. ${lesson.title(s.isArabic)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          if (stars > 0) ...[
            const SizedBox(width: 8),
            starRow(stars, size: 15),
          ],
        ],
      ),
      const SizedBox(height: 3),
      Text(
        lesson.summary(s.isArabic),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12, color: palette.subtle),
      ),
      const SizedBox(height: 9),
      // A machine lesson is fixed-shape: glossary terms for understanding, quiz
      // items for application, and always one open-ended creation task.
      BloomChips(
        counts: {
          BloomStage.understanding: lesson.terms.length,
          BloomStage.application: lesson.quiz.length,
          BloomStage.creation: 1,
        },
      ),
    ];
  }
}
