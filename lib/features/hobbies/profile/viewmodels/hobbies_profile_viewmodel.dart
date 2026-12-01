import 'package:flutter/foundation.dart';

import 'package:andril_mobile/features/hobbies/gallery/domain/entities/hobbies_media.dart';
import '../domain/entities/hobbies_profile.dart';

/// Lifecycle states for [HobbiesProfileViewModel].
enum HobbiesProfileStatus {
  /// Initial idle state before profile loading has started.
  initial,

  /// Asynchronous load of authorized Hobbies profile is in progress.
  loading,

  /// Authorized Hobbies profile is loaded and contains profile details.
  ready,

  /// Authorized user has an active Hobbies profile with no populated fields yet.
  empty,

  /// Upstream M2 profile or repository integration is not yet connected.
  unavailable,

  /// Loading failed due to a transient read error.
  error,

  /// Session, module activation, identity, or module scope check failed.
  accessDenied,
}

/// Ownership-safe, lifecycle-guarded ViewModel for the Hobbies Profile screen.
///
/// Design & Security Invariants:
/// - Receives profile and gallery data solely from injected trusted resolvers.
/// - Enforces authenticated session, active Hobbies module, `'hobbies'` module
///   scope, and non-empty matching Hobbies user identity before loading or exposing data.
/// - Tracks a monotonic [_loadEpoch] so stale async responses completing after
///   logout, deactivation, or identity swap are immediately discarded.
/// - [clearProtectedData] and [handleAuthorizationChange] synchronously purge
///   cached profile and media preview state.
class HobbiesProfileViewModel extends ChangeNotifier {
  final Future<HobbiesProfile?> Function()? _profileLoader;
  final Future<List<HobbiesMedia>> Function()? _galleryPreviewLoader;
  final bool Function()? _isAuthenticatedResolver;
  final bool Function()? _isHobbiesActivatedResolver;
  final String? Function()? _expectedHobbiesUserIdResolver;
  final String Function()? _activeModuleIdResolver;

  HobbiesProfileStatus _status = HobbiesProfileStatus.initial;
  HobbiesProfile? _profile;
  List<HobbiesMedia> _galleryPreview = const <HobbiesMedia>[];
  bool _isGalleryUnavailable = false;
  String? _errorMessage;
  int _loadEpoch = 0;
  bool _disposed = false;

  HobbiesProfileViewModel({
    Future<HobbiesProfile?> Function()? profileLoader,
    Future<List<HobbiesMedia>> Function()? galleryPreviewLoader,
    bool Function()? isAuthenticatedResolver,
    bool Function()? isHobbiesActivatedResolver,
    String? Function()? expectedHobbiesUserIdResolver,
    String Function()? activeModuleIdResolver,
  })  : _profileLoader = profileLoader,
        _galleryPreviewLoader = galleryPreviewLoader,
        _isAuthenticatedResolver = isAuthenticatedResolver,
        _isHobbiesActivatedResolver = isHobbiesActivatedResolver,
        _expectedHobbiesUserIdResolver = expectedHobbiesUserIdResolver,
        _activeModuleIdResolver = activeModuleIdResolver;

  HobbiesProfileStatus get status => _status;
  HobbiesProfile? get profile => _profile;
  List<HobbiesMedia> get galleryPreview => _galleryPreview;
  bool get isGalleryUnavailable => _isGalleryUnavailable;
  String? get errorMessage => _errorMessage;

  String? get _resolvedExpectedUserId {
    final String? raw = _expectedHobbiesUserIdResolver?.call();
    if (raw == null) return null;
    final String trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Fail-closed authorization check requiring explicit authentication,
  /// active Hobbies activation, `'hobbies'` module scope, and non-blank
  /// trusted caller identity from [_expectedHobbiesUserIdResolver].
  bool get isAuthorized {
    final bool isAuthenticated = _isAuthenticatedResolver?.call() ?? false;
    final bool isActivated = _isHobbiesActivatedResolver?.call() ?? false;
    final String activeModule =
        _activeModuleIdResolver?.call().trim() ?? HobbiesProfile.moduleScope;
    if (!isAuthenticated || !isActivated) {
      return false;
    }
    if (activeModule != HobbiesProfile.moduleScope) {
      return false;
    }
    return _resolvedExpectedUserId != null;
  }

  /// Loads the authorized Hobbies profile and optional gallery preview.
  Future<void> loadProfile() async {
    if (_disposed) return;

    final int requestEpoch = ++_loadEpoch;
    final String? capturedExpectedUserId = _resolvedExpectedUserId;
    if (!isAuthorized || capturedExpectedUserId == null) {
      _purgeProtectedData(HobbiesProfileStatus.accessDenied);
      return;
    }

    final Future<HobbiesProfile?> Function()? loader = _profileLoader;
    if (loader == null) {
      _purgeProtectedData(HobbiesProfileStatus.unavailable);
      return;
    }

    // Clear prior identity-bound data while loading a fresh or different identity.
    _profile = null;
    _galleryPreview = const <HobbiesMedia>[];
    _status = HobbiesProfileStatus.loading;
    _errorMessage = null;
    _isGalleryUnavailable = false;
    _notifySafe();

    try {
      final HobbiesProfile? loadedProfile = await loader();
      if (_disposed || requestEpoch != _loadEpoch) return;

      final String? currentExpectedUserId = _resolvedExpectedUserId;
      final bool currentlyAuthenticated =
          _isAuthenticatedResolver?.call() ?? false;
      final bool currentlyActivated =
          _isHobbiesActivatedResolver?.call() ?? false;
      final String currentActiveModule =
          _activeModuleIdResolver?.call().trim() ?? HobbiesProfile.moduleScope;

      if (!currentlyAuthenticated ||
          !currentlyActivated ||
          currentActiveModule != HobbiesProfile.moduleScope ||
          currentExpectedUserId == null ||
          currentExpectedUserId != capturedExpectedUserId) {
        _purgeProtectedData(HobbiesProfileStatus.accessDenied);
        return;
      }

      if (loadedProfile == null) {
        _purgeProtectedData(HobbiesProfileStatus.empty);
        return;
      }

      if (!HobbiesProfile.isTrustedProfile(
        loadedProfile,
        expectedHobbiesUserId: currentExpectedUserId,
        isAuthenticated: currentlyAuthenticated,
        isHobbiesActivated: currentlyActivated,
        activeModuleId: currentActiveModule,
      )) {
        _purgeProtectedData(HobbiesProfileStatus.accessDenied);
        return;
      }

      List<HobbiesMedia> loadedGallery = const <HobbiesMedia>[];
      bool galleryUnavailable = _galleryPreviewLoader == null;
      if (_galleryPreviewLoader != null) {
        try {
          final List<HobbiesMedia> media = await _galleryPreviewLoader!();
          if (_disposed || requestEpoch != _loadEpoch) return;

          final String? galleryCheckUserId = _resolvedExpectedUserId;
          final bool galleryAuth = _isAuthenticatedResolver?.call() ?? false;
          final bool galleryActivated =
              _isHobbiesActivatedResolver?.call() ?? false;
          final String galleryModule =
              _activeModuleIdResolver?.call().trim() ??
                  HobbiesProfile.moduleScope;

          if (!galleryAuth ||
              !galleryActivated ||
              galleryModule != HobbiesProfile.moduleScope ||
              galleryCheckUserId == null ||
              galleryCheckUserId != capturedExpectedUserId ||
              !HobbiesProfile.isTrustedProfile(
                loadedProfile,
                expectedHobbiesUserId: galleryCheckUserId,
                isAuthenticated: galleryAuth,
                isHobbiesActivated: galleryActivated,
                activeModuleId: galleryModule,
              )) {
            _purgeProtectedData(HobbiesProfileStatus.accessDenied);
            return;
          }
          loadedGallery = List<HobbiesMedia>.unmodifiable(media.take(3));
          galleryUnavailable = false;
        } catch (_) {
          if (_disposed || requestEpoch != _loadEpoch) return;
          if (!isAuthorized ||
              _resolvedExpectedUserId != capturedExpectedUserId) {
            _purgeProtectedData(HobbiesProfileStatus.accessDenied);
            return;
          }
          loadedGallery = const <HobbiesMedia>[];
          galleryUnavailable = true;
        }
      }

      _profile = loadedProfile;
      _galleryPreview = loadedGallery;
      _isGalleryUnavailable = galleryUnavailable;
      _errorMessage = null;
      _status = loadedProfile.hasProfileContent
          ? HobbiesProfileStatus.ready
          : HobbiesProfileStatus.empty;
      _notifySafe();
    } catch (_) {
      if (_disposed || requestEpoch != _loadEpoch) return;
      if (!isAuthorized || _resolvedExpectedUserId != capturedExpectedUserId) {
        _purgeProtectedData(HobbiesProfileStatus.accessDenied);
        return;
      }
      _profile = null;
      _galleryPreview = const <HobbiesMedia>[];
      _isGalleryUnavailable = false;
      _errorMessage =
          'Unable to load your Hobbies profile right now. Please try again.';
      _status = HobbiesProfileStatus.error;
      _notifySafe();
    }
  }

  /// Synchronously re-evaluates session, module activation, and identity scope.
  ///
  /// When authorization is revoked or identity mismatches, cached profile and
  /// gallery media are immediately purged and any in-flight request is invalidated.
  void handleAuthorizationChange() {
    if (_disposed) return;

    final String? expectedUserId = _resolvedExpectedUserId;
    final bool currentlyAuthenticated =
        _isAuthenticatedResolver?.call() ?? false;
    final bool currentlyActivated =
        _isHobbiesActivatedResolver?.call() ?? false;
    final String activeModule =
        _activeModuleIdResolver?.call().trim() ?? HobbiesProfile.moduleScope;

    final bool valid = currentlyAuthenticated &&
        currentlyActivated &&
        activeModule == HobbiesProfile.moduleScope &&
        expectedUserId != null &&
        (_profile == null ||
            HobbiesProfile.isTrustedProfile(
              _profile,
              expectedHobbiesUserId: expectedUserId,
              isAuthenticated: currentlyAuthenticated,
              isHobbiesActivated: currentlyActivated,
              activeModuleId: activeModule,
            ));

    if (!valid) {
      _loadEpoch++;
      _purgeProtectedData(HobbiesProfileStatus.accessDenied);
    }
  }

  /// Purges all cached private profile and media preview state.
  void clearProtectedData() {
    if (_disposed) return;
    _loadEpoch++;
    _purgeProtectedData(HobbiesProfileStatus.accessDenied);
  }

  void _purgeProtectedData(HobbiesProfileStatus nextStatus) {
    _profile = null;
    _galleryPreview = const <HobbiesMedia>[];
    _isGalleryUnavailable = false;
    _errorMessage = null;
    _status = nextStatus;
    _notifySafe();
  }

  void _notifySafe() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _loadEpoch++;
    _profile = null;
    _galleryPreview = const <HobbiesMedia>[];
    _errorMessage = null;
    super.dispose();
  }
}
