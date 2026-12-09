import 'package:flutter/material.dart';
import '../../../../core/network/api_client/andril_api_client.dart';
import 'social_discovery_scaffold.dart';
import '../../../../app/router/routes/social/social_routes.dart';
import '../../../../app/themes/social/social_prototype_theme.dart';

import '../../../../app/themes/social/social_theme.dart';
import '../../../../features/shared/presentation/widgets/andril_module_app_bar.dart';
import '../domain/social_candidate.dart';
import 'social_discovery_empty_state.dart';
import 'social_discovery_viewmodel.dart';
import 'social_pass_confirmation.dart';

/// Screen S09: Discover People / Ranked Discovery Feed (SOC-02).
///
/// Follows M5-FE-S09-UI-01 requirements:
/// - Fails closed: Displays access denied view if unauthorized or unauthenticated.
/// - Renders top branded [AndrilModuleAppBar] with filter icon and optional back navigation.
/// - Renders candidate card with photo, verified badge, display name, age, distance pill,
///   shared languages, and connection goals.
/// - Houses accessible floating action buttons: Pass (X), Filter (tune), and Like (heart).
/// - Displays loading, empty, unavailable service, and error states gracefully.
/// - Responsive layout down to 320dp and under accessibility text scaling (1.3).
class SocialDiscoveryScreen extends StatefulWidget {
  final SocialDiscoveryViewModel viewModel;
  final VoidCallback? onBack;
  final ValueChanged<SocialCandidate>? onViewProfileDetails;
  final VoidCallback? onOpenFilters;
  final bool requirePassConfirmation;

  const SocialDiscoveryScreen({
    super.key,
    required this.viewModel,
    this.onBack,
    this.onViewProfileDetails,
    this.onOpenFilters,
    this.requirePassConfirmation = false,
  });

  @override
  State<SocialDiscoveryScreen> createState() => _SocialDiscoveryScreenState();
}

class _SocialDiscoveryScreenState extends State<SocialDiscoveryScreen> {
  SocialDiscoveryViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _attachCallbacks();
    if (_vm.status == SocialDiscoveryStatus.initial) {
      _vm.initialize();
    }
  }

  void _attachCallbacks() {
    if (widget.onViewProfileDetails != null) {
      _vm.onViewProfileDetails = widget.onViewProfileDetails;
    }
    if (widget.onOpenFilters != null) {
      _vm.onOpenFilters = widget.onOpenFilters;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        return SocialDiscoveryScaffold(
          title: 'Discover People',
          leading: widget.onBack == null
              ? null
              : IconButton(
                  tooltip: 'Back',
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.arrow_back_ios_new_rounded),
                ),
          subtitle: 'Find compatible people, at your pace.',
          backgroundColor: AndrilSocialColors.cream,
          appBar: AndrilModuleAppBar(
            moduleName: 'Social',
            badgeColor: AndrilSocialColors.royalPurple,
            badgeTextColor: Colors.white,
            backgroundColor: AndrilSocialColors.cream,
            foregroundColor: SocialPrototypeColors.textPrimary,
            leading: widget.onBack != null
                ? IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    tooltip: 'Back',
                    onPressed: widget.onBack,
                  )
                : null,
            automaticallyImplyLeading: false,
            onNotificationTap: null,
            onSearchTap: widget.onOpenFilters != null
                ? widget.onOpenFilters
                : _vm.triggerOpenFilters,
          ),
          body: SafeArea(child: _buildBody()),
        );
      },
    );
  }

  Widget _buildBody() {
    if (_vm.isAccessDenied) {
      return _buildAccessDeniedView();
    }

    if (_vm.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AndrilSocialColors.royalPurple),
      );
    }

    if (_vm.isServiceUnavailable) {
      return _buildServiceUnavailableView();
    }

    if (_vm.status == SocialDiscoveryStatus.error) {
      return _buildErrorView();
    }

    if (_vm.status == SocialDiscoveryStatus.empty || !_vm.hasMoreCandidates) {
      return _buildEmptyView();
    }

    final candidate = _vm.currentCandidate;
    if (candidate == null) {
      return _buildEmptyView();
    }

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: SocialPrototypeColors.borderLight,
                          ),
                        ),
                        child: TextField(
                          readOnly: true,
                          onTap: () => Navigator.of(
                            context,
                          ).pushNamed(SocialRoutes.search),
                          style: const TextStyle(fontSize: 14),
                          decoration: const InputDecoration(
                            hintText: 'Search by name or location',
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF9E8E85),
                            ),
                            prefixIcon: Icon(Icons.search_rounded, size: 22),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: SocialPrototypeColors.borderLight,
                        ),
                      ),
                      child: IconButton(
                        tooltip: 'Edit filters',
                        onPressed: _vm.triggerOpenFilters,
                        icon: const Icon(
                          Icons.tune_rounded,
                          color: SocialPrototypeColors.copperAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  height: 48,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: SocialPrototypeColors.borderLight,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF260066),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'People',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.of(
                            context,
                          ).pushNamed(SocialRoutes.connections),
                          child: const Text(
                            'My Connections',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Applied Filters (${_vm.activeFilters == null ? 0 : 2 + _vm.activeFilters!.relationshipGoals.length})',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _vm.triggerOpenFilters,
                      child: const Text(
                        'Edit Filters >',
                        style: TextStyle(
                          fontSize: 13,
                          color: SocialPrototypeColors.copperAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_vm.activeFilters != null)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final label in [
                        '${_vm.activeFilters!.minAge}-${_vm.activeFilters!.maxAge} yrs',
                        '0-${_vm.activeFilters!.maxDistanceKm} km',
                        ..._vm.activeFilters!.relationshipGoals,
                      ])
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDEEE3),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFFF5D6C1),
                              width: .8,
                            ),
                          ),
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'People for you',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _vm.clearFilters,
                      child: const Text(
                        'Clear all',
                        style: TextStyle(
                          fontSize: 13,
                          color: SocialPrototypeColors.copperAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _vm.candidates.length - _vm.currentIndex,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: MediaQuery.sizeOf(context).width >= 800
                        ? 3
                        : 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent:
                        246 +
                        (MediaQuery.textScalerOf(context).scale(14) - 14) * 3,
                  ),
                  itemBuilder: (context, index) {
                    final member = _vm.candidates[index + _vm.currentIndex];
                    return SocialPrototypeCandidateCard(
                      name: '${member.displayName}, ${member.age}',
                      location: member.approximateDistanceKm == null
                          ? (member.locationName ?? '')
                          : '${member.approximateDistanceKm} km away',
                      photoUrl: member.primaryPhotoUrl,
                      onTap: () => _vm.triggerViewDetails(member),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final goal in candidate.sharedConnectionGoals)
              Chip(label: Text(goal)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: _buildActionButtonsRow(candidate),
        ),
      ],
    );
  }

  Widget _buildActionButtonsRow(SocialCandidate candidate) {
    final isBusy = _vm.isActionInProgress;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // PASS Button (Red / Copper outlined circle, minimum 56dp)
        Semantics(
          label: 'Pass on ${candidate.displayName}',
          button: true,
          child: SizedBox(
            width: 60,
            height: 60,
            child: OutlinedButton(
              onPressed: isBusy
                  ? null
                  : () {
                      if (widget.requirePassConfirmation) {
                        SocialPassConfirmationModal.show(
                          context,
                          candidateName: candidate.displayName,
                          onConfirmPass: () => _vm.pass(),
                        );
                      } else {
                        _vm.pass();
                      }
                    },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFE63946), width: 2),
                shape: const CircleBorder(),
                padding: EdgeInsets.zero,
                foregroundColor: const Color(0xFFE63946),
              ),
              child: const Icon(Icons.close_rounded, size: 30),
            ),
          ),
        ),
        // Filter Button (Center small circle, 48dp)
        Semantics(
          label: 'Open discovery filters',
          button: true,
          child: SizedBox(
            width: 48,
            height: 48,
            child: OutlinedButton(
              onPressed: isBusy ? null : () => _vm.triggerOpenFilters(),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(
                  color: AndrilSocialColors.copper,
                  width: 1.5,
                ),
                shape: const CircleBorder(),
                padding: EdgeInsets.zero,
                foregroundColor: AndrilSocialColors.copper,
              ),
              child: const Icon(Icons.tune_rounded, size: 22),
            ),
          ),
        ),
        // LIKE Button (Royal purple filled circle, minimum 56dp)
        Semantics(
          label: 'Like ${candidate.displayName}',
          button: true,
          child: SizedBox(
            width: 60,
            height: 60,
            child: ElevatedButton(
              onPressed: isBusy ? null : () => _chooseLike(candidate),
              style: ElevatedButton.styleFrom(
                backgroundColor: AndrilSocialColors.royalPurple,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
                padding: EdgeInsets.zero,
                elevation: 4,
              ),
              child: const Icon(Icons.favorite_rounded, size: 30),
            ),
          ),
        ),
      ],
    );
  }

  /// Production-only per-like choice. Dismissing the dialog never sends a request.
  Future<void> _chooseLike(SocialCandidate candidate) async {
    final vm = _vm;
    if (!vm.supportsDisclosure) {
      await vm.like();
      return;
    }
    final generation = vm.decisionGeneration;
    final subject = vm.sessionController?.backendSession;
    final disclose = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Like privately or disclose?'),
        content: const Text(
          AndrilApiClient.socialDisclosureNotice +
              ' Choose whether to disclose this new like. Past likes remain private.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep private'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Disclose this like'),
          ),
        ],
      ),
    );
    if (!mounted ||
        disclose == null ||
        !identical(vm, _vm) ||
        subject == null ||
        subject != vm.sessionController?.backendSession)
      return;
    await vm.like(
      disclose: disclose,
      expectedCandidate: candidate.id,
      expectedGeneration: generation,
    );
  }

  Widget _buildEmptyView() {
    final type =
        _vm.candidates.isNotEmpty && _vm.currentIndex >= _vm.candidates.length
        ? SocialDiscoveryEmptyType.endOfDeck
        : SocialDiscoveryEmptyType.noCandidates;

    return SocialDiscoveryEmptyState(
      type: type,
      onOpenFilters: widget.onOpenFilters ?? _vm.triggerOpenFilters,
      onRefresh: () => _vm.refresh(),
    );
  }

  Widget _buildServiceUnavailableView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 64,
              color: AndrilSocialColors.copper,
            ),
            const SizedBox(height: 16),
            const Text(
              'Discovery Preparing',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _vm.errorMessage ??
                  'Social discovery service is currently preparing and unavailable.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _vm.refresh(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AndrilSocialColors.royalPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                minimumSize: const Size(140, 48),
              ),
              child: const Text('Check Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccessDeniedView() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 64,
              color: AndrilSocialColors.royalPurple,
            ),
            SizedBox(height: 16),
            Text(
              'Access Restricted',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Signed-in module authorization is required to access Social Discovery.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 16),
            const Text(
              'Unable to Load Feed',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _vm.errorMessage ?? 'An error occurred while loading candidates.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _vm.refresh(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AndrilSocialColors.royalPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                minimumSize: const Size(140, 48),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
