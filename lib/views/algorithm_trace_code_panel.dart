import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'desktop_theme.dart';

/// Line height the trace uses to align the code gutter with the highlight. The
/// page reads it too when it scrolls the current line into view.
const double traceLineHeight = 30;

Decoration tracePanelDecoration(DesktopPalette palette) => BoxDecoration(
  color: palette.card,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: palette.cardBorder),
);

/// Read-only view of the preset's C source with the executing line highlighted.
class TraceCodePanel extends StatelessWidget {
  const TraceCodePanel({
    super.key,
    required this.lines,
    required this.currentLine,
    required this.scrollController,
    required this.ar,
  });

  final List<String> lines;
  final int? currentLine;
  final ScrollController scrollController;
  final bool ar;

  static const double _minWidth = 510;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final lineHeight =
        traceLineHeight * MediaQuery.textScalerOf(context).scale(1);
    return Container(
      decoration: tracePanelDecoration(palette),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(padding: const EdgeInsets.all(12), child: _header(palette)),
          Divider(height: 1, color: palette.cardBorder),
          Expanded(child: _body(palette, lineHeight)),
        ],
      ),
    );
  }

  Widget _header(DesktopPalette palette) {
    return Row(
      children: [
        const Icon(Icons.code_rounded, color: blue, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            ar ? 'كود C • للقراءة فقط' : 'C source • read-only',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        if (currentLine != null)
          Text(
            ar ? 'السطر $currentLine' : 'Line $currentLine',
            key: const ValueKey('trace-current-line'),
            style: const TextStyle(color: blue, fontSize: 12),
          ),
      ],
    );
  }

  Widget _body(DesktopPalette palette, double lineHeight) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Long lines scroll sideways instead of wrapping: a wrapped line would
          // no longer match the numbering the trace highlights.
          final codeWidth = math.max(
            constraints.maxWidth,
            _minWidth * MediaQuery.textScalerOf(context).scale(1),
          );
          return Scrollbar(
            controller: scrollController,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: scrollController,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: codeWidth,
                  child: Column(
                    children: [
                      for (var index = 0; index < lines.length; index++)
                        _line(index, palette, lineHeight),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _line(int index, DesktopPalette palette, double lineHeight) {
    final isCurrent = currentLine == index + 1;
    return Semantics(
      selected: isCurrent,
      label: isCurrent ? 'Current C line ${index + 1}' : null,
      child: Container(
        key: ValueKey('trace-line-${index + 1}'),
        height: lineHeight,
        color: isCurrent ? blue.withValues(alpha: 0.15) : null,
        child: Row(
          children: [
            Container(width: 3, color: isCurrent ? blue : Colors.transparent),
            SizedBox(
              width: 40,
              child: Text(
                '${index + 1}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: isCurrent ? blue : palette.subtle,
                ),
              ),
            ),
            Text(
              lines[index],
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                color: isCurrent ? Colors.white : palette.subtle,
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
