import 'package:flutter/material.dart';
import '../../discovery/domain/social_candidate.dart';
import '../domain/social_relationship.dart';
import '../data/social_relationship_repository.dart';
import 'social_relationship_viewmodel.dart';
import '../../../../app/themes/social/social_prototype_theme.dart';
import 'social_unmatch_confirmation.dart';
import 'social_relationship_prototype_scaffold.dart';

/// Presentation screen for Confirmed Connections (S13 My Connections).
///
/// Follows M5-FE-S13 presentation governance:
/// - Strictly restricts connections to Social module (keeps separate from Learning/Hobbies).
/// - Enforces server-confirmed mutual match evidence for communication entry eligibility.
/// - Does not implement M4 chat functionality directly; emits decoupled action callback.
/// - Provides category filtering (All, Recent, Favorites) and voluntary unmatch action.
class SocialConnectionsScreen extends StatefulWidget {
  final SocialRelationshipViewModel viewModel;
  final ValueChanged<SocialCandidate>? onViewProfile;
  final ValueChanged<String>? onOpenChat;
  final Future<void> Function(SocialRelationshipListEntry)?
  onPrepareConversation;
  final VoidCallback? onExplore;
  final VoidCallback? onOpenMatchHistory;
  final VoidCallback? onOpenSentLikes;
  final Future<void> Function()? onRevoked;

  const SocialConnectionsScreen({
    super.key,
    required this.viewModel,
    this.onViewProfile,
    this.onOpenChat,
    this.onPrepareConversation,
    this.onExplore,
    this.onOpenMatchHistory,
    this.onOpenSentLikes,
    this.onRevoked,
  });

  @override
  State<SocialConnectionsScreen> createState() =>
      _SocialConnectionsScreenState();
}

class _SocialConnectionsScreenState extends State<SocialConnectionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _preparingConversation = false;

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onViewModelChanged);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
    if (widget.viewModel.usesMinimalLists ||
        widget.viewModel.status == SocialRelationshipViewStatus.initial) {
      widget.viewModel.loadConnections();
    }
  }

  @override
  void didUpdateWidget(covariant SocialConnectionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_onViewModelChanged);
      widget.viewModel.addListener(_onViewModelChanged);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    widget.viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  void _onViewModelChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final filtered = vm.connections.where((connection) {
      if (_searchQuery.isEmpty) return true;
      return connection.displayName.toLowerCase().contains(_searchQuery);
    }).toList();

    return SocialRelationshipPrototypeScaffold(
      title: 'My Connections',
      subtitle: 'Your matches and interest history.',
      actions: [
        if (widget.onOpenSentLikes != null)
          IconButton(
            icon: const Icon(Icons.favorite_border_rounded),
            tooltip: 'Sent Likes',
            onPressed: widget.onOpenSentLikes,
          ),
        if (widget.onOpenMatchHistory != null)
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Match History',
            onPressed: widget.onOpenMatchHistory,
          ),
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Refresh',
          onPressed: vm.isLoading
              ? null
              : () => vm.loadConnections(refresh: true),
        ),
      ],
      body: Column(
        children: [
          if (!vm.usesMinimalLists) _buildCategoryFilterBar(theme, vm),
          if (vm.usesMinimalLists)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text('All connections • newest matches first'),
            ),
          if (vm.usesMinimalLists
              ? vm.minimalEntries(mutual: true).isNotEmpty
              : vm.connections.isNotEmpty)
            _buildSearchBar(theme),
          Expanded(
            child: vm.usesMinimalLists
                ? _buildMinimalBody(context, vm, theme)
                : _buildBody(context, vm, filtered, theme),
          ),
        ],
      ),
    );
  }

  Future<void> _prepareConversation(SocialRelationshipListEntry entry) async {
    final vm = widget.viewModel;
    if (_preparingConversation ||
        vm.isLoading ||
        !vm.hasMinimalListAccess ||
        vm.isOperationInProgress(entry.profileId) ||
        entry.matchId == null ||
        !vm.minimalEntries(mutual: true).contains(entry) ||
        widget.onPrepareConversation == null)
      return;
    setState(() => _preparingConversation = true);
    try {
      await widget.onPrepareConversation!(entry);
    } catch (_) {
      if (mounted && vm.hasMinimalListAccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Conversation access could not be verified.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _preparingConversation = false);
    }
  }

  Widget _buildMinimalBody(
    BuildContext context,
    SocialRelationshipViewModel vm,
    ThemeData theme,
  ) {
    if (!vm.hasMinimalListAccess || vm.isAccessDenied) {
      return _buildAccessDeniedState(theme, vm);
    }
    if (vm.isServiceUnavailable)
      return _buildServiceUnavailableState(theme, vm);
    if (vm.status == SocialRelationshipViewStatus.error) {
      return _buildErrorState(theme, vm);
    }
    if (vm.isLoading) return const Center(child: CircularProgressIndicator());
    final entries = vm.minimalEntries(mutual: true);
    final hasNext = vm.hasNextMinimalPage(mutual: true);
    if (entries.isEmpty && !hasNext) return _buildEmptyState(theme);
    final filtered = entries.where(
      (entry) => entry.displayName.toLowerCase().contains(_searchQuery),
    );
    return RefreshIndicator(
      onRefresh: () => vm.loadConnections(refresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Mutual matches',
            style: SocialPrototypeTypography.sectionTitle,
          ),
          const SizedBox(height: 8),
          for (final entry in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SocialRelationshipPrototypeCard(
                child: ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(entry.displayName),
                  subtitle: widget.onPrepareConversation == null
                      ? const Text('Mutual match • messaging unavailable')
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Mutual match'),
                            TextButton(
                              key: Key('prepare_match_' + entry.profileId),
                              onPressed:
                                  _preparingConversation ||
                                      vm.isOperationInProgress(entry.profileId)
                                  ? null
                                  : () => _prepareConversation(entry),
                              child: const Text('Open conversation'),
                            ),
                          ],
                        ),
                  trailing: TextButton(
                    onPressed:
                        _preparingConversation ||
                            vm.isOperationInProgress(entry.profileId)
                        ? null
                        : () => SocialUnmatchConfirmationModal.show(
                            context,
                            targetName: entry.displayName,
                            onConfirmUnmatch: () =>
                                _revoke(vm, entry.profileId),
                          ),
                    child: const Text('Unmatch'),
                  ),
                ),
              ),
            ),
          if (filtered.isEmpty && entries.isNotEmpty)
            const Text('No connections match your search on this page.'),
          if (hasNext)
            OutlinedButton(
              onPressed: () => vm.loadMinimalList(mutual: true, next: true),
              child: const Text('Next page'),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilterBar(
    ThemeData theme,
    SocialRelationshipViewModel vm,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: SocialConnectionCategory.values.map((category) {
          final isSelected = vm.selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(category.displayName),
              selected: isSelected,
              onSelected: vm.isLoading
                  ? null
                  : (selected) {
                      if (selected) {
                        vm.loadConnections(category: category);
                      }
                    },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search connections...',
          prefixIcon: const Icon(Icons.search),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 10,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SocialRelationshipViewModel vm,
    List<SocialRelationship> connections,
    ThemeData theme,
  ) {
    if (vm.isAccessDenied) return _buildAccessDeniedState(theme, vm);
    if (vm.isServiceUnavailable)
      return _buildServiceUnavailableState(theme, vm);
    if (vm.status == SocialRelationshipViewStatus.error)
      return _buildErrorState(theme, vm);
    if (vm.isLoading && vm.connections.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.connections.isEmpty) return _buildEmptyState(theme);
    if (connections.isEmpty) {
      return Center(
        child: Text(
          'No connections match "$_searchQuery"',
          style: theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => vm.loadConnections(refresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Mutual matches',
                  style: SocialPrototypeTypography.sectionTitle,
                ),
              ),
              if (widget.onOpenMatchHistory != null)
                TextButton(
                  onPressed: widget.onOpenMatchHistory,
                  child: const Text('See history'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ...connections.map(
            (relationship) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildConnectionCard(context, relationship, vm, theme),
            ),
          ),
          if (vm.sentLikes.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Interest awaiting a response',
              style: SocialPrototypeTypography.sectionTitle,
            ),
            const SizedBox(height: 8),
            ...vm.sentLikes.map(
              (relationship) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildPendingCard(relationship),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConnectionCard(
    BuildContext context,
    SocialRelationship rel,
    SocialRelationshipViewModel vm,
    ThemeData theme,
  ) {
    final candidate = rel.candidate;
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
                              size: 16,
                              color: SocialPrototypeColors.primaryPurple,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        rel.canCommunicate
                            ? 'Mutual match  •  Chat available'
                            : 'Interest sent  •  No chat access',
                        style: SocialPrototypeTypography.body.copyWith(
                          color: rel.canCommunicate
                              ? const Color(0xFF168B68)
                              : SocialPrototypeColors.textSecondary,
                        ),
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (widget.onOpenChat != null && rel.canCommunicate)
                TextButton(
                  key: Key('chat_button_' + rel.targetProfileId),
                  onPressed: () => widget.onOpenChat?.call(rel.targetProfileId),
                  style: TextButton.styleFrom(
                    backgroundColor: SocialPrototypeColors.lavenderTint,
                    foregroundColor: SocialPrototypeColors.primaryPurple,
                    minimumSize: const Size(70, 40),
                  ),
                  child: const Text('Chat'),
                ),
              const Spacer(),
              PopupMenuButton<String>(
                key: Key('menu_button_' + rel.targetProfileId),
                tooltip: 'Connection options',
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (value) {
                  if (value == 'view') {
                    widget.onViewProfile?.call(candidate);
                  } else if (value == 'unmatch') {
                    _showUnmatchConfirmation(context, rel, vm);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'view', child: Text('View Profile')),
                  PopupMenuItem(value: 'unmatch', child: Text('Unmatch')),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPendingCard(SocialRelationship relationship) {
    final candidate = relationship.candidate;
    return SocialRelationshipPrototypeCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          SocialRelationshipAvatar(
            photoUrl: candidate.primaryPhotoUrl,
            size: 72,
            semanticLabel: 'Profile image for ' + candidate.displayName,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  candidate.displayName,
                  style: SocialPrototypeTypography.cardTitle,
                ),
                const SizedBox(height: 5),
                const Text(
                  'Interest sent  •  No chat access',
                  style: SocialPrototypeTypography.body,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _revoke(SocialRelationshipViewModel vm, String id) async {
    if (await vm.revokeConnection(targetProfileId: id) && mounted) {
      await widget.onRevoked?.call();
    }
  }

  void _showUnmatchConfirmation(
    BuildContext context,
    SocialRelationship rel,
    SocialRelationshipViewModel vm,
  ) {
    SocialUnmatchConfirmationModal.show(
      context,
      targetName: rel.displayName,
      onConfirmUnmatch: () => _revoke(vm, rel.targetProfileId),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: theme.colorScheme.primary.withAlpha(128),
            ),
            const SizedBox(height: 16),
            Text(
              'No Connections Yet',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'When you and another member mutually like each other, you will become connected and can start chatting.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (widget.onExplore != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                icon: const Icon(Icons.explore),
                label: const Text('Discover People'),
                onPressed: widget.onExplore,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAccessDeniedState(
    ThemeData theme,
    SocialRelationshipViewModel vm,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Access Restricted', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              vm.errorMessage ??
                  'Adult eligibility verification and Social opt-in are required.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => vm.loadConnections(refresh: true),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceUnavailableState(
    ThemeData theme,
    SocialRelationshipViewModel vm,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 56,
              color: theme.colorScheme.secondary,
            ),
            const SizedBox(height: 16),
            Text('Service Preparing', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              vm.errorMessage ??
                  'Connections service is currently preparing and unavailable.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => vm.loadConnections(refresh: true),
              child: const Text('Check Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ThemeData theme, SocialRelationshipViewModel vm) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Something Went Wrong', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              vm.errorMessage ?? 'An unexpected error occurred.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => vm.loadConnections(refresh: true),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
