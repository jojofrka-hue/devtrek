import 'package:coding_quest/data/course_repository.dart';
import 'package:coding_quest/models/question.dart';
import 'package:coding_quest/services/app_services.dart';
import 'package:coding_quest/views/exercise_view.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

const _conceptPrompt = 'Name the concept';
const _bugPrompt = 'Find the bug in this code.';
const _memoryPrompt = 'Trace the value in memory';
const _creationPrompt = 'Order the build steps';

CourseRepository _repository() => shortRepository([
  shortCourse('c', 'C Foundations', [
    shortLevel('c-1', 'Concepts Level', [
      shortQuestion('c-1-1', prompt: _conceptPrompt),
      shortQuestion('c-1-2', prompt: 'Second concept question'),
    ]),
    shortLevel('c-2', 'Bug Fix Level', [
      shortQuestion('c-2-1', prompt: _bugPrompt),
    ]),
    shortLevel('c-3', 'Memory Level', [
      shortQuestion('c-3-1', topic: 'memory', prompt: _memoryPrompt),
    ]),
    shortLevel('c-4', 'Creation Level', [
      shortQuestion('c-4-1', type: QType.order, prompt: _creationPrompt),
    ]),
  ]),
]);

/// Taps the first (or only) widget labelled [label] and lets the frame settle,
/// the shared step for driving the Levels Bank filter chips.
Future<void> _tapLabel(
  WidgetTester tester,
  String label, {
  bool first = false,
}) async {
  await tester.tap(first ? find.text(label).first : find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  late AppServices services;

  setUp(() async {
    services = await installServices(repository: _repository());
    await onboard(services);
  });

  Future<void> pumpShell(WidgetTester tester) async {
    await pumpApp(tester, services, buildShell());
    await tester.tap(find.text('Learning'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Levels Bank'));
    await tester.pumpAndSettle();
  }

  testWidgets('bank lists individual exercises, not level cards', (
    tester,
  ) async {
    await pumpShell(tester);

    expect(find.text('CHALLENGE TYPE'), findsOneWidget);
    expect(find.text('DIFFICULTY'), findsOneWidget);
    expect(find.text('Understanding'), findsWidgets);
    expect(find.text('Fix the Code'), findsWidgets);
    expect(find.text('Memory Trace'), findsWidgets);
    expect(find.text('Creation'), findsWidgets);

    // Five questions across four levels, each on its own row.
    expect(find.text('5 exercises'), findsOneWidget);
    expect(find.text(_conceptPrompt), findsOneWidget);
    expect(find.text('Second concept question'), findsOneWidget);
    expect(find.text(_bugPrompt), findsOneWidget);
    expect(find.text(_memoryPrompt), findsOneWidget);
    expect(find.text(_creationPrompt), findsOneWidget);
    // The source level is shown as context, never as a card title.
    expect(find.text('Concepts Level'), findsNWidgets(2));
  });

  testWidgets('filtering by Fix the Code keeps only the bug exercise', (
    tester,
  ) async {
    await pumpShell(tester);

    await _tapLabel(tester, 'Fix the Code', first: true);

    expect(find.text('1 exercise'), findsOneWidget);
    expect(find.text(_bugPrompt), findsOneWidget);
    expect(find.text(_conceptPrompt), findsNothing);
    expect(find.text(_memoryPrompt), findsNothing);
    expect(find.text(_creationPrompt), findsNothing);
  });

  testWidgets('filtering by Memory Trace keeps only the memory exercise', (
    tester,
  ) async {
    await pumpShell(tester);

    await _tapLabel(tester, 'Memory Trace', first: true);

    expect(find.text(_memoryPrompt), findsOneWidget);
    expect(find.text(_conceptPrompt), findsNothing);
    expect(find.text(_bugPrompt), findsNothing);
  });

  testWidgets('filtering by Creation keeps only the ordering exercise', (
    tester,
  ) async {
    await pumpShell(tester);

    await _tapLabel(tester, 'Creation', first: true);

    expect(find.text(_creationPrompt), findsOneWidget);
    expect(find.text(_conceptPrompt), findsNothing);
    expect(find.text(_memoryPrompt), findsNothing);
  });

  testWidgets('difficulty and type filters combine, and reset restores all', (
    tester,
  ) async {
    await pumpShell(tester);

    // Only the creation exercise is Advanced, so this pair matches nothing.
    await _tapLabel(tester, 'Advanced', first: true);
    expect(find.text(_creationPrompt), findsOneWidget);
    expect(find.text(_conceptPrompt), findsNothing);

    await _tapLabel(tester, 'Understanding', first: true);
    expect(find.text('No challenges match these filters.'), findsOneWidget);

    await _tapLabel(tester, 'Reset filters');
    expect(find.text('5 exercises'), findsOneWidget);
  });

  testWidgets('an exercise opens directly and a wrong answer queues review', (
    tester,
  ) async {
    await pumpShell(tester);

    await _tapLabel(tester, _conceptPrompt);
    expect(find.byType(ExerciseView), findsOneWidget);
    expect(find.text('Concepts Level'), findsOneWidget);

    await _tapLabel(tester, 'B');
    await _tapLabel(tester, 'CHECK');

    expect(find.text('Correct answer:'), findsOneWidget);
    expect(services.review.dueCount, 1);
    // Single drills never pay XP or stars; those stay with full levels.
    expect(services.progress.totalXp, 0);
    expect(services.progress.totalStars, 0);
  });
}
