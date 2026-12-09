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
/// - Tracks a last-trusted authorization context independently of [_profile]
///   alongside monotonic request generation [_loadEpoch] so stale async responses
///   spanning A -> B -> A, logout/reauthentication, or activation changes fail closed.
/// - Validates [HobbiesProfileGalleryPreviewResult] against trusted M2 boundary
///   authorization before exposing any inline preview items.
/// - [clearProtectedData] and [handleAuthorizationChange] synchronously purge
///   cached profile and media preview state.
class HobbiesProfileViewModel extends ChangeNotifier {
  final Future<HobbiesProfile?> Function()? _profileLoader;
  final Future<HobbiesProfileGalleryPreviewResult?> Function()?
      _galleryPreviewLoader;
  final bool Function()? _isAuthenticatedResolver;
  final bool Function()? _isHobbiesActivatedResolver;
  final String? Function()? _expectedHobbiesUserIdResolver;
  final String Function()? _activeModuleIdResolver;
  final Listenable? _authorizationListenable;

  HobbiesProfileStatus _status = HobbiesProfileStatus.initial;
  HobbiesProfile? _profile;
  List<HobbiesMedia> _galleryPreview = const <HobbiesMedia>[];
  bool _isGalleryUnavailable = false;
  bool _isGalleryAccessDenied = false;
  String? _errorMessage;
  _AuthorizationSnapshot? _trustedAuthorizationContext;
  int _loadEpoch = 0;
  bool _disposed = false;

  HobbiesProfileViewModel({
    Future<HobbiesProfile?> Function()? profileLoader,
    Future<HobbiesProfileGalleryPreviewResult?> Function()?
        galleryPreviewLoader,
    bool Function()? isAuthenticatedResolver,
    bool Function()? isHobbiesActivatedResolver,
    String? Function()? expectedHobbiesUserIdResolver,
    String Function()? activeModuleIdResolver,
    Listenable? authorizationListenable,
  })  : _profileLoader = profileLoader,
        _galleryPreviewLoader = galleryPreviewLoader,
        _isAuthenticatedResolver = isAuthenticatedResolver,
        _isHobbiesActivatedResolver = isHobbiesActivatedResolver,
        _expectedHobbiesUserIdResolver = expectedHobbiesUserIdResolver,
        _activeModuleIdResolver = activeModuleIdResolver,
        _authorizationListenable = authorizationListenable {
    _authorizationListenable?.addListener(handleAuthorizationChange);
  }

  HobbiesProfileStatus get status => _status;
  HobbiesProfile? get profile => _profile;
  List<HobbiesMedia> get galleryPreview => _galleryPreview;
  bool get isGalleryUnavailable => _isGalleryUnavailable;
  bool get isGalleryAccessDenied => _isGalleryAccessDenied;
  bool get isGalleryAuthorized =>
      isAuthorized &&
      !_isGalleryAccessDenied &&
      !_isGalleryUnavailable &&
      (_profile != null &&
          HobbiesProfile.isTrustedProfile(
            _profile,
            expectedHobbiesUserId: _resolvedExpectedUserId,
            isAuthenticated: _isAuthenticatedResolver?.call() ?? false,
            isHobbiesActivated: _isHobbiesActivatedResolver?.call() ?? false,
            activeModuleId: _resolvedActiveModuleId,
          ));
  String? get authorizedUserId =>
      _trustedAuthorizationContext?.expectedHobbiesUserId;
  String? get errorMessage => _errorMessage;

  String? get _resolvedExpectedUserId {
    final String? raw = _expectedHobbiesUserIdResolver?.call();
    if (raw == null) return null;
    final String trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String get _resolvedActiveModuleId =>
      _activeModuleIdResolver?.call().trim() ?? HobbiesProfile.moduleScope;

  _AuthorizationSnapshot _captureAuthorizationSnapshot() {
    return _AuthorizationSnapshot(
      isAuthenticated: _isAuthenticatedResolver?.call() ?? false,
      isHobbiesActivated: _isHobbiesActivatedResolver?.call() ?? false,
      activeModuleId: _resolvedActiveModuleId,
      expectedHobbiesUserId: _resolvedExpectedUserId,
    );
  }

  /// Fail-closed authorization check requiring explicit authentication,
  /// active Hobbies activation, `'hobbies'` module scope, and non-blank
  /// trusted caller identity from [_expectedHobbiesUserIdResolver].
  bool get isAuthorized => _captureAuthorizationSnapshot().isTrusted;

  /// Loads the authorized Hobbies profile and optional gallery preview.
  Future<void> loadProfile() async {
    if (_disposed) return;

    final int requestEpoch = ++_loadEpoch;
    final _AuthorizationSnapshot capturedSnapshot =
        _captureAuthorizationSnapshot();
    if (!capturedSnapshot.isTrusted) {
      _trustedAuthorizationContext = null;
      _purgeProtectedData(HobbiesProfileStatus.accessDenied);
      return;
    }

    _trustedAuthorizationContext = capturedSnapshot;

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
    _isGalleryAccessDenied = false;
    _notifySafe();

    try {
      final HobbiesProfile? loadedProfile = await loader();
      if (_disposed ||
          requestEpoch != _loadEpoch ||
          _trustedAuthorizationContext != capturedSnapshot) {
        return;
      }

      final _AuthorizationSnapshot currentSnapshot =
          _captureAuthorizationSnapshot();
      if (!currentSnapshot.isTrusted || currentSnapshot != capturedSnapshot) {
        _invalidateAndPurgeAccessDenied();
        return;
      }

      if (loadedProfile == null) {
        _purgeProtectedData(HobbiesProfileStatus.empty);
        return;
      }

      if (!HobbiesProfile.isTrustedProfile(
        loadedProfile,
        expectedHobbiesUserId: currentSnapshot.expectedHobbiesUserId,
        isAuthenticated: currentSnapshot.isAuthenticated,
        isHobbiesActivated: currentSnapshot.isHobbiesActivated,
        activeModuleId: currentSnapshot.activeModuleId,
      )) {
        _invalidateAndPurgeAccessDenied();
        return;
      }

      List<HobbiesMedia> loadedGallery = const <HobbiesMedia>[];
      final Future<HobbiesProfileGalleryPreviewResult?> Function()?
          galleryPreviewLoader = _galleryPreviewLoader;
      bool galleryUnavailable = galleryPreviewLoader == null;
      bool galleryAccessDenied = false;

      if (galleryPreviewLoader != null) {
        final _AuthorizationSnapshot preGallerySnapshot =
            _captureAuthorizationSnapshot();
        if (_disposed ||
            requestEpoch != _loadEpoch ||
            _trustedAuthorizationContext != capturedSnapshot) {
          return;
        }
        if (!preGallerySnapshot.isTrusted ||
            preGallerySnapshot != capturedSnapshot ||
            !HobbiesProfile.isTrustedProfile(
              loadedProfile,
              expectedHobbiesUserId: preGallerySnapshot.expectedHobbiesUserId,
              isAuthenticated: preGallerySnapshot.isAuthenticated,
              isHobbiesActivated: preGallerySnapshot.isHobbiesActivated,
              activeModuleId: preGallerySnapshot.activeModuleId,
            )) {
          _invalidateAndPurgeAccessDenied();
          return;
        }

        try {
          final HobbiesProfileGalleryPreviewResult? galleryResult =
              await galleryPreviewLoader();
          if (_disposed ||
              requestEpoch != _loadEpoch ||
              _trustedAuthorizationContext != capturedSnapshot) {
            return;
          }

          final _AuthorizationSnapshot postGallerySnapshot =
              _captureAuthorizationSnapshot();
          if (!postGallerySnapshot.isTrusted ||
              postGallerySnapshot != capturedSnapshot ||
              !HobbiesProfile.isTrustedProfile(
                loadedProfile,
                expectedHobbiesUserId: postGallerySnapshot.expectedHobbiesUserId,
                isAuthenticated: postGallerySnapshot.isAuthenticated,
                isHobbiesActivated: postGallerySnapshot.isHobbiesActivated,
                activeModuleId: postGallerySnapshot.activeModuleId,
              )) {
            _invalidateAndPurgeAccessDenied();
            return;
          }

          if (galleryResult == null || !galleryResult.isIntegrationAvailable) {
            loadedGallery = const <HobbiesMedia>[];
            galleryUnavailable = true;
            galleryAccessDenied = false;
          } else if (!HobbiesProfileGalleryPreviewResult
              .isTrustedGalleryPreview(
            galleryResult,
            expectedHobbiesUserId: postGallerySnapshot.expectedHobbiesUserId,
            isAuthenticated: postGallerySnapshot.isAuthenticated,
            isHobbiesActivated: postGallerySnapshot.isHobbiesActivated,
            activeModuleId: postGallerySnapshot.activeModuleId,
          )) {
            loadedGallery = const <HobbiesMedia>[];
            galleryUnavailable = false;
            galleryAccessDenied = true;
          } else {
            loadedGallery = List<HobbiesMedia>.unmodifiable(
              galleryResult.items.take(HobbiesProfile.maxHobbyPhotos),
            );
            galleryUnavailable = false;
            galleryAccessDenied = false;
          }
        } catch (_) {
          if (_disposed ||
              requestEpoch != _loadEpoch ||
              _trustedAuthorizationContext != capturedSnapshot) {
            return;
          }
          final _AuthorizationSnapshot errGallerySnapshot =
              _captureAuthorizationSnapshot();
          if (!errGallerySnapshot.isTrusted ||
              errGallerySnapshot != capturedSnapshot) {
            _invalidateAndPurgeAccessDenied();
            return;
          }
          loadedGallery = const <HobbiesMedia>[];
          galleryUnavailable = true;
          galleryAccessDenied = false;
        }
      }

      _profile = loadedProfile;
      _galleryPreview = loadedGallery;
      _isGalleryUnavailable = galleryUnavailable;
      _isGalleryAccessDenied = galleryAccessDenied;
      _errorMessage = null;
      _status = loadedProfile.hasProfileContent
          ? HobbiesProfileStatus.ready
          : HobbiesProfileStatus.empty;
      _notifySafe();
    } catch (_) {
      if (_disposed ||
          requestEpoch != _loadEpoch ||
          _trustedAuthorizationContext != capturedSnapshot) {
        return;
      }
      final _AuthorizationSnapshot errSnapshot = _captureAuthorizationSnapshot();
      if (!errSnapshot.isTrusted || errSnapshot != capturedSnapshot) {
        _invalidateAndPurgeAccessDenied();
        return;
      }
      _profile = null;
      _galleryPreview = const <HobbiesMedia>[];
      _isGalleryUnavailable = false;
      _isGalleryAccessDenied = false;
      _errorMessage =
          'Unable to load your Hobbies profile right now. Please try again.';
      _status = HobbiesProfileStatus.error;
      _notifySafe();
    }
  }

  /// Synchronously re-evaluates session, module activation, active module scope,
  /// and active Hobbies identity against [_trustedAuthorizationContext].
  ///
  /// When authorization is revoked or the trusted identity/module context changes
  /// (even while [_profile] is null during loading), any in-flight request
  /// generation is immediately invalidated and cached state is purged.
  void handleAuthorizationChange() {
    if (_disposed) return;

    final _AuthorizationSnapshot current = _captureAuthorizationSnapshot();
    final bool contextMatches = _trustedAuthorizationContext == null ||
        _trustedAuthorizationContext == current;
    final bool profileMatches = _profile == null ||
        HobbiesProfile.isTrustedProfile(
          _profile,
          expectedHobbiesUserId: current.expectedHobbiesUserId,
          isAuthenticated: current.isAuthenticated,
          isHobbiesActivated: current.isHobbiesActivated,
          activeModuleId: current.activeModuleId,
        );

    if (!current.isTrusted || !contextMatches || !profileMatches) {
      _invalidateAndPurgeAccessDenied();
    }
  }

  /// Purges all cached private profile and media preview state.
  void clearProtectedData() {
    if (_disposed) return;
    _invalidateAndPurgeAccessDenied();
  }

  void _invalidateAndPurgeAccessDenied() {
    _loadEpoch++;
    _trustedAuthorizationContext = null;
    _purgeProtectedData(HobbiesProfileStatus.accessDenied);
  }

  void _purgeProtectedData(HobbiesProfileStatus nextStatus) {
    _profile = null;
    _galleryPreview = const <HobbiesMedia>[];
    _isGalleryUnavailable = false;
    _isGalleryAccessDenied = false;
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
    _trustedAuthorizationContext = null;
    _authorizationListenable?.removeListener(handleAuthorizationChange);
    _profile = null;
    _galleryPreview = const <HobbiesMedia>[];
    _isGalleryUnavailable = false;
    _isGalleryAccessDenied = false;
    _errorMessage = null;
    super.dispose();
  }
}

@immutable
class _AuthorizationSnapshot {
  final bool isAuthenticated;
  final bool isHobbiesActivated;
  final String activeModuleId;
  final String? expectedHobbiesUserId;

  const _AuthorizationSnapshot({
    required this.isAuthenticated,
    required this.isHobbiesActivated,
    required this.activeModuleId,
    required this.expectedHobbiesUserId,
  });

  bool get isTrusted =>
      isAuthenticated &&
      isHobbiesActivated &&
      activeModuleId == HobbiesProfile.moduleScope &&
      expectedHobbiesUserId != null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _AuthorizationSnapshot &&
        other.isAuthenticated == isAuthenticated &&
        other.isHobbiesActivated == isHobbiesActivated &&
        other.activeModuleId == activeModuleId &&
        other.expectedHobbiesUserId == expectedHobbiesUserId;
  }

  @override
  int get hashCode => Object.hash(
        isAuthenticated,
        isHobbiesActivated,
        activeModuleId,
        expectedHobbiesUserId,
      );
}
