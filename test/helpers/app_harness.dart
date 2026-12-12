/// Shared widget-test harness.
///
/// Every DevTrek screen reads its services through [AppScope] and needs the
/// locale delegates installed, so the same ~20-line pump block was repeated in
/// twelve test files. Centralising it keeps each test file focused on its own
/// assertions and means a change to the app root is made once.
library;

import 'package:coding_quest/app_scope.dart';
import 'package:coding_quest/data/course_repository.dart';
import 'package:coding_quest/playground/code_runner.dart';
import 'package:coding_quest/services/app_services.dart';
import 'package:coding_quest/services/storage_service.dart';
import 'package:coding_quest/views/desktop_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'memory_store.dart';

// Re-exported so a widget test needs a single harness import to build its
// content and storage doubles.
export 'fixtures.dart';
export 'memory_store.dart';

/// Deterministic "now" used by every test.
///
/// Streaks and Leitner due dates are date-sensitive, so a frozen clock keeps the
/// suite reproducible no matter which day it runs on.
DateTime get testNow => DateTime(2026, 1, 10, 9);

/// Locales the app ships with today; French tests pass [threeLocales].
const List<Locale> defaultLocales = [Locale('en'), Locale('ar')];
const List<Locale> threeLocales = [Locale('en'), Locale('fr'), Locale('ar')];

/// Viewports large enough that the shell renders its rail instead of the
/// bottom navigation, or a page renders its wide layout.
const Size wideViewport = Size(1280, 1800);
const Size tallViewport = Size(1000, 2200);

/// Repository with no courses, for screens that never read content.
CourseRepository emptyRepository() =>
    CourseRepository.fromData(courses: const []);

/// Pins the window a test renders into and puts the real size back afterwards.
///
/// The desktop rail, the wide layouts and the overflow the tests look for are all
/// width-dependent, and a size left behind would silently change the next test in
/// the same file.
void useViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Services backed by an in-memory store. Call this from `setUp`.
///
/// [repository] defaults to a single minimal course; tests that need a real
/// course list pass their own so the shell's navigation stays deterministic.
Future<AppServices> installServices({
  CourseRepository? repository,
  KeyValueStore? store,
}) => AppServices.create(
  store: store ?? MemoryStore(),
  repository: repository ?? buildRepository(),
  clock: () => testNow,
);

/// A runner that can never find a toolchain, so no test shells out to gcc.
CodeRunner noToolchainRunner() =>
    CodeRunner(pythonCandidates: const [], cCandidates: const []);

/// The app shell with every toolchain lookup disabled.
///
/// Tests must never invoke a real gcc or python, so the runner is handed empty
/// candidate lists and the playground renders its "not installed" notice.
Widget buildShell() => DesktopShell(playgroundRunner: noToolchainRunner());

/// The app root a widget test renders: the [AppScope] service boundary plus a
/// [MaterialApp] carrying the same delegates, theme and locales the real app
/// installs in `lib/app.dart`.
///
/// Exposed separately from [pumpApp] so a test can wrap it — for example in a
/// `ListenableBuilder` that rebuilds when the profile changes.
Widget appRoot(
  AppServices services,
  Widget home, {
  Locale locale = const Locale('en'),
  List<Locale> supportedLocales = defaultLocales,
  ThemeData? theme,
  Key? rootKey,
  TransitionBuilder? builder,
}) => AppScope(
  services: services,
  child: MaterialApp(
    key: rootKey,
    locale: locale,
    supportedLocales: supportedLocales,
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: theme,
    themeMode: theme == null ? null : ThemeMode.dark,
    builder: builder,
    home: home,
  ),
);

/// Pumps [home] inside the real app root and settles the frame tree.
Future<void> pumpApp(
  WidgetTester tester,
  AppServices services,
  Widget home, {
  Size size = wideViewport,
  Locale locale = const Locale('en'),
  List<Locale> supportedLocales = defaultLocales,
  ThemeData? theme,
  Key? rootKey,
  TransitionBuilder? builder,
}) async {
  useViewport(tester, size);
  await tester.pumpWidget(
    appRoot(
      services,
      home,
      locale: locale,
      supportedLocales: supportedLocales,
      theme: theme,
      rootKey: rootKey,
      builder: builder,
    ),
  );
  await tester.pumpAndSettle();
}
