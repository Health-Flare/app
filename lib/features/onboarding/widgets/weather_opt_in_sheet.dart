import 'package:flutter/material.dart';

/// One step of the post-setup guided mini-flow (see `PostSetupFlowScreen`),
/// shown once per profile after onboarding completes.
///
/// Explains why weather tracking is valuable for chronic illness
/// management, then sends the user straight to the real OS location
/// permission prompt. All data remains on device; the only network call
/// is a weather fetch when the user opens the quick-log sheet.
///
/// Deliberately has one button, labelled "Continue" rather than "Enable
/// weather tracking", and no way to decline here: App Store guideline
/// 5.1.1(iv) requires that a custom pre-permission message always lead to
/// the actual system prompt, where the user makes the real Allow/Don't
/// Allow decision — a custom-UI opt-out that skips the system prompt
/// entirely isn't allowed. [onContinue] is responsible for triggering
/// that request, recording the real result, and advancing the flow.
class WeatherTrackingOptInSheet extends StatelessWidget {
  const WeatherTrackingOptInSheet({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      color: cs.surface,
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Container(
            width: 52,
            height: 52,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              // Theme-adaptive tertiaryContainer, not a hardcoded light
              // colour: a pinned light value would look like a stray
              // light-mode chip against an otherwise dark sheet.
              color: cs.tertiaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.cloud_outlined, size: 28, color: cs.primary),
          ),

          // Title
          Text(
            'Track weather with every log',
            style: tt.headlineSmall?.copyWith(color: cs.onSurface),
          ),

          const SizedBox(height: 12),

          // Explanation
          Text(
            'Changes in temperature, humidity, and barometric pressure '
            'can influence how people feel with chronic conditions, '
            'yet most people never think to track it. If you allow '
            'location access next, this silently captures weather '
            'conditions at the moment of each entry, so patterns become '
            'visible over time.',
            style: tt.bodyMedium?.copyWith(
              color: cs.onSurfaceVariant,
              height: 1.55,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'To look up the weather, your approximate location is sent to '
            'Open-Meteo, a weather service, when you start a new entry. Only '
            'the location is sent, never your health records. The weather is '
            'saved with your entry; the location is not. You can change this '
            'later in Settings.',
            style: tt.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),

          const SizedBox(height: 32),

          // Single action: leads to the real system permission prompt.
          // No in-sheet decline — see the class doc for why.
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onContinue,
              child: const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }
}
