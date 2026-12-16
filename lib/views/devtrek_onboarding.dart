import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import 'desktop_theme.dart';
import 'devtrek_onboarding_widgets.dart';
import 'devtrek_track.dart';

/// First-run screen: name, interface language and the main track.
///
/// Language is applied through [Localizations.override] before saving, so the
/// preview matches what the user picks without a restart.
class DevTrekOnboarding extends StatefulWidget {
  const DevTrekOnboarding({super.key});

  @override
  State<DevTrekOnboarding> createState() => _DevTrekOnboardingState();
}

class _DevTrekOnboardingState extends State<DevTrekOnboarding> {
  final TextEditingController _name = TextEditingController();
  DevTrekTrack _track = DevTrekTrack.c;
  String _language = 'en';
  bool _initialized = false;
  bool _starting = false;
  bool _saveFailed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final services = context.services;
    _name.text = services.profile.name;
    _track = currentTrack(services);
    final language = services.settings.language;
    _language = const ['en', 'fr', 'ar'].contains(language) ? language : 'en';
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// A failed save is rolled back instead of left half-applied: the shell
  /// renders straight from the persisted profile, so a stale `onboarded` flag
  /// would drop the user into an empty dashboard they cannot return from.
  Future<void> _start() async {
    final name = _name.text.trim();
    if (name.isEmpty || _starting) return;
    final services = context.services;
    setState(() {
      _starting = true;
      _saveFailed = false;
    });
    try {
      await services.settings.setLanguage(_language);
      await services.profile.completeOnboarding(
        name: name,
        experience: '',
        goal: '',
        favoriteCourse: _track.courseId,
        placementScore: -1,
      );
    } catch (_) {
      services.profile.onboarded = false;
      await services.settings.load();
      if (!mounted) return;
      setState(() {
        _starting = false;
        _saveFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Localizations.override(
    context: context,
    locale: Locale(_language),
    child: Builder(builder: _buildWelcome),
  );

  Widget _buildWelcome(BuildContext context) {
    final s = context.s;
    final palette = DesktopPalette.dark;
    final canStart = _name.text.trim().isNotEmpty && !_starting;

    return Theme(
      data: buildDesktopTheme(),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OnboardingBrandHero(s: s, subtle: palette.subtle),
                    const SizedBox(height: 30),
                    ..._identityFields(s, palette.subtle),
                    const SizedBox(height: 24),
                    ..._trackSection(s),
                    if (_saveFailed) ..._saveErrorNotice(s),
                    const SizedBox(height: 16),
                    OnboardingStartButton(
                      label: s.t(_starting ? 'saving' : 'startJourney'),
                      canStart: canStart,
                      starting: _starting,
                      backwards: s.isArabic,
                      onPressed: _start,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Name field, the language picker and the note that it is saved locally.
  List<Widget> _identityFields(AppStrings s, Color subtle) => [
    TextField(
      key: const ValueKey('onboarding-name'),
      controller: _name,
      enabled: !_starting,
      autofillHints: const [AutofillHints.name],
      textCapitalization: TextCapitalization.words,
      keyboardType: TextInputType.name,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _start(),
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: s.t('yourName'),
        hintText: s.t('nameExample'),
        prefixIcon: const Icon(Icons.person_outline_rounded),
      ),
    ),
    const SizedBox(height: 20),
    DropdownButtonFormField<String>(
      key: const ValueKey('onboarding-language'),
      initialValue: _language,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: s.t('preferredLanguage'),
        prefixIcon: const Icon(Icons.translate_rounded),
      ),
      items: const [
        DropdownMenuItem(value: 'en', child: Text('English')),
        DropdownMenuItem(value: 'fr', child: Text('Français')),
        DropdownMenuItem(value: 'ar', child: Text('العربية')),
      ],
      // Locking the pickers while saving keeps the persisted track and language
      // consistent with what was validated.
      onChanged: _starting
          ? null
          : (value) {
              if (value != null) {
                setState(() => _language = value);
              }
            },
    ),
    const SizedBox(height: 10),
    Text(
      s.t('preferencesSavedLocally'),
      style: TextStyle(fontSize: 12, color: subtle),
    ),
  ];

  /// The "choose a track" heading followed by one selectable tile per track.
  List<Widget> _trackSection(AppStrings s) => [
    Text(
      s.t('chooseTrack'),
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    ),
    const SizedBox(height: 12),
    for (final track in DevTrekTrack.values) ...[
      OnboardingTrackOption(
        track: track,
        selected: track == _track,
        onTap: _starting ? null : () => setState(() => _track = track),
      ),
      const SizedBox(height: 10),
    ],
  ];

  /// Shown only when [_start] rolled back a failed save.
  List<Widget> _saveErrorNotice(AppStrings s) => [
    const SizedBox(height: 8),
    Semantics(
      liveRegion: true,
      child: Text(
        s.t('saveProfileError'),
        style: const TextStyle(color: Color(0xFFFF4B4B)),
      ),
    ),
  ];
}
