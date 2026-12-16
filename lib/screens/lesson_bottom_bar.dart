import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/question.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';

/// The check-reveal surface under the question: the verdict, the missed answer,
/// the written explanation and the optional AI follow-up, plus the single
/// check/next button. It mirrors the answer state passed down from the page.
class LessonBottomBar extends StatelessWidget {
  const LessonBottomBar({
    super.key,
    required this.question,
    required this.checked,
    required this.wasCorrect,
    required this.combo,
    required this.canCheck,
    required this.aiText,
    required this.aiLoading,
    required this.onCheck,
    required this.onNext,
    required this.onAskAi,
  });

  final Question question;
  final bool checked;
  final bool wasCorrect;
  final int combo;
  final bool canCheck;
  final String? aiText;
  final bool aiLoading;
  final VoidCallback onCheck;
  final VoidCallback onNext;
  final VoidCallback onAskAi;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        // The bar borrows the verdict colour, so feedback is legible before the
        // student reads a single word of it.
        color: !checked
            ? palette.sidebar
            : Color.alphaBlend(
                (wasCorrect ? green : red).withValues(alpha: 0.15),
                palette.card,
              ),
        border: Border(top: BorderSide(color: palette.cardBorder)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 340),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (checked) ...[
                ..._verdict(context),
                const SizedBox(height: 12),
              ],
              BigButton(
                label: checked ? s.t('next') : s.t('check'),
                onPressed: checked ? onNext : (canCheck ? onCheck : null),
                color: checked && !wasCorrect ? red : green,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Everything the check reveals: the verdict, the right answer when it was
  /// missed, the written explanation and the optional AI follow-up.
  List<Widget> _verdict(BuildContext context) {
    final s = context.s;
    return [
      Text(
        wasCorrect ? s.t('correctExclaim') : s.t('correctAnswerLabel'),
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
          color: wasCorrect ? darkGreen : red,
        ),
      ),
      if (!wasCorrect)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            question.correctAnswerText(),
            style: const TextStyle(
              fontSize: 15,
              color: red,
              fontFamily: 'monospace',
              height: 1.4,
            ),
          ),
        ),
      if (wasCorrect && combo >= 3)
        Text(
          s.t('comboBonus').replaceFirst('{combo}', '$combo'),
          style: const TextStyle(
            color: Color(0xFFE07800),
            fontWeight: FontWeight.bold,
          ),
        ),
      const SizedBox(height: 10),
      _explanationBox(context),
      if (!wasCorrect) ...[const SizedBox(height: 10), _aiHelp(context)],
    ];
  }

  /// A wrong answer offers the AI tutor; once it has answered, its reply stays
  /// on screen and replaces the button rather than stacking under it.
  Widget _aiHelp(BuildContext context) {
    if (aiText == null) return _askAiButton(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: desktopPalette(context).card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: purple.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: purple, size: 18),
              SizedBox(width: 6),
              Text(
                'AI',
                style: TextStyle(color: purple, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(aiText!, style: const TextStyle(height: 1.4)),
        ],
      ),
    );
  }

  Widget _askAiButton(BuildContext context) {
    final s = context.s;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: aiLoading ? null : onAskAi,
        icon: aiLoading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.auto_awesome, size: 18),
        label: Text(aiLoading ? s.t('aiThinking') : s.t('explainMistake')),
      ),
    );
  }

  Widget _explanationBox(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    final text = question.explanationFor(s.isArabic);
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.t('explanationLabel'),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: palette.subtle,
            ),
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(fontSize: 14.5, height: 1.45)),
        ],
      ),
    );
  }
}
