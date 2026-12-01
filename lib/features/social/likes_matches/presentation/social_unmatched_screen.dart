import 'package:flutter/material.dart';

import '../../../../app/themes/social/social_prototype_theme.dart';
import 'social_relationship_prototype_scaffold.dart';

/// S57: confirmation that an authorized unmatch has completed.
class SocialUnmatchedScreen extends StatelessWidget {
  final String targetName;
  final VoidCallback? onReturnToConnections;

  const SocialUnmatchedScreen({
    super.key,
    required this.targetName,
    this.onReturnToConnections,
  });

  @override
  Widget build(BuildContext context) {
    final back =
        onReturnToConnections ?? () => Navigator.of(context).maybePop();

    return SocialRelationshipPrototypeScaffold(
      title: 'Unmatched',
      subtitle: 'You are no longer matched.',
      currentNavigationIndex: 3,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          SocialRelationshipPrototypeCard(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE5F8F0),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Color(0xFF15976C),
                    size: 42,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Connection Removed',
                  style: SocialPrototypeTypography.headline,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'You and $targetName are no longer connected. Direct messaging has been closed and removed from your active conversations.',
                  textAlign: TextAlign.center,
                  style: SocialPrototypeTypography.body,
                ),
                const SizedBox(height: 24),
                const _PolicyItem(label: 'Messaging disabled'),
                const SizedBox(height: 12),
                const _PolicyItem(
                  label: 'Discovery rules remain in effect',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: SocialPrototypeDimens.buttonHeight,
            child: FilledButton(
              onPressed: back,
              child: const Text('Return to Connections'),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Back to Matches',
            textAlign: TextAlign.center,
            style: SocialPrototypeTypography.caption,
          ),
        ],
      ),
    );
  }
}

class _PolicyItem extends StatelessWidget {
  final String label;

  const _PolicyItem({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: SocialPrototypeColors.lavenderTint,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 18,
            color: SocialPrototypeColors.primaryPurple,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: SocialPrototypeTypography.body.copyWith(
              color: SocialPrototypeColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
