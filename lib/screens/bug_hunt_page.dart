import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../models/bug_task.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';
import 'bug_hunt_detail_page.dart';

/// Catalogue of debugging challenges: one card per task, tinted once the
/// checker has accepted a fix for it.
class BugHuntPage extends StatelessWidget {
  const BugHuntPage({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final services = context.services;
    final s = context.s;

    return Scaffold(
      backgroundColor: palette.sidebar,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: services.bugHunt,
          builder: (context, _) {
            final tasks = services.repository.bugTasks;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        s.t('bugHuntTitle'),
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    StatPill(
                      icon: Icons.bug_report,
                      text: '${services.bugHunt.solvedCount}/${tasks.length}',
                      color: red,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  s.t('bugHuntSubtitle'),
                  style: TextStyle(color: palette.subtle, height: 1.4),
                ),
                const SizedBox(height: 18),
                for (final task in tasks) _taskCard(context, s, task),
              ],
            );
          },
        ),
      ),
    );
  }

  /// One row of the catalogue. A solved task swaps its bug glyph for a check and
  /// tints the whole card, so progress is readable without opening anything.
  Widget _taskCard(BuildContext context, AppStrings s, BugTask task) {
    final palette = desktopPalette(context);
    final solved = context.services.bugHunt.isSolved(task.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => BugHuntDetailPage(task: task)),
        ),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: palette.cardBorder, width: 2),
            color: solved
                ? Color.alphaBlend(green.withValues(alpha: 0.15), palette.card)
                : palette.card,
          ),
          child: Row(
            children: [
              _taskBadge(solved, palette),
              const SizedBox(width: 14),
              Expanded(child: _taskTitles(s, task, palette)),
              if (solved)
                Text(
                  s.t('solved'),
                  style: const TextStyle(
                    color: green,
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
              Icon(Icons.chevron_right, color: palette.subtle),
            ],
          ),
        ),
      ),
    );
  }

  Widget _taskBadge(bool solved, DesktopPalette palette) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: solved
            ? green
            : Color.alphaBlend(red.withValues(alpha: 0.15), palette.card),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        solved ? Icons.check_rounded : Icons.code_rounded,
        color: solved ? Colors.white : red,
      ),
    );
  }

  Widget _taskTitles(AppStrings s, BugTask task, DesktopPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          task.titleFor(s.isArabic),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          task.language.toUpperCase(),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
            color: palette.subtle,
          ),
        ),
      ],
    );
  }
}
