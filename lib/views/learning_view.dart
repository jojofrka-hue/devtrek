import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../machine_structure/machine_lessons.dart';
import '../models/course.dart';
import '../services/app_services.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'fx.dart';
import 'learning_levels_bank.dart';
import 'learning_widgets.dart';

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
                NoticeCard(
                  icon: Icons.folder_open_rounded,
                  message: ar
                      ? 'لا توجد وحدات في هذا المسار بعد.'
                      : 'This track has no modules yet.',
                  padding: 24,
                )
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
          TabPill(
            icon: entries[i].icon,
            label: entries[i].label,
            selected: _tab == i,
            onTap: () => setState(() => _tab = i),
          ),
        ],
      ],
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
              ? MachineModuleCard(lesson: machineLessons[i], index: i)
              : CourseModuleCard(course: course, index: i),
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
