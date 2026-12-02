import 'package:coding_quest/playground/code_runner.dart';
import 'package:coding_quest/playground/playground_page.dart';
import 'package:coding_quest/services/app_services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

class _RecordingRunner extends CodeRunner {
  _RecordingRunner() : super(pythonCandidates: [], cCandidates: []);

  final List<PlayLanguage> calls = [];
  String lastSource = '';

  @override
  Future<void> detect() async {}

  @override
  Future<RunOutcome> run(
    PlayLanguage language,
    String source, {
    String input = '',
  }) async {
    calls.add(language);
    lastSource = source;
    return const RunOutcome(
      stdout: 'Hello, DevTrek!\n',
      exitCode: 0,
      elapsed: Duration(milliseconds: 12),
    );
  }
}

void main() {
  late AppServices services;
  late _RecordingRunner runner;

  setUp(() async {
    services = await installServices();
    runner = _RecordingRunner();
  });

  Future<void> pumpPage(WidgetTester tester) => pumpApp(
    tester,
    services,
    PlaygroundPage(runner: runner),
    size: tallViewport,
  );

  testWidgets('RUN sends the C editor source and renders its output', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.tap(find.text('RUN'));
    await tester.pumpAndSettle();

    expect(runner.calls, [PlayLanguage.c]);
    expect(runner.lastSource, contains('printf("Hello, DevTrek!'));
    expect(find.textContaining('Hello, DevTrek!\n'), findsOneWidget);
    expect(find.textContaining('exit code: 0'), findsOneWidget);
  });

  testWidgets('RUN after switching language sends Python source', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.tap(find.text('Python'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RUN'));
    await tester.pumpAndSettle();

    expect(runner.calls, [PlayLanguage.python]);
    expect(runner.lastSource, contains('print("Hello, DevTrek!")'));
    expect(find.textContaining('Hello, DevTrek!\n'), findsOneWidget);
    expect(find.textContaining('exit code: 0'), findsOneWidget);
  });
}
