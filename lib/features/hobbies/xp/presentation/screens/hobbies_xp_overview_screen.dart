import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';

import '../../domain/entities/hobbies_xp_models.dart';

enum HobbiesXpScreenState { unavailable, loading, ready, error, accessDenied }

/// Hobbies XP & Levels Overview Screen (CF-09 / H93).
///
/// Retains Levels, excludes removed Badges/Achievements, enforces module
/// isolation, and fails closed when backend Hobbies XP is unavailable.
class HobbiesXpOverviewScreen extends StatelessWidget {
  const HobbiesXpOverviewScreen({
    super.key,
    this.screenState = HobbiesXpScreenState.unavailable,
    this.profile,
    this.onViewHistoryTap,
    this.onRetry,
    this.errorMessage,
  });

  final HobbiesXpScreenState screenState;
  final HobbiesXpProfile? profile;
  final VoidCallback? onViewHistoryTap;
  final VoidCallback? onRetry;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Hobbies XP & Levels',
      body: switch (screenState) {
        HobbiesXpScreenState.loading => const Center(
            child: CircularProgressIndicator(),
          ),
        HobbiesXpScreenState.accessDenied => _messageCard(
            icon: Icons.lock_outline_rounded,
            title: 'Hobbies XP Restricted',
            message:
                'You do not have permission to view XP records for this account.',
          ),
        HobbiesXpScreenState.error => _messageCard(
            icon: Icons.error_outline_rounded,
            title: 'Unable to Load Hobbies XP',
            message: errorMessage ??
                'Could not fetch server-authoritative Hobbies XP state.',
            actionLabel: onRetry != null ? 'Retry' : null,
            onAction: onRetry,
          ),
        HobbiesXpScreenState.unavailable when profile == null => _messageCard(
            icon: Icons.bolt_rounded,
            title: 'Hobbies XP Unavailable',
            message: HobbiesXpPolicy.unavailableNotice,
          ),
        _ => _buildReadyBody(profile!),
      },
    );
  }

  Widget _buildReadyBody(HobbiesXpProfile data) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Level ${data.currentLevel}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: HobbiesColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        data.levelTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: HobbiesTheme.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '${data.currentXp} XP',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: HobbiesTheme.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: data.levelProgress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(999),
                  color: HobbiesColors.primary,
                  backgroundColor: const Color(0xFFE2E8F0),
                ),
                const SizedBox(height: 8),
                Text(
                  '${data.xpNeededForNextLevel} XP to next level • Scope: ${data.moduleScope}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Hobbies Economy Isolation',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Hobbies XP tracks strictly inside the Hobbies module and is independent from Flight Points, Coins, Learning XP, and Social XP. Badges and Achievements are retired from Hobbies scope.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('hobbies_xp_history_button'),
                    onPressed: onViewHistoryTap,
                    icon: const Icon(Icons.history_rounded),
                    label: const Text('View Server XP History'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _messageCard({
    required IconData icon,
    required String title,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 40, color: HobbiesColors.primary),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13,
                    color: HobbiesTheme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (actionLabel != null && onAction != null) ...<Widget>[
                  const SizedBox(height: 16),
                  FilledButton(onPressed: onAction, child: Text(actionLabel)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
