import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_motion.dart';

import '../../domain/entities/hobbies_xp_models.dart';

enum HobbiesXpScreenState { unavailable, loading, ready, error, accessDenied }

/// Hobbies XP & Levels Overview Screen (CF-09 / H93).
///
/// Retains Levels and server-authoritative Achievements, enforces module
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
    final bool isAuthorized =
        screenState != HobbiesXpScreenState.accessDenied &&
        (profile == null || profile!.moduleScope == 'hobbies');

    return AndrilHobbiesScaffold(
      title: 'Hobbies XP & Levels',
      body: HobbiesAnimatedStateSwitcher(
        isAuthorized: isAuthorized,
        child: switch (isAuthorized
            ? screenState
            : HobbiesXpScreenState.accessDenied) {
          HobbiesXpScreenState.loading => const Center(
            key: ValueKey<String>('xp_loading'),
            child: CircularProgressIndicator(color: HobbiesColors.primary),
          ),
          HobbiesXpScreenState.accessDenied => const HobbiesStatusNoticeCard(
            key: ValueKey<String>('xp_denied'),
            icon: Icons.lock_outline_rounded,
            iconColor: HobbiesTheme.errorColor,
            title: 'Hobbies XP Restricted',
            message:
                'You do not have permission to view XP records for this account.',
          ),
          HobbiesXpScreenState.error => HobbiesStatusNoticeCard(
            key: const ValueKey<String>('xp_error'),
            icon: Icons.error_outline_rounded,
            iconColor: HobbiesTheme.errorColor,
            title: 'Unable to Load Hobbies XP',
            message:
                errorMessage ??
                'Your Hobbies XP could not be loaded. Please try again.',
            actionLabel: onRetry != null ? 'Retry' : null,
            onAction: onRetry,
          ),
          HobbiesXpScreenState.ready
              when profile != null && profile!.moduleScope == 'hobbies' =>
            _buildReadyBody(profile!),
          _ => const HobbiesStatusNoticeCard(
            key: ValueKey<String>('xp_unavailable'),
            icon: Icons.bolt_rounded,
            title: 'Hobbies XP Unavailable',
            message:
                'Your Hobbies XP and level are not available right now. Please check back later.',
          ),
        },
      ),
    );
  }

  Widget _buildReadyBody(HobbiesXpProfile data) {
    return ListView(
      key: const ValueKey<String>('xp_ready'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: <Widget>[
        HobbiesSurfaceCard(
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
                '${data.xpNeededForNextLevel} XP to next level',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        HobbiesSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'About Hobbies XP',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Hobbies XP and achievements are separate from Flight Points, Coins, Learning XP, and Social XP. Progress and unlocks are verified by the server.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('hobbies_xp_history_button'),
                    onPressed: onViewHistoryTap,
                    icon: const Icon(Icons.history_rounded),
                    label: const Text('View XP History'),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        HobbiesSurfaceCard(
          key: const Key('hobbies_xp_achievements'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Achievements',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (data.achievements == null)
                const Text(
                  'Achievements are currently unavailable. Please try again later.',
                )
              else if (data.achievements!
                  .where((a) => a.moduleScope == 'hobbies')
                  .isEmpty)
                const Text('No Hobbies achievements yet.')
              else
                for (final achievement in data.achievements!.where(
                  (a) => a.moduleScope == 'hobbies',
                ))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      achievement.unlockedAt == null
                          ? Icons.lock_outline
                          : Icons.emoji_events_outlined,
                    ),
                    title: Text(achievement.title),
                    subtitle: Text(achievement.description),
                    trailing: Text(
                      achievement.unlockedAt == null ? 'Locked' : 'Unlocked',
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
