import 'package:flutter/foundation.dart';

import 'storage_service.dart';

/// Learner-level preferences, persisted eagerly on every change.
///
/// Defaults to English because the course is taught in English; [isArabic] is a
/// convenience for the right-to-left layout branch rather than a third state —
/// French shares the left-to-right path with English.
class SettingsService extends ChangeNotifier {
  SettingsService(this._store);

  /// The address of the local AI proxy in `server/`. Kept here instead of inline
  /// so Settings, the tutor client and the tests agree on one fallback.
  static const defaultAiServer = 'http://localhost:8787';

  final KeyValueStore _store;

  String language = 'en';
  bool sound = true;
  String aiServerUrl = defaultAiServer;

  bool get isArabic => language == 'ar';

  Future<void> load() {
    language = _store.getString('settings.language') ?? 'en';
    sound = _store.getBool('settings.sound') ?? true;
    aiServerUrl = _store.getString('settings.aiServer') ?? defaultAiServer;
    notifyListeners();
    return Future.value();
  }

  Future<void> setLanguage(String code) async {
    // No-op guard: language changes rebuild the whole tree through AppScope, so
    // re-entering the current value must not churn every widget.
    if (code == language) return;
    language = code;
    await _store.setString('settings.language', code);
    notifyListeners();
  }

  Future<void> setSound(bool enabled) async {
    sound = enabled;
    await _store.setBool('settings.sound', enabled);
    notifyListeners();
  }

  /// An empty field means "use the default", which lets the Settings screen show
  /// a blank input as the reset affordance instead of needing its own button.
  Future<void> setAiServerUrl(String url) async {
    aiServerUrl = url.trim().isEmpty ? defaultAiServer : url.trim();
    await _store.setString('settings.aiServer', aiServerUrl);
    notifyListeners();
  }
}
