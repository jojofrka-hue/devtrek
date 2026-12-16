import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../playground/code_runner.dart';
import '../playground/playground_samples.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'algorithm_trace.dart';
import 'fx.dart';
import 'playground_mode.dart';
import 'playground_output.dart';

class PlaygroundView extends StatefulWidget {
  const PlaygroundView({super.key, this.runner});

  final CodeRunner? runner;

  @override
  State<PlaygroundView> createState() => _PlaygroundViewState();
}

class _PlaygroundViewState extends State<PlaygroundView> {
  late final CodeRunner _runner = widget.runner ?? CodeRunner();
  PlayMode _mode = PlayMode.c;
  final Map<PlayLanguage, TextEditingController> _code = {
    for (final language in PlayLanguage.values)
      language: TextEditingController(
        text: playgroundSamples[language]!.first.code,
      ),
  };
  final TextEditingController _stdin = TextEditingController();
  int _sampleIndex = 0;
  RunOutcome? _outcome;
  bool _running = false;
  bool _detecting = true;

  PlayLanguage get _language =>
      _mode == PlayMode.python ? PlayLanguage.python : PlayLanguage.c;

  @override
  void initState() {
    super.initState();
    _detect();
  }

  Future<void> _detect() async {
    await _runner.detect();
    if (mounted) setState(() => _detecting = false);
  }

  @override
  void dispose() {
    for (final controller in _code.values) {
      controller.dispose();
    }
    _stdin.dispose();
    super.dispose();
  }

  void _switchMode(PlayMode mode) {
    setState(() {
      _mode = mode;
      _sampleIndex = 0;
      _outcome = null;
    });
  }

  void _loadSample(int index) {
    setState(() {
      _sampleIndex = index;
      _code[_language]!.text = playgroundSamples[_language]![index].code;
      _outcome = null;
    });
  }

  Future<void> _run() async {
    setState(() {
      _running = true;
      _outcome = null;
    });
    final result = await _runner.run(
      _language,
      _code[_language]!.text,
      input: _stdin.text,
    );
    if (mounted) {
      setState(() {
        _outcome = result;
        _running = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titleRow(s),
          const SizedBox(height: 14),
          _modeSwitch(s),
          const SizedBox(height: 14),
          if (_mode != PlayMode.trace) ...[
            ToolchainBanner(
              detecting: _detecting,
              language: _language,
              cInfo: _runner.c,
              pyInfo: _runner.python,
            ),
            const SizedBox(height: 14),
          ],
          Expanded(
            child: _mode == PlayMode.trace
                ? const AlgorithmTrace()
                : _codeWorkspace(s),
          ),
        ],
      ),
    );
  }

  Widget _titleRow(AppStrings s) {
    return Row(
      children: [
        Icon(Icons.terminal_rounded, color: green, size: 24),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            s.t('playgroundTitle'),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  Widget _modeSwitch(AppStrings s) {
    final arabic = s.isArabic;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final entry in playgroundModes)
          Tooltip(
            message: arabic ? entry.tipAr : entry.tipEn,
            child: ModeButton(
              icon: entry.icon,
              label: arabic ? entry.labelAr : entry.labelEn,
              color: entry.color,
              selected: _mode == entry.mode,
              onTap: () => _switchMode(entry.mode),
            ),
          ),
      ],
    );
  }

  static const double _stackBreakpoint = 700;
  static const double _editorHeight = 520;
  static const double _outputHeight = 280;

  /// Editor beside the output while there is room, stacked under it when not.
  Widget _codeWorkspace(AppStrings s) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _stackBreakpoint) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  // The stacked editor has no natural height, so it is sized
                  // from the font scale to keep the same lines visible.
                  height:
                      _editorHeight * MediaQuery.textScalerOf(context).scale(1),
                  child: _editorPane(s),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: _outputHeight,
                  child: RunOutputView(outcome: _outcome, language: _language),
                ),
              ],
            ),
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 5, child: _editorPane(s)),
            const SizedBox(width: 16),
            Expanded(
              flex: 6,
              child: RunOutputView(outcome: _outcome, language: _language),
            ),
          ],
        );
      },
    );
  }

  Widget _editorPane(AppStrings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _samplePicker(s),
        const SizedBox(height: 12),
        Expanded(child: _codeField()),
        const SizedBox(height: 12),
        _stdinField(s),
        const SizedBox(height: 12),
        _runButton(s),
        if (_running) ...[
          const SizedBox(height: 10),
          const LinearProgressIndicator(minHeight: 3),
        ],
      ],
    );
  }

  Widget _samplePicker(AppStrings s) {
    final samples = playgroundSamples[_language]!;
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            key: ValueKey('samples-$_language'),
            initialValue: _sampleIndex,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: s.t('playgroundSamples'),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              for (var i = 0; i < samples.length; i++)
                DropdownMenuItem(
                  value: i,
                  child: Text(samples[i].title(s.isArabic)),
                ),
            ],
            onChanged: (index) {
              if (index != null) _loadSample(index);
            },
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: s.t('resetCode'),
          onPressed: () => _loadSample(_sampleIndex),
          icon: const Icon(Icons.restart_alt_rounded),
        ),
      ],
    );
  }

  Widget _codeField() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2E),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: TextField(
          controller: _code[_language],
          maxLines: null,
          expands: true,
          textAlignVertical: TextAlignVertical.top,
          cursorColor: green,
          style: const TextStyle(
            color: Colors.white,
            fontFamily: 'monospace',
            fontSize: 14,
            height: 1.5,
          ),
          decoration: InputDecoration.collapsed(
            hintText: _language == PlayLanguage.c
                ? '#include <stdio.h>'
                : 'print("...")',
            hintStyle: const TextStyle(color: Colors.white38),
          ),
        ),
      ),
    );
  }

  Widget _stdinField(AppStrings s) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: TextField(
        controller: _stdin,
        maxLines: 2,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
        decoration: InputDecoration(
          labelText: s.t('playgroundStdin'),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }

  Widget _runButton(AppStrings s) {
    final isC = _language == PlayLanguage.c;
    return HoverScale(
      hoverScale: 1.01,
      glow: _running ? null : green,
      radius: 16,
      child: Tooltip(
        message: isC
            ? (s.isArabic
                  ? 'ترجمة كود C وتشغيله محلياً باستخدام الإدخال المحدد'
                  : 'Compile and run C locally with the supplied input')
            : (s.isArabic
                  ? 'تشغيل Python محلياً باستخدام الإدخال المحدد'
                  : 'Run Python locally with the supplied input'),
        child: BigButton(
          label: s.t('run'),
          icon: Icons.play_arrow_rounded,
          onPressed: _running ? null : _run,
        ),
      ),
    );
  }
}
