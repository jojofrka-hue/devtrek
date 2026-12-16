import 'package:coding_quest/machine_structure/machine_structure_page.dart';
import 'package:coding_quest/services/app_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  late AppServices services;

  setUp(() async {
    services = await installServices();
  });

  Future<void> pumpPage(WidgetTester tester, Locale locale) => pumpApp(
    tester,
    services,
    const MachineStructurePage(),
    size: tallViewport,
    locale: locale,
  );

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTap(WidgetTester tester, String label) async {
    await tester.scrollUntilVisible(find.text(label), 300);
    await tap(tester, label);
  }

  testWidgets('lesson opens and the quiz scores both answers', (tester) async {
    await pumpPage(tester, const Locale('en'));
    expect(find.text('Machine Structure'), findsOneWidget);
    expect(find.text('1. Von Neumann architecture'), findsOneWidget);

    await tap(tester, '1. Von Neumann architecture');
    expect(find.text('One memory for everything'), findsOneWidget);

    await scrollTap(tester, 'In the same memory as data');
    expect(
      find.text(
        'Why? The stored-program idea puts code and data in one addressable memory.',
      ),
      findsOneWidget,
    );

    await scrollTap(tester, 'Sharing one bus for instructions and data');
    expect(find.text('Quiz result: 2/2'), findsOneWidget);
  });

  testWidgets('Arabic locale renders RTL lesson content', (tester) async {
    await pumpPage(tester, const Locale('ar'));
    expect(find.text('معمارية الحاسوب'), findsOneWidget);
    expect(find.text('1. معمارية فون نيومان'), findsOneWidget);

    await tap(tester, '1. معمارية فون نيومان');
    expect(find.text('ذاكرة واحدة لكل شيء'), findsOneWidget);
    expect(find.text('مصطلحات أساسية'), findsOneWidget);
  });
}
