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
      await tester.tap(find.text('Python'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start your journey'));
      await tester.pumpAndSettle();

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

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('settings-track')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Python').last);
      await tester.pumpAndSettle();

      expect(services.profile.favoriteCourse, 'python');
      await tester.tap(find.text('Learning'));
      await tester.pumpAndSettle();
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

      await tester.tap(find.text('Learning'));
      await tester.pumpAndSettle();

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
        const difficulties = [
          (en: 'Beginner', ar: 'مبتدئ'),
          (en: 'Intermediate', ar: 'متوسط'),
          (en: 'Advanced', ar: 'متقدم'),
        ];
        services = await installServices(
          repository: shortRepository([
            shortCourse('c', 'C Foundations', [
              for (var i = 0; i < difficulties.length; i++)
                shortLevel(
                  'c-${i + 1}',
                  'Level ${i + 1}: ${difficulties[i].en}',
                  [shortQuestion('c-${i + 1}-1', type: QType.choice)],
                  titleAr: 'المستوى ${i + 1}: ${difficulties[i].ar}',
                ),
            ]),
          ]),
        );
        await completeOnboarding('c');
        await pumpAt(tester, buildShell(), locale: locale);
        final ar = locale.languageCode == 'ar';
        await tester.tap(find.text(ar ? 'التعلم' : 'Learning'));
        await tester.pumpAndSettle();

        for (var i = 0; i < difficulties.length; i++) {
          final label = ar ? difficulties[i].ar : difficulties[i].en;
          final title = ar
              ? 'المستوى ${i + 1}: $label'
              : 'Level ${i + 1}: $label';
          expect(find.text(title), findsOneWidget);
          expect(find.text(label), findsNothing);
        }
        expect(find.byIcon(Icons.lock_rounded), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('levels bank filters by difficulty and opens an exercise', (
      tester,
    ) async {
      await completeOnboarding('c');
      await pumpShell(tester);

      await tester.tap(find.text('Learning'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Levels Bank'));
      await tester.pumpAndSettle();

      // Every question of every level is listed, not the three level cards.
      expect(find.text('5 exercises'), findsOneWidget);
      expect(find.text('Pick one'), findsNWidgets(5));
      expect(find.text('Beginner'), findsWidgets);
      expect(find.text('Advanced'), findsWidgets);

      await tester.tap(find.text('Advanced').first);
      await tester.pumpAndSettle();
      expect(find.text('1 exercise'), findsOneWidget);
      expect(find.text('Pick one'), findsOneWidget);
      expect(find.text('Memory Mastery'), findsOneWidget);
      expect(find.text('Basics of C'), findsNothing);

      await tester.tap(find.text('Pick one'));
      await tester.pumpAndSettle();
      expect(find.byType(ExerciseView), findsOneWidget);
    });

    testWidgets('machine track lists the architecture lessons', (tester) async {
      await completeOnboarding('machine');
      await pumpShell(tester);

      await tester.tap(find.text('Learning'));
      await tester.pumpAndSettle();

      expect(find.text('Machine Structure'), findsWidgets);
      expect(find.textContaining('Von Neumann'), findsWidgets);
    });
  });
}
