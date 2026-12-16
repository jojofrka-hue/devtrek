/// Trace primitives shared by the algorithm visualiser: the preset selector,
/// one immutable playback frame and the recorder the generators write through.
enum TracePreset { arraySum, bubbleSort, linearSearch }

extension TracePresetLabel on TracePreset {
  String label(bool ar) => switch (this) {
    TracePreset.arraySum => ar ? 'مجموع المصفوفة / الحلقة' : 'Array Sum / Loop',
    TracePreset.bubbleSort =>
      ar ? 'الترتيب الفقاعي خطوة بخطوة' : 'Bubble Sort Step-by-Step',
    TracePreset.linearSearch => ar ? 'البحث الخطي' : 'Linear Search',
  };
}

class TraceFrame {
  TraceFrame({
    this.line,
    required Map<String, int?> variables,
    required List<int> array,
    Map<int, String> pointers = const {},
    Set<int> written = const {},
    required this.explanation,
    required this.explanationAr,
    this.complete = false,
  }) : variables = Map.unmodifiable(variables),
       array = List.unmodifiable(array),
       pointers = Map.unmodifiable(pointers),
       written = Set.unmodifiable(written);

  final int? line;
  final Map<String, int?> variables;
  final List<int> array;
  final Map<int, String> pointers;
  final Set<int> written;
  final String explanation;
  final String explanationAr;
  final bool complete;

  String note(bool ar) => ar ? explanationAr : explanation;
}

class TraceRecorder {
  TraceRecorder(String source, List<String> names)
    : lines = source.split('\n'),
      variables = {for (final name in names) name: null} {
    frames.add(
      TraceFrame(
        variables: variables,
        array: array,
        explanation: 'Press Step to execute the first C statement. Values appear after initialization.',
        explanationAr: 'اضغط خطوة لتنفيذ أول تعليمة C. تظهر القيم بعد التهيئة.',
      ),
    );
  }

  final List<String> lines;
  final Map<String, int?> variables;
  final List<int> array = [];
  final List<TraceFrame> frames = [];

  void record(
    String statement,
    String en,
    String ar, {
    Map<int, String> pointers = const {},
    Set<int> written = const {},
    bool complete = false,
  }) {
    final line = lines.indexWhere((line) => line.trim() == statement);
    assert(line >= 0, 'Trace statement must exist in the displayed C source.');
    frames.add(
      TraceFrame(
        line: line + 1,
        variables: variables,
        array: array,
        pointers: pointers,
        written: written,
        explanation: en,
        explanationAr: ar,
        complete: complete,
      ),
    );
  }

  /// Sets a scalar to its initial value and records the matching declaration.
  /// The three generators repeat this two-step for every local, so folding it
  /// here removes the boilerplate without changing the frames produced.
  void initVar(String name, int value, String statement, String en, String ar) {
    variables[name] = value;
    record(statement, en, ar);
  }
}
