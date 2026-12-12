import 'dart:async';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../machine_structure/cpu_emulator.dart';
import '../theme/app_theme.dart';
import 'desktop_theme.dart';
import 'fx.dart';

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

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    final palette = desktopPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(ar, palette),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: _editorColumn(ar, palette)),
              const SizedBox(width: 16),
              Expanded(flex: 6, child: _stateColumn(ar, palette)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _logPanel(ar, palette),
      ],
    );
  }

  Widget _header(bool ar, DesktopPalette palette) {
    return Row(
      children: [
        Icon(Icons.memory_rounded, color: blue, size: 22),
        const SizedBox(width: 10),
        Text(
          ar
              ? 'محاكي المعالج وتتبع المسجلات'
              : 'CPU Emulator & Register Tracker',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 12),
        _statusChip(ar, palette),
        const Spacer(),
        IconButton(
          tooltip: ar ? 'تعليمات' : 'Instruction set',
          onPressed: () => _showHelp(ar),
          icon: Icon(Icons.help_outline_rounded, color: palette.subtle),
        ),
      ],
    );
  }

  Widget _statusChip(bool ar, DesktopPalette palette) {
    final (:label, :color) = _status(ar);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 9, color: color),
          const SizedBox(width: 6),
          Text(
            '$label · ${_cpu.steps} ${ar ? 'خطوة' : 'steps'}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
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

  Widget _editorColumn(bool ar, DesktopPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < cpuSamples.length; i++)
              _sampleChip(i, ar, palette),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: palette.sidebar,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.cardBorder, width: 1.5),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: TextField(
              controller: _src,
              onChanged: (_) => _reparse(),
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 13.5,
                height: 1.5,
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isCollapsed: true,
              ),
            ),
          ),
        ),
        if (_program.error != null) ...[
          const SizedBox(height: 8),
          _errorBanner(_program.error!),
        ],
        const SizedBox(height: 10),
        _controls(ar, palette),
      ],
    );
  }

  Widget _sampleChip(int index, bool ar, DesktopPalette palette) {
    final selected = index == _sampleIndex;
    return HoverScale(
      hoverScale: 1.05,
      glow: blue,
      radius: 10,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _loadSample(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? blue.withValues(alpha: 0.16) : palette.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? blue : palette.cardBorder,
              width: 1.5,
            ),
          ),
          child: Text(
            ar ? cpuSamples[index].nameAr : cpuSamples[index].nameEn,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: selected ? blue : palette.subtle,
            ),
          ),
        ),
      ),
    );
  }

  Widget _controls(bool ar, DesktopPalette palette) {
    return Row(
      children: [
        Expanded(
          child: _controlButton(
            label: ar ? 'خطوة' : 'Step',
            icon: Icons.skip_next_rounded,
            color: blue,
            onPressed: _canStep ? _step : null,
            palette: palette,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _running
              ? _controlButton(
                  label: ar ? 'إيقاف' : 'Stop',
                  icon: Icons.stop_rounded,
                  color: amber,
                  onPressed: _stop,
                  palette: palette,
                )
              : _controlButton(
                  label: ar ? 'تشغيل' : 'Run',
                  icon: Icons.play_arrow_rounded,
                  color: green,
                  onPressed: _canStep ? _run : null,
                  palette: palette,
                ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _controlButton(
            label: ar ? 'تصفير' : 'Reset',
            icon: Icons.restart_alt_rounded,
            color: palette.subtle,
            onPressed: _reset,
            palette: palette,
          ),
        ),
      ],
    );
  }

  Widget _controlButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
    required DesktopPalette palette,
  }) {
    return SizedBox(
      height: 44,
      child: HoverScale(
        hoverScale: 1.03,
        glow: onPressed == null ? null : color,
        radius: 12,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            disabledBackgroundColor: palette.track,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: onPressed,
          icon: Icon(icon, size: 18, color: Colors.white),
          label: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _stateColumn(bool ar, DesktopPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(ar ? 'المسجلات' : 'REGISTERS', palette),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var r = 0; r < cpuRegisterCount; r++)
              _regCell('R$r', _cpu.regs[r], _flashReg == r, blue, palette),
            _regCell('PC', _cpu.pc, false, purple, palette),
          ],
        ),
        const SizedBox(height: 14),
        _sectionLabel(ar ? 'الذاكرة (16 خلية)' : 'MEMORY (16 cells)', palette),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var a = 0; a < cpuMemorySize; a++)
              _memCell(a, _cpu.memory[a], _flashMem == a, palette),
          ],
        ),
        const SizedBox(height: 14),
        _sectionLabel(ar ? 'البرنامج' : 'PROGRAM', palette),
        const SizedBox(height: 8),
        Expanded(child: _programListing(palette)),
      ],
    );
  }

  Widget _sectionLabel(String text, DesktopPalette palette) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.8,
        color: palette.subtle,
      ),
    );
  }

  Widget _regCell(
    String name,
    int value,
    bool flash,
    Color color,
    DesktopPalette palette,
  ) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 66,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: flash ? color.withValues(alpha: 0.20) : palette.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: flash ? color : palette.cardBorder,
          width: flash ? 2 : 1.5,
        ),
        boxShadow: flash
            ? [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 16)]
            : const [],
      ),
      child: Column(
        children: [
          Text(
            name,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$value',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _memCell(int addr, int value, bool flash, DesktopPalette palette) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 52,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: flash ? green.withValues(alpha: 0.20) : palette.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: flash ? green : palette.cardBorder,
          width: flash ? 2 : 1.5,
        ),
      ),
      child: Column(
        children: [
          Text(
            '[$addr]',
            style: TextStyle(fontSize: 9.5, color: palette.subtle),
          ),
          const SizedBox(height: 1),
          Text(
            '$value',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _programListing(DesktopPalette palette) {
    if (_program.code.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: palette.sidebar,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.cardBorder),
        ),
        alignment: Alignment.center,
        child: Text(
          _program.error ?? '—',
          style: TextStyle(color: palette.subtle, fontSize: 12),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: palette.sidebar,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.cardBorder),
      ),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 6),
        itemCount: _program.code.length,
        itemBuilder: (context, i) {
          final active = i == _cpu.pc && !_cpu.halted && _cpu.error == null;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            color: active ? green.withValues(alpha: 0.16) : Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: active
                      ? const Icon(
                          Icons.play_arrow_rounded,
                          size: 15,
                          color: green,
                        )
                      : Text(
                          '$i',
                          style: TextStyle(fontSize: 11, color: palette.subtle),
                        ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _program.code[i].text,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                      color: active ? green : null,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _logPanel(bool ar, DesktopPalette palette) {
    return Container(
      height: 132,
      width: double.infinity,
      decoration: BoxDecoration(
        color: palette.sidebar,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.cardBorder),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.receipt_long_rounded, size: 14, color: palette.subtle),
              const SizedBox(width: 6),
              Text(
                ar ? 'سجل الجلب والفك والتنفيذ' : 'FETCH · DECODE · EXECUTE',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: palette.subtle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _log.isEmpty
                ? Center(
                    child: Text(
                      ar ? 'اضغط «خطوة» للبدء' : 'Press Step to begin',
                      style: TextStyle(fontSize: 12, color: palette.subtle),
                    ),
                  )
                : ListView.builder(
                    itemCount: _log.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        _log[i],
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: i == 0 ? green : palette.subtle,
                          fontWeight: i == 0
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: red.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: red.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: red),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                color: red,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The instruction set as paste-ready syntax plus what each line does.
  static List<({String syntax, String meaning})> _instructionHelp(bool ar) => [
    (
      syntax: 'MOV R0, 5',
      meaning: ar ? 'ضع قيمة في مسجل' : 'Set a register to a value',
    ),
    (
      syntax: 'MOV R0, R1',
      meaning: ar ? 'انسخ مسجلاً إلى آخر' : 'Copy one register to another',
    ),
    (
      syntax: 'LOAD R0, [3]',
      meaning: ar ? 'اقرأ الذاكرة إلى مسجل' : 'Read memory into a register',
    ),
    (
      syntax: 'STORE R0, [3]',
      meaning: ar ? 'اكتب المسجل في الذاكرة' : 'Write a register to memory',
    ),
    (
      syntax: 'ADD R0, R1',
      meaning: ar ? 'اجمع إلى المسجل' : 'Add into a register',
    ),
    (
      syntax: 'SUB R0, 2',
      meaning: ar ? 'اطرح من المسجل' : 'Subtract from a register',
    ),
    (
      syntax: 'INC R0 / DEC R0',
      meaning: ar ? 'زد / أنقص بواحد' : 'Increment / decrement by one',
    ),
    (
      syntax: 'JMP loop',
      meaning: ar ? 'اقفز إلى عنوان' : 'Jump to a label or line',
    ),
    (
      syntax: 'JZ R0, done',
      meaning: ar
          ? 'اقفز إذا كان المسجل صفراً'
          : 'Jump if the register is zero',
    ),
    (syntax: 'HALT', meaning: ar ? 'أوقف التنفيذ' : 'Stop execution'),
  ];

  void _showHelp(bool ar) {
    final palette = desktopPalette(context);
    final rows = _instructionHelp(ar);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: palette.card,
        title: Text(ar ? 'مجموعة التعليمات' : 'Instruction set'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [for (final row in rows) _helpRow(row, palette)],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(ar ? 'حسناً' : 'Got it'),
          ),
        ],
      ),
    );
  }

  Widget _helpRow(
    ({String syntax, String meaning}) row,
    DesktopPalette palette,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              row.syntax,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(
              row.meaning,
              style: TextStyle(fontSize: 12.5, color: palette.subtle),
            ),
          ),
        ],
      ),
    );
  }
}
