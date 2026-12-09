import 'package:flutter/material.dart';
import 'package:andril_mobile/features/social/profile/screens/social_profile_prototype.dart';

/// Presentation state for authoritative smart matching results.
enum SmartMatchingState {
  loading,
  unavailable,
  empty,
  ready,
}

/// Domain summary representation of verified server-authorized matching criteria (S28 Why We Matched).
///
/// Follows M5 Smart Matching Governance:
/// - Strictly relies on server-provided data; does not invent compatibility percentages or algorithms.
/// - Does not fabricate personality classifications or confidential AI explanations.
class ServerMatchExplanation {
  final String matchedCandidateName;
  final List<String> commonInterests;
  final List<String> sharedGoals;
  final String? approximateDistance;

  const ServerMatchExplanation({
    required this.matchedCandidateName,
    this.commonInterests = const [],
    this.sharedGoals = const [],
    this.approximateDistance,
  });
}

/// Presentation screen explaining match compatibility (S28 Why We Matched / Smart Matching).
///
/// Follows M5 Smart Matching Governance:
/// - Fails closed: If matching service is unavailable or dormant, presents explicit unavailable state.
/// - Incomplete or skipped questionnaires do NOT fabricate synthetic results.
/// - Responsive layout supporting 320dp, 400dp, and 800dp viewports and increased text scaling.
class SocialSmartMatchingScreen extends StatelessWidget {
  final SmartMatchingState state;
  final ServerMatchExplanation? matchExplanation;
  final String? errorMessage;
  final VoidCallback? onRetakeQuiz;
  final VoidCallback? onExplore;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;
  final VoidCallback? onOpenOwnPersonality;

  const SocialSmartMatchingScreen({
    super.key,
    this.state = SmartMatchingState.unavailable,
    this.matchExplanation,
    this.errorMessage,
    this.onRetakeQuiz,
    this.onExplore,
    this.onRetry,
    this.onBack,
    this.onOpenOwnPersonality,
  });

  @override
  Widget build(BuildContext context) {
    final theme = SocialProfilePresentation.theme;

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: SocialPrototypeColors.creamBackground,
        appBar: AppBar(
          backgroundColor: SocialPrototypeColors.creamBackground,
          elevation: 0,
          title: const Text('Andril'),
          leading: IconButton(
            key: const Key('why_we_matched_back_button'),
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Back',
            onPressed: () {
              if (onBack != null) {
                onBack!();
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (onOpenOwnPersonality != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: OutlinedButton(
                    key: const Key('open_own_personality_settings'),
                    onPressed: onOpenOwnPersonality,
                    child: const Text('Your personality matching settings'),
                  ),
                ),
              Expanded(child: _buildContent(context, theme)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, ThemeData theme) {
    switch (state) {
      case SmartMatchingState.loading:
        return const Center(child: CircularProgressIndicator());

      case SmartMatchingState.unavailable:
        return _buildUnavailableState(theme);

      case SmartMatchingState.empty:
        return _buildEmptyState(theme);

      case SmartMatchingState.ready:
        if (matchExplanation == null) {
          return _buildEmptyState(theme);
        }
        return _buildReadyState(context, matchExplanation!, theme);
    }
  }

  Widget _buildReadyState(
    BuildContext context,
    ServerMatchExplanation explanation,
    ThemeData theme,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Why We Matched',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: SocialPrototypeColors.textPrimary,
                      letterSpacing: -.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'A clear explanation, without private answers.',
                    style: TextStyle(
                      fontSize: 14,
                      color: SocialPrototypeColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _privacyNotice(
                    icon: Icons.shield_outlined,
                    title: 'Why this person appears',
                    text:
                        'Only non-sensitive common preferences are described.',
                    background: const Color(0xFFF4ECFF),
                    foreground: SocialPrototypeColors.primaryPurple,
                  ),
                  const SizedBox(height: 18),
                  _buildBreakdownCard(explanation, theme),
                  const SizedBox(height: 18),
                  _privacyNotice(
                    icon: Icons.lock_outline_rounded,
                    title: 'Your answers stay private',
                    text:
                        'Private questionnaire responses are not shown to other members.',
                    background: const Color(0xFFF9F6F0),
                    foreground: SocialPrototypeColors.copperAccent,
                  ),
                  const SizedBox(height: 24),
                  if (onExplore != null)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        key: const Key('explore_button'),
                        onPressed: onExplore,
                        child: const Text('Back to Discovery'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBreakdownCard(
    ServerMatchExplanation explanation,
    ThemeData theme,
  ) {
    final rows = <Widget>[];
    if (explanation.sharedGoals.isNotEmpty) {
      rows.add(_buildExplanationTile(
        icon: Icons.handshake_outlined,
        title: 'Compatible connection goals',
        subtitle: explanation.sharedGoals.join(', '),
        showDivider: true,
      ));
    }
    if (explanation.commonInterests.isNotEmpty) {
      rows.add(_buildExplanationTile(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'Common interests',
        subtitle: explanation.commonInterests.join(', '),
        showDivider: explanation.approximateDistance != null,
      ));
    }
    if (explanation.approximateDistance != null) {
      rows.add(_buildExplanationTile(
        icon: Icons.location_on_outlined,
        title: 'Discovery preferences',
        subtitle: explanation.approximateDistance!,
        showDivider: false,
      ));
    }
    if (rows.isEmpty) {
      rows.add(Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'No shared preference details were provided.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: SocialPrototypeColors.textSecondary,
          ),
        ),
      ));
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SocialPrototypeColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: rows),
    );
  }

  Widget _buildExplanationTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool showDivider,
  }) =>
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4ECFF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: SocialPrototypeColors.primaryPurple,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: SocialPrototypeColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: SocialPrototypeColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (showDivider)
            const Divider(
                height: 1,
                thickness: 1,
                color: SocialPrototypeColors.borderLight),
        ],
      );

  Widget _privacyNotice({
    required IconData icon,
    required String title,
    required String text,
    required Color background,
    required Color foreground,
  }) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SocialPrototypeColors.borderLight),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: SocialPrototypeColors.textPrimary)),
                  const SizedBox(height: 3),
                  Text(text,
                      style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          color: SocialPrototypeColors.textMuted)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _buildUnavailableState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_outlined,
                size: 56, color: theme.colorScheme.secondary),
            const SizedBox(height: 16),
            Text(
              'Smart Matching Preparing',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage ??
                  'The automated smart matching analysis service is currently preparing and unavailable.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            if (onRetry != null)
              OutlinedButton(
                key: const Key('retry_button'),
                onPressed: onRetry,
                child: const Text('Check Again'),
              ),
            if (onExplore != null) ...[
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('explore_people_button'),
                onPressed: onExplore,
                child: const Text('Discover People'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.info_outline,
                size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              'No Criteria Available',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Take the personality questionnaire or update your interests to unlock compatibility highlights.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            if (onRetakeQuiz != null)
              FilledButton(
                key: const Key('take_quiz_button'),
                onPressed: onRetakeQuiz,
                child: const Text('Take Personality Quiz'),
              ),
          ],
        ),
      ),
    );
  }
}
