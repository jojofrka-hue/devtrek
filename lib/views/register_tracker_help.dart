import 'package:flutter/material.dart';

import 'desktop_theme.dart';

/// The register tracker's instruction-set reference: the paste-ready syntax
/// table and the dialog that presents it, opened from the header's help button.

/// The instruction set as paste-ready syntax plus what each line does.
List<({String syntax, String meaning})> instructionHelp(bool ar) => [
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
    meaning: ar ? 'اقفز إذا كان المسجل صفراً' : 'Jump if the register is zero',
  ),
  (syntax: 'HALT', meaning: ar ? 'أوقف التنفيذ' : 'Stop execution'),
];

/// The instruction-set dialog, opened from the header's help button.
void showInstructionHelp(BuildContext context, bool ar) {
  final palette = desktopPalette(context);
  final rows = instructionHelp(ar);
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
            children: [
              for (final row in rows) _HelpRow(row: row, palette: palette),
            ],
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

class _HelpRow extends StatelessWidget {
  const _HelpRow({required this.row, required this.palette});

  final ({String syntax, String meaning}) row;
  final DesktopPalette palette;

  @override
  Widget build(BuildContext context) {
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
