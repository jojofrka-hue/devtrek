import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../services/sort_engine.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../widgets/common.dart';
import 'sort_visualizer_render.dart';
import 'sort_visualizer_widgets.dart';

/// Steps a sort or search run through frame by frame against live bars.
///
/// Reached from the learning track and the tools rail; it shares no state with
/// the trace view, since each page owns its own engine and playback timer.
class SortVisualizerPage extends StatefulWidget {
  const SortVisualizerPage({super.key});

  @override
  State<SortVisualizerPage> createState() => _SortVisualizerPageState();
}

class _SortVisualizerPageState extends State<SortVisualizerPage> {
  static const _sortAlgorithms = ['bubble', 'insertion', 'selection', 'quick'];
  static const _searchAlgorithms = ['linear', 'binary'];
  static const _delays = {1: 480, 2: 200, 3: 70};

  String _mode = 'sort';
  String _algorithm = 'bubble';
  int _speed = 2;

  int _seed = 7;
  List<int> _values = randomValues(12, seed: 7);
  List<VisFrame> _frames = const [];
  int _index = 0;
  int _target = 0;
  int? _foundIndex;
  bool _playing = false;
  Timer? _timer;

  bool get _isSearch => _mode == 'search';

  int get _maxValue => _values.fold(0, math.max);

  VisFrame get _frame => _frames.isEmpty
      ? VisFrame(values: _values)
      : _frames[_index.clamp(0, _frames.length - 1)];

  /// Counted by replaying the frames up to the playhead rather than stored per
  /// frame, so stepping backwards cannot leave the totals out of sync.
  int get _liveComparisons {
    var count = 0;
    for (var i = 0; i <= _index && i < _frames.length; i++) {
      final frame = _frames[i];
      if (_isSearch ? frame.candidate != null : frame.compare.isNotEmpty) {
        count++;
      }
    }
    return count;
  }

  int get _liveSwaps {
    var count = 0;
    for (var i = 0; i <= _index && i < _frames.length; i++) {
      if (_frames[i].swapped.isNotEmpty) count++;
    }
    return count;
  }

  @override
  void initState() {
    super.initState();
    _buildFrames();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Replays the selected algorithm and records one frame per step, so playback
  /// and scrubbing stay pure rendering with no state carried between frames.
  void _buildFrames() {
    _timer?.cancel();
    _playing = false;
    _index = 0;
    _foundIndex = null;

    if (_isSearch) {
      _buildSearchFrames();
      return;
    }
    _frames = _sortRun(_algorithm, _values).frames.map(_fromSort).toList();
  }

  /// Search is only defined over a sorted array, so the array is sorted here and
  /// doubles as the finished output. The target is drawn from the values
  /// themselves, which keeps a hit reachable instead of relying on luck.
  void _buildSearchFrames() {
    final sorted = [..._values]..sort();
    _values = sorted;
    _target = sorted[math.Random(_seed * 31).nextInt(sorted.length)];
    final run = _algorithm == 'binary'
        ? binarySearch(sorted, _target)
        : linearSearch(sorted, _target);
    _frames = run.frames.map(_fromSearch).toList();
    _foundIndex = run.resultIndex;
  }

  SortRun _sortRun(String algorithm, List<int> values) => switch (algorithm) {
    'insertion' => insertionSort(values),
    'selection' => selectionSort(values),
    'quick' => quickSort(values),
    _ => bubbleSort(values),
  };

  VisFrame _fromSort(SortFrame frame) => VisFrame(
    values: frame.values,
    compare: frame.compare,
    swapped: frame.swapped,
    pivot: frame.pivot,
    sorted: frame.sorted,
  );

  VisFrame _fromSearch(SearchFrame frame) => VisFrame(
    values: frame.values,
    checked: frame.checked,
    candidate: frame.candidate,
    found: frame.found,
  );

  /// Starting from the finished frame rewinds first, so the button reads as
  /// "play the run again" once the animation has run out.
  void _togglePlay() {
    if (_playing) {
      _timer?.cancel();
      setState(() => _playing = false);
      return;
    }
    if (_frames.isEmpty) return;
    if (_index >= _frames.length - 1) {
      setState(() {
        _index = 0;
        _foundIndex = null;
      });
    }
    setState(() => _playing = true);
    _timer = Timer.periodic(Duration(milliseconds: _delays[_speed] ?? 200), (
      timer,
    ) {
      if (_index >= _frames.length - 1) {
        timer.cancel();
        setState(() => _playing = false);
        return;
      }
      setState(() => _index++);
    });
  }

  void _newArray() {
    setState(() {
      _seed++;
      _values = randomValues(12, seed: _seed);
      _buildFrames();
    });
  }

  void _setMode(String mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _algorithm = mode == 'sort' ? _sortAlgorithms.first : 'linear';
      _buildFrames();
    });
  }

  void _setAlgorithm(String? algorithm) {
    if (algorithm == null || algorithm == _algorithm) return;
    setState(() {
      _algorithm = algorithm;
      _buildFrames();
    });
  }

  String _algorithmName(AppStrings s) => algorithmLabel(s, _algorithm);

  List<String> get _choices => _isSearch ? _searchAlgorithms : _sortAlgorithms;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    final s = context.s;

    return Scaffold(
      backgroundColor: palette.sidebar,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            PageHeader(title: s.t('visualizerTitle'), titleFontSize: 22),
            const SizedBox(height: 8),
            ModeSwitch(mode: _mode, onSelect: _setMode),
            const SizedBox(height: 14),
            AlgorithmPicker(
              algorithm: _algorithm,
              choices: _choices,
              onChanged: _setAlgorithm,
            ),
            if (_isSearch) ...[
              const SizedBox(height: 12),
              TargetRow(target: _target),
            ],
            const SizedBox(height: 18),
            SortBars(frame: _frame, maxValue: _maxValue),
            const SizedBox(height: 12),
            CounterRow(
              index: _index,
              total: _frames.length,
              comparisons: _liveComparisons,
              swaps: _liveSwaps,
              showSwaps: !_isSearch,
            ),
            const SizedBox(height: 14),
            SpeedSlider(
              speed: _speed,
              onChanged: (value) => setState(() => _speed = value),
            ),
            const SizedBox(height: 4),
            PlayPauseButton(playing: _playing, onPressed: _togglePlay),
            const SizedBox(height: 10),
            NewArrayButton(onPressed: _newArray),
            const SizedBox(height: 14),
            SortStatusCard(note: _statusNote(s)),
          ],
        ),
      ),
    );
  }

  /// What the page says about the current step: the running algorithm while the
  /// frames last, then the outcome.
  SortNote _statusNote(AppStrings s) {
    final running = '${s.t('algorithm')}: ${_algorithmName(s)}';
    final done = _frames.isNotEmpty && _index >= _frames.length - 1;
    if (!_isSearch) {
      return done
          ? (text: s.t('sortedNote'), color: green, icon: Icons.check_circle)
          : (text: running, color: green, icon: Icons.bar_chart);
    }
    if (!done) return (text: running, color: blue, icon: Icons.search);
    final found = _foundIndex;
    if (found != null && found >= 0) {
      return (
        text: s.t('foundAt').replaceAll('{i}', '$found'),
        color: green,
        icon: Icons.my_location,
      );
    }
    return (text: s.t('notFound'), color: red, icon: Icons.search_off);
  }
}
