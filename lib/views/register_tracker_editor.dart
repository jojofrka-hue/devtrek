import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../machine_structure/cpu_emulator.dart';
import '../theme/app_theme.dart';
import 'desktop_theme.dart';
import 'fx.dart';

/// Editor-side presentation for the register tracker: the header, the sample
/// chips + source editor + run controls, and the instruction-set help dialog.
/// These widgets read their own colours and language from context, so the State
/// only threads the genuinely stateful values and the command callbacks.

/// Worst-state-wins status pill shown in the header (error → running → halted →
/// ready). The caller computes which case applies from the machine state.
typedef TrackerStatus = ({String label, Color color});

class TrackerHeader extends StatelessWidget {
  const TrackerHeader({
    super.key,
    required this.status,
    required this.steps,
    required this.onHelp,
  });

  final TrackerStatus status;
  final int steps;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    final palette = desktopPalette(context);
    return Row(
      children: [
        Icon(Icons.memory_rounded, color: blue, size: 22),
        const SizedBox(width: 10),
        Text(
          ar
              ? 'محاكي المعالج وتتبع المسجلات'
              : 'CPU Emulator & Register Tracker',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 12),
        TrackerStatusChip(status: status, steps: steps),
        const Spacer(),
        IconButton(
          tooltip: ar ? 'تعليمات' : 'Instruction set',
          onPressed: onHelp,
          icon: Icon(Icons.help_outline_rounded, color: palette.subtle),
        ),
      ],
    );
  }
}

class TrackerStatusChip extends StatelessWidget {
  const TrackerStatusChip({
    super.key,
    required this.status,
    required this.steps,
  });

  final TrackerStatus status;
  final int steps;

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    final (:label, :color) = status;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 9, color: color),
          const SizedBox(width: 6),
          Text(
            '$label · $steps ${ar ? 'خطوة' : 'steps'}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class TrackerEditor extends StatelessWidget {
  const TrackerEditor({
    super.key,
    required this.controller,
    required this.sampleIndex,
    required this.programError,
    required this.canStep,
    required this.running,
    required this.onSelectSample,
    required this.onTextChanged,
    required this.onStep,
    required this.onRun,
    required this.onStop,
    required this.onReset,
  });

  final TextEditingController controller;
  final int sampleIndex;
  final String? programError;
  final bool canStep;
  final bool running;
  final ValueChanged<int> onSelectSample;
  final VoidCallback onTextChanged;
  final VoidCallback onStep;
  final VoidCallback onRun;
  final VoidCallback onStop;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    final palette = desktopPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < cpuSamples.length; i++)
              TrackerSampleChip(
                label: ar ? cpuSamples[i].nameAr : cpuSamples[i].nameEn,
                selected: i == sampleIndex,
                onTap: () => onSelectSample(i),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: palette.sidebar,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.cardBorder, width: 1.5),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: TextField(
              controller: controller,
              onChanged: (_) => onTextChanged(),
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 13.5,
                height: 1.5,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
              ),
            ),
          ),
        ),
        if (programError != null) ...[
          const SizedBox(height: 8),
          TrackerErrorBanner(message: programError!),
        ],
        const SizedBox(height: 10),
        TrackerRunControls(
          canStep: canStep,
          running: running,
          onStep: onStep,
          onRun: onRun,
          onStop: onStop,
          onReset: onReset,
        ),
      ],
    );
  }
}

class TrackerSampleChip extends StatelessWidget {
  const TrackerSampleChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return HoverScale(
      hoverScale: 1.05,
      glow: blue,
      radius: 10,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? blue.withValues(alpha: 0.16) : palette.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? blue : palette.cardBorder,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: selected ? blue : palette.subtle,
            ),
          ),
        ),
      ),
    );
  }
}

class TrackerRunControls extends StatelessWidget {
  const TrackerRunControls({
    super.key,
    required this.canStep,
    required this.running,
    required this.onStep,
    required this.onRun,
    required this.onStop,
    required this.onReset,
  });

  final bool canStep;
  final bool running;
  final VoidCallback onStep;
  final VoidCallback onRun;
  final VoidCallback onStop;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    final palette = desktopPalette(context);
    return Row(
      children: [
        Expanded(
          child: TrackerControlButton(
            label: ar ? 'خطوة' : 'Step',
            icon: Icons.skip_next_rounded,
            color: blue,
            onPressed: canStep ? onStep : null,
            palette: palette,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: running
              ? TrackerControlButton(
                  label: ar ? 'إيقاف' : 'Stop',
                  icon: Icons.stop_rounded,
                  color: amber,
                  onPressed: onStop,
                  palette: palette,
                )
              : TrackerControlButton(
                  label: ar ? 'تشغيل' : 'Run',
                  icon: Icons.play_arrow_rounded,
                  color: green,
                  onPressed: canStep ? onRun : null,
                  palette: palette,
                ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TrackerControlButton(
            label: ar ? 'تصفير' : 'Reset',
            icon: Icons.restart_alt_rounded,
            color: palette.subtle,
            onPressed: onReset,
            palette: palette,
          ),
        ),
      ],
    );
  }
}

class TrackerControlButton extends StatelessWidget {
  const TrackerControlButton({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
    required this.palette,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback? onPressed;
  final DesktopPalette palette;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: HoverScale(
        hoverScale: 1.03,
        glow: onPressed == null ? null : color,
        radius: 12,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            disabledBackgroundColor: palette.track,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: onPressed,
          icon: Icon(icon, size: 18, color: Colors.white),
          label: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class TrackerErrorBanner extends StatelessWidget {
  const TrackerErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: red.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: red.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: red),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: red,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
