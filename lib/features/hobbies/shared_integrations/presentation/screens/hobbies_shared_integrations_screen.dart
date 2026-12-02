import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_motion.dart';

import '../widgets/hobbies_ai_assistant_sheet.dart';

/// Shared module integrations hub for Hobbies (`CF-11`, `CF-12`).
///
/// Surfaces explicit unavailable/gated states for M4 Virtual Gifts / Calls and
/// M1 AI Assistant (500-char limit), with MoodTone explicitly excluded per
/// `DEC-20261111-MOOD-01`.
class HobbiesSharedIntegrationsScreen extends StatelessWidget {
  const HobbiesSharedIntegrationsScreen({
    super.key,
    this.isAiAvailable = false,
    this.isVirtualGiftsAvailable = false,
    this.isCallsAvailable = false,
    this.onSubmitAiPrompt,
    this.onOpenVirtualGifts,
  });

  final bool isAiAvailable;
  final bool isVirtualGiftsAvailable;
  final bool isCallsAvailable;
  final Future<String> Function(String prompt)? onSubmitAiPrompt;
  final VoidCallback? onOpenVirtualGifts;

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Shared Integrations',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: <Widget>[
          HobbiesSurfaceCard(
            onTap: () => HobbiesAiAssistantSheet.show(
              context,
              isAvailable: isAiAvailable,
              onSubmitPrompt: onSubmitAiPrompt,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFDCFCE7),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: HobbiesColors.primary,
                ),
              ),
              title: const Text('AI Assistant (500-char limit)'),
              subtitle: Text(
                isAiAvailable
                    ? 'Connected via shared M1 AI Core'
                    : 'Unavailable — pending Hobbies backend AI authorization',
              ),
              trailing: TextButton(
                key: const Key('hobbies_integrations_open_ai'),
                onPressed: () => HobbiesAiAssistantSheet.show(
                  context,
                  isAvailable: isAiAvailable,
                  onSubmitPrompt: onSubmitAiPrompt,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
          const SizedBox(height: 10),
          HobbiesSurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFDCFCE7),
                child: Icon(
                  Icons.card_giftcard_rounded,
                  color: HobbiesColors.primary,
                ),
              ),
              title: const Text('Virtual Gifts (CF-12 / M4)'),
              subtitle: Text(
                isVirtualGiftsAvailable
                    ? 'Connected to shared M4 gifting service'
                    : 'Gated — /api/v1/gifts & Coins wallet disabled server-side',
              ),
              trailing: isVirtualGiftsAvailable && onOpenVirtualGifts != null
                  ? TextButton(
                      onPressed: onOpenVirtualGifts,
                      child: const Text('Open'),
                    )
                  : const Text(
                      'Unavailable',
                      style: TextStyle(color: HobbiesTheme.textSecondary),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          HobbiesSurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFDCFCE7),
                child: Icon(Icons.call_rounded, color: HobbiesColors.primary),
              ),
              title: const Text('Live Audio & Video Calls (M4)'),
              subtitle: Text(
                isCallsAvailable
                    ? 'Connected via shared M4 call coordinator'
                    : 'Gated — requires active M4 WebRTC/call coordinator & backend',
              ),
              trailing: const Text(
                'External',
                style: TextStyle(color: HobbiesTheme.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
