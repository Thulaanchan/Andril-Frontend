import 'package:flutter/material.dart';

import '../../../../app/themes/social/social_prototype_theme.dart';
import '../../discovery/domain/social_candidate.dart';
import '../domain/social_relationship.dart';
import 'social_relationship_prototype_scaffold.dart';
import 'social_relationship_viewmodel.dart';

/// S43: authorized received-interest requests.
class SocialReceivedLikesScreen extends StatefulWidget {
  final SocialRelationshipViewModel viewModel;
  final ValueChanged<SocialCandidate>? onViewProfile;
  final VoidCallback? onExplore;

  const SocialReceivedLikesScreen({
    super.key,
    required this.viewModel,
    this.onViewProfile,
    this.onExplore,
  });

  @override
  State<SocialReceivedLikesScreen> createState() =>
      _SocialReceivedLikesScreenState();
}

class _SocialReceivedLikesScreenState extends State<SocialReceivedLikesScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onViewModelChanged);
    if (widget.viewModel.usesMinimalLists ||
        widget.viewModel.status == SocialRelationshipViewStatus.initial) {
      widget.viewModel.loadReceivedLikes();
    }
  }

  @override
  void didUpdateWidget(covariant SocialReceivedLikesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_onViewModelChanged);
      widget.viewModel.addListener(_onViewModelChanged);
      if (widget.viewModel.usesMinimalLists) {
        widget.viewModel.loadReceivedLikes();
      }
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
      title: 'Connection Requests',
      subtitle: 'Manage the interest members have expressed.',
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Refresh',
          onPressed:
              vm.isLoading || vm.isReceivedDecisionInProgress
                  ? null : () => vm.loadReceivedLikes(refresh: true),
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
        onAction: () => vm.loadReceivedLikes(refresh: true),
      );
    }
    if (vm.isServiceUnavailable) {
      return _stateCard(
        icon: Icons.cloud_off_outlined,
        title: 'Service Preparing',
        message: vm.errorMessage ??
            'The relationship service is currently preparing and unavailable.',
        actionLabel: 'Check Again',
        onAction: () => vm.loadReceivedLikes(refresh: true),
      );
    }
    if (vm.status == SocialRelationshipViewStatus.error) {
      return _stateCard(
        icon: Icons.error_outline_rounded,
        title: 'Something Went Wrong',
        message: vm.errorMessage ?? 'An unexpected error occurred.',
        actionLabel: 'Try Again',
        onAction: () => vm.loadReceivedLikes(refresh: true),
      );
    }
    if (vm.usesMinimalLists) {
      if (vm.isLoading) return const Center(child: CircularProgressIndicator());
      final entries = vm.receivedMinimalEntries;
      if (entries.isEmpty) return _emptyState();
      return RefreshIndicator(
        onRefresh: () => vm.loadReceivedLikes(refresh: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            const Text('Received Likes', style: SocialPrototypeTypography.sectionTitle),
            const SizedBox(height: 12),
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SocialRelationshipPrototypeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: Text(entry.displayName),
                        subtitle: const Text('Disclosed interest · no chat access'),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              key: Key('received_pass_' + entry.profileId),
                              onPressed: vm.isReceivedDecisionInProgress ? null : () =>
                                  vm.respondToReceivedMinimal(
                                    targetProfileId: entry.profileId, isPositive: false,
                                  ),
                              child: const Text('Pass'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              key: Key('received_like_' + entry.profileId),
                              onPressed: vm.isReceivedDecisionInProgress ? null : () =>
                                  vm.respondToReceivedMinimal(
                                    targetProfileId: entry.profileId, isPositive: true,
                                  ),
                              child: const Text('Like Back'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (vm.hasNextReceivedPage)
              OutlinedButton(
                onPressed: vm.isReceivedDecisionInProgress ? null : () =>
                    vm.loadMinimalList(mutual: false, received: true, next: true),
                child: const Text('Next page'),
              ),
          ],
        ),
      );
    }
    if (vm.isLoading && vm.receivedLikes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.receivedLikes.isEmpty) return _emptyState();

    return RefreshIndicator(
      onRefresh: () => vm.loadReceivedLikes(refresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Received Likes',
                  style: SocialPrototypeTypography.sectionTitle,
                ),
              ),
              _countPill(vm.receivedLikes.length),
            ],
          ),
          const SizedBox(height: 12),
          ...vm.receivedLikes.map(
            (relationship) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _requestCard(context, relationship, vm),
            ),
          ),
        ],
      ),
    );
  }

  Widget _requestCard(
    BuildContext context,
    SocialRelationship relationship,
    SocialRelationshipViewModel vm,
  ) {
    final candidate = relationship.candidate;
    final inProgress = vm.isOperationInProgress(relationship.targetProfileId);
    return SocialRelationshipPrototypeCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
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
                      if (candidate.approximateDistanceKm != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          candidate.approximateDistanceKm.toString() +
                              ' km away',
                          style: SocialPrototypeTypography.body,
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        'Interest received · no chat access',
                        style: SocialPrototypeTypography.body.copyWith(
                          color: SocialPrototypeColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (candidate.biography != null &&
              candidate.biography!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              candidate.biography!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: SocialPrototypeTypography.body,
            ),
          ],
          const SizedBox(height: 12),
          if (inProgress)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: Key('pass_button_' + relationship.targetProfileId),
                    onPressed: () => vm.respondToLike(
                      targetProfileId: relationship.targetProfileId,
                      isPositive: false,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Pass'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: Key(
                      'like_back_button_' + relationship.targetProfileId,
                    ),
                    onPressed: () => vm.respondToLike(
                      targetProfileId: relationship.targetProfileId,
                      isPositive: true,
                    ),
                    icon: const Icon(Icons.favorite_border_rounded, size: 18),
                    label: const Text('Like Back'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _countPill(int count) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: SocialPrototypeColors.lavenderTint,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          count.toString(),
          style: const TextStyle(
            color: SocialPrototypeColors.primaryPurple,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

  Widget _emptyState() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.favorite_border_rounded,
                size: 62,
                color: SocialPrototypeColors.primaryPurple,
              ),
              const SizedBox(height: 16),
              const Text(
                'No Likes Yet',
                style: SocialPrototypeTypography.headline,
              ),
              const SizedBox(height: 8),
              const Text(
                'New likes appear here only when the sender explicitly authorizes disclosure.',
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
                'Received Likes',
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
                  'Received Likes',
                  style: SocialPrototypeTypography.caption,
                ),
              ],
            ),
          ),
        ),
      );
}
