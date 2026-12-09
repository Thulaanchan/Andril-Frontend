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
    this.onContextPreferencesTap,
    this.onReviewPrivacy,
    this.onOpenSettings,
  });

  final bool isAiAvailable;
  final bool isVirtualGiftsAvailable;
  final bool isCallsAvailable;
  final Future<String> Function(String prompt)? onSubmitAiPrompt;
  final VoidCallback? onOpenVirtualGifts;
  final VoidCallback? onContextPreferencesTap;
  final VoidCallback? onReviewPrivacy;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'AI & Hobbies tools',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: <Widget>[
          if (onContextPreferencesTap != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.tune),
                title: const Text('Recommendations preferences'),
                subtitle: const Text('Review permitted Hobbies context'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onContextPreferencesTap,
              ),
            ),
          if (onReviewPrivacy != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text('Privacy settings'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onReviewPrivacy,
              ),
            ),
          if (onOpenSettings != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: const Text('Wallet, Premium & modules'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onOpenSettings,
              ),
            ),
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
                    ? 'AI assistant available'
                    : 'Unavailable for Hobbies right now',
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
              title: const Text('Virtual Gifts'),
              subtitle: Text(
                isVirtualGiftsAvailable
                    ? 'Send gifts to the people you connect with'
                    : 'Virtual Gifts are unavailable right now',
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
              title: const Text('Audio & video calls'),
              subtitle: Text(
                isCallsAvailable
                    ? 'Open calls from an eligible conversation'
                    : 'Calls are unavailable right now',
              ),
              trailing: const Text(
                'Unavailable',
                style: TextStyle(color: HobbiesTheme.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
