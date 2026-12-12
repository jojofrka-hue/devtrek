import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/achievement.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';

/// Achievement list: an unlock summary followed by a two-column badge grid.
///
/// Each section is its own widget so the page stays a shallow list and the
/// locked/unlocked styling lives in one place ([_BadgeCard]).
class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key});

  /// Trophy gold, kept separate from the theme's `amber` because the badge
  /// tint, progress fill and counter pill are tuned as one palette.
  static const Color _accent = Color(0xFFF5A623);

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final services = context.services;

    return Scaffold(
      backgroundColor: palette.sidebar,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: services.achievements,
          builder: (context, _) {
            final all = services.achievements.all;
            final unlocked = services.achievements.unlocked;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _Header(unlocked: unlocked.length, total: all.length),
                const SizedBox(height: 14),
                _ProgressCard(unlocked: unlocked.length, total: all.length),
                const SizedBox(height: 18),
                _BadgeGrid(badges: all, unlockedIds: unlocked),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Back action, title and the earned/total counter.
class _Header extends StatelessWidget {
  const _Header({required this.unlocked, required this.total});

  final int unlocked;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            context.s.t('achievementsTitle'),
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
        ),
        StatPill(
          icon: Icons.military_tech,
          text: '$unlocked/$total',
          color: AchievementsPage._accent,
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.unlocked, required this.total});

  final int unlocked;
  final int total;

  /// An empty catalogue shows a zero-length bar instead of an undefined ratio.
  double get _ratio => total == 0 ? 0 : unlocked / total;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final s = context.s;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          AchievementsPage._accent.withValues(alpha: 0.15),
          palette.card,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.cardBorder, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$unlocked / $total ${s.t('unlockedCount')}',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _ratio,
              minHeight: 12,
              backgroundColor: palette.track,
              color: AchievementsPage._accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeGrid extends StatelessWidget {
  const _BadgeGrid({required this.badges, required this.unlockedIds});

  final List<Achievement> badges;

  /// A set lookup rather than a per-cell service call: the earned ids are all
  /// known by the time the list rebuilds.
  final Set<String> unlockedIds;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: badges.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.86,
      ),
      itemBuilder: (context, index) {
        final badge = badges[index];
        return _BadgeCard(
          badge: badge,
          isUnlocked: unlockedIds.contains(badge.id),
        );
      },
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge, required this.isUnlocked});

  final Achievement badge;
  final bool isUnlocked;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final s = context.s;
    final accent = AchievementsPage._accent;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isUnlocked
            ? Color.alphaBlend(accent.withValues(alpha: 0.15), palette.card)
            : palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.cardBorder, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            badge.icon,
            style: TextStyle(
              fontSize: 34,
              color: isUnlocked ? null : palette.subtle,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            badge.titleFor(s.isArabic),
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: isUnlocked
                  ? Theme.of(context).colorScheme.onSurface
                  : palette.subtle,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Text(
              badge.descriptionFor(s.isArabic),
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: palette.subtle,
              ),
            ),
          ),
          Row(
            children: [
              Icon(
                isUnlocked ? Icons.check_circle : Icons.lock_outline,
                size: 15,
                color: isUnlocked ? green : palette.subtle,
              ),
              const SizedBox(width: 4),
              Text(
                isUnlocked ? s.t('unlockedCount') : s.t('lockedLabel'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: isUnlocked ? green : palette.subtle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
