import 'package:flutter/widgets.dart';

import 'strings_ar.dart';
import 'strings_en.dart';
import 'strings_fr.dart';

/// Localized UI strings with an English fallback.
///
/// The three locales live in their own files (`strings_en.dart`, `strings_ar.dart`
/// and `strings_fr.dart`) keyed by the same identifiers; this class only decides
/// which table answers a lookup, so adding a screen never means choosing between
/// layouts.
class AppStrings {
  const AppStrings(this.localeCode);

  final String localeCode;

  bool get isArabic => localeCode == 'ar';

  static AppStrings of(BuildContext context) =>
      AppStrings(Localizations.localeOf(context).languageCode);

  /// Unknown locales read as English, and a key no locale defines returns the key
  /// itself, which makes an unmoved `t('typo')` visible instead of invisible.
  String t(String key) {
    final map = switch (localeCode) {
      'fr' => frStrings,
      'ar' => arStrings,
      _ => enStrings,
    };
    return map[key] ?? enStrings[key] ?? key;
  }
}
