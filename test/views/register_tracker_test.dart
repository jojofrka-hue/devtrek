import 'package:coding_quest/services/app_services.dart';
import 'package:coding_quest/views/desktop_theme.dart';
import 'package:coding_quest/views/register_tracker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  late AppServices services;

  setUp(() async {
    services = await installServices(repository: emptyRepository());
  });

  Future<void> pumpTracker(WidgetTester tester) => pumpApp(
    tester,
    services,
    Theme(
      data: buildDesktopTheme(),
      child: const Scaffold(body: RegisterTracker()),
    ),
  );

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('renders registers, memory, controls and a ready status', (
    tester,
  ) async {
    await pumpTracker(tester);

    expect(find.text('CPU Emulator & Register Tracker'), findsOneWidget);
    expect(find.text('Step'), findsOneWidget);
    expect(find.text('Run'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.textContaining('READY'), findsOneWidget);
    for (final name in ['R0', 'R1', 'R2', 'R3', 'PC']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Press Step to begin'), findsOneWidget);
  });

  testWidgets('a single step executes MOV and logs the effect', (tester) async {
    await pumpTracker(tester);

    await tap(tester, 'Step');

    expect(find.textContaining('R0 = 5'), findsOneWidget);
    expect(find.textContaining('· 1 steps'), findsOneWidget);
  });

  testWidgets('reset clears the machine back to ready', (tester) async {
    await pumpTracker(tester);

    await tap(tester, 'Step');
    await tap(tester, 'Reset');

    expect(find.text('Press Step to begin'), findsOneWidget);
    expect(find.textContaining('READY'), findsOneWidget);
    expect(find.textContaining('· 0 steps'), findsOneWidget);
  });

  testWidgets('an unknown instruction surfaces a parse error', (tester) async {
    await pumpTracker(tester);

    await tester.enterText(find.byType(TextField), 'BOGUS R0');
    await tester.pumpAndSettle();

    expect(find.textContaining('not a known instruction'), findsWidgets);
    expect(find.textContaining('ERROR'), findsOneWidget);
  });

  testWidgets('run animates the arithmetic program to a halt', (tester) async {
    await pumpTracker(tester);

    await tester.tap(find.text('Run'));
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 340));
    }
    await tester.pumpAndSettle();

    expect(find.textContaining('HALTED'), findsOneWidget);
    // 5 + 7 stored into memory[0].
    expect(find.textContaining('mem[0] = R0 = 12'), findsOneWidget);
  });
}
