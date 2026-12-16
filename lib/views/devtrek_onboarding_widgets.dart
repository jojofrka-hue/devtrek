import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../i18n/app_strings.dart';
import 'desktop_theme.dart';
import 'devtrek_track.dart';
import 'fx.dart';

/// Brand green used by the logo, its glow and the call-to-action, so the three
/// always read as one accent.
const Color brandGreen = Color(0xFF58CC02);

/// Logo, wordmark and the two welcome lines.
class OnboardingBrandHero extends StatelessWidget {
  const OnboardingBrandHero({super.key, required this.s, required this.subtle});

  final AppStrings s;
  final Color subtle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: brandGreen,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: brandGreen.withValues(alpha: 0.35),
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.rocket_launch_rounded,
            color: Colors.white,
            size: 40,
          ),
        ),
      ),
      const SizedBox(height: 18),
      const Center(
        child: Text(
          devTrekBrand,
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        s.t('welcomeTitle'),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Center(
        child: Text(
          s.t('welcomeIntro'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, height: 1.5, color: subtle),
        ),
      ),
    ],
  );
}

/// The single call-to-action; its icon flips so it points along the reading
/// direction in Arabic.
class OnboardingStartButton extends StatelessWidget {
  const OnboardingStartButton({
    super.key,
    required this.label,
    required this.canStart,
    required this.starting,
    required this.backwards,
    required this.onPressed,
  });

  final String label;
  final bool canStart;
  final bool starting;
  final bool backwards;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => HoverScale(
    hoverScale: 1.01,
    glow: canStart ? brandGreen : null,
    radius: 16,
    child: FilledButton.icon(
      key: const ValueKey('onboarding-start'),
      style: FilledButton.styleFrom(
        backgroundColor: brandGreen,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      onPressed: canStart ? onPressed : null,
      icon: starting
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              backwards
                  ? Icons.arrow_back_rounded
                  : Icons.arrow_forward_rounded,
              size: 20,
            ),
      label: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),
  );
}

/// One selectable track tile in the track picker.
class OnboardingTrackOption extends StatelessWidget {
  const OnboardingTrackOption({
    super.key,
    required this.track,
    required this.selected,
    required this.onTap,
  });

  final DevTrekTrack track;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final palette = desktopPalette(context);
    return HoverScale(
      hoverScale: 1.02,
      glow: selected ? track.color : null,
      radius: 16,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? track.color.withValues(alpha: 0.12)
                : palette.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? track.color : palette.cardBorder,
              width: selected ? 2 : 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: track.color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(track.icon, color: track.color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('track_${track.name}'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.t('track_${track.name}_desc'),
                      style: TextStyle(fontSize: 12, color: palette.subtle),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: track.color)
              else
                Icon(
                  Icons.radio_button_unchecked_rounded,
                  color: palette.subtle,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
