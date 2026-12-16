import 'package:coding_quest/views/algorithm_trace_data.dart';
import 'package:flutter_test/flutter_test.dart';

/// Assertions over the generated trace frames themselves, with no widget tree.
///
/// These lock the exact sequences the visualiser shows, so they are the guard
/// that keeps a refactor of [AlgorithmTrace] from silently changing what a
/// student sees step by step.

/// Asserts every pointer and written index on [frame] is a valid array offset.
void _expectFrameIndexInRange(TraceFrame frame) {
  for (final index in {...frame.pointers.keys, ...frame.written}) {
    expect(index, inInclusiveRange(0, frame.array.length - 1));
  }
}

/// Checks one bubble-sort frame against its predecessor, dispatching on the
/// source statement so the test body stays a thin loop that tallies counters.
/// Returns the number of swap writes this frame contributes (0 or 1).
int _expectBubbleFrame({
  required AlgorithmTraceData data,
  required TraceFrame frame,
  required TraceFrame previous,
  required bool isComparison,
}) {
  final statement = data.lines[frame.line! - 1].trim();
  final j = frame.variables['j'];
  if (isComparison) {
    expect(frame.pointers.keys, [j, j! + 1]);
    expect(frame.array, previous.array);
    return 0;
  }
  switch (statement) {
    case 'temp = a[j];':
      expect(frame.variables['temp'], previous.array[j!]);
      expect(frame.array, previous.array);
    case 'a[j] = a[j + 1];':
      expect(frame.array[j!], previous.array[j + 1]);
      expect(frame.array[j], frame.array[j + 1]);
      expect(frame.written, {j});
      expect(frame.variables['temp'], previous.variables['temp']);
      return 1;
    case 'a[j + 1] = temp;':
      expect(frame.array[j! + 1], previous.variables['temp']);
      expect(frame.written, {j + 1});
      return 1;
    default:
      if (previous.array.isNotEmpty) {
        expect(frame.array, previous.array);
        expect(frame.written, isEmpty);
      }
  }
  return 0;
}

void main() {
  /// The frame for [line]'s statement, resolved by the source text rather than
  /// an index so the presets can be reordered without rewriting every expect.
  List<TraceFrame> framesAtLine(AlgorithmTraceData data, String statement) =>
      data.frames
          .where(
            (frame) =>
                frame.line != null &&
                data.lines[frame.line! - 1].trim() == statement,
          )
          .toList();

  group('C preset execution frames', () {
    for (final preset in TracePreset.values) {
      test('${preset.name} has immutable, bilingual, bounded frames', () {
        final data = AlgorithmTraceData.forPreset(preset);
        expect(data.frames.first.line, isNull);
        expect(data.frames.first.array, isEmpty);
        expect(data.frames.first.variables.values, everyElement(isNull));
        expect(data.frames.where((frame) => frame.complete), [
          data.frames.last,
        ]);
        for (final frame in data.frames.skip(1)) {
          expect(frame.line, inInclusiveRange(1, data.lines.length));
          expect(data.lines[frame.line! - 1].trim(), isNot('}'));
          expect(frame.explanation, isNotEmpty);
          expect(frame.explanationAr, isNotEmpty);
          _expectFrameIndexInRange(frame);
        }
        final last = data.frames.last;
        expect(data.lines[last.line! - 1].trim(), 'return 0;');
        expect(() => last.array.add(0), throwsUnsupportedError);
        expect(() => last.variables['i'] = 99, throwsUnsupportedError);
        expect(() => data.frames.clear(), throwsUnsupportedError);
      });
    }

    test('sum initializes, reads all elements and exits at the bound', () {
      final data = AlgorithmTraceData.forPreset(TracePreset.arraySum);
      final reads = framesAtLine(data, 'sum += a[i];');
      expect(reads.map((frame) => frame.variables['sum']), [3, 4, 8, 9, 14]);
      expect(reads.map((frame) => frame.pointers.keys.single), [0, 1, 2, 3, 4]);
      expect(data.frames.last.variables, {'n': 5, 'i': 5, 'sum': 14});
      expect(data.frames.last.array, [3, 1, 4, 1, 5]);
      expect(
        data.frames[data.frames.length - 2].explanation,
        contains('false; leave the loop'),
      );
      expect(data.frames.every((frame) => frame.written.isEmpty), isTrue);
    });

    test(
      'bubble sort records comparisons and each separate swap assignment',
      () {
        final data = AlgorithmTraceData.forPreset(TracePreset.bubbleSort);
        var comparisons = 0;
        var writes = 0;
        for (var index = 1; index < data.frames.length; index++) {
          final frame = data.frames[index];
          final isComparison =
              data.lines[frame.line! - 1].trim() == 'if (a[j] > a[j + 1]) {';
          if (isComparison) {
            comparisons++;
          }
          writes += _expectBubbleFrame(
            data: data,
            frame: frame,
            previous: data.frames[index - 1],
            isComparison: isComparison,
          );
        }
        expect(comparisons, 10);
        expect(writes, 8);
        expect(data.frames.last.array, [1, 2, 4, 5, 8]);
        expect(data.frames.last.variables['i'], 4);
        expect(data.frames.first.array, isEmpty);
        expect(data.frames[1].array, [5, 1, 4, 2, 8]);
      },
    );

    test('linear search skips mismatches and breaks at the matching index', () {
      final data = AlgorithmTraceData.forPreset(TracePreset.linearSearch);
      final matches = framesAtLine(data, 'if (a[i] == target) {');
      expect(matches.map((frame) => frame.variables['i']), [0, 1, 2]);
      expect(matches.map((frame) => frame.variables['result']), [-1, -1, -1]);
      expect(matches.first.explanation, contains('not equal'));
      expect(matches.last.explanation, contains('a match'));
      expect(data.frames.last.variables, {
        'n': 5,
        'i': 2,
        'target': 19,
        'result': 2,
      });
      final beforeReturn = data.frames[data.frames.length - 2];
      expect(data.lines[beforeReturn.line! - 1].trim(), 'break;');
      expect(data.frames.last.array, [12, 7, 19, 4, 11]);
    });
  });
}
