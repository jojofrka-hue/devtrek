import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../playground/code_runner.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'desktop_theme.dart';

/// The right-hand output pane: exit/time stats, compile diagnostics, stdout,
/// stderr and any blockers, ordered so the learner sees why nothing ran first.
class RunOutputView extends StatelessWidget {
  const RunOutputView({
    super.key,
    required this.outcome,
    required this.language,
  });

  final RunOutcome? outcome;
  final PlayLanguage language;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    final result = outcome;
    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.cardBorder, width: 1.5),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.output_rounded, size: 18, color: palette.subtle),
              const SizedBox(width: 8),
              Text(
                s.t('playgroundOutput'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: result == null
                ? Center(
                    child: Text(
                      s.isArabic
                          ? 'شغّل الكود لرؤية المخرجات هنا'
                          : 'Run your code to see the output here',
                      style: TextStyle(color: palette.subtle, fontSize: 13),
                    ),
                  )
                : SingleChildScrollView(
                    child: _outcomeBody(result, s, palette),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _outcomeBody(
    RunOutcome outcome,
    AppStrings s,
    DesktopPalette palette,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_statRow(outcome, s), ..._outcomeDetails(outcome, s, palette)],
    );
  }

  Widget _statRow(RunOutcome outcome, AppStrings s) {
    return Wrap(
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
  }

  /// The blocks a run can report, ordered so blockers come before the program's
  /// own streams: a learner who never got a binary should see why first, not an
  /// empty stdout.
  List<Widget> _outcomeDetails(
    RunOutcome outcome,
    AppStrings s,
    DesktopPalette palette,
  ) {
    final failure = _failureText(outcome, s);
    return [
      if (outcome.timedOut) ..._noticeBlock(s.t('playgroundTimeout'), red),
      if (failure != null) ..._noticeBlock(failure, red),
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
      if (_isSilent(outcome)) ...[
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

  String? _failureText(RunOutcome outcome, AppStrings s) {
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

  /// A run that produced no output, no diagnostics and no failure reason.
  bool _isSilent(RunOutcome outcome) =>
      outcome.stdout.isEmpty &&
      outcome.stderr.isEmpty &&
      outcome.compileLog.isEmpty &&
      outcome.failure == null &&
      !outcome.timedOut;

  List<Widget> _noticeBlock(String text, Color color) => [
    const SizedBox(height: 10),
    _notice(text, color),
  ];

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

/// Detects and reports the C / Python toolchains the runner resolved locally.
class ToolchainBanner extends StatelessWidget {
  const ToolchainBanner({
    super.key,
    required this.detecting,
    required this.language,
    required this.cInfo,
    required this.pyInfo,
  });

  final bool detecting;
  final PlayLanguage language;
  final ToolchainInfo? cInfo;
  final ToolchainInfo? pyInfo;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    if (detecting) {
      return Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Text(
            s.t('playgroundDetecting'),
            style: TextStyle(color: palette.subtle),
          ),
        ],
      );
    }
    final isC = language == PlayLanguage.c;
    return _row(
      isC ? 'C' : 'Python',
      isC ? cInfo : pyInfo,
      isC ? s.t('playgroundMissingC') : s.t('playgroundMissingPython'),
      isC ? Icons.memory_rounded : Icons.terminal_rounded,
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
