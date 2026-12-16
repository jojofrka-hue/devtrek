import 'package:coding_quest/services/app_services.dart';
import 'package:coding_quest/views/algorithm_trace.dart';
import 'package:coding_quest/views/algorithm_trace_data.dart';
import 'package:coding_quest/views/desktop_theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// Widget-side behaviour of the trace visualiser.
///
/// The exact frame sequences each preset produces are locked by
/// `algorithm_trace_frames_test.dart`; this file only checks that the controls
/// drive that data and stay usable across locales, widths and text scales.
void main() {
  late AppServices services;

  setUp(() async {
    services = await installServices(repository: emptyRepository());
  });

  /// Pumps the visualiser with an explicit text scale.
  ///
  /// The scaler is injected just above the widget instead of through
  /// [MaterialApp.builder] because the layout reads both size and scale from
  /// `MediaQuery`, and these tests need to vary one without disturbing the
  /// other.
  Future<void> pumpTrace(
    WidgetTester tester, {
    Size size = const Size(1100, 720),
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) => pumpApp(
    tester,
    services,
    MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: const Scaffold(
        body: Padding(padding: EdgeInsets.all(16), child: AlgorithmTrace()),
      ),
    ),
    size: size,
    locale: locale,
    theme: buildDesktopTheme(),
  );

  Finder control(String name) => find.byKey(ValueKey('trace-$name'));
  String status(WidgetTester tester) =>
      tester.widget<Text>(control('status')).data!;

  Future<void> choose(WidgetTester tester, TracePreset preset) async {
    await tester.tap(control('preset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(preset.label(false)).last);
    await tester.pumpAndSettle();
  }

  Future<void> step(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(control('step'));
      await tester.pumpAndSettle();
    }
  }

  group('stepping and playback controls', () {
    testWidgets(
      'ready state, line highlight, watches and reset stay synchronized',
      (tester) async {
        await pumpTrace(tester);
        expect(find.text('Variables Watch'), findsOneWidget);
        expect(find.text('Array State'), findsOneWidget);
        expect(find.text('sum = —'), findsOneWidget);
        expect(status(tester), startsWith('Ready'));
        expect(find.text('R0'), findsNothing);
        await step(tester, 6);
        expect(find.text('Line 7'), findsOneWidget);
        expect(find.text('sum = 3'), findsOneWidget);
        expect(find.text('i = 0'), findsOneWidget);
        expect(
          tester.widget<Text>(control('explanation')).data,
          contains('sum = 0 + 3 = 3'),
        );
        final cell = tester.widget<Container>(
          find.byKey(const ValueKey('array-cell-0')),
        );
        final nextCell = tester.widget<Container>(
          find.byKey(const ValueKey('array-cell-1')),
        );
        expect(
          (cell.decoration! as BoxDecoration).border,
          isNot((nextCell.decoration! as BoxDecoration).border),
        );
        await tester.tap(control('reset'));
        await tester.pumpAndSettle();
        expect(status(tester), startsWith('Ready'));
        expect(find.text('sum = —'), findsOneWidget);
        expect(find.byKey(const ValueKey('array-cell-0')), findsNothing);
        expect(control('current-line'), findsNothing);
      },
    );

    testWidgets('Run can pause and reset cancels automatic execution', (
      tester,
    ) async {
      await pumpTrace(tester);
      await tester.tap(control('run'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.widget<OutlinedButton>(control('step')).onPressed, isNull);
      expect(find.text('Pause'), findsOneWidget);
      await tester.tap(control('run'));
      await tester.pumpAndSettle();
      final paused = status(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(status(tester), paused);
      expect(
        tester.widget<OutlinedButton>(control('step')).onPressed,
        isNotNull,
      );
      await tester.tap(control('run'));
      await tester.pump();
      await tester.tap(control('reset'));
      await tester.pump(const Duration(seconds: 3));
      expect(status(tester), startsWith('Ready'));
      expect(find.text('sum = —'), findsOneWidget);
    });
  });

  group('presets, locales and responsive layout', () {
    for (final preset in TracePreset.values) {
      testWidgets('${preset.name} runs to completion and can restart', (
        tester,
      ) async {
        await pumpTrace(tester);
        if (preset != TracePreset.arraySum) await choose(tester, preset);
        await tester.tap(control('run'));
        await tester.pump();
        final frames = AlgorithmTraceData.forPreset(preset).frames.length;
        for (var i = 0; i < frames; i++) {
          await tester.pump(const Duration(milliseconds: 650));
        }
        await tester.pumpAndSettle();
        expect(status(tester), startsWith('Complete'));
        expect(
          tester.widget<OutlinedButton>(control('step')).onPressed,
          isNull,
        );
        expect(tester.widget<FilledButton>(control('run')).onPressed, isNull);
        final completed = status(tester);
        await tester.pump(const Duration(seconds: 2));
        expect(status(tester), completed);
        await tester.tap(control('reset'));
        await tester.pumpAndSettle();
        expect(status(tester), startsWith('Ready'));
        expect(
          tester.widget<FilledButton>(control('run')).onPressed,
          isNotNull,
        );
        expect(services.progress.totalXp, 0);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('changing presets during Run cancels the old trace', (
      tester,
    ) async {
      await pumpTrace(tester);
      await tester.tap(control('run'));
      await tester.pump(const Duration(milliseconds: 700));
      await choose(tester, TracePreset.linearSearch);
      await tester.pump(const Duration(seconds: 3));
      expect(status(tester), startsWith('Ready'));
      expect(find.text('target = —'), findsOneWidget);
      expect(find.text('sum = —'), findsNothing);
      await tester.tap(control('run'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Step tooltip appears on mouse hover', (tester) async {
      await pumpTrace(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      await mouse.moveTo(tester.getCenter(control('step')));
      await tester.pump(const Duration(seconds: 1));
      expect(
        find.text('Execute one C statement and inspect its effect'),
        findsOneWidget,
      );
      await mouse.removePointer();
    });

    for (final locale in const [Locale('en'), Locale('ar')]) {
      for (final size in const [
        Size(360, 720),
        Size(900, 600),
        Size(1280, 720),
      ]) {
        testWidgets('$locale trace layout is usable at $size', (tester) async {
          await pumpTrace(tester, locale: locale, size: size);
          expect(tester.takeException(), isNull);
          await step(tester, 1);
          expect(tester.takeException(), isNull);
          expect(
            find.text(locale.languageCode == 'ar' ? 'السطر 2' : 'Line 2'),
            findsOneWidget,
          );
          expect(
            Directionality.of(
              tester.element(find.byKey(const ValueKey('trace-line-2'))),
            ),
            TextDirection.ltr,
          );
        });
      }
    }

    testWidgets('large text uses a scrollable stacked layout', (tester) async {
      await pumpTrace(tester, textScale: 2);
      expect(
        find.byKey(const ValueKey('trace-stacked-layout')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
