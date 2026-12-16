import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../models/achievement.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';
import 'challenge_widgets.dart';

/// Refusal screen for a guided stage opened out of order: the earlier levels
/// have not all earned a star yet.
class ChallengeLockedView extends StatelessWidget {
  const ChallengeLockedView({super.key, required this.ar});

  final bool ar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'مستوى مقفل' : 'Locked level')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            ar
                ? 'اجتز المستويات السابقة أولاً.'
                : 'Pass the earlier levels first.',
          ),
        ),
      ),
    );
  }
}

/// The end-of-run summary: the trophy/broken-heart verdict, stars, XP and hearts,
/// any badges this run unlocked, and the replay/next/back actions.
class ChallengeResultView extends StatelessWidget {
  const ChallengeResultView({
    super.key,
    required this.stars,
    required this.correct,
    required this.gradedTotal,
    required this.awardedXp,
    required this.hearts,
    required this.badges,
    required this.hasNext,
    required this.onNextLevel,
    required this.onRestart,
  });

  final int stars;
  final int correct;
  final int gradedTotal;
  final int awardedXp;
  final int hearts;
  final List<Achievement> badges;
  final bool hasNext;
  final VoidCallback onNextLevel;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ..._headline(context, s),
              ..._stats(s),
              ..._actions(context),
            ],
          ),
        ),
      ),
    );
  }

  /// Trophy or broken heart, the run verdict and the raw accuracy.
  List<Widget> _headline(BuildContext context, AppStrings s) {
    final won = stars > 0;
    return [
      Icon(
        won ? Icons.emoji_events_rounded : Icons.heart_broken_rounded,
        size: 84,
        color: won ? amber : red,
      ),
      const SizedBox(height: 10),
      Text(
        _resultTitle(s, won),
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      starRow(stars, size: 42),
      const SizedBox(height: 12),
      Text(
        '${s.t('scoreLabel')}: $correct / $gradedTotal',
        style: TextStyle(fontSize: 18, color: desktopPalette(context).subtle),
      ),
      const SizedBox(height: 20),
    ];
  }

  /// Three stars means the stage is mastered; a starless run only differs by
  /// whether the hearts ran out or the accuracy simply fell short.
  String _resultTitle(AppStrings s, bool won) {
    if (won) return s.t('levelComplete');
    if (hearts <= 0) return s.t('outOfHearts');
    return s.isArabic
        ? 'حاول مجدداً لاجتياز المستوى'
        : 'Try again to pass this level';
  }

  List<Widget> _stats(AppStrings s) => [
    Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ResultStatCard(
          label: s.t('xpEarned'),
          value: '$awardedXp',
          color: amber,
        ),
        const SizedBox(width: 14),
        ResultStatCard(label: s.t('hearts'), value: '$hearts', color: red),
      ],
    ),
    if (badges.isNotEmpty) ...[
      const SizedBox(height: 18),
      BadgeShelf(
        badges: badges,
        newBadgeLabel: s.t('newBadge'),
        titleFor: (badge) => badge.titleFor(s.isArabic),
      ),
    ],
    const SizedBox(height: 24),
  ];

  List<Widget> _actions(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    return [
      if (hasNext) ...[
        ResultActionButton(
          label: s.t('nextLevel'),
          icon: Icons.arrow_forward_rounded,
          color: green,
          onPressed: onNextLevel,
        ),
        const SizedBox(height: 10),
      ],
      ResultActionButton(
        label: s.t('practiceAgain'),
        icon: Icons.refresh_rounded,
        color: palette.cardBorder,
        onPressed: onRestart,
      ),
      const SizedBox(height: 10),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(
          s.t('backToLevels'),
          style: TextStyle(fontWeight: FontWeight.bold, color: palette.subtle),
        ),
      ),
    ];
  }
}
