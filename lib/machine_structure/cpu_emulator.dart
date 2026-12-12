// The Structure Machine's built-in CPU: a four-register assembly model with a
// 16-cell memory. Kept free of Flutter so the assembler, the validator and the
// opcode set can be read and tested on their own, away from the animation that
// presents them in the register tracker view.

/// Machine limits, stated once so the view's register and memory grids cannot
/// drift away from what the emulator actually supports.
const int cpuRegisterCount = 4;
const int cpuMemorySize = 16;

/// A step ceiling rather than a real instruction budget: a learner's loop can
/// run forever, so the machine stops itself and reports why.
const int cpuMaxSteps = 500;

/// A ready-to-run program the tracker can load with one tap.
class CpuSample {
  const CpuSample(this.nameEn, this.nameAr, this.code);
  final String nameEn;
  final String nameAr;
  final String code;
}

/// One teaching program per capability of the machine: arithmetic, memory and
/// control flow. The tracker tests step through these listings and assert the
/// trace lines they produce, so changing one has to be a deliberate decision.
const List<CpuSample> cpuSamples = [
  CpuSample('Arithmetic', 'حساب', '''
; Add two numbers, store the result
MOV R0, 5
MOV R1, 7
ADD R0, R1
STORE R0, [0]
LOAD R2, [0]
HALT
'''),
  CpuSample('Memory copy', 'نسخ الذاكرة', '''
; Copy memory[0] into memory[1]
MOV R0, 42
STORE R0, [0]
LOAD R1, [0]
STORE R1, [1]
HALT
'''),
  CpuSample('Countdown loop', 'حلقة عد تنازلي', '''
; Count R0 down to zero
MOV R0, 3
loop:
DEC R0
JZ R0, done
JMP loop
done:
HALT
'''),
];

/// One decoded line of assembly.
///
/// [text] is the canonical form both the listing and the trace print, so a
/// learner cannot see two spellings of the same instruction.
class CpuInstruction {
  const CpuInstruction(this.op, this.args, this.text, this.srcLine);
  final String op;
  final List<String> args;
  final String text;
  final int srcLine;
}

/// The result of assembling a source listing.
///
/// On failure [code] is empty and [error] carries the message to show; the
/// emulator never runs a half-parsed program.
class AssembledProgram {
  const AssembledProgram(this.code, this.labels, this.error);
  final List<CpuInstruction> code;
  final Map<String, int> labels;
  final String? error;
}

/// The machine's whole mutable state: four registers, a small RAM, the program
/// counter and the two flags that stop a run.
class Cpu {
  List<int> regs = List<int>.filled(cpuRegisterCount, 0);
  List<int> memory = List<int>.filled(cpuMemorySize, 0);
  int pc = 0;
  int steps = 0;
  bool halted = false;
  String? error;

  /// Back to the state a freshly assembled program starts from.
  void reset() {
    regs = List<int>.filled(cpuRegisterCount, 0);
    memory = List<int>.filled(cpuMemorySize, 0);
    pc = 0;
    steps = 0;
    halted = false;
    error = null;
  }
}

/// `R0`–`R3`, case-insensitive, or null when the token is not a register.
int? regIndexOf(String token) {
  final match = RegExp(r'^[Rr]([0-3])$').firstMatch(token.trim());
  return match == null ? null : int.parse(match.group(1)!);
}

/// `[n]` as an address, or null when malformed or outside the RAM.
int? memAddrOf(String token) {
  final match = RegExp(r'^\[\s*(\d+)\s*\]$').firstMatch(token.trim());
  if (match == null) return null;
  final addr = int.parse(match.group(1)!);
  return addr >= 0 && addr < cpuMemorySize ? addr : null;
}

/// A bare integer literal, or null when the token is something else.
int? immediateOf(String token) => int.tryParse(token.trim());

/// Drops a `;`/`#` comment and the surrounding whitespace.
String _stripComment(String line) {
  final commentAt = line.indexOf(RegExp(r'[;#]'));
  if (commentAt >= 0) return line.substring(0, commentAt).trim();
  return line.trim();
}

/// Peels a leading `name:` off a line and records where it points.
///
/// The whole assembly fails when a label is malformed or repeated: a jump to a
/// silently wrong address would corrupt the trace the learner is meant to read.
({String rest, String? error}) _readLabel(
  String line,
  Map<String, int> labels, {
  required int at,
  required int lineNumber,
}) {
  final colon = line.indexOf(':');
  if (colon < 0) return (rest: line, error: null);
  final label = line.substring(0, colon).trim();
  if (!RegExp(r'^[A-Za-z_]\w*$').hasMatch(label)) {
    return (rest: line, error: 'Invalid label on line $lineNumber');
  }
  if (labels.containsKey(label)) {
    return (rest: line, error: 'Duplicate label "$label"');
  }
  labels[label] = at;
  return (rest: line.substring(colon + 1).trim(), error: null);
}

/// Turns `OP a, [b]` into an instruction whose `text` is the canonical form the
/// listing and the trace both show, so they can never disagree.
CpuInstruction _toInstruction(String line, int srcLine) {
  final tokens = line
      .split(RegExp(r'[\s,]+'))
      .where((t) => t.isNotEmpty)
      .toList();
  final op = tokens.first.toUpperCase();
  final args = tokens.sublist(1);
  return CpuInstruction(op, args, ([op, ...args]).join(' '), srcLine);
}

/// Parses a whole listing into an executable program.
///
/// Two passes on purpose: labels can point forward, so every line must be
/// counted before a jump target is meaningful. Comments and blank lines are
/// dropped first, which is why `srcLine` keeps the editor's line number and the
/// learner's error messages still point at the right row.
AssembledProgram assembleProgram(String source) {
  final code = <CpuInstruction>[];
  final labels = <String, int>{};
  final lines = source.split('\n');
  for (var li = 0; li < lines.length; li++) {
    var line = _stripComment(lines[li]);
    if (line.isEmpty) continue;

    final (:rest, :error) = _readLabel(
      line,
      labels,
      at: code.length,
      lineNumber: li + 1,
    );
    if (error != null) return AssembledProgram(const [], const {}, error);
    line = rest;
    if (line.isEmpty) continue;

    code.add(_toInstruction(line, li + 1));
  }

  for (final instr in code) {
    final problem = _validate(instr, labels, code.length);
    if (problem != null) {
      return AssembledProgram(
        const [],
        const {},
        'Line ${instr.srcLine}: ${instr.op} $problem',
      );
    }
  }
  return AssembledProgram(code, labels, null);
}

/// Operand shape for one opcode, returned as a message suffix so the banner can
/// print `Line n: OP <problem>`; null means the instruction is runnable.
///
/// A jump target may be a label or a line number up to and including the last
/// one, because a PC past the final instruction is the machine's normal way of
/// saying the program ended.
String? _validate(CpuInstruction instr, Map<String, int> labels, int n) {
  bool isReg(String t) => regIndexOf(t) != null;
  bool isVal(String t) => isReg(t) || immediateOf(t) != null;
  bool isMem(String t) => memAddrOf(t) != null;
  bool isTarget(String t) {
    if (labels.containsKey(t)) return true;
    final v = immediateOf(t);
    return v != null && v >= 0 && v <= n;
  }

  switch (instr.op) {
    case 'MOV':
    case 'ADD':
    case 'SUB':
      if (instr.args.length != 2) return 'expects 2 operands';
      if (!isReg(instr.args[0])) return 'first operand must be a register';
      if (!isVal(instr.args[1])) {
        return 'second operand must be a register or number';
      }
      return null;
    case 'LOAD':
    case 'STORE':
      if (instr.args.length != 2) return 'expects 2 operands';
      if (!isReg(instr.args[0])) return 'first operand must be a register';
      if (!isMem(instr.args[1])) {
        return 'second operand must be memory like [0]';
      }
      return null;
    case 'INC':
    case 'DEC':
      if (instr.args.length != 1) return 'expects 1 register';
      if (!isReg(instr.args[0])) return 'operand must be a register';
      return null;
    case 'JMP':
      if (instr.args.length != 1) return 'expects a label or line';
      if (!isTarget(instr.args[0])) return 'unknown jump target';
      return null;
    case 'JZ':
      if (instr.args.length != 2) return 'expects a register and a target';
      if (!isReg(instr.args[0])) return 'first operand must be a register';
      if (!isTarget(instr.args[1])) return 'unknown jump target';
      return null;
    case 'HALT':
      if (instr.args.isNotEmpty) return 'expects no operands';
      return null;
    default:
      return 'is not a known instruction';
  }
}
