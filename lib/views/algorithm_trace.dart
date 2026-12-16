import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_scope.dart';
import 'algorithm_trace_code_panel.dart';
import 'algorithm_trace_data.dart';
import 'algorithm_trace_panels.dart';
import 'desktop_theme.dart';

/// Steps through a preset C program one statement at a time.
///
/// The state shown here comes from [AlgorithmTraceData] frames, not from a real
/// process: the panels render values the preset recorded for each line, so the
/// trace works without a toolchain and stays identical on every platform.
class AlgorithmTrace extends StatefulWidget {
  const AlgorithmTrace({super.key});

  @override
  State<AlgorithmTrace> createState() => _AlgorithmTraceState();
}

class _AlgorithmTraceState extends State<AlgorithmTrace> {
  static const double _stackWidth = 760;
  static const double _stackHeight = 420;
  static const double _largeTextScale = 1.4;
  static const double _stackedCodeHeight = 350;

  TracePreset _preset = TracePreset.arraySum;
  AlgorithmTraceData _data = AlgorithmTraceData.forPreset(TracePreset.arraySum);
  final ScrollController _codeScroll = ScrollController();
  Timer? _timer;
  int _position = 0;

  TraceFrame get _frame => _data.frames[_position];
  bool get _running => _timer?.isActive ?? false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) _stop();
  }

  @override
  void dispose() {
    _stop();
    _codeScroll.dispose();
    super.dispose();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _reset([TracePreset? preset]) {
    setState(() {
      _stop();
      if (preset != null) {
        _preset = preset;
        _data = AlgorithmTraceData.forPreset(preset);
      }
      _position = 0;
    });
    if (_codeScroll.hasClients) _codeScroll.jumpTo(0);
  }

  void _step() {
    if (_frame.complete) return;
    setState(() {
      _position++;
      if (_frame.complete) _stop();
    });
    _revealCurrentLine();
  }

  /// Keeps the highlighted line inside the vertical code viewport as the trace
  /// walks down the file.
  void _revealCurrentLine() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_codeScroll.hasClients || _frame.line == null) return;
      final lineHeight =
          traceLineHeight * MediaQuery.textScalerOf(context).scale(1);
      final offset = ((_frame.line! - 3) * lineHeight).clamp(
        0.0,
        _codeScroll.position.maxScrollExtent,
      );
      _codeScroll.animateTo(
        offset,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
      );
    });
  }

  void _toggleRun() {
    if (_running) {
      setState(_stop);
      return;
    }
    if (_frame.complete) return;
    _step();
    if (_frame.complete) return;
    setState(() {
      _timer = Timer.periodic(
        const Duration(milliseconds: 650),
        (_) => _step(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) => _stacksPanels(constraints, textScale)
          ? _stacked(ar, constraints.maxWidth)
          : _sideBySide(ar, constraints.maxWidth),
    );
  }

  /// Stacks the panels when the pane is narrow, short, or the learner has raised
  /// the font past the point where two columns stay readable side by side.
  bool _stacksPanels(BoxConstraints constraints, double textScale) =>
      constraints.maxWidth < _stackWidth ||
      constraints.maxHeight < _stackHeight ||
      textScale > _largeTextScale;

  Widget _stacked(bool ar, double width) {
    return ListView(
      key: const ValueKey('trace-stacked-layout'),
      children: [
        _header(ar, width),
        const SizedBox(height: 14),
        SizedBox(height: _stackedCodeHeight, child: _codePanel(ar)),
        const SizedBox(height: 14),
        _statePanel(ar),
        const SizedBox(height: 14),
        _explanation(ar),
      ],
    );
  }

  Widget _sideBySide(bool ar, double width) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(ar, width),
        const SizedBox(height: 14),
        Expanded(
          child: Row(
            textDirection: TextDirection.ltr,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 6, child: _codePanel(ar)),
              const SizedBox(width: 14),
              Expanded(
                flex: 5,
                child: SingleChildScrollView(child: _statePanel(ar)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _explanation(ar),
      ],
    );
  }

  Widget _codePanel(bool ar) => TraceCodePanel(
    lines: _data.lines,
    currentLine: _frame.line,
    scrollController: _codeScroll,
    ar: ar,
  );

  Widget _statePanel(bool ar) => TraceStatePanel(
    frame: _frame,
    previous: _position > 0 ? _data.frames[_position - 1] : null,
    ar: ar,
  );

  Widget _explanation(bool ar) => TraceExplanation(
    frame: _frame,
    position: _position,
    total: _data.frames.length,
    running: _running,
    ar: ar,
  );

  Widget _header(bool ar, double width) {
    final palette = desktopPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ar ? 'تتبّع تنفيذ خوارزميات C' : 'Algorithm & C Execution Visualizer',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          ar
              ? 'محاكاة أمثلة جاهزة • القيم بعد تنفيذ السطر المظلل، وليست ذاكرة عملية حقيقية.'
              : 'Preset simulation • Values after the highlighted line, not live process memory.',
          style: TextStyle(color: palette.subtle, fontSize: 12),
        ),
        const SizedBox(height: 14),
        _controls(ar, width),
      ],
    );
  }

  Widget _controls(bool ar, double width) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: math.min(320, width),
          child: DropdownButtonFormField<TracePreset>(
            key: const ValueKey('trace-preset'),
            initialValue: _preset,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: ar ? 'مثال C' : 'C preset',
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final preset in TracePreset.values)
                DropdownMenuItem(value: preset, child: Text(preset.label(ar))),
            ],
            onChanged: (preset) {
              if (preset != null) _reset(preset);
            },
          ),
        ),
        Tooltip(
          message: ar
              ? 'تنفيذ تعليمة C واحدة وفحص أثرها'
              : 'Execute one C statement and inspect its effect',
          child: OutlinedButton.icon(
            key: const ValueKey('trace-step'),
            onPressed: _running || _frame.complete ? null : _step,
            icon: const Icon(Icons.skip_next_rounded, size: 18),
            label: Text(ar ? 'خطوة' : 'Step'),
          ),
        ),
        Tooltip(
          message: _running
              ? (ar
                    ? 'إيقاف التتبع مؤقتاً لفحص القيم'
                    : 'Pause the trace to inspect the current state')
              : (ar
                    ? 'تنفيذ الخطوات تلقائياً حتى نهاية المثال'
                    : 'Run the preset automatically to completion'),
          child: FilledButton.icon(
            key: const ValueKey('trace-run'),
            onPressed: _frame.complete ? null : _toggleRun,
            icon: Icon(
              _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 18,
            ),
            label: Text(
              _running ? (ar ? 'إيقاف مؤقت' : 'Pause') : (ar ? 'تشغيل' : 'Run'),
            ),
          ),
        ),
        Tooltip(
          message: ar
              ? 'إيقاف التنفيذ وإعادة المثال الحالي إلى بدايته'
              : 'Stop execution and reset the current preset',
          child: OutlinedButton.icon(
            key: const ValueKey('trace-reset'),
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: Text(ar ? 'إعادة' : 'Reset'),
          ),
        ),
      ],
    );
  }
}
