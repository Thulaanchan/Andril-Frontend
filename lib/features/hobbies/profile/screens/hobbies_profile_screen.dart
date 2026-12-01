import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/gallery/domain/entities/hobbies_media.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../domain/entities/hobbies_profile.dart';
import '../viewmodels/hobbies_profile_viewmodel.dart';
import '../widgets/hobbies_profile_gallery_preview.dart';
import '../widgets/hobbies_profile_header_card.dart';
import '../widgets/hobbies_profile_indicators_section.dart';
import '../widgets/hobbies_profile_interests_section.dart';

/// Presentation states for [HobbiesProfileScreen].
enum HobbiesProfileState {
  /// Profile is loading asynchronously.
  loading,

  /// Authorized profile exists with no populated Hobbies fields yet.
  empty,

  /// Authorized Hobbies profile is ready for presentation.
  ready,

  /// Upstream M2 profile-management contract is not yet integrated.
  unavailable,

  /// Failed to read Hobbies profile data.
  error,

  /// Session inactive, Hobbies module deactivated, or cross-module/identity mismatch.
  accessDenied,
}

/// Ownership-safe Hobbies Profile presentation screen (CF-01 / CF-02, BRD v2.4-R1).
///
/// Architectural & Security Invariants:
/// - Displays Hobbies-scoped presentation only via injected trusted [profile]
///   or [viewModel]; never duplicates M2 initial creation or lifecycle flows.
/// - Enforces fail-closed checks on [isAuthenticated], [isHobbiesActivated],
///   [isAccessBlocked], [activeModuleId] == `'hobbies'`, and [currentHobbiesUserId].
/// - Synchronously purges cached profile and gallery data on authorization
///   withdrawal or identity mismatch inside [didUpdateWidget].
/// - Withholds [HobbiesBottomNavBar] during error and accessDenied states.
class HobbiesProfileScreen extends StatefulWidget {
  final HobbiesProfileViewModel? viewModel;
  final HobbiesProfile? profile;
  final HobbiesProfileState state;
  final HobbiesProfileGalleryPreviewResult? galleryPreviewResult;
  final bool isGalleryUnavailable;
  final bool isGalleryAccessDenied;
  final String? errorMessage;

  final bool isAuthenticated;
  final bool isHobbiesActivated;
  final bool isAccessBlocked;
  final String activeModuleId;
  final String? currentHobbiesUserId;

  final VoidCallback? onBackTap;
  final VoidCallback? onRetry;
  final VoidCallback? onEditProfileTap;
  final VoidCallback? onEditPreferencesTap;
  final VoidCallback? onGalleryTap;
  final VoidCallback? onFlightPointsTap;
  final VoidCallback? onXpTap;
  final VoidCallback? onClubsTap;
  final VoidCallback? onConnectionsTap;
  final VoidCallback? onMapContributionsTap;

  final ValueChanged<HobbiesNavTab>? onTabSelected;
  final HobbiesNavTab currentNavTab;
  final Set<HobbiesNavTab> availableNavTabs;
  final ScrollController? scrollController;

  const HobbiesProfileScreen({
    super.key,
    this.viewModel,
    this.profile,
    this.state = HobbiesProfileState.unavailable,
    this.galleryPreviewResult,
    this.isGalleryUnavailable = false,
    this.isGalleryAccessDenied = false,
    this.errorMessage,
    this.isAuthenticated = false,
    this.isHobbiesActivated = false,
    this.isAccessBlocked = false,
    this.activeModuleId = HobbiesProfile.moduleScope,
    this.currentHobbiesUserId,
    this.onBackTap,
    this.onRetry,
    this.onEditProfileTap,
    this.onEditPreferencesTap,
    this.onGalleryTap,
    this.onFlightPointsTap,
    this.onXpTap,
    this.onClubsTap,
    this.onConnectionsTap,
    this.onMapContributionsTap,
    this.onTabSelected,
    this.currentNavTab = HobbiesNavTab.profile,
    this.availableNavTabs = const <HobbiesNavTab>{
      HobbiesNavTab.home,
      HobbiesNavTab.explore,
      HobbiesNavTab.clubs,
      HobbiesNavTab.profile,
    },
    this.scrollController,
  });

  @override
  State<HobbiesProfileScreen> createState() => _HobbiesProfileScreenState();
}

class _HobbiesProfileScreenState extends State<HobbiesProfileScreen> {
  HobbiesProfile? _activeProfile;
  List<HobbiesMedia> _activeGalleryPreview = const <HobbiesMedia>[];
  HobbiesProfileState _effectiveState = HobbiesProfileState.accessDenied;
  bool _effectiveGalleryUnavailable = false;
  bool _effectiveGalleryAccessDenied = false;
  String? _effectiveErrorMessage;

  String? _activeAuthorizedUserId;
  int _authorizationEpoch = 0;

  VoidCallback? _boundEditProfileCallback;
  VoidCallback? _boundEditPreferencesCallback;
  VoidCallback? _boundGalleryCallback;
  VoidCallback? _boundFlightPointsCallback;
  VoidCallback? _boundXpCallback;
  VoidCallback? _boundClubsCallback;
  VoidCallback? _boundConnectionsCallback;
  VoidCallback? _boundMapContributionsCallback;

  @override
  void initState() {
    super.initState();
    widget.viewModel?.addListener(_onViewModelChanged);
    _syncAuthorizedState();
  }

  @override
  void didUpdateWidget(HobbiesProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel?.removeListener(_onViewModelChanged);
      widget.viewModel?.addListener(_onViewModelChanged);
    }
    _syncAuthorizedState();
  }

  @override
  void dispose() {
    _authorizationEpoch++;
    widget.viewModel?.removeListener(_onViewModelChanged);
    _clearBoundCallbacks();
    _activeProfile = null;
    _activeGalleryPreview = const <HobbiesMedia>[];
    _activeAuthorizedUserId = null;
    super.dispose();
  }

  void _onViewModelChanged() {
    if (!mounted) return;
    setState(_syncAuthorizedState);
  }

  HobbiesProfileState _mapVmStatus(HobbiesProfileStatus status) {
    switch (status) {
      case HobbiesProfileStatus.initial:
      case HobbiesProfileStatus.loading:
        return HobbiesProfileState.loading;
      case HobbiesProfileStatus.ready:
        return HobbiesProfileState.ready;
      case HobbiesProfileStatus.empty:
        return HobbiesProfileState.empty;
      case HobbiesProfileStatus.unavailable:
        return HobbiesProfileState.unavailable;
      case HobbiesProfileStatus.error:
        return HobbiesProfileState.error;
      case HobbiesProfileStatus.accessDenied:
        return HobbiesProfileState.accessDenied;
    }
  }

  void _clearBoundCallbacks() {
    _boundEditProfileCallback = null;
    _boundEditPreferencesCallback = null;
    _boundGalleryCallback = null;
    _boundFlightPointsCallback = null;
    _boundXpCallback = null;
    _boundClubsCallback = null;
    _boundConnectionsCallback = null;
    _boundMapContributionsCallback = null;
  }

  void _purgeCachedData(HobbiesProfileState nextState, {String? errorMessage}) {
    _authorizationEpoch++;
    _activeProfile = null;
    _activeGalleryPreview = const <HobbiesMedia>[];
    _activeAuthorizedUserId = null;
    _effectiveGalleryUnavailable = false;
    _effectiveGalleryAccessDenied = false;
    _effectiveErrorMessage = errorMessage;
    _clearBoundCallbacks();
    _effectiveState = nextState;
  }

  String? get _normalizedCurrentHobbiesUserId {
    final String? raw = widget.currentHobbiesUserId;
    if (raw == null) return null;
    final String trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  bool _isCurrentlyAuthorized({String? requiredUserId}) {
    if (!mounted) return false;
    if (widget.isAccessBlocked ||
        !widget.isAuthenticated ||
        !widget.isHobbiesActivated ||
        widget.activeModuleId.trim() != HobbiesProfile.moduleScope) {
      return false;
    }
    final String? currentUserId = _normalizedCurrentHobbiesUserId;
    if (currentUserId == null) return false;
    if (requiredUserId != null && currentUserId != requiredUserId) {
      return false;
    }
    final HobbiesProfileViewModel? vm = widget.viewModel;
    if (vm != null &&
        (!vm.isAuthorized ||
            (vm.authorizedUserId != null &&
                vm.authorizedUserId != currentUserId))) {
      return false;
    }
    return true;
  }

  VoidCallback? _bindProtectedAction({
    required VoidCallback? rawCallback,
    required String expectedUserId,
    required int capturedEpoch,
  }) {
    if (rawCallback == null) return null;
    return () {
      if (!mounted || capturedEpoch != _authorizationEpoch) return;
      if (!_isCurrentlyAuthorized(requiredUserId: expectedUserId)) return;
      final HobbiesProfile? active = _activeProfile;
      if (active == null ||
          !HobbiesProfile.isTrustedProfile(
            active,
            expectedHobbiesUserId: expectedUserId,
            isAuthenticated: widget.isAuthenticated,
            isHobbiesActivated: widget.isHobbiesActivated,
            activeModuleId: widget.activeModuleId,
          )) {
        return;
      }
      rawCallback();
    };
  }

  void _syncAuthorizedState() {
    final String? currentUserId = _normalizedCurrentHobbiesUserId;
    final bool boundaryAuthorized = !widget.isAccessBlocked &&
        widget.isAuthenticated &&
        widget.isHobbiesActivated &&
        widget.activeModuleId.trim() == HobbiesProfile.moduleScope &&
        currentUserId != null;

    if (!boundaryAuthorized) {
      _purgeCachedData(HobbiesProfileState.accessDenied);
      return;
    }

    final HobbiesProfileViewModel? vm = widget.viewModel;
    if (vm != null &&
        (!vm.isAuthorized ||
            (vm.authorizedUserId != null &&
                vm.authorizedUserId != currentUserId))) {
      _purgeCachedData(HobbiesProfileState.accessDenied);
      return;
    }

    if (_activeAuthorizedUserId != null &&
        _activeAuthorizedUserId != currentUserId) {
      // Identity changed: discard previous identity-bound cache & callbacks immediately.
      _purgeCachedData(HobbiesProfileState.loading);
    }

    final HobbiesProfileState rawState =
        vm != null ? _mapVmStatus(vm.status) : widget.state;

    if (rawState == HobbiesProfileState.accessDenied) {
      _purgeCachedData(HobbiesProfileState.accessDenied);
      return;
    }

    if (rawState == HobbiesProfileState.loading) {
      _purgeCachedData(HobbiesProfileState.loading);
      return;
    }

    if (rawState == HobbiesProfileState.error) {
      _purgeCachedData(
        HobbiesProfileState.error,
        errorMessage: vm?.errorMessage ?? widget.errorMessage,
      );
      return;
    }

    final HobbiesProfile? candidateProfile =
        vm != null ? vm.profile : widget.profile;

    if (rawState == HobbiesProfileState.unavailable ||
        (rawState == HobbiesProfileState.ready && candidateProfile == null)) {
      _purgeCachedData(HobbiesProfileState.unavailable);
      return;
    }

    if (rawState == HobbiesProfileState.empty) {
      if (candidateProfile != null &&
          !HobbiesProfile.isTrustedProfile(
            candidateProfile,
            expectedHobbiesUserId: currentUserId,
            isAuthenticated: widget.isAuthenticated,
            isHobbiesActivated: widget.isHobbiesActivated,
            activeModuleId: widget.activeModuleId,
          )) {
        _purgeCachedData(HobbiesProfileState.accessDenied);
        return;
      }
      _purgeCachedData(HobbiesProfileState.empty);
      return;
    }

    if (!HobbiesProfile.isTrustedProfile(
      candidateProfile,
      expectedHobbiesUserId: currentUserId,
      isAuthenticated: widget.isAuthenticated,
      isHobbiesActivated: widget.isHobbiesActivated,
      activeModuleId: widget.activeModuleId,
    )) {
      _purgeCachedData(HobbiesProfileState.accessDenied);
      return;
    }

    final int epoch = ++_authorizationEpoch;
    _activeProfile = candidateProfile;
    _activeAuthorizedUserId = currentUserId;
    if (vm != null) {
      _activeGalleryPreview = List<HobbiesMedia>.unmodifiable(
        vm.galleryPreview.take(HobbiesProfile.maxHobbyPhotos),
      );
      _effectiveGalleryUnavailable = vm.isGalleryUnavailable;
      _effectiveGalleryAccessDenied = vm.isGalleryAccessDenied;
    } else {
      final HobbiesProfileGalleryPreviewResult? directResult =
          widget.galleryPreviewResult;
      if (widget.isGalleryAccessDenied) {
        _activeGalleryPreview = const <HobbiesMedia>[];
        _effectiveGalleryUnavailable = false;
        _effectiveGalleryAccessDenied = true;
      } else if (directResult == null ||
          !directResult.isIntegrationAvailable ||
          widget.isGalleryUnavailable) {
        _activeGalleryPreview = const <HobbiesMedia>[];
        _effectiveGalleryUnavailable = true;
        _effectiveGalleryAccessDenied = false;
      } else if (!HobbiesProfileGalleryPreviewResult.isTrustedGalleryPreview(
        directResult,
        expectedHobbiesUserId: currentUserId,
        isAuthenticated: widget.isAuthenticated,
        isHobbiesActivated: widget.isHobbiesActivated,
        activeModuleId: widget.activeModuleId,
      )) {
        _activeGalleryPreview = const <HobbiesMedia>[];
        _effectiveGalleryUnavailable = false;
        _effectiveGalleryAccessDenied = true;
      } else {
        _activeGalleryPreview = List<HobbiesMedia>.unmodifiable(
          directResult.items.take(HobbiesProfile.maxHobbyPhotos),
        );
        _effectiveGalleryUnavailable = false;
        _effectiveGalleryAccessDenied = false;
      }
    }
    _effectiveErrorMessage = null;

    _boundEditProfileCallback = _bindProtectedAction(
      rawCallback: widget.onEditProfileTap,
      expectedUserId: currentUserId,
      capturedEpoch: epoch,
    );
    _boundEditPreferencesCallback = _bindProtectedAction(
      rawCallback: widget.onEditPreferencesTap,
      expectedUserId: currentUserId,
      capturedEpoch: epoch,
    );
    _boundGalleryCallback =
        (_effectiveGalleryAccessDenied || _effectiveGalleryUnavailable)
            ? null
            : _bindProtectedAction(
                rawCallback: widget.onGalleryTap,
                expectedUserId: currentUserId,
                capturedEpoch: epoch,
              );
    _boundFlightPointsCallback = _bindProtectedAction(
      rawCallback: widget.onFlightPointsTap,
      expectedUserId: currentUserId,
      capturedEpoch: epoch,
    );
    _boundXpCallback = _bindProtectedAction(
      rawCallback: widget.onXpTap,
      expectedUserId: currentUserId,
      capturedEpoch: epoch,
    );
    _boundClubsCallback = _bindProtectedAction(
      rawCallback: widget.onClubsTap,
      expectedUserId: currentUserId,
      capturedEpoch: epoch,
    );
    _boundConnectionsCallback = _bindProtectedAction(
      rawCallback: widget.onConnectionsTap,
      expectedUserId: currentUserId,
      capturedEpoch: epoch,
    );
    _boundMapContributionsCallback = _bindProtectedAction(
      rawCallback: widget.onMapContributionsTap,
      expectedUserId: currentUserId,
      capturedEpoch: epoch,
    );

    _effectiveState = candidateProfile!.hasProfileContent
        ? HobbiesProfileState.ready
        : HobbiesProfileState.empty;
  }

  bool get _shouldShowBottomNav =>
      _effectiveState == HobbiesProfileState.ready ||
      _effectiveState == HobbiesProfileState.empty ||
      _effectiveState == HobbiesProfileState.unavailable ||
      _effectiveState == HobbiesProfileState.loading;

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      showWave: true,
      bottomNavigationBar: _shouldShowBottomNav
          ? HobbiesBottomNavBar(
              currentTab: widget.currentNavTab,
              onTabSelected: widget.onTabSelected,
              availableTabs: widget.availableNavTabs,
            )
          : null,
      body: Column(
        children: <Widget>[
          _buildHeader(),
          Expanded(child: _buildBodyByState()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      key: const Key('hobbies_profile_screen_header'),
      padding: const EdgeInsets.fromLTRB(12.0, 8.0, 16.0, 10.0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        border: const Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      child: Row(
        children: <Widget>[
          if (widget.onBackTap != null)
            IconButton(
              key: const Key('hobbies_profile_back_button'),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: HobbiesTheme.textDark,
              ),
              tooltip: 'Back',
              onPressed: widget.onBackTap,
            )
          else
            const SizedBox(width: 8.0),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'My Hobbies Profile',
                  style: TextStyle(
                    fontSize: 18.0,
                    fontWeight: FontWeight.w800,
                    color: HobbiesTheme.textDark,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 2.0),
                Text(
                  'Module-private identity, preferences & gallery preview',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: HobbiesTheme.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyByState() {
    switch (_effectiveState) {
      case HobbiesProfileState.loading:
        return Semantics(
          container: true,
          label: 'Loading Hobbies profile',
          child: const Center(
            key: Key('hobbies_profile_loading'),
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(HobbiesColors.primary),
            ),
          ),
        );

      case HobbiesProfileState.accessDenied:
        return Semantics(
          container: true,
          label: 'Hobbies profile access restricted',
          child: const Center(
            key: Key('hobbies_profile_access_denied'),
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 52.0,
                    color: HobbiesTheme.textSecondary,
                  ),
                  SizedBox(height: 12.0),
                  Text(
                    'Hobbies Profile Restricted',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17.0,
                      fontWeight: FontWeight.w800,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  SizedBox(height: 6.0),
                  Text(
                    'Activate Hobbies with an authenticated session and matching Hobbies identity to view this profile.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.0,
                      color: HobbiesTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

      case HobbiesProfileState.error:
        return Semantics(
          container: true,
          label: 'Unable to load Hobbies profile',
          child: Center(
            key: const Key('hobbies_profile_error'),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 52.0,
                    color: HobbiesTheme.errorColor,
                  ),
                  const SizedBox(height: 12.0),
                  const Text(
                    'Unable to Load Profile',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17.0,
                      fontWeight: FontWeight.w800,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 6.0),
                  Text(
                    _effectiveErrorMessage ??
                        'A temporary error occurred while reading your Hobbies profile.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.0,
                      color: HobbiesTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  if (widget.onRetry != null) ...<Widget>[
                    const SizedBox(height: 16.0),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48.0),
                      child: ElevatedButton(
                        key: const Key('hobbies_profile_retry_button'),
                        onPressed: widget.onRetry,
                        child: const Text('Try Again'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );

      case HobbiesProfileState.unavailable:
        return SingleChildScrollView(
          key: const Key('hobbies_profile_unavailable'),
          controller: widget.scrollController,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(20.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18.0),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: <Widget>[
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 48.0,
                      color: HobbiesTheme.textSecondary,
                    ),
                    const SizedBox(height: 12.0),
                    const Text(
                      'M2 Profile Integration Pending',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 6.0),
                    const Text(
                      'Your Hobbies profile service is not connected yet. Profile editing and privacy changes await M2 backend integration.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.0,
                        color: HobbiesTheme.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    SizedBox(
                      width: double.infinity,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48.0),
                        child: OutlinedButton.icon(
                          key: const Key('hobbies_profile_edit_button'),
                          onPressed: null,
                          icon: const Icon(Icons.edit_outlined, size: 18.0),
                          label: const Text('Edit Profile (M2 Integration Pending)'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case HobbiesProfileState.empty:
        return SingleChildScrollView(
          key: const Key('hobbies_profile_empty'),
          controller: widget.scrollController,
          padding: const EdgeInsets.all(16.0),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18.0),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: <Widget>[
                const Icon(
                  Icons.person_outline_rounded,
                  size: 48.0,
                  color: Color(0xFF064E3B),
                ),
                const SizedBox(height: 12.0),
                const Text(
                  'Your Hobbies Profile Is Empty',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: HobbiesTheme.textDark,
                  ),
                ),
                const SizedBox(height: 6.0),
                const Text(
                  'No Hobbies display name, bio, interests, or photos have been configured yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.0,
                    color: HobbiesTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16.0),
                SizedBox(
                  width: double.infinity,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48.0),
                    child: OutlinedButton.icon(
                      key: const Key('hobbies_profile_edit_button'),
                      onPressed: widget.onEditProfileTap,
                      icon: const Icon(Icons.edit_outlined, size: 18.0),
                      label: Text(
                        widget.onEditProfileTap != null
                            ? 'Complete Hobbies Profile'
                            : 'Complete Profile (M2 Integration Pending)',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

      case HobbiesProfileState.ready:
        final HobbiesProfile resolvedProfile = _activeProfile!;
        return SingleChildScrollView(
          key: const Key('hobbies_profile_ready'),
          controller: widget.scrollController,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              HobbiesProfileHeaderCard(
                profile: resolvedProfile,
                onEditProfileTap: _boundEditProfileCallback,
              ),
              const SizedBox(height: 14.0),
              HobbiesProfileInterestsSection(
                profile: resolvedProfile,
                onEditPreferencesTap: _boundEditPreferencesCallback,
              ),
              const SizedBox(height: 14.0),
              HobbiesProfileGalleryPreview(
                galleryPreview: _activeGalleryPreview,
                profilePhotoUrls: resolvedProfile.hobbyPhotoUrls,
                isUnavailable: _effectiveGalleryUnavailable,
                isAccessDenied: _effectiveGalleryAccessDenied,
                onGalleryTap: _boundGalleryCallback,
              ),
              const SizedBox(height: 14.0),
              HobbiesProfileIndicatorsSection(
                profile: resolvedProfile,
                onFlightPointsTap: _boundFlightPointsCallback,
                onXpTap: _boundXpCallback,
                onClubsTap: _boundClubsCallback,
                onConnectionsTap: _boundConnectionsCallback,
                onMapContributionsTap: _boundMapContributionsCallback,
              ),
            ],
          ),
        );
    }
  }
}
