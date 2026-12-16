import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../models/course.dart';
import '../models/level.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';
import '../widgets/course_visuals.dart';
import '../widgets/mascot.dart';

/// A close affordance shared by every lesson screen; it pops the route, so it
/// needs no callback.
class LessonCloseButton extends StatelessWidget {
  const LessonCloseButton({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return IconButton(
      tooltip: s.isArabic ? 'إغلاق' : 'Close',
      icon: Icon(Icons.close, color: desktopPalette(context).subtle),
      onPressed: () => Navigator.pop(context),
    );
  }
}

/// The pre-level briefing card: the level intro prose, the mascot nudge and the
/// list of key points, capped at the level's own content.
class LessonIntroView extends StatelessWidget {
  const LessonIntroView({
    super.key,
    required this.course,
    required this.level,
    required this.onStart,
  });

  final Course course;
  final Level level;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 0),
              child: Row(
                children: [
                  const LessonCloseButton(),
                  const Spacer(),
                  TextButton(
                    onPressed: onStart,
                    child: Text(s.t('levelIntroSkip')),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _heading(s),
                    const SizedBox(height: 24),
                    Text(
                      s.t('beforeStart'),
                      style: const TextStyle(
                        color: blue,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      level.introFor(s.isArabic),
                      style: const TextStyle(fontSize: 17, height: 1.55),
                    ),
                    const SizedBox(height: 22),
                    Mascot(
                      mood: 'idle',
                      message: s.isArabic
                          ? 'رتّب أفكارك، ثم ابدأ التمارين. لا تقلق من الأخطاء، سنشرحها لك.'
                          : "Read the key ideas, then start. Mistakes are fine — I'll explain them.",
                    ),
                    const SizedBox(height: 22),
                    Text(
                      s.t('keyPoints'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final point in level.keyPointsFor(s.isArabic))
                      _keyPoint(point),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: BigButton(
                label: s.t('startLevel'),
                icon: Icons.play_arrow_rounded,
                onPressed: onStart,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(AppStrings s) {
    final accent = courseColor(course);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(courseIcon(course.iconKey), color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            level.titleFor(s.isArabic),
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _keyPoint(String point) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle, color: green, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            point,
            style: const TextStyle(fontSize: 15.5, height: 1.4),
          ),
        ),
      ],
    ),
  );
}
