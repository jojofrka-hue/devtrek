import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import 'challenge_step.dart';
import 'fx.dart';

/// The check-reveal footer of a challenge step: the verdict + explanation that
/// appear once a graded step is checked, and the single continue button that
/// walks the step through check → next → finish. It reads the answer state
/// passed from the page and calls back into it; all grading stays in the State.
class ChallengeBottomBar extends StatelessWidget {
  const ChallengeBottomBar({
    super.key,
    required this.step,
    required this.ar,
    required this.checked,
    required this.wasCorrect,
    required this.canCheck,
    required this.canContinue,
    required this.isLast,
    required this.onNext,
    required this.onCheck,
  });

  final ChallengeStep step;
  final bool ar;
  final bool checked;
  final bool wasCorrect;
  final bool canCheck;
  final bool canContinue;
  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.card,
        border: Border(top: BorderSide(color: palette.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._verdict(context, s),
          _continueButton(context, s, palette),
        ],
      ),
    );
  }

  /// Answer feedback, which only exists once a graded step has been checked.
  List<Widget> _verdict(BuildContext context, AppStrings s) {
    if (!step.graded || !checked) return const [];
    return [
      Text(
        wasCorrect ? s.t('correctExclaim') : s.t('correctAnswerLabel'),
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.bold,
          color: wasCorrect ? green : red,
        ),
      ),
      if (!wasCorrect) ...[
        const SizedBox(height: 4),
        Text(
          _correctAnswerText(),
          style: const TextStyle(
            fontSize: 14,
            color: red,
            fontFamily: 'monospace',
            height: 1.4,
          ),
        ),
      ],
      const SizedBox(height: 8),
      _explanation(context),
      const SizedBox(height: 12),
    ];
  }

  /// A course question formats its own answer; a machine quiz only has options.
  String _correctAnswerText() => step.kind == StepKind.question
      ? step.question!.correctAnswerText()
      : step.quiz!.options(ar)[step.quiz!.correctIndex];

  /// The single footer button walks a step through check → next → finish, and is
  /// the only place that decides which of those the user is being asked for.
  Widget _continueButton(
    BuildContext context,
    AppStrings s,
    DesktopPalette palette,
  ) {
    final action = _action(s);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: HoverScale(
        hoverScale: 1.01,
        glow: action.onPressed == null ? null : action.color,
        radius: 15,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: action.color,
            disabledBackgroundColor: palette.track,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          onPressed: action.onPressed,
          child: Text(
            action.label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  ({String label, Color color, VoidCallback? onPressed}) _action(AppStrings s) {
    if (!step.graded) {
      return (
        label: ar ? 'متابعة' : 'Continue',
        color: green,
        onPressed: canContinue ? onNext : null,
      );
    }
    if (!checked) {
      return (
        label: s.t('check'),
        color: green,
        onPressed: canCheck ? onCheck : null,
      );
    }
    return (
      label: isLast ? (ar ? 'إنهاء' : 'Finish') : s.t('next'),
      color: wasCorrect ? green : red,
      onPressed: onNext,
    );
  }

  Widget _explanation(BuildContext context) {
    final text = step.kind == StepKind.question
        ? step.question!.explanationFor(ar)
        : step.quiz!.explanation(ar);
    if (text.isEmpty) return const SizedBox.shrink();
    final palette = desktopPalette(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.sidebar,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.s.t('explanationLabel'),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
              color: palette.subtle,
            ),
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 14, height: 1.45)),
        ],
      ),
    );
  }
}
