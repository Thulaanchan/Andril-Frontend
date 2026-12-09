import 'package:flutter/material.dart';

import '../../../../app/themes/social/social_prototype_theme.dart';
import '../../discovery/domain/social_candidate.dart';
import '../domain/social_relationship.dart';
import 'social_relationship_prototype_scaffold.dart';
import 'social_relationship_viewmodel.dart';

/// S54: sent interest awaiting the other member's response.
class SocialSentLikesScreen extends StatefulWidget {
  final SocialRelationshipViewModel viewModel;
  final ValueChanged<SocialCandidate>? onViewProfile;
  final VoidCallback? onExplore;

  const SocialSentLikesScreen({
    super.key,
    required this.viewModel,
    this.onViewProfile,
    this.onExplore,
  });

  @override
  State<SocialSentLikesScreen> createState() => _SocialSentLikesScreenState();
}

class _SocialSentLikesScreenState extends State<SocialSentLikesScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onViewModelChanged);
    if (widget.viewModel.usesMinimalLists ||
        widget.viewModel.status == SocialRelationshipViewStatus.initial) {
      widget.viewModel.loadSentLikes();
    }
  }

  @override
  void didUpdateWidget(covariant SocialSentLikesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_onViewModelChanged);
      widget.viewModel.addListener(_onViewModelChanged);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  void _onViewModelChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return SocialRelationshipPrototypeScaffold(
      title: 'Pending Interest',
      subtitle: 'Your expressed interests are still waiting.',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Refresh',
          onPressed:
              vm.isLoading ? null : () => vm.loadSentLikes(refresh: true),
        ),
      ],
      body: _buildBody(context, vm),
    );
  }

  Widget _buildBody(BuildContext context, SocialRelationshipViewModel vm) {
    if (vm.isAccessDenied ||
        (vm.usesMinimalLists && !vm.hasMinimalListAccess)) {
      return _stateCard(
        icon: Icons.lock_outline_rounded,
        title: 'Access Restricted',
        message: vm.errorMessage ??
            'Adult eligibility verification and Social opt-in are required.',
        actionLabel: 'Retry',
        onAction: () => vm.loadSentLikes(refresh: true),
      );
    }
    if (vm.isServiceUnavailable) {
      return _stateCard(
        icon: Icons.cloud_off_outlined,
        title: 'Service Preparing',
        message: vm.errorMessage ??
            'Sent likes service is currently preparing and unavailable.',
        actionLabel: 'Check Again',
        onAction: () => vm.loadSentLikes(refresh: true),
      );
    }
    if (vm.status == SocialRelationshipViewStatus.error) {
      return _stateCard(
        icon: Icons.error_outline_rounded,
        title: 'Something Went Wrong',
        message: vm.errorMessage ?? 'An unexpected error occurred.',
        actionLabel: 'Try Again',
        onAction: () => vm.loadSentLikes(refresh: true),
      );
    }
    if (vm.usesMinimalLists) {
      if (vm.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      final entries = vm.minimalEntries(mutual: false);
      if (entries.isEmpty) return _emptyState();
      return RefreshIndicator(
        onRefresh: () => vm.loadSentLikes(refresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            const Text('Sent Likes',
                style: SocialPrototypeTypography.sectionTitle),
            const SizedBox(height: 12),
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SocialRelationshipPrototypeCard(
                  child: ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(entry.displayName),
                    subtitle: const Text('Interest Sent • No chat access'),
                  ),
                ),
              ),
            if (vm.hasNextMinimalPage(mutual: false))
              OutlinedButton(
                onPressed: () => vm.loadMinimalList(mutual: false, next: true),
                child: const Text('Next page'),
              ),
          ],
        ),
      );
    }
    if (vm.isLoading && vm.sentLikes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.sentLikes.isEmpty) return _emptyState();

    return RefreshIndicator(
      onRefresh: () => vm.loadSentLikes(refresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          const Text(
            'Sent Likes',
            style: SocialPrototypeTypography.sectionTitle,
          ),
          const SizedBox(height: 12),
          ...vm.sentLikes.map(
            (relationship) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _sentCard(relationship),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sentCard(SocialRelationship relationship) {
    final candidate = relationship.candidate;
    final isMatched = relationship.hasActiveMatch;

    return SocialRelationshipPrototypeCard(
      padding: const EdgeInsets.all(12),
      child: InkWell(
        onTap: () => widget.onViewProfile?.call(candidate),
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            SocialRelationshipAvatar(
              photoUrl: candidate.primaryPhotoUrl,
              size: 76,
              semanticLabel: 'Profile image for ' + candidate.displayName,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          candidate.displayName +
                              ', ' +
                              candidate.age.toString(),
                          style: SocialPrototypeTypography.cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (candidate.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          size: 17,
                          color: SocialPrototypeColors.primaryPurple,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isMatched ? 'Mutual match' : 'Interest Sent',
                    style: SocialPrototypeTypography.body.copyWith(
                      color: isMatched
                          ? const Color(0xFF168B68)
                          : SocialPrototypeColors.textSecondary,
                    ),
                  ),
                  if (!isMatched) ...[
                    const SizedBox(height: 2),
                    const Text(
                      'No chat access',
                      style: SocialPrototypeTypography.caption,
                    ),
                  ],
                  if (candidate.approximateDistanceKm != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      candidate.approximateDistanceKm.toString() + ' km away',
                      style: SocialPrototypeTypography.caption,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: SocialPrototypeColors.primaryPurple,
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.send_outlined,
                size: 62,
                color: SocialPrototypeColors.copperAccent,
              ),
              const SizedBox(height: 16),
              const Text(
                'No Sent Likes',
                style: SocialPrototypeTypography.headline,
              ),
              const SizedBox(height: 8),
              const Text(
                "When you like someone's profile, they will appear here while pending their decision.",
                textAlign: TextAlign.center,
                style: SocialPrototypeTypography.body,
              ),
              if (widget.onExplore != null) ...[
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: widget.onExplore,
                  child: const Text('Discover People'),
                ),
              ],
              const SizedBox(height: 4),
              const Text(
                'Sent Likes',
                style: SocialPrototypeTypography.caption,
              ),
            ],
          ),
        ),
      );

  Widget _stateCard({
    required IconData icon,
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) =>
      Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SocialRelationshipPrototypeCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 48,
                  color: SocialPrototypeColors.copperAccent,
                ),
                const SizedBox(height: 12),
                Text(title, style: SocialPrototypeTypography.headline),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: SocialPrototypeTypography.body,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: onAction,
                  child: Text(actionLabel),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Sent Likes',
                  style: SocialPrototypeTypography.caption,
                ),
              ],
            ),
          ),
        ),
      );
}
