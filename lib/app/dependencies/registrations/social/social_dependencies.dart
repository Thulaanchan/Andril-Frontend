import '../../../../features/social/zones/group_contracts/live_social_zone_repository.dart';
import '../../../../features/social/social_http.dart';
import 'package:flutter/foundation.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import '../../../../features/social/discovery/data/social_discovery_repository.dart';
import '../../../../features/social/discovery/presentation/social_discovery_viewmodel.dart';
import '../../../../features/social/discovery/presentation/social_search_viewmodel.dart';
import '../../../../features/social/discovery/data/social_location_repository.dart';
import '../../../../features/social/home/viewmodels/social_home_viewmodel.dart';
import '../../../../features/social/home/viewmodels/social_navigation_coordinator.dart';
import '../../../../features/social/interests_preferences/data/social_preferences_repository.dart';
import '../../../../features/social/interests_preferences/data/social_interest_selections_repository.dart';
import '../../../../features/social/interests_preferences/presentation/social_preferences_viewmodel.dart';
import '../../../../features/social/likes_matches/data/social_relationship_repository.dart';
import '../../../../features/social/likes_matches/domain/authorization/social_access_boundary.dart';
import '../../../../features/social/likes_matches/domain/authorization/social_match_communication_boundary.dart';
import '../../../../features/social/likes_matches/presentation/social_relationship_viewmodel.dart';
import '../../../../features/social/personality/data/repositories/personality_questionnaire_repository.dart';
import '../../../../features/social/smart_matching/data/social_personality_evidence_repository.dart';
import '../../../../features/social/personality/presentation/viewmodels/personality_questionnaire_viewmodel.dart';
import '../../../../features/social/profile/viewmodels/social_profile_management_repository.dart';
import '../../../../features/social/profile/viewmodels/social_profile_repository.dart';
import '../../../../features/social/profile/viewmodels/social_profile_management_viewmodel.dart';
import '../../../../features/social/safety/data/social_safety_repository.dart';
import '../../../../features/social/zones/group_contracts/social_zone_repository.dart';
import '../../../../features/social/zones/group_contracts/social_zone_read_repository.dart';
import '../../../../features/social/zones/presentation/social_zone_management_viewmodel.dart';
import '../../../../features/social/zones/presentation/social_zones_viewmodel.dart';

class _NotificationAuthorizationSignal extends ChangeNotifier {
  void invalidate() => notifyListeners();
}

/// Scoped dependency container managing lifecycle and instances of Social module services.
///
/// Follows M5 Fast Feature Delivery Governance (Task 103, 148):
/// - Reuses approved SessionController without constructing fake fallback production sessions.
/// - Requires authoritative Social access evidence bound to active session; fails closed otherwise.
/// - Signed-in state alone or local opt-in boolean alone does not authorize Social.
/// - Automatically unregisters callbacks, disposes owned ViewModels, and prevents post-disposal recreation.
/// - Disposal is idempotent.
class SocialDependenciesScope {
  final SessionController? _sessionController;
  final bool _isSocialOptedIn;
  SocialAccessEvidence? _accessEvidence;
  final ISocialAccessBoundary _accessBoundary;
  final ISocialMatchCommunicationBoundary _communicationBoundary;
  final ISocialProfileManagementRepository? _profileManagementRepository;
  final IPersonalityQuestionnaireRepository? _questionnaireRepository;
  final ISocialPreferencesRepository? _explicitPreferencesRepository;
  final AndrilApiClient? _apiClient;
  final AppConfig? _appConfig;
  final _NotificationAuthorizationSignal _notificationAuthorizationChanges =
      _NotificationAuthorizationSignal();

  // Lazily initialized instances within the scope
  ISocialZoneRepository? _zoneRepository;
  ISocialPreferencesRepository? _preferencesRepository;
  SocialZonesViewModel? _zonesViewModel;
  SocialZoneManagementViewModel? _zoneManagementViewModel;
  SocialNavigationCoordinator? _navigationCoordinator;
  SocialDiscoveryViewModel? _discoveryViewModel;
  SocialRelationshipViewModel? _relationshipViewModel;
  SocialSearchViewModel? _searchViewModel;
  SocialProfileManagementViewModel? _profileManagementViewModel;
  PersonalityQuestionnaireViewModel? _personalityViewModel;
  SocialPreferencesViewModel? _preferencesViewModel;

  VoidCallback? _unregisterSessionClearer;
  bool _isDisposed = false;

  SocialDependenciesScope({
    SessionController? sessionController,
    bool isSocialOptedIn = false,
    SocialAccessEvidence? accessEvidence,
    ISocialAccessBoundary? accessBoundary,
    ISocialMatchCommunicationBoundary? communicationBoundary,
    ISocialProfileManagementRepository? profileManagementRepository,
    IPersonalityQuestionnaireRepository? questionnaireRepository,
    ISocialPreferencesRepository? preferencesRepository,
    AndrilApiClient? apiClient,
    AppConfig? appConfig,
  }) : _sessionController = sessionController,
       _isSocialOptedIn = isSocialOptedIn,
       _accessEvidence = accessEvidence,
       _accessBoundary = accessBoundary ?? const SocialAccessBoundary(),
       _communicationBoundary =
           communicationBoundary ?? const SocialMatchCommunicationBoundary(),
       _profileManagementRepository = profileManagementRepository,
       _questionnaireRepository = questionnaireRepository,
       _explicitPreferencesRepository = preferencesRepository,
       _apiClient = apiClient,
       _appConfig = appConfig {
    _unregisterSessionClearer = _sessionController?.registerPrivateStateClearer(
      dispose,
    );
  }

  /// Whether this scope has already been permanently disposed.
  bool get isDisposed => _isDisposed;

  void _checkDisposed() {
    if (_isDisposed) {
      throw StateError(
        'SocialDependenciesScope has already been disposed and cannot be accessed.',
      );
    }
  }

  /// Session controller associated with this scope.
  SessionController? get sessionController {
    _checkDisposed();
    return _sessionController;
  }

  AndrilApiClient? get notificationApiClient {
    _checkDisposed();
    return _apiClient;
  }

  /// Explicit non-production consent-only preview. Does not enable dispatch.
  bool get contextualConsentPreviewEnabled =>
      !_isDisposed &&
      const bool.fromEnvironment('ANDRIL_SOCIAL_CONTEXTUAL_CONSENT_PREVIEW') &&
      const {
        'development',
        'testing',
        'staging',
      }.contains(_appConfig?.environment);

  bool get contextualMockPreviewEnabled =>
      contextualConsentPreviewEnabled &&
      const bool.fromEnvironment('ANDRIL_SOCIAL_CONTEXTUAL_MOCK_PREVIEW');

  /// Authoritative Social access evidence.
  SocialAccessEvidence? get accessEvidence {
    _checkDisposed();
    return _accessEvidence;
  }

  Listenable get notificationAuthorizationChanges =>
      _notificationAuthorizationChanges;

  void updateAccessEvidence(SocialAccessEvidence? evidence) {
    _checkDisposed();
    final changed = _accessEvidence != evidence;
    _accessEvidence = evidence;
    if (changed) _relationshipViewModel?.clearPrivateState();
    _navigationCoordinator?.updateAccessEvidence(evidence);
    _notificationAuthorizationChanges.invalidate();
  }

  /// Raw unauthoritative client opt-in preference flag.
  bool get isSocialOptedIn {
    _checkDisposed();
    return _isSocialOptedIn;
  }

  /// Evaluates whether the caller has authoritative, non-revoked adult Social module eligibility.
  ///
  /// Fails closed if session is absent/unauthenticated, or if authoritative evidence is missing.
  /// Neither signed-in state alone nor a local boolean flag grants access.
  bool get isSocialAuthorized {
    _checkDisposed();
    final session = _sessionController;
    if (session == null || session.phase != SessionPhase.signedIn) {
      return false;
    }
    final evidence = _accessEvidence;
    if (evidence == null) {
      return false; // Fails closed without authoritative evidence
    }
    return _accessBoundary.isAccessGranted(
      sessionController: session,
      evidence: evidence,
    );
  }

  /// Authoritative Social Access Boundary.
  ISocialAccessBoundary get accessBoundary {
    _checkDisposed();
    return _accessBoundary;
  }

  /// Peer match communication authorization boundary.
  ISocialMatchCommunicationBoundary get communicationBoundary {
    _checkDisposed();
    return _communicationBoundary;
  }

  SocialHttp? get socialApi {
    final api = _apiClient;
    final session = _sessionController;
    if (api == null || session == null || !isSocialAuthorized) return null;
    final evidence = _accessEvidence;
    return SocialHttp(
      api,
      session,
      isAuthorized: () =>
          !_isDisposed && _accessEvidence == evidence && isSocialAuthorized,
    );
  }

  SocialZoneReadRepository? createZoneReadRepository() {
    _checkDisposed();
    final session = _sessionController;
    final api = _apiClient;
    final evidence = _accessEvidence;
    if (session == null || api == null) return null;
    return SocialZoneReadRepository(
      api: api,
      session: session,
      isAuthorized: () =>
          !_isDisposed && _accessEvidence == evidence && isSocialAuthorized,
    );
  }

  /// Dormant-safe Social Zone Repository.
  ISocialZoneRepository get zoneRepository {
    _checkDisposed();
    final session = _sessionController;
    if (session == null) {
      throw StateError(
        'Cannot initialize SocialZoneRepository without an authentic SessionController.',
      );
    }
    final api = socialApi;
    if (api != null) return _zoneRepository ??= LiveSocialZoneRepository(api);
    return _zoneRepository ??= SocialZoneRepository(
      sessionController: session,
      isDormant:
          true, // Dormant in production: no fake synthetic zones or synthetic counts
    );
  }

  /// ViewModel for discovering and browsing interest zones.
  SocialZonesViewModel get zonesViewModel {
    _checkDisposed();
    return _zonesViewModel ??= SocialZonesViewModel(
      repository: zoneRepository,
      sessionController: _sessionController,
      isSocialOptedIn: isSocialAuthorized,
      accessBoundary: _accessBoundary,
      accessEvidence: _accessEvidence,
    );
  }

  /// ViewModel for creating and managing interest zones.
  SocialZoneManagementViewModel get zoneManagementViewModel {
    _checkDisposed();
    return _zoneManagementViewModel ??= SocialZoneManagementViewModel(
      sessionController: _sessionController,
      isSocialOptedIn: isSocialAuthorized,
      accessBoundary: _accessBoundary,
      accessEvidence: _accessEvidence,
    );
  }

  /// Creates a scoped [SocialHomeViewModel] instance bound to current authorization.
  SocialHomeViewModel createHomeViewModel({
    Future<bool?> Function()? loadUnreadIndicator,
  }) {
    _checkDisposed();
    final session = _sessionController;
    final api = _apiClient;
    final evidence = _accessEvidence;
    bool current() =>
        !_isDisposed && _accessEvidence == evidence && isSocialAuthorized;
    return SocialHomeViewModel(
      sessionController: session,
      accessEvidence: evidence,
      accessBoundary: _accessBoundary,
      isSocialOptedIn: isSocialAuthorized,
      isScopeAuthorized: current,
      authorizationChanges: _notificationAuthorizationChanges,
      loadUnreadIndicator: loadUnreadIndicator,
      loadOwnDisplayName: api == null || session == null
          ? null
          : () async {
              final owner = session.backendSession;
              bool admitted() =>
                  current() &&
                  owner != null &&
                  session.backendSession == owner &&
                  session.activeModule == 'social' &&
                  session.isModuleHomeAuthorized('social');
              if (!admitted()) return null;
              final profile = await SocialProfileManagementRepository(
                sessionController: session,
                apiClient: api,
              ).getProfile();
              if (!admitted() || profile is! SocialProfileSuccess) return null;
              return profile.draft.displayName;
            },
      discoveryRepository: api == null || session == null
          ? null
          : SocialDiscoveryRepository(
              api: api,
              sessionController: session,
              isBackendActivated: true,
              isAuthorized: current,
            ),
    );
  }

  /// Creates or retrieves the scoped [SocialNavigationCoordinator] instance.
  SocialNavigationCoordinator createNavigationCoordinator({
    ValueChanged<String>? onChatHandoff,
  }) {
    _checkDisposed();
    return _navigationCoordinator ??= SocialNavigationCoordinator(
      accessBoundary: _accessBoundary,
      communicationBoundary: _communicationBoundary,
      sessionController: _sessionController,
      accessEvidence: _accessEvidence,
      isSocialOptedIn: isSocialAuthorized,
      onChatHandoff: onChatHandoff,
    );
  }

  SocialLocationRepository? createSocialLocationRepository() {
    _checkDisposed();
    final session = _sessionController;
    final api = _apiClient;
    final evidence = _accessEvidence;
    if (session == null || api == null) return null;
    return SocialLocationRepository(
      api: api,
      session: session,
      isAuthorized: () =>
          !_isDisposed && _accessEvidence == evidence && isSocialAuthorized,
    );
  }

  SocialSafetyRepository? createSocialSafetyRepository() {
    _checkDisposed();
    final session = _sessionController;
    final api = _apiClient;
    final evidence = _accessEvidence;
    if (session == null || api == null) return null;
    return SocialSafetyRepository(
      api: api,
      session: session,
      isAuthorized: () =>
          !_isDisposed && _accessEvidence == evidence && isSocialAuthorized,
      onBlockCommitted: notifySocialBlockCommitted,
    );
  }

  /// Invalidates affected Social discovery, relationship, and conversation-host
  /// listeners after a server-confirmed block without touching M4 internals.
  void notifySocialBlockCommitted() {
    if (_isDisposed) return;
    _relationshipViewModel?.clearPrivateState();
    final discovery = _discoveryViewModel;
    if (discovery != null && isSocialAuthorized) {
      discovery.refresh();
    }
    _notificationAuthorizationChanges.invalidate();
  }

  /// Creates a scoped [SocialDiscoveryViewModel].
  SocialDiscoveryViewModel createDiscoveryViewModel({
    ISocialDiscoveryRepository? repository,
  }) {
    _checkDisposed();
    return _discoveryViewModel ??= SocialDiscoveryViewModel(
      repository:
          repository ??
          SocialDiscoveryRepository(
            isBackendActivated:
                _apiClient != null && _sessionController != null,
            api: _apiClient,
            sessionController: _sessionController,
            isAuthorized: () => !_isDisposed && isSocialAuthorized,
          ),
      sessionController: _sessionController,
      accessEvidence: _accessEvidence,
      accessBoundary: _accessBoundary,
      isSocialOptedIn: isSocialAuthorized,
    );
  }

  /// M4 handoff receives only a freshly confirmed conversation identifier.
  Future<String> prepareMatchConversation(
    String peerProfileId,
    String matchId,
  ) async {
    _checkDisposed();
    final session = _sessionController;
    final api = _apiClient;
    final owner = session?.backendSession;
    final evidence = _accessEvidence;
    if (session == null || api == null || owner == null) {
      throw const HandoffFailure(HandoffIssue.unavailable);
    }
    void authorize() {
      if (_isDisposed ||
          !isSocialAuthorized ||
          _accessEvidence != evidence ||
          session.backendSession != owner ||
          session.activeModule != 'social' ||
          !session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
    }

    final id = await api.prepareSocialMatchConversation(
      owner,
      matchId: matchId,
      peerProfileId: peerProfileId,
      authorizeAccess: authorize,
    );
    authorize();
    return id;
  }

  /// Creates a scoped [SocialRelationshipViewModel].
  SocialRelationshipViewModel createRelationshipViewModel({
    ISocialRelationshipRepository? repository,
  }) {
    _checkDisposed();
    return _relationshipViewModel ??= SocialRelationshipViewModel(
      repository:
          repository ??
          SocialRelationshipRepository(
            isBackendActivated:
                _apiClient != null && _sessionController != null,
            api: _apiClient,
            sessionController: _sessionController,
            isAuthorized: () => !_isDisposed && isSocialAuthorized,
          ),
      sessionController: _sessionController,
      accessEvidence: _accessEvidence,
      accessBoundary: _accessBoundary,
      isSocialOptedIn: isSocialAuthorized,
    );
  }

  /// Creates a scoped [SocialSearchViewModel].
  SocialSearchViewModel createSearchViewModel() {
    _checkDisposed();
    final session = _sessionController;
    if (session == null) {
      throw StateError(
        'Cannot initialize SocialSearchViewModel without an authentic SessionController.',
      );
    }
    return _searchViewModel ??= SocialSearchViewModel(
      sessionController: session,
      accessBoundary: _accessBoundary,
      accessEvidence: _accessEvidence,
      isSocialOptedIn: isSocialAuthorized,
    );
  }

  /// Creates a scoped [SocialProfileManagementViewModel].
  SocialProfileManagementViewModel createProfileManagementViewModel({
    ISocialProfileManagementRepository? repository,
    bool isOnboarding = false,
  }) {
    _checkDisposed();
    final session = _sessionController;
    if (session == null) {
      throw StateError(
        'Cannot initialize SocialProfileManagementViewModel without an authentic SessionController.',
      );
    }
    return _profileManagementViewModel ??= SocialProfileManagementViewModel(
      repository:
          repository ??
          _profileManagementRepository ??
          SocialProfileManagementRepository(
            sessionController: session,
            apiClient: _apiClient,
            config: _appConfig,
          ),
      sessionController: session,
      accessBoundary: _accessBoundary,
      accessEvidence: _accessEvidence,
      isSocialOptedIn: isSocialAuthorized,
      isOnboarding: isOnboarding,
    );
  }

  SocialPersonalityEvidenceRepository? createPersonalityEvidenceRepository() {
    _checkDisposed();
    final session = _sessionController;
    final api = _apiClient;
    final evidence = _accessEvidence;
    if (session == null || api == null) return null;
    return SocialPersonalityEvidenceRepository(
      api: api,
      session: session,
      isAuthorized: () =>
          !_isDisposed && _accessEvidence == evidence && isSocialAuthorized,
    );
  }

  PersonalityQuestionnaireRepository? createPrivateQuestionnaireRepository() {
    _checkDisposed();
    final session = _sessionController;
    final api = _apiClient;
    final evidence = _accessEvidence;
    if (session == null || api == null) return null;
    final owner = session.backendSession;
    return PersonalityQuestionnaireRepository(
      sessionController: session,
      apiClient: api,
      isAuthorized: () =>
          !_isDisposed &&
          owner != null &&
          session.backendSession == owner &&
          _accessEvidence == evidence &&
          isSocialAuthorized,
    );
  }

  /// Creates a scoped [PersonalityQuestionnaireViewModel].
  PersonalityQuestionnaireViewModel createPersonalityQuestionnaireViewModel({
    IPersonalityQuestionnaireRepository? repository,
  }) {
    _checkDisposed();
    final session = _sessionController;
    if (session == null) {
      throw StateError(
        'Cannot initialize PersonalityQuestionnaireViewModel without an authentic SessionController.',
      );
    }
    return _personalityViewModel ??= PersonalityQuestionnaireViewModel(
      repository:
          repository ??
          _questionnaireRepository ??
          PersonalityQuestionnaireRepository(
            sessionController: session,
            apiClient: _apiClient,
            config: _appConfig,
            isAuthorized: () => !_isDisposed && isSocialAuthorized,
          ),
      sessionController: session,
      accessBoundary: _accessBoundary,
      accessEvidence: _accessEvidence,
      isSocialOptedIn: isSocialAuthorized,
    );
  }

  SocialInterestSelectionsRepository? createInterestSelectionsRepository() {
    _checkDisposed();
    final api = _apiClient;
    final session = _sessionController;
    final evidence = _accessEvidence;
    if (api == null || session == null) return null;
    return SocialInterestSelectionsRepository(
      api: api,
      session: session,
      isAuthorized: () =>
          !_isDisposed && _accessEvidence == evidence && isSocialAuthorized,
    );
  }

  /// Scoped [ISocialPreferencesRepository] instance.
  ISocialPreferencesRepository get preferencesRepository {
    _checkDisposed();
    final session = _sessionController;
    if (session == null) {
      throw StateError(
        'Cannot initialize SocialPreferencesRepository without an authentic SessionController.',
      );
    }
    return _preferencesRepository ??=
        _explicitPreferencesRepository ??
        SocialPreferencesRepository(
          sessionController: session,
          apiClient: _apiClient,
          config: _appConfig,
        );
  }

  /// Lazily created scoped [SocialPreferencesViewModel].
  SocialPreferencesViewModel get preferencesViewModel {
    _checkDisposed();
    return _preferencesViewModel ??= SocialPreferencesViewModel(
      repository: preferencesRepository,
      sessionController: _sessionController,
      accessEvidence: _accessEvidence,
      accessBoundary: _accessBoundary,
      isSocialOptedIn: isSocialAuthorized,
    );
  }

  /// Creates a scoped [SocialPreferencesViewModel].
  SocialPreferencesViewModel createPreferencesViewModel({
    ISocialPreferencesRepository? repository,
  }) {
    _checkDisposed();
    return _preferencesViewModel ??= SocialPreferencesViewModel(
      repository: repository ?? preferencesRepository,
      sessionController: _sessionController,
      accessEvidence: _accessEvidence,
      accessBoundary: _accessBoundary,
      isSocialOptedIn: isSocialAuthorized,
    );
  }

  /// Idempotently disposes all created ViewModels, unregisters listeners, and clears private dependencies.
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _accessEvidence = null;
    _notificationAuthorizationChanges.invalidate();

    _navigationCoordinator?.dispose();
    _navigationCoordinator = null;

    _zonesViewModel?.dispose();
    _zonesViewModel = null;

    _zoneManagementViewModel?.dispose();
    _zoneManagementViewModel = null;

    _discoveryViewModel?.dispose();
    _discoveryViewModel = null;

    _relationshipViewModel?.dispose();
    _relationshipViewModel = null;

    _searchViewModel?.dispose();
    _searchViewModel = null;

    _profileManagementViewModel?.dispose();
    _profileManagementViewModel = null;

    _personalityViewModel?.dispose();
    _personalityViewModel = null;

    _preferencesViewModel?.dispose();
    _preferencesViewModel = null;

    _zoneRepository = null;
    _preferencesRepository = null;

    _unregisterSessionClearer?.call();
    _unregisterSessionClearer = null;
    _notificationAuthorizationChanges.dispose();
  }
}
