import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'code_runner.dart';
import 'playground_result_view.dart';
import 'playground_samples.dart';

/// Standalone playground: edit a sample, supply stdin, run it through the local
/// toolchain and read stdout, stderr and compile diagnostics separately.
class PlaygroundPage extends StatefulWidget {
  const PlaygroundPage({super.key, this.runner});

  final CodeRunner? runner;

  @override
  State<PlaygroundPage> createState() => _PlaygroundPageState();
}

class _PlaygroundPageState extends State<PlaygroundPage> {
  late final CodeRunner _runner = widget.runner ?? CodeRunner();
  PlayLanguage _language = PlayLanguage.c;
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

  void _switchLanguage(PlayLanguage language) {
    setState(() {
      _language = language;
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
    final outcome = _outcome;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('playgroundTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          PlaygroundToolchainBanner(
            detecting: _detecting,
            c: _runner.c,
            python: _runner.python,
          ),
          const SizedBox(height: 14),
          _languageToggle(),
          const SizedBox(height: 14),
          _samplePicker(s),
          const SizedBox(height: 14),
          _editor(),
          const SizedBox(height: 12),
          _stdinField(s),
          const SizedBox(height: 14),
          BigButton(
            label: s.t('run'),
            icon: Icons.play_arrow_rounded,
            onPressed: _running ? null : _run,
          ),
          if (_running) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(minHeight: 3),
          ],
          if (outcome != null)
            PlaygroundOutputView(outcome: outcome, language: _language),
        ],
      ),
    );
  }

  Widget _languageToggle() => SegmentedButton<PlayLanguage>(
    segments: const [
      ButtonSegment(
        value: PlayLanguage.c,
        label: Text('C'),
        icon: Icon(Icons.code_rounded),
      ),
      ButtonSegment(
        value: PlayLanguage.python,
        label: Text('Python'),
        icon: Icon(Icons.terminal_rounded),
      ),
    ],
    selected: {_language},
    showSelectedIcon: false,
    onSelectionChanged: (selection) => _switchLanguage(selection.first),
  );

  /// The dropdown is keyed on the language so switching rebuilds it with the
  /// new sample list instead of showing the previous language's selection.
  Widget _samplePicker(AppStrings s) {
    final samples = playgroundSamples[_language]!;
    return Row(
      children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            key: ValueKey('samples-$_language'),
            initialValue: _sampleIndex,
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

  /// Source is always left-to-right: an Arabic interface must not mirror the
  /// braces, and the placeholders are literal code.
  Widget _editor() {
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
          keyboardType: TextInputType.multiline,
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
}
