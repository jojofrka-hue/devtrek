import 'package:coding_quest/playground/playground_page.dart';
import 'package:coding_quest/services/app_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  late AppServices services;

  setUp(() async {
    services = await installServices();
  });

  Future<void> pumpPage(WidgetTester tester) => pumpApp(
    tester,
    services,
    PlaygroundPage(runner: noToolchainRunner()),
    size: tallViewport,
  );

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('renders language switch and toolchain status', (tester) async {
    await pumpPage(tester);
    expect(find.text('Code Playground'), findsOneWidget);
    expect(find.text('Python'), findsOneWidget);
    expect(find.textContaining('No C compiler found'), findsOneWidget);
    expect(find.textContaining('Python is not installed'), findsOneWidget);
  });

  testWidgets('running without a toolchain shows a friendly notice', (
    tester,
  ) async {
    await pumpPage(tester);
    await tap(tester, 'Python');
    await tester.enterText(find.byType(TextField).first, 'print(1)');
    await tap(tester, 'RUN');
    expect(find.textContaining('Python is not installed'), findsNWidgets(2));
  });
}
