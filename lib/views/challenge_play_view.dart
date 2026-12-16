import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'challenge_step.dart';
import 'challenge_widgets.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'fx.dart';

/// The playing scaffold of a challenge: header, progress bar, Bloom stage
/// stepper and caption, and the shaking step body above the footer. The step
/// body and footer arrive as already-built widgets so this stays presentational
/// while the page State keeps owning the answer logic.
class ChallengePlayView extends StatelessWidget {
  const ChallengePlayView({
    super.key,
    required this.ar,
    required this.title,
    required this.combo,
    required this.steps,
    required this.stepIndex,
    required this.stage,
    required this.shake,
    required this.stepBody,
    required this.bottomBar,
    required this.onClose,
  });

  final bool ar;
  final String title;
  final int combo;
  final List<ChallengeStep> steps;
  final int stepIndex;
  final BloomStage stage;
  final bool shake;
  final Widget stepBody;
  final Widget bottomBar;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Column(
      children: [
        _header(context, palette),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AnimatedBar(
            value: steps.isEmpty ? 0 : (stepIndex + 1) / steps.length,
            color: green,
            background: palette.track,
            height: 7,
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: StageStepper(
            current: stage,
            steps: steps,
            stepIndex: stepIndex,
          ),
        ),
        const SizedBox(height: 12),
        _stageCaption(context),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Shake(trigger: shake, child: stepBody),
          ),
        ),
        bottomBar,
      ],
    );
  }

  Widget _header(BuildContext context, DesktopPalette palette) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 18, 6),
      child: Row(
        children: [
          IconButton(
            tooltip: ar ? 'إغلاق' : 'Close',
            icon: Icon(Icons.close_rounded, color: palette.subtle),
            onPressed: onClose,
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          // The streak only appears once it is worth showing: two in a row.
          if (combo >= 2) ...[
            const Icon(Icons.local_fire_department, color: amber, size: 20),
            Text(
              '$combo',
              style: const TextStyle(color: amber, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }

  Widget _stageCaption(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Icon(stage.icon, size: 16, color: stage.color),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              '${stage.fullLabel(ar)} — ${stage.description(ar)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: stage.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
