import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/achievement.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';
import '../widgets/confetti.dart';

/// The end-of-run summary: win/lose headline, stars, XP and hearts, any badges
/// this run unlocked, and the follow-up actions. Confetti fires only on a won,
/// starred clear.
class LessonResultView extends StatelessWidget {
  const LessonResultView({
    super.key,
    required this.hearts,
    required this.stars,
    required this.correct,
    required this.total,
    required this.awardedXp,
    required this.badges,
    required this.confettiTrigger,
    required this.hasNext,
    required this.onNextLevel,
    required this.onRestart,
  });

  final int hearts;
  final int stars;
  final int correct;
  final int total;
  final int awardedXp;
  final List<Achievement> badges;
  final int confettiTrigger;
  final bool hasNext;
  final VoidCallback onNextLevel;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final won = hearts > 0;
    return Stack(
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _headline(context, won),
                  const SizedBox(height: 20),
                  _stats(context),
                  if (badges.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _badgeShelf(context),
                  ],
                  const SizedBox(height: 24),
                  ..._actions(context),
                ],
              ),
            ),
          ),
        ),
        if (won && stars > 0)
          Positioned.fill(child: ConfettiOverlay(trigger: confettiTrigger)),
      ],
    );
  }

  Widget _headline(BuildContext context, bool won) {
    final s = context.s;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          won ? Icons.emoji_events : Icons.heart_broken,
          size: 84,
          color: won ? Colors.amber : red,
        ),
        const SizedBox(height: 10),
        Text(
          won ? s.t('levelComplete') : s.t('outOfHearts'),
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        starRow(stars, size: 42),
        const SizedBox(height: 10),
        Text(
          '${s.t('scoreLabel')}: $correct / $total',
          style: const TextStyle(fontSize: 19),
        ),
        if (!won)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              s.t('tryAgainHint'),
              style: TextStyle(color: desktopPalette(context).subtle),
            ),
          ),
      ],
    );
  }

  Widget _stats(BuildContext context) {
    final s = context.s;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _statCard(
              context,
              s.t('xpEarned'),
              '$awardedXp',
              Colors.amber.shade800,
            ),
            const SizedBox(width: 14),
            _statCard(context, s.t('hearts'), '$hearts', red),
          ],
        ),
        if (awardedXp == 0) ...[
          const SizedBox(height: 12),
          Text(
            s.t('practiceXpNote'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: desktopPalette(context).subtle,
            ),
          ),
        ],
      ],
    );
  }

  /// Only badges unlocked by this run appear: the ledger of previously held
  /// badges is diffed in the page, so a repeat clear shows an empty shelf.
  Widget _badgeShelf(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    alignment: WrapAlignment.center,
    children: [for (final badge in badges) _badgeChip(context, badge)],
  );

  Widget _badgeChip(BuildContext context, Achievement badge) {
    final s = context.s;
    final palette = desktopPalette(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Color.alphaBlend(amber.withValues(alpha: 0.15), palette.card),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade600),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(badge.icon),
          const SizedBox(width: 6),
          Text(
            '${s.t('newBadge')}: ${badge.titleFor(s.isArabic)}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  List<Widget> _actions(BuildContext context) {
    final s = context.s;
    return [
      if (hasNext) ...[
        BigButton(
          label: s.t('nextLevel'),
          icon: Icons.arrow_forward_rounded,
          onPressed: onNextLevel,
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: onRestart,
            child: Text(
              s.t('practiceAgain'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ] else
        BigButton(label: s.t('practiceAgain'), onPressed: onRestart),
      const SizedBox(height: 10),
      SizedBox(
        width: double.infinity,
        height: 48,
        child: TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            s.t('backToLevels'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    ];
  }

  Widget _statCard(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    return Container(
      width: 128,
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
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
