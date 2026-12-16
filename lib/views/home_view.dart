import 'package:flutter/material.dart';

import '../app_scope.dart';
import 'desktop_widgets.dart';
import 'devtrek_track.dart';
import 'home_track_cards.dart';
import 'home_widgets.dart';

/// Desktop dashboard: greeting, headline counters, the active track's progress
/// and the two lab tools. The section widgets live in home_widgets (chrome) and
/// home_track_cards (track hero and daily goal).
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
            Greeting(services: services, onOpenSettings: onOpenSettings),
            const SizedBox(height: 18),
            ProgressPills(services: services),
            const SizedBox(height: 22),
            TrackHero(
              track: track,
              services: services,
              onContinue: onOpenLearning,
            ),
            const SizedBox(height: 16),
            DailyGoalCard(
              track: track,
              services: services,
              onOpenLearning: onOpenLearning,
            ),
            const SizedBox(height: 28),
            SectionHeading(title: s.t('toolsSections')),
            ToolsSection(onOpenPlayground: onOpenPlayground),
          ],
        ),
      ),
    );
  }
}
