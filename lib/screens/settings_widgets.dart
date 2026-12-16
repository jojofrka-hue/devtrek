import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../theme/app_theme.dart';
import '../views/desktop_theme.dart';
import '../views/devtrek_track.dart';

/// Uppercased, letter-spaced section heading used across the settings list.
class SettingsSectionTitle extends StatelessWidget {
  const SettingsSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1,
        color: desktopPalette(context).subtle,
      ),
    ),
  );
}

/// A read-only label/value row in the stored-profile section.
class SettingsProfileRow extends StatelessWidget {
  const SettingsProfileRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: desktopPalette(context).subtle,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
}

/// The dark "About DevTrek" card: brand, version and the two product blurbs,
/// localised inline because the copy is long and versioned with the app.
class SettingsAboutCard extends StatelessWidget {
  const SettingsAboutCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    return Card(
      key: const ValueKey('settings-about'),
      margin: EdgeInsets.zero,
      color: palette.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: blue, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.isArabic ? 'حول DevTrek' : 'About DevTrek',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  devTrekVersion,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 12, color: palette.subtle),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              s.isArabic
                  ? 'تعلّم لغة C والخوارزميات لطلاب علوم الحاسوب، بتجربة مصممة لسطح المكتب ومبنية باستخدام Flutter Desktop.'
                  : 'Desktop-first C & Algorithms learning for computer science students, built with Flutter Desktop.',
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                color: palette.subtle,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              s.isArabic
                  ? 'شغّل كود C وPython محلياً. اتبع دراسة موجّهة عبر مستويات منظّمة، أو اختر التدريب الفردي من بنك التمارين.'
                  : 'Run C/Python code locally. Follow guided study through structured levels, or choose individual practice from the exercise bank.',
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                color: palette.subtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
