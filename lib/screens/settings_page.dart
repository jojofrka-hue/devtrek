import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import '../services/app_services.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../views/desktop_theme.dart';
import '../views/devtrek_track.dart';
import 'settings_widgets.dart';

/// Preferences: track, sound, the local AI proxy URL, the stored profile and a
/// full reset. Everything here reads live from the services, so the screen
/// rebuilds without a round trip through the router.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.showBackButton = true});

  final bool showBackButton;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _serverController = TextEditingController();
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _serverController.text = context.services.settings.aiServerUrl;
  }

  @override
  void dispose() {
    _serverController.dispose();
    super.dispose();
  }

  Future<void> _saveServer() async {
    final services = context.services;
    await services.settings.setAiServerUrl(_serverController.text);
    if (!mounted) return;
    // Re-read from the service: a blank entry is normalised back to the default
    // URL, and the field has to show what was actually stored.
    _serverController.text = services.settings.aiServerUrl;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.s.t('savedMsg')), backgroundColor: green),
    );
  }

  /// Resetting wipes the profile too, so every pushed route is popped back to
  /// the shell rather than leaving a screen full of now-stale progress.
  Future<void> _reset() async {
    final s = context.s;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.t('resetProgress')),
        content: Text(s.t('resetWarning')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(s.t('confirm')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await context.services.resetAll();
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final services = context.services;
    final s = context.s;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([services.settings, services.profile]),
          builder: (context, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              _header(s),
              const SizedBox(height: 14),
              ..._trackSection(s, services),
              const Divider(height: 28),
              _soundTile(s, services),
              const Divider(height: 28),
              ..._aiSection(s),
              const Divider(height: 28),
              ..._profileSection(s, services),
              const Divider(height: 28),
              SettingsAboutCard(),
              const Divider(height: 28),
              ..._dangerSection(s),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(AppStrings s) {
    final palette = desktopPalette(context);
    return Row(
      children: [
        if (widget.showBackButton) ...[
          IconButton(
            tooltip: s.isArabic ? 'رجوع' : 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 4),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('settingsTitle'),
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                s.t('settingsSubtitle'),
                style: TextStyle(fontSize: 12, color: palette.subtle),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _trackSection(AppStrings s, AppServices services) {
    final track = currentTrack(services);
    return [
      SettingsSectionTitle(s.t('activeTrackSettings')),
      DropdownButtonFormField<DevTrekTrack>(
        key: const ValueKey('settings-track'),
        initialValue: track,
        decoration: InputDecoration(
          prefixIcon: Icon(track.icon, color: track.color),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        items: [
          for (final option in DevTrekTrack.values)
            DropdownMenuItem(
              value: option,
              child: Text(s.t('track_${option.name}')),
            ),
        ],
        onChanged: (selected) {
          if (selected != null) selectTrack(services, selected);
        },
      ),
      const SizedBox(height: 8),
      Text(
        s.t('activeTrackSettingsHint'),
        style: TextStyle(fontSize: 11.5, color: desktopPalette(context).subtle),
      ),
    ];
  }

  Widget _soundTile(AppStrings s, AppServices services) {
    final settings = services.settings;
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      title: Text(
        s.t('soundLabel'),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      secondary: Icon(
        settings.sound ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        color: settings.sound ? green : desktopPalette(context).subtle,
      ),
      activeThumbColor: green,
      value: settings.sound,
      onChanged: settings.setSound,
    );
  }

  List<Widget> _aiSection(AppStrings s) => [
    SettingsSectionTitle(s.t('aiServerLabel')),
    Row(
      children: [
        Expanded(
          child: TextField(
            controller: _serverController,
            keyboardType: TextInputType.url,
            // The URL is always Latin and left-to-right, even in an Arabic UI.
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              hintText: 'http://localhost:8787',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          height: 48,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _saveServer,
            child: Text(
              s.t('save'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    ),
    const SizedBox(height: 8),
    Text(
      s.t('aiOffline'),
      style: TextStyle(
        fontSize: 11.5,
        height: 1.4,
        color: desktopPalette(context).subtle,
      ),
    ),
  ];

  List<Widget> _profileSection(AppStrings s, AppServices services) {
    final profile = services.profile;
    final favorite = services.repository.courseById(profile.favoriteCourse);
    return [
      SettingsSectionTitle(s.t('profileTitle')),
      SettingsProfileRow(s.t('nameLabel'), _orDash(profile.name)),
      SettingsProfileRow(
        s.t('experienceLabel'),
        profile.experience.isEmpty ? '—' : s.t(profile.experience),
      ),
      SettingsProfileRow(
        s.t('goalLabel'),
        profile.goal.isEmpty ? '—' : s.t(profile.goal),
      ),
      SettingsProfileRow(
        s.t('activeTrackSettings'),
        favorite?.name ?? s.t('track_${currentTrack(services).name}'),
      ),
      SettingsProfileRow(
        s.t('quickTestLabel'),
        _placementLabel(services, profile),
      ),
    ];
  }

  /// An unset field shows an em dash rather than an empty cell, so the row
  /// heights stay stable.
  static String _orDash(String value) => value.isEmpty ? '—' : value;

  /// A negative score is the "never placed" sentinel, so it must not be drawn
  /// as a real zero.
  String _placementLabel(AppServices services, ProfileService profile) {
    if (profile.placementScore < 0) return '—';
    return '${profile.placementScore} / '
        '${services.repository.placementQuestions.length}';
  }

  List<Widget> _dangerSection(AppStrings s) => [
    BigButton(
      label: s.t('rerunSetup'),
      icon: Icons.restart_alt,
      color: red,
      onPressed: _reset,
    ),
    const SizedBox(height: 6),
    Text(
      s.t('resetWarning'),
      style: TextStyle(fontSize: 11.5, color: desktopPalette(context).subtle),
    ),
  ];
}
