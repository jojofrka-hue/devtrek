import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';
import 'code_runner.dart';

/// Renders the toolchain-detection banner shown at the top of the playground:
/// either a spinner while detection runs, or one status row per language.
class PlaygroundToolchainBanner extends StatelessWidget {
  const PlaygroundToolchainBanner({
    super.key,
    required this.detecting,
    required this.c,
    required this.python,
  });

  final bool detecting;
  final ToolchainInfo? c;
  final ToolchainInfo? python;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (detecting) {
      return Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Text(s.t('playgroundDetecting')),
        ],
      );
    }
    return Column(
      children: [
        _row('C', c, s.t('playgroundMissingC'), Icons.memory_rounded),
        const SizedBox(height: 8),
        _row(
          'Python',
          python,
          s.t('playgroundMissingPython'),
          Icons.terminal_rounded,
        ),
      ],
    );
  }

  Widget _row(
    String label,
    ToolchainInfo? info,
    String missing,
    IconData icon,
  ) {
    final ok = info != null;
    final color = ok ? green : red;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ok ? '$label: ${info.version}' : missing,
              style: TextStyle(fontSize: 12.5, color: color),
            ),
          ),
          Icon(
            ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            color: color,
            size: 20,
          ),
        ],
      ),
    );
  }
}

/// Renders a finished run: exit/time stats plus stdout, stderr and compile
/// diagnostics shown on separate channels, so a failing compile and a runtime
/// error stay visually distinct to a student.
class PlaygroundOutputView extends StatelessWidget {
  const PlaygroundOutputView({
    super.key,
    required this.outcome,
    required this.language,
  });

  final RunOutcome outcome;
  final PlayLanguage language;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: _result(context, s),
    );
  }

  /// Localises the failure code. A missing toolchain is worded per language
  /// because either one may be installed without the other.
  String? _failureText(AppStrings s) {
    switch (outcome.failure) {
      case RunFailure.emptySource:
        return s.t('playgroundEmpty');
      case RunFailure.missingToolchain:
        return language == PlayLanguage.c
            ? s.t('playgroundMissingC')
            : s.t('playgroundMissingPython');
      case RunFailure.unsupportedPlatform:
        return s.t('playgroundNotWindows');
      case RunFailure.compileFailed:
        return s.t('playgroundCompileFailed');
      case RunFailure.spawnFailed:
        return '${s.t('playgroundSpawnError')} ${outcome.failureDetail}';
      case null:
        return null;
    }
  }

  List<Widget> _result(BuildContext context, AppStrings s) {
    final palette = desktopPalette(context);
    final failure = _failureText(s);
    return [
      const SizedBox(height: 18),
      Text(
        s.t('playgroundOutput'),
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      _stats(context, s),
      if (outcome.timedOut) ...[
        const SizedBox(height: 10),
        _notice(s.t('playgroundTimeout'), red),
      ],
      if (failure != null) ...[
        const SizedBox(height: 10),
        _notice(failure, red),
      ],
      if (outcome.compileLog.trim().isNotEmpty) ...[
        const SizedBox(height: 10),
        Text(
          s.t('playgroundCompileError'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        codeBox(outcome.compileLog, fontSize: 13),
      ],
      if (outcome.stdout.isNotEmpty) ...[
        const SizedBox(height: 10),
        codeBox(outcome.stdout, fontSize: 14),
      ],
      if (outcome.stderr.isNotEmpty) ...[
        const SizedBox(height: 10),
        const Text(
          'stderr',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: 'monospace',
          ),
        ),
        const SizedBox(height: 6),
        codeBox(outcome.stderr, fontSize: 13),
      ],
      if (_isSilent) ...[
        const SizedBox(height: 10),
        Text(
          s.t('playgroundNoOutput'),
          style: TextStyle(color: palette.subtle),
        ),
      ],
      if (outcome.truncated) ...[
        const SizedBox(height: 8),
        Text(
          s.t('playgroundTruncated'),
          style: TextStyle(color: palette.subtle, fontSize: 12),
        ),
      ],
    ];
  }

  Widget _stats(BuildContext context, AppStrings s) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      StatPill(
        icon: Icons.logout_rounded,
        text: '${s.t('playgroundExit')}: ${outcome.exitCode ?? '-'}',
        color: outcome.ok ? green : red,
      ),
      StatPill(
        icon: Icons.timer_outlined,
        text: '${outcome.elapsed.inMilliseconds} ms',
        color: blue,
      ),
    ],
  );

  /// The process ran to completion but had nothing to report on any channel.
  bool get _isSilent =>
      outcome.stdout.isEmpty &&
      outcome.stderr.isEmpty &&
      outcome.compileLog.isEmpty &&
      outcome.failure == null &&
      !outcome.timedOut;

  Widget _notice(String text, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 13)),
    );
  }
}
