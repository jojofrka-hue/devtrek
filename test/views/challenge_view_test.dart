import 'package:coding_quest/machine_structure/machine_lessons.dart';
import 'package:coding_quest/models/course.dart';
import 'package:coding_quest/models/level.dart';
import 'package:coding_quest/models/question.dart';
import 'package:coding_quest/services/app_services.dart';
import 'package:coding_quest/views/challenge_view.dart';
import 'package:coding_quest/widgets/question_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

Level _level(List<Question> questions) =>
    shortLevel('l1', 'Mixed level', questions);

Course _course(Level level) => shortCourse('c', 'C Foundations', [level]);

const MachineLesson _lesson = MachineLesson(
  id: 'test_lesson',
  titleEn: 'Test Lesson',
  titleAr: 'درس اختبار',
  summaryEn: 'summary',
  summaryAr: 'ملخص',
  icon: Icons.memory_rounded,
  sections: [],
  terms: [
    MachineTerm(termEn: 'Bit', termAr: 'بت', defEn: '0 or 1', defAr: '0 أو 1'),
  ],
  quiz: [
    MachineQuiz(
      questionEn: 'Which one?',
      questionAr: 'أي واحد؟',
      optionsEn: ['A', 'B'],
      optionsAr: ['أ', 'ب'],
      correctIndex: 0,
      explanationEn: 'because',
      explanationAr: 'لأن',
    ),
  ],
);

void main() {
  late AppServices services;

  setUp(() async {
    services = await installServices(
      repository: shortRepository([
        _course(_level([shortQuestion('q1')])),
      ]),
    );
  });

  Future<void> pump(WidgetTester tester, Widget home) =>
      pumpApp(tester, services, home);

  testWidgets('course level is split into the three Bloom stages', (
    tester,
  ) async {
    final course = _course(
      _level([
        shortQuestion('q1', type: QType.choice),
        shortQuestion('q2', type: QType.match),
        shortQuestion('q3', type: QType.order),
      ]),
    );
    await pump(tester, ChallengeView(course: course, levelIndex: 0));

    // The explicit stepper labels each stage once.
    expect(find.text('Understanding'), findsOneWidget);
    expect(find.text('Application'), findsOneWidget);
    expect(find.text('Creation'), findsOneWidget);
    // The first stage banner is understanding, and a question is shown.
    expect(
      find.textContaining('Understanding & comprehension'),
      findsOneWidget,
    );
    expect(find.byType(QuestionView), findsOneWidget);
    expect(find.text('CHECK'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsNothing);
  });

  testWidgets(
    'machine lesson flows concepts → quiz → synthesis and completes',
    (tester) async {
      await pump(
        tester,
        const ChallengeView(machineLesson: _lesson, machineIndex: 0),
      );

      // Stage 1: understanding (key concepts), non-graded.
      expect(find.byIcon(Icons.favorite), findsNothing);
      expect(find.text('Key concepts'), findsOneWidget);
      expect(find.text('Bit'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Stage 2: application (quiz), graded.
      expect(find.text('Which one?'), findsOneWidget);
      await tester.tap(find.text('A'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CHECK'));
      await tester.pumpAndSettle();
      expect(find.text('Correct!'), findsOneWidget);
      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();

      // Stage 3: creation (synthesis), non-graded, last step.
      expect(find.text('Synthesize what you learned'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Result: perfect score awards three stars for the machine track.
      expect(find.text('Level complete!'), findsOneWidget);
      expect(services.progress.starsFor('machine', 0), 3);
      expect(services.progress.totalXp, 10);
      expect(find.text('Hearts'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
    },
  );

  testWidgets('hidden challenge counter still enforces the mistake budget', (
    tester,
  ) async {
    final course = _course(
      _level(List.generate(6, (index) => shortQuestion('q$index'))),
    );
    await pump(tester, ChallengeView(course: course, levelIndex: 0));

    for (var attempt = 0; attempt < 5; attempt++) {
      expect(find.byType(QuestionView), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsNothing);
      await tester.tap(find.text('B'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CHECK'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.favorite), findsNothing);
      await tester.tap(find.text('NEXT'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Out of hearts!'), findsOneWidget);
    expect(find.text('Score: 0 / 6'), findsOneWidget);
    expect(find.text('Hearts'), findsOneWidget);
    expect(find.byType(QuestionView), findsNothing);
    expect(services.progress.starsFor('c', 0), 0);
    expect(services.progress.totalXp, 0);
    expect(services.progress.isFirstAttempt('c', 0), isFalse);
    expect(services.review.cardCount, 5);
  });
}
