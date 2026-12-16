import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../machine_structure/cpu_emulator.dart';
import '../theme/app_theme.dart';
import 'desktop_theme.dart';

/// State-side presentation for the register tracker: the register + memory
/// grid, the program listing and the fetch/decode/execute log. These read their
/// colours and language from context; the State passes only the machine values.

class TrackerStateColumn extends StatelessWidget {
  const TrackerStateColumn({
    super.key,
    required this.regs,
    required this.pc,
    required this.flashReg,
    required this.memory,
    required this.flashMem,
    required this.code,
    required this.halted,
    required this.cpuError,
    required this.programError,
  });

  final List<int> regs;
  final int pc;
  final int? flashReg;
  final List<int> memory;
  final int? flashMem;
  final List<CpuInstruction> code;
  final bool halted;
  final String? cpuError;
  final String? programError;

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(text: ar ? 'المسجلات' : 'REGISTERS'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var r = 0; r < cpuRegisterCount; r++)
              _RegCell(
                name: 'R$r',
                value: regs[r],
                flash: flashReg == r,
                color: blue,
              ),
            _RegCell(name: 'PC', value: pc, flash: false, color: purple),
          ],
        ),
        const SizedBox(height: 14),
        _SectionLabel(text: ar ? 'الذاكرة (16 خلية)' : 'MEMORY (16 cells)'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var a = 0; a < cpuMemorySize; a++)
              _MemCell(addr: a, value: memory[a], flash: flashMem == a),
          ],
        ),
        const SizedBox(height: 14),
        _SectionLabel(text: ar ? 'البرنامج' : 'PROGRAM'),
        const SizedBox(height: 8),
        Expanded(
          child: _ProgramListing(
            code: code,
            pc: pc,
            halted: halted,
            cpuError: cpuError,
            programError: programError,
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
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
}

class _RegCell extends StatelessWidget {
  const _RegCell({
    required this.name,
    required this.value,
    required this.flash,
    required this.color,
  });

  final String name;
  final int value;
  final bool flash;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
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
}

class _MemCell extends StatelessWidget {
  const _MemCell({
    required this.addr,
    required this.value,
    required this.flash,
  });

  final int addr;
  final int value;
  final bool flash;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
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
}

class _ProgramListing extends StatelessWidget {
  const _ProgramListing({
    required this.code,
    required this.pc,
    required this.halted,
    required this.cpuError,
    required this.programError,
  });

  final List<CpuInstruction> code;
  final int pc;
  final bool halted;
  final String? cpuError;
  final String? programError;

  @override
  Widget build(BuildContext context) {
    final palette = desktopPalette(context);
    if (code.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: palette.sidebar,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.cardBorder),
        ),
        alignment: Alignment.center,
        child: Text(
          programError ?? '—',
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
        itemCount: code.length,
        itemBuilder: (context, i) {
          final active = i == pc && !halted && cpuError == null;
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
                    code[i].text,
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
}

class TrackerLogPanel extends StatelessWidget {
  const TrackerLogPanel({super.key, required this.log});

  final List<String> log;

  @override
  Widget build(BuildContext context) {
    final ar = context.s.isArabic;
    final palette = desktopPalette(context);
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
            child: log.isEmpty
                ? Center(
                    child: Text(
                      ar ? 'اضغط «خطوة» للبدء' : 'Press Step to begin',
                      style: TextStyle(fontSize: 12, color: palette.subtle),
                    ),
                  )
                : ListView.builder(
                    itemCount: log.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        log[i],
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
}
