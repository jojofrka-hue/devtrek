import 'package:coding_quest/data/course_repository.dart';
import 'package:coding_quest/models/question.dart';
import 'package:coding_quest/services/app_services.dart';
import 'package:coding_quest/views/devtrek_onboarding.dart';
import 'package:coding_quest/views/exercise_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

CourseRepository _tracksRepository() => shortRepository([
  shortCourse('c', 'C Foundations', [
    shortLevel('c-1', 'Basics of C', [
      shortQuestion('c-1-1', type: QType.choice),
      shortQuestion('c-1-2', type: QType.choice),
      shortQuestion('c-1-3', type: QType.order),
    ]),
    shortLevel('c-2', 'Pointers Deep Dive', [
      shortQuestion('c-2-1', type: QType.match),
    ]),
    shortLevel('c-3', 'Memory Mastery', [
      shortQuestion('c-3-1', type: QType.choice),
    ]),
  ]),
  shortCourse('python', 'Python Foundations', [
    shortLevel('python-1', 'Python Basics', [
      shortQuestion('python-1-1', type: QType.choice),
    ]),
    shortLevel('python-2', 'Python Loops', [
      shortQuestion('python-2-1', type: QType.choice),
    ]),
    shortLevel('python-3', 'Python Functions', [
      shortQuestion('python-3-1', type: QType.choice),
    ]),
  ]),
]);

/// The three difficulty chips shown on guided level titles, bilingual.
const _difficulties = [
  (en: 'Beginner', ar: 'مبتدئ'),
  (en: 'Intermediate', ar: 'متوسط'),
  (en: 'Advanced', ar: 'متقدم'),
];

/// A C course whose level titles embed the difficulty word, used to prove the
/// guided path shows the level title without a duplicated difficulty chip.
CourseRepository _difficultyRepository() => shortRepository([
  shortCourse('c', 'C Foundations', [
    for (var i = 0; i < _difficulties.length; i++)
      shortLevel('c-${i + 1}', 'Level ${i + 1}: ${_difficulties[i].en}', [
        shortQuestion('c-${i + 1}-1', type: QType.choice),
      ], titleAr: 'المستوى ${i + 1}: ${_difficulties[i].ar}'),
  ]),
]);

/// Asserts each difficulty appears only inside its level title, never as a
/// standalone chip, in the active language.
void _expectDifficultyTitlesAbsent({required bool ar}) {
  for (var i = 0; i < _difficulties.length; i++) {
    final label = ar ? _difficulties[i].ar : _difficulties[i].en;
    final title = ar ? 'المستوى ${i + 1}: $label' : 'Level ${i + 1}: $label';
    expect(find.text(title), findsOneWidget);
    expect(find.text(label), findsNothing);
  }
}

/// Taps the text labelled [label] (first/last match when asked) and settles.
Future<void> _tapLabel(
  WidgetTester tester,
  String label, {
  bool first = false,
  bool last = false,
}) async {
  final finder = first
      ? find.text(label).first
      : last
      ? find.text(label).last
      : find.text(label);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Taps the widget carrying [key] and settles.
Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  late AppServices services;

  setUp(() async {
    services = await installServices(repository: _tracksRepository());
  });

  Future<void> pumpAt(
    WidgetTester tester,
    Widget home, {
    Locale locale = const Locale('en'),
  }) => pumpApp(tester, services, home, locale: locale);

  Future<void> pumpShell(WidgetTester tester) =>
      pumpApp(tester, services, buildShell());

  Future<void> completeOnboarding(String trackId) async {
    await services.profile.completeOnboarding(
      name: 'Kamal',
      experience: '',
      goal: '',
      favoriteCourse: trackId,
      placementScore: -1,
    );
  }

  group('onboarding and track selection', () {
    testWidgets('DevTrek onboarding collects the name and the main track', (
      tester,
    ) async {
      await pumpAt(
        tester,
        ListenableBuilder(
          listenable: services.profile,
          builder: (context, _) => services.profile.onboarded
              ? buildShell()
              : const DevTrekOnboarding(),
        ),
      );

      expect(find.text('DevTrek'), findsOneWidget);
      expect(find.text('Start your journey'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );

      await tester.enterText(find.byType(TextField), 'Sara');
      await tester.pump();
      await _tapLabel(tester, 'Python');
      await _tapLabel(tester, 'Start your journey');

      expect(services.profile.onboarded, isTrue);
      expect(services.profile.name, 'Sara');
      expect(services.profile.favoriteCourse, 'python');
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('YOUR TRACK'), findsOneWidget);
      expect(find.text('Python'), findsWidgets);
    });

    testWidgets('Settings is the only place that switches tracks', (
      tester,
    ) async {
      await completeOnboarding('c');
      await pumpShell(tester);

      expect(find.text('Python'), findsNothing);
      expect(services.profile.favoriteCourse, 'c');

      await _tapLabel(tester, 'Settings');
      await _tapKey(tester, 'settings-track');
      await _tapLabel(tester, 'Python', last: true);

      expect(services.profile.favoriteCourse, 'python');
      await _tapLabel(tester, 'Learning');
      expect(find.text('Python Basics'), findsOneWidget);
      expect(find.text('Basics of C'), findsNothing);
    });
  });

  group('guided path, levels bank and machine track', () {
    testWidgets('guided path shows locked sequence with Bloom chips', (
      tester,
    ) async {
      await completeOnboarding('c');
      await pumpShell(tester);

      await _tapLabel(tester, 'Learning');

      expect(find.text('Guided Path'), findsOneWidget);
      expect(find.text('Levels Bank'), findsOneWidget);
      expect(find.text('Basics of C'), findsOneWidget);
      expect(find.text('Pointers Deep Dive'), findsOneWidget);
      expect(find.text('Memory Mastery'), findsOneWidget);
      expect(find.byIcon(Icons.lock_rounded), findsNWidgets(2));
      expect(find.text('Understanding 2'), findsOneWidget);
      expect(find.text('Creation 1'), findsOneWidget);
      expect(find.text('Application 1'), findsOneWidget);
    });

    for (final locale in const [Locale('en'), Locale('ar')]) {
      testWidgets('guided level titles do not repeat difficulty in $locale', (
        tester,
      ) async {
        services = await installServices(repository: _difficultyRepository());
        await completeOnboarding('c');
        await pumpAt(tester, buildShell(), locale: locale);
        final ar = locale.languageCode == 'ar';
        await _tapLabel(tester, ar ? 'التعلم' : 'Learning');

        _expectDifficultyTitlesAbsent(ar: ar);
        expect(find.byIcon(Icons.lock_rounded), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('levels bank filters by difficulty and opens an exercise', (
      tester,
    ) async {
      await completeOnboarding('c');
      await pumpShell(tester);

      await _tapLabel(tester, 'Learning');
      await _tapLabel(tester, 'Levels Bank');

      // Every question of every level is listed, not the three level cards.
      expect(find.text('5 exercises'), findsOneWidget);
      expect(find.text('Pick one'), findsNWidgets(5));
      expect(find.text('Beginner'), findsWidgets);
      expect(find.text('Advanced'), findsWidgets);

      await _tapLabel(tester, 'Advanced', first: true);
      expect(find.text('1 exercise'), findsOneWidget);
      expect(find.text('Pick one'), findsOneWidget);
      expect(find.text('Memory Mastery'), findsOneWidget);
      expect(find.text('Basics of C'), findsNothing);

      await _tapLabel(tester, 'Pick one');
      expect(find.byType(ExerciseView), findsOneWidget);
    });

    testWidgets('machine track lists the architecture lessons', (tester) async {
      await completeOnboarding('machine');
      await pumpShell(tester);

      await _tapLabel(tester, 'Learning');

      expect(find.text('Machine Structure'), findsWidgets);
      expect(find.textContaining('Von Neumann'), findsWidgets);
    });
  });
}
