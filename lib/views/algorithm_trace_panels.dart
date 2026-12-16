import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'algorithm_trace_code_panel.dart';
import 'algorithm_trace_frames.dart';
import 'desktop_theme.dart';

/// Variable watch chips and the array state for the current frame; a chip gains
/// a gold border when its value moved since [previous].
class TraceStatePanel extends StatelessWidget {
  const TraceStatePanel({
    super.key,
    required this.frame,
    required this.previous,
    required this.ar,
  });

  final TraceFrame frame;
  final TraceFrame? previous;
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    return Container(
      decoration: tracePanelDecoration(palette),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(ar ? 'مراقبة المتغيرات' : 'Variables Watch'),
          const SizedBox(height: 12),
          Directionality(
            textDirection: TextDirection.ltr,
            child: _chips(palette),
          ),
          const SizedBox(height: 8),
          Text(
            ar
                ? '— قبل التهيئة • إطار ذهبي للقيمة المتغيرة'
                : '— before initialization • gold border = changed value',
            style: TextStyle(fontSize: 11, color: palette.subtle),
          ),
          Divider(height: 28, color: palette.cardBorder),
          _title(ar ? 'حالة المصفوفة' : 'Array State'),
          const SizedBox(height: 12),
          if (frame.array.isEmpty)
            Text(
              ar
                  ? 'لم تُهيأ المصفوفة a بعد.'
                  : 'Array a is not initialized yet.',
              style: TextStyle(color: palette.subtle, fontSize: 13),
            )
          else
            Directionality(
              textDirection: TextDirection.ltr,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < frame.array.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _cell(i, palette),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              Text(
                ar ? 'أزرق: قراءة / مقارنة' : 'Blue: read / compare',
                style: const TextStyle(color: blue, fontSize: 11),
              ),
              Text(
                ar ? 'ذهبي: كتابة في هذه الخطوة' : 'Gold: written this step',
                style: const TextStyle(color: amber, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _title(String text) => Text(
    text,
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
  );

  /// One chip per variable, ringed in gold when its value moved since the
  /// previous frame so the effect of a statement is findable at a glance.
  Widget _chips(DesktopPalette palette) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in frame.variables.entries)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: palette.sidebar,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: entry.value != previous?.variables[entry.key]
                    ? amber
                    : palette.cardBorder,
              ),
            ),
            child: Text(
              '${entry.key} = ${entry.value ?? '—'}',
              key: ValueKey('watch-${entry.key}'),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
            ),
          ),
      ],
    );
  }

  /// Gold means this step wrote the cell, blue means a pointer or a read is on
  /// it; a write therefore wins over a read, matching how the preset records it.
  ({Color fill, Color border}) _cellTint(DesktopPalette palette, int i) {
    if (frame.written.contains(i)) {
      return (fill: amber.withValues(alpha: 0.18), border: amber);
    }
    if (frame.pointers.containsKey(i)) {
      return (fill: blue.withValues(alpha: 0.18), border: blue);
    }
    return (
      fill: palette.sidebar.withValues(alpha: 0.18),
      border: palette.cardBorder,
    );
  }

  Widget _cell(int i, DesktopPalette palette) {
    final tint = _cellTint(palette, i);
    return Column(
      children: [
        Text(
          frame.pointers[i] ?? '',
          style: const TextStyle(
            fontSize: 11,
            fontFamily: 'monospace',
            color: blue,
          ),
        ),
        Icon(
          Icons.arrow_downward_rounded,
          size: 14,
          color: frame.pointers.containsKey(i) ? blue : Colors.transparent,
        ),
        const SizedBox(height: 4),
        Container(
          key: ValueKey('array-cell-$i'),
          width: 54,
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: tint.fill,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(width: 1.5, color: tint.border),
          ),
          child: Text(
            '${frame.array[i]}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'a[$i]',
          style: TextStyle(
            color: palette.subtle,
            fontFamily: 'monospace',
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

/// The status line and the plain-language note for the current frame.
class TraceExplanation extends StatelessWidget {
  const TraceExplanation({
    super.key,
    required this.frame,
    required this.position,
    required this.total,
    required this.running,
    required this.ar,
  });

  final TraceFrame frame;
  final int position;
  final int total;
  final bool running;
  final bool ar;

  String get _statusLabel {
    if (frame.complete) return ar ? 'مكتمل' : 'Complete';
    if (running) return ar ? 'قيد التشغيل' : 'Running';
    if (position == 0) return ar ? 'جاهز' : 'Ready';
    return ar ? 'متوقف' : 'Paused';
  }

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final accent = frame.complete ? green : blue;
    return Container(
      decoration: tracePanelDecoration(palette),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            frame.complete
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$_statusLabel · ${ar ? 'خطوة' : 'Step'} $position / '
                  '${total - 1}',
                  key: const ValueKey('trace-status'),
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  frame.note(ar),
                  key: const ValueKey('trace-explanation'),
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
