import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../screens/bug_hunt_page.dart';
import '../services/app_services.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'desktop_theme.dart';
import 'desktop_widgets.dart';
import 'devtrek_track.dart';

/// The greeting row: brand, the localized welcome with the learner's name, the
/// rank chip and the settings shortcut.
class Greeting extends StatelessWidget {
  const Greeting({
    super.key,
    required this.services,
    required this.onOpenSettings,
  });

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

/// The three headline counters: total XP, current streak and total stars.
class ProgressPills extends StatelessWidget {
  const ProgressPills({super.key, required this.services});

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

/// The two lab tools: the playground and the bug hunt catalogue.
class ToolsSection extends StatelessWidget {
  const ToolsSection({super.key, required this.onOpenPlayground});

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
