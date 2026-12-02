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
    await tester.tap(find.text('Python'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'print(1)');
    await tester.tap(find.text('RUN'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Python is not installed'), findsNWidgets(2));
  });
}
