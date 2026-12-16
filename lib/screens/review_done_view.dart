import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../models/achievement.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';

/// The post-session summary of a review run: the empty-vs-completed headline,
/// the score line, the next-due date and any badges earned, plus the replay and
/// back actions. It is a pure view of the finished run's counters.
class ReviewDoneView extends StatelessWidget {
  const ReviewDoneView({
    super.key,
    required this.startedWithCards,
    required this.correct,
    required this.reviewed,
    required this.badges,
    required this.nextDue,
    required this.onRestart,
  });

  final bool startedWithCards;
  final int correct;
  final int reviewed;
  final List<Achievement> badges;
  final DateTime? nextDue;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            startedWithCards ? Icons.task_alt : Icons.nights_stay,
            size: 82,
            color: startedWithCards ? green : Colors.indigo,
          ),
          const SizedBox(height: 12),
          Text(
            startedWithCards ? s.t('reviewComplete') : s.t('reviewEmpty'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          if (startedWithCards) ..._scoreLine(s),
          if (nextDue != null) ..._nextDueLine(context, s, nextDue!),
          if (badges.isNotEmpty) ..._badgeChips(context, s),
          const SizedBox(height: 22),
          BigButton(label: s.t('reviewAgain'), onPressed: onRestart),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                s.t('back'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _scoreLine(AppStrings s) => [
    const SizedBox(height: 8),
    Text(
      '${s.t('scoreLabel')}: $correct / $reviewed',
      style: const TextStyle(fontSize: 18),
    ),
  ];

  /// Hand-formatted YYYY-MM-DD: the app avoids a date formatter so the locale
  /// cannot reorder a date the user reads as a schedule.
  List<Widget> _nextDueLine(BuildContext context, AppStrings s, DateTime due) {
    final month = due.month.toString().padLeft(2, '0');
    final day = due.day.toString().padLeft(2, '0');
    return [
      const SizedBox(height: 10),
      Text(
        '${s.t('reviewNextDue')}: ${due.year}-$month-$day',
        style: TextStyle(color: desktopPalette(context).subtle),
      ),
    ];
  }

  List<Widget> _badgeChips(BuildContext context, AppStrings s) {
    final palette = desktopPalette(context);
    return [
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final badge in badges)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Color.alphaBlend(
                  amber.withValues(alpha: 0.15),
                  palette.card,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${badge.icon} ${badge.titleFor(s.isArabic)}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    ];
  }
}
