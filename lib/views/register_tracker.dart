import 'dart:async';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../machine_structure/cpu_emulator.dart';
import '../theme/app_theme.dart';
import 'register_tracker_editor.dart';
import 'register_tracker_help.dart';
import 'register_tracker_state_view.dart';

/// A tiny, hand-built CPU emulator for the Structure Machine track.
///
/// Learners write a small assembly program and watch the fetch–decode–execute
/// cycle move through registers (R0–R3 + PC) and 16 memory cells. The machine
/// and its assembler live in `machine_structure/cpu_emulator.dart`; this view
/// owns the run controls, the trace log and every animation.
class RegisterTracker extends StatefulWidget {
  const RegisterTracker({super.key});

  @override
  State<RegisterTracker> createState() => _RegisterTrackerState();
}

class _RegisterTrackerState extends State<RegisterTracker> {
  late final TextEditingController _src = TextEditingController(
    text: cpuSamples.first.code,
  );
  AssembledProgram _program = const AssembledProgram([], {}, null);
  final Cpu _cpu = Cpu();
  final List<String> _log = [];
  Timer? _runner;
  int? _flashReg;
  int? _flashMem;
  int _sampleIndex = 0;

  @override
  void initState() {
    super.initState();
    _program = assembleProgram(_src.text);
  }

  @override
  void dispose() {
    _runner?.cancel();
    _src.dispose();
    super.dispose();
  }

  bool get _running => _runner != null;
  bool get _canStep =>
      !_running &&
      _program.error == null &&
      _program.code.isNotEmpty &&
      !_cpu.halted &&
      _cpu.error == null;

  void _resetVm() {
    _runner?.cancel();
    _runner = null;
    _cpu.reset();
    _log.clear();
    _flashReg = null;
    _flashMem = null;
  }

  void _reparse() {
    setState(() {
      _program = assembleProgram(_src.text);
      _resetVm();
    });
  }

  void _loadSample(int index) {
    setState(() {
      _sampleIndex = index;
      _src.text = cpuSamples[index].code;
      _program = assembleProgram(_src.text);
      _resetVm();
    });
  }

  void _reset() {
    setState(_resetVm);
  }

  int _valueOf(String token) {
    final reg = regIndexOf(token);
    return reg != null ? _cpu.regs[reg] : immediateOf(token)!;
  }

  int _targetOf(String token) {
    final byLabel = _program.labels[token];
    return byLabel ?? immediateOf(token)!;
  }

  /// Executes a single instruction, mutating [_cpu] and appending a trace line.
  void _stepOnce() {
    if (_cpu.halted || _cpu.error != null) return;
    if (_cpu.pc < 0 || _cpu.pc >= _program.code.length) {
      _cpu.halted = true;
      _log.insert(0, 'PC=${_cpu.pc}  end of program → HALT');
      return;
    }
    final instr = _program.code[_cpu.pc];
    final fetch = 'PC=${_cpu.pc}  ${instr.text}';
    _cpu.steps++;
    _flashReg = null;
    _flashMem = null;

    final result = _execute(instr);
    _cpu.pc = result.nextPc;
    _log.insert(0, '$fetch   →   ${result.effect}');
    _applyRunawayGuards();
  }

  /// Runs the fetched instruction and reports what the trace should say plus the
  /// PC to continue from. Only the machine's operands are touched here; the
  /// step counter, the flash marks and the halt guards stay with the caller so
  /// every opcode is bookkept the same way.
  ({String effect, int nextPc}) _execute(CpuInstruction instr) {
    final fallThrough = _cpu.pc + 1;
    switch (instr.op) {
      case 'MOV':
        final r = regIndexOf(instr.args[0])!;
        _cpu.regs[r] = _valueOf(instr.args[1]);
        _flashReg = r;
        return (effect: 'R$r = ${_cpu.regs[r]}', nextPc: fallThrough);
      case 'LOAD':
        final r = regIndexOf(instr.args[0])!;
        final addr = memAddrOf(instr.args[1])!;
        _cpu.regs[r] = _cpu.memory[addr];
        _flashReg = r;
        _flashMem = addr;
        return (
          effect: 'R$r = mem[$addr] = ${_cpu.regs[r]}',
          nextPc: fallThrough,
        );
      case 'STORE':
        final r = regIndexOf(instr.args[0])!;
        final addr = memAddrOf(instr.args[1])!;
        _cpu.memory[addr] = _cpu.regs[r];
        _flashMem = addr;
        return (
          effect: 'mem[$addr] = R$r = ${_cpu.regs[r]}',
          nextPc: fallThrough,
        );
      case 'ADD':
      case 'SUB':
        return _accumulate(instr, fallThrough, _valueOf(instr.args[1]));
      case 'INC':
      case 'DEC':
        return _accumulate(instr, fallThrough, instr.op == 'DEC' ? -1 : 1);
      case 'JMP':
        final target = _targetOf(instr.args[0]);
        return (effect: 'jump → PC=$target', nextPc: target);
      case 'JZ':
        return _jumpIfZero(instr, fallThrough);
      case 'HALT':
        _cpu.halted = true;
        return (effect: 'HALT', nextPc: fallThrough);
      default:
        _cpu.error = 'Unknown instruction ${instr.op}';
        return (effect: _cpu.error!, nextPc: fallThrough);
    }
  }

  /// ADD/SUB and INC/DEC are the same register write with opposite signs.
  ({String effect, int nextPc}) _accumulate(
    CpuInstruction instr,
    int nextPc,
    int delta,
  ) {
    final r = regIndexOf(instr.args[0])!;
    _cpu.regs[r] += delta;
    _flashReg = r;
    return (effect: 'R$r = ${_cpu.regs[r]}', nextPc: nextPc);
  }

  ({String effect, int nextPc}) _jumpIfZero(CpuInstruction instr, int nextPc) {
    final r = regIndexOf(instr.args[0])!;
    if (_cpu.regs[r] != 0) {
      return (effect: 'R$r = ${_cpu.regs[r]} ≠ 0 → no jump', nextPc: nextPc);
    }
    final target = _targetOf(instr.args[1]);
    return (effect: 'R$r == 0 → jump PC=$target', nextPc: target);
  }

  /// Two stops a learner cannot impose on their own program: a loop that runs
  /// forever, and a PC that walks off the end of the listing.
  void _applyRunawayGuards() {
    if (_cpu.steps >= cpuMaxSteps && !_cpu.halted && _cpu.error == null) {
      _cpu.error = 'Stopped after $cpuMaxSteps steps (possible infinite loop)';
    }
    if (!_cpu.halted && _cpu.pc >= _program.code.length && _cpu.error == null) {
      _cpu.halted = true;
    }
  }

  void _step() {
    if (!_canStep) return;
    setState(_stepOnce);
  }

  /// Steps on a timer, and clears the timer itself when the machine stops, so a
  /// halted program never leaves a periodic callback running behind the page.
  void _run() {
    if (_running) return;
    if (_program.error != null || _cpu.halted || _cpu.error != null) return;
    setState(() {
      _runner = Timer.periodic(const Duration(milliseconds: 340), _onTick);
    });
  }

  void _onTick(Timer timer) {
    if (!mounted) {
      timer.cancel();
      return;
    }
    if (_cpu.halted || _cpu.error != null || _cpu.steps >= cpuMaxSteps) {
      timer.cancel();
      setState(() => _runner = null);
      return;
    }
    setState(_stepOnce);
  }

  void _stop() {
    _runner?.cancel();
    setState(() => _runner = null);
  }

  /// Worst state wins: an error is more urgent than a timer still ticking.
  ({String label, Color color}) _status(bool ar) {
    if (_program.error != null || _cpu.error != null) {
      return (label: ar ? 'خطأ' : 'ERROR', color: red);
    }
    if (_running) return (label: ar ? 'يعمل' : 'RUNNING', color: green);
    if (_cpu.halted) return (label: ar ? 'توقف' : 'HALTED', color: amber);
    return (label: ar ? 'جاهز' : 'READY', color: blue);
  }

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TrackerHeader(
          status: _status(ar),
          steps: _cpu.steps,
          onHelp: () => showInstructionHelp(context, ar),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 5,
                child: TrackerEditor(
                  controller: _src,
                  sampleIndex: _sampleIndex,
                  programError: _program.error,
                  canStep: _canStep,
                  running: _running,
                  onSelectSample: _loadSample,
                  onTextChanged: _reparse,
                  onStep: _step,
                  onRun: _run,
                  onStop: _stop,
                  onReset: _reset,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 6,
                child: TrackerStateColumn(
                  regs: _cpu.regs,
                  pc: _cpu.pc,
                  flashReg: _flashReg,
                  memory: _cpu.memory,
                  flashMem: _flashMem,
                  code: _program.code,
                  halted: _cpu.halted,
                  cpuError: _cpu.error,
                  programError: _program.error,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TrackerLogPanel(log: _log),
      ],
    );
  }
}
