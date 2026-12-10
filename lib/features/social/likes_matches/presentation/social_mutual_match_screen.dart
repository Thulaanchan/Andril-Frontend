import 'package:flutter/material.dart';

import '../../../../app/themes/social/social_prototype_theme.dart';
import '../../discovery/domain/social_candidate.dart';
import '../domain/authorization/social_match_communication_boundary.dart';
import '../domain/social_relationship.dart';
import 'social_relationship_prototype_scaffold.dart';

/// Presentation screen for Authoritative Server-Confirmed Mutual Matches (S12).
///
/// A match is shown only when the relationship carries server-confirmed evidence.
class SocialMutualMatchScreen extends StatelessWidget {
  final SocialRelationship relationship;
  final ValueChanged<SocialRelationship>? onSendMessage;
  final VoidCallback? onKeepExploring;
  final ISocialMatchCommunicationBoundary? communicationBoundary;
  final MatchCommunicationEvidence? communicationEvidence;

  const SocialMutualMatchScreen({
    super.key,
    required this.relationship,
    this.onSendMessage,
    this.onKeepExploring,
    this.communicationBoundary,
    this.communicationEvidence,
  });

  @override
  Widget build(BuildContext context) {
    final candidate = relationship.candidate;
    final hasConfirmedMatch = relationship.hasActiveMatch;
    final name = candidate.displayName;

    return SocialRelationshipPrototypeScaffold(
      title: hasConfirmedMatch ? "It's a Match!" : 'Mutual Match',
      subtitle: hasConfirmedMatch
          ? 'You and $name have mutually expressed interest.'
          : 'Match details are available after server confirmation.',
      body: hasConfirmedMatch
          ? _buildConfirmedMatch(context, candidate)
          : _buildUnconfirmedState(context),
    );
  }

  Widget _buildConfirmedMatch(BuildContext context, SocialCandidate candidate) {
    final name = candidate.displayName;
    final photoUrl = candidate.primaryPhotoUrl;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SocialRelationshipPrototypeCard(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: SocialPrototypeColors.lavenderTint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.favorite_border_rounded,
                    size: 34,
                    color: SocialPrototypeColors.primaryPurple,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Mutual interest confirmed',
                  style: SocialPrototypeTypography.headline.copyWith(
                    color: SocialPrototypeColors.primaryPurple,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 118,
                  width: 216,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: SocialPrototypeColors.peachAccent,
                            shape: BoxShape.circle,
                          ),
                          child: const CircleAvatar(
                            radius: 40,
                            backgroundColor: SocialPrototypeColors.lavenderTint,
                            child: Icon(
                              Icons.person_outline_rounded,
                              size: 42,
                              color: SocialPrototypeColors.primaryPurple,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: SocialPrototypeColors.peachAccent,
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: SizedBox(
                              width: 96,
                              height: 96,
                              child: photoUrl == null
                                  ? const ColoredBox(
                                      color: SocialPrototypeColors.lavenderTint,
                                      child: Icon(
                                        Icons.person_outline_rounded,
                                        size: 42,
                                        color:
                                            SocialPrototypeColors.primaryPurple,
                                      ),
                                    )
                                  : Image.network(
                                      photoUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          const ColoredBox(
                                            color: SocialPrototypeColors
                                                .lavenderTint,
                                            child: Icon(
                                              Icons.person_outline_rounded,
                                              size: 42,
                                              color: SocialPrototypeColors
                                                  .primaryPurple,
                                            ),
                                          ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: SocialPrototypeColors.peachAccent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: const Icon(
                          Icons.favorite_border_rounded,
                          color: SocialPrototypeColors.copperAccent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name + ', ' + candidate.age.toString(),
                  style: SocialPrototypeTypography.headline,
                  textAlign: TextAlign.center,
                ),
                if (candidate.approximateDistanceKm != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    candidate.approximateDistanceKm.toString() + ' km away',
                    style: SocialPrototypeTypography.body,
                  ),
                ],
                if (candidate.sharedConnectionGoals.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: candidate.sharedConnectionGoals
                        .map<Widget>(
                          (goal) => Chip(
                            label: Text(goal),
                            visualDensity: VisualDensity.compact,
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 8),
                const _TrustItem(
                  label: 'Mutual interest verified',
                  icon: Icons.check_rounded,
                ),
                const _TrustItem(
                  label: 'Chat access available',
                  icon: Icons.check_rounded,
                ),
                const _TrustItem(
                  label: 'Control your privacy anytime',
                  icon: Icons.check_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: SocialPrototypeDimens.buttonHeight,
            child: FilledButton(
              key: const Key('send_message_button'),
              onPressed: () {
                if (onSendMessage == null ||
                    communicationBoundary == null ||
                    communicationEvidence == null ||
                    !communicationBoundary!.canInitiateCommunication(
                      communicationEvidence,
                    )) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Communication is not authorized for this match.',
                      ),
                    ),
                  );
                  return;
                }
                onSendMessage!(relationship);
              },
              child: const Text('Start Chat'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: SocialPrototypeDimens.buttonHeight,
            child: OutlinedButton(
              key: const Key('keep_exploring_button'),
              onPressed:
                  onKeepExploring ?? () => Navigator.of(context).maybePop(),
              child: const Text('Keep Exploring'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnconfirmedState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SocialRelationshipPrototypeCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 52,
                color: SocialPrototypeColors.copperAccent,
              ),
              const SizedBox(height: 12),
              Text(
                'Unconfirmed Match',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Mutual match evidence has not been authoritatively confirmed by the server.',
                style: SocialPrototypeTypography.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed:
                    onKeepExploring ?? () => Navigator.of(context).maybePop(),
                child: const Text('Back to Discovery'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  final String label;
  final IconData icon;

  const _TrustItem({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: SocialPrototypeColors.lavenderTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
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
      ),
    );
  }
}
