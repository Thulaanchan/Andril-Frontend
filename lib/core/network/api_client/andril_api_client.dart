import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../constants/app_config.dart';
import '../../security/session/session_controller.dart';
import 'backend_tls_adapter_stub.dart'
    if (dart.library.io) 'backend_tls_adapter_io.dart'
    as backend_tls;

enum AccountEndpoint {
  me('GET', '/api/v1/account/me'),
  initialize('POST', '/api/v1/account/initialize'),
  onboarding('GET', '/api/v1/onboarding/status'),
  eligibilityGet('GET', '/api/v1/account/eligibility'),
  eligibilityPut('PUT', '/api/v1/account/eligibility'),
  policiesStatus('GET', '/api/v1/account/policies/status'),
  policiesAcknowledgments('POST', '/api/v1/account/policies/acknowledgments'),
  starterModuleGet('GET', '/api/v1/account/starter-module'),
  starterModulePost('POST', '/api/v1/account/starter-module'),
  languagePreferenceGet('GET', '/api/v1/account/preferences/language'),
  languagePreferencePatch('PATCH', '/api/v1/account/preferences/language'),
  locationsGet('GET', '/api/v1/account/locations'),
  moduleStatusGet('GET', '/api/v1/account/modules/status'),
  sessionCurrentGet('GET', '/api/v1/account/sessions/current'),
  sessionRevokePost('POST', '/api/v1/account/sessions/revoke'),
  sessionSynchronizePost('POST', '/api/v1/account/sessions/synchronize');

  const AccountEndpoint(this.method, this.path);
  final String method;
  final String path;
}

enum SocialEndpoint {
  activeQuestionnaire('GET', '/api/v1/social/questionnaires/active'),
  profile('GET', '/api/v1/account/profiles/social'),
  updateProfile('PUT', '/api/v1/account/profiles/social'),
  submitQuestionnaireResponse(
    'POST',
    '/api/v1/social/questionnaires/responses',
  ),
  myQuestionnaireResponse('GET', '/api/v1/social/questionnaires/responses/me');

  const SocialEndpoint(this.method, this.path);
  final String method;
  final String path;
}

enum LearningEndpoint {
  home('GET', '/api/learning/home'),
  setup('GET', '/api/v1/learning/setup'),
  setupSelections('PUT', '/api/v1/learning/setup/selections'),
  setupGoalCreate('POST', '/api/v1/learning/setup/goals'),
  profileDraft('PUT', '/api/v1/account/profiles/learning'),
  profileGet('GET', '/api/v1/account/profiles/learning'),
  currentPhoto('GET', '/api/v1/account/profiles/learning/photos/current'),
  cvImportReviews('POST', '/api/v1/learning/cv-imports/reviews');

  const LearningEndpoint(this.method, this.path);
  final String method;
  final String path;
}

enum NotificationModuleWireValue {
  learning('learning'),
  hobbies('hobbies'),
  social('social');

  const NotificationModuleWireValue(this.value);
  final String value;
}

/// Existing gated C02 consent endpoints only. No generation or acquisition API
/// is implied; reference IDs must come from an approved server authority.
enum SocialContextualConsentAction {
  offer('offer'),
  allow('allow'),
  notNow('not_now'),
  withdraw('withdraw'),
  status('status');

  const SocialContextualConsentAction(this.wireValue);
  final String wireValue;
}

/// Opaque identifiers from a server-owned Social self-context scope.
/// Syntactic validation does not prove ownership or authorization.
class SocialContextualConsentReference {
  const SocialContextualConsentReference({
    required this.conversationId,
    required this.operationId,
    required this.sessionEpoch,
    required this.moduleEpoch,
  });

  final String conversationId;
  final String operationId;
  final String sessionEpoch;
  final String moduleEpoch;
}

/// A consent snapshot or content-free outcome, never generation permission.
class SocialContextualConsentResult {
  const SocialContextualConsentResult({
    required this.outcome,
    required this.state,
    required this.revision,
  });

  final String outcome;
  final String? state;
  final String? revision;
}

/// Server-issued awaiting-consent offer. It is not permission to generate.
/// Keep it in memory for the current authenticated Social session only.
class SocialContextualConsentOffer {
  const SocialContextualConsentOffer._({
    required BackendSession session,
    required this.reference,
    required this.revision,
    required this.noticeRevision,
    required this.recommendationDescription,
    required this.currentConversationUseDescription,
  }) : _session = session;

  final BackendSession _session;
  final SocialContextualConsentReference reference;
  final String revision;
  final String noticeRevision;
  final String recommendationDescription;
  final String currentConversationUseDescription;
}

/// Existing server-selected consent status, not a new offer or generation grant.
class SocialContextualConsentRecovery {
  const SocialContextualConsentRecovery._({
    required this.reference,
    required this.state,
    this.offer,
  });

  final SocialContextualConsentReference reference;
  final String state;
  final SocialContextualConsentOffer? offer;
}

/// An isolated synthetic result authorized by the backend for this session.
class SocialContextualMockResult {
  const SocialContextualMockResult(this.content);
  final String content;
}

class SocialContextualRecommendationResult {
  const SocialContextualRecommendationResult({
    required this.delivered,
    required this.suppressed,
  });

  final bool delivered;
  final bool suppressed;
}

enum SocialReportedResourceType {
  socialProfile('social_profile'),
  socialMatch('social_match'),
  socialMessage('social_message');

  const SocialReportedResourceType(this.wireValue);
  final String wireValue;

  static SocialReportedResourceType? fromWire(Object? value) => switch (value) {
    'social_profile' => SocialReportedResourceType.socialProfile,
    'social_match' => SocialReportedResourceType.socialMatch,
    'social_message' => SocialReportedResourceType.socialMessage,
    _ => null,
  };
}

enum SocialZoneParticipationOperation { read, requestJoin, cancelJoin, leave }

/// Closed CF-07 operations. No arbitrary path or module string is accepted.
enum SharedGroupOperation {
  discover,
  details,
  participation,
  requestJoin,
  cancelJoin,
  admissions,
  decideAdmission,
  create,
  configure,
  leave,
}

enum LearningActivityKind {
  skillExchange('SkillExchange'),
  pact('Pact'),
  growthSelfReport('GrowthSelfReport'),
  mentorshipOffer('MentorshipOffer'),
  mentorshipRequest('MentorshipRequest'),
  circle('Circle'),
  connection('Connection');

  const LearningActivityKind(this.wireValue);
  final String wireValue;
}

enum LearningActivityAction {
  read('Read'),
  create('Create'),
  accept('Accept'),
  decline('Decline'),
  cancel('Cancel'),
  confirmCompletion('ConfirmCompletion'),
  withdraw('Withdraw'),
  createGoal('CreateGoal'),
  editGoal('EditGoal'),
  updateGoalProgress('UpdateGoalProgress'),
  list('List'),
  disconnect('Disconnect');

  const LearningActivityAction(this.wireValue);
  final String wireValue;
}

enum ClassroomOperation {
  discover,
  details,
  participation,
  requestJoin,
  cancelJoin,
  admissions,
  decideAdmission,
}

enum CallAction { accept, reject, cancel, end }

enum HandoffIssue {
  reauthenticationRequired,
  verificationRequired,
  forbidden,
  accountNotInitialized,
  rateLimited,
  unavailable,
  invalidResponse,
  sessionChanged,
  badRequest,
  conflict,
}

/// Exposes only allowlisted error information, never a Dio error or body.
class HandoffFailure implements Exception {
  const HandoffFailure(this.issue, {this.retryAfter, this.statusCode});
  final HandoffIssue issue;
  final Duration? retryAfter;
  final int? statusCode;

  @override
  String toString() => 'HandoffFailure(' + issue.name + ')';
}

/// Exact Phase04 ProblemDetails rejection; other 409 outcomes remain ambiguous.
class InsufficientGiftBalanceFailure extends HandoffFailure {
  const InsufficientGiftBalanceFailure()
    : super(HandoffIssue.conflict, statusCode: 409);
}

class AndrilApiClient {
  AndrilApiClient(AppConfig config, this._session, {HttpClientAdapter? adapter})
    : _origin = _validateOrigin(config.apiBaseUrl),
      trustedSecurityContext =
          backend_tls.createTrustedBackendSecurityContext(config),
      _dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          sendTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 12),
        ),
      ) {
    _dio.httpClientAdapter = _DispatchAdapter(
      adapter ??
          backend_tls.createBackendAdapter(config, _dio.httpClientAdapter),
      _credential,
    );
  }

  final Uri _origin;
  final Dio _dio;

  /// HTTPS API origin shared by REST calls and SignalR (`/hubs/chat`).
  Uri get apiOrigin => _origin;

  /// Mirrors REST TLS trust for SignalR negotiate/WebSocket when LAN dev CA is configured.
  final Object? trustedSecurityContext;
  final SessionController _session;
  ({BackendSession session, String token, Future<void> done})? _refresh;
  bool _closed = false;

  static Uri _validateOrigin(Uri uri) {
    // The contract uses root paths. Browser transports may follow redirects
    // even when Dio's native followRedirects flag is false.
    if (kIsWeb ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.authority.contains('@') ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const ConfigurationException();
    }
    return Uri.parse(uri.origin);
  }

  BackendCredential _credential(BackendSession session) {
    if (_closed || _session.backendSession != session) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
    final credential = _session.credentialFor(session);
    if (credential == null ||
        RegExp(
              r'^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$',
            ).stringMatch(credential.accessToken) !=
            credential.accessToken) {
      throw const HandoffFailure(HandoffIssue.reauthenticationRequired);
    }
    if (!credential.emailConfirmed) {
      throw const HandoffFailure(HandoffIssue.verificationRequired);
    }
    final expiry = credential.expiresAtUtc;
    if (expiry != null && !expiry.isAfter(DateTime.now().toUtc())) {
      throw const HandoffFailure(HandoffIssue.reauthenticationRequired);
    }
    return credential;
  }

  Future<Map<String, Object?>> request(
    AccountEndpoint endpoint,
    BackendSession session, {
    Object? body,
    Map<String, String>? headers,
  }) => _sendAndInterpret(
    endpoint.method,
    endpoint.path,
    session,
    isMeEndpoint: endpoint == AccountEndpoint.me,
    body: body,
    headers: headers,
  );

  /// Queries backend-authoritative module Home admission (`GET /api/v1/onboarding/modules/{module}/admission`).
  Future<Map<String, Object?>> requestModuleAdmission(
    String module,
    BackendSession session,
  ) {
    final normModule = module.trim().toLowerCase();
    if (!const {'learning', 'hobbies', 'social'}.contains(normModule)) {
      throw ArgumentError('Unsupported module: $module');
    }
    return _sendAndInterpret(
      'GET',
      '/api/v1/onboarding/modules/$normModule/admission',
      session,
      isMeEndpoint: false,
    );
  }

  /// Executes an idempotent module lifecycle transition (`activate`, `reactivate`, `deactivate`).
  Future<Map<String, Object?>> requestModuleLifecycle(
    String module,
    String operation,
    BackendSession session, {
    required Map<String, Object?> body,
    required String idempotencyKey,
  }) {
    final normModule = module.trim().toLowerCase();
    if (!const {'learning', 'hobbies', 'social'}.contains(normModule)) {
      throw ArgumentError('Unsupported module: $module');
    }
    if (!const {'activate', 'reactivate', 'deactivate'}.contains(operation)) {
      throw ArgumentError('Unsupported lifecycle operation: $operation');
    }
    return _sendAndInterpret(
      'POST',
      '/api/v1/account/modules/$normModule/$operation',
      session,
      isMeEndpoint: false,
      body: body,
      headers: <String, String>{'Idempotency-Key': idempotencyKey},
    );
  }

  /// Scoped module-profile operations allowlisted by module and fixed operation suffix.
  Future<Map<String, Object?>> requestModuleProfile(
    String method,
    String module,
    String suffix,
    BackendSession session, {
    Object? body,
    String? queryString,
  }) {
    final normModule = module.trim().toLowerCase();
    if (!const {'learning', 'hobbies', 'social'}.contains(normModule)) {
      throw ArgumentError('Unsupported module: $module');
    }
    final allowed = switch ((method, suffix)) {
      ('GET', '') => true,
      ('POST', '') => true,
      ('PUT', '') => true,
      ('GET', '/setup-status') => true,
      ('POST', '/submit') => true,
      ('GET', '/display-name/availability') => true,
      _ => false,
    };
    if (!allowed) {
      throw ArgumentError('Unsupported module profile operation.');
    }
    final basePath = '/api/v1/account/profiles/$normModule$suffix';
    final Map<String, String>? query =
        queryString != null && queryString.isNotEmpty
        ? Uri.splitQueryString(queryString)
        : null;
    return _sendAndInterpret(
      method,
      basePath,
      session,
      isMeEndpoint: false,
      body: body,
      query: query,
    );
  }

  /// Reads an unboxed JSON array (such as `/api/v1/account/locations`).
  Future<List<Object?>> requestAccountList(
    AccountEndpoint endpoint,
    BackendSession session,
  ) async {
    if (endpoint != AccountEndpoint.locationsGet) {
      throw ArgumentError('Unsupported list endpoint.');
    }
    final sent = await _send(endpoint.method, endpoint.path, session);
    final response = sent.response;
    if (response.statusCode != 200) {
      throw const HandoffFailure(HandoffIssue.unavailable);
    }
    final decoded = jsonDecode(response.data ?? '');
    if (decoded is! List<Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return decoded;
  }

  Future<Map<String, Object?>> requestSocial(
    SocialEndpoint endpoint,
    BackendSession session, {
    Object? body,
    VoidCallback? authorizeAccess,
  }) => _sendAndInterpret(
    endpoint.method,
    endpoint.path,
    session,
    isMeEndpoint: false,
    body: body,
    headers: const {'Cache-Control': 'no-store'},
    authorize: authorizeAccess,
  );

  /// Verified opt-in Hobbies owner Gallery metadata collection. No caller-supplied
  /// profile, module, URL or credential overrides. A 404/503 is unavailable, not empty.
  Future<List<Object?>> readHobbiesGallery(BackendSession session) async {
    return _readHobbiesCollection('/api/v1/hobbies/gallery', session);
  }

  Future<List<Object?>> readHobbiesAttractions(BackendSession session) =>
      _readHobbiesCollection('/api/v1/hobbies/map/attractions', session);

  Future<List<Object?>> _readHobbiesCollection(
    String path,
    BackendSession session,
  ) async {
    const headers = {'Cache-Control': 'no-store'};
    final initial = await _send('GET', path, session, headers: headers);
    final response = await _retryNotificationReadAfter401(
      initial,
      'GET',
      path,
      session,
      headers: headers,
    );
    return List<Object?>.unmodifiable(
      _interpretNotificationJson(response, expectList: true) as List<Object?>,
    );
  }

  /// Caller-owned Social interest catalogue/selection operations.
  Future<Object?> requestSocialInterestSelections(
    BackendSession session, {
    bool catalogue = false,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    final sent = await _send(
      'GET',
      catalogue
          ? '/api/v1/social/matching/interests/catalogue'
          : '/api/v1/social/matching/interests/me',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    return _interpretNotificationJson(sent.response, expectList: catalogue);
  }

  /// Replace only interests; no account language or discovery preference writes.
  Future<void> replaceSocialInterestSelections(
    BackendSession session, {
    required List<String> interestIds,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    final ids = List<String>.of(interestIds);
    final uuid = RegExp(
      r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
    );
    if (ids.any(
          (id) =>
              !uuid.hasMatch(id) ||
              id == '00000000-0000-0000-0000-000000000000',
        ) ||
        ids.map((id) => id.toLowerCase()).toSet().length != ids.length) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'PUT',
      '/api/v1/social/matching/interests/me',
      session,
      body: {'interestIds': ids},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 204) {
      if (response.data == null || response.data!.isEmpty) return;
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    _interpretNotificationJson(response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  /// Explicit owner-only Social location mutation; no automatic replay.
  Future<void> writeSocialLocation(
    BackendSession session, {
    double? latitude,
    double? longitude,
    required bool withdraw,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    if (withdraw
        ? latitude != null || longitude != null
        : latitude == null ||
              longitude == null ||
              !latitude.isFinite ||
              !longitude.isFinite ||
              latitude < -90 ||
              latitude > 90 ||
              longitude < -180 ||
              longitude > 180) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      withdraw ? 'DELETE' : 'PUT',
      '/api/v1/social/location',
      session,
      body: withdraw
          ? null
          : {'latitude': latitude, 'longitude': longitude, 'consent': true},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode == 204 &&
        (sent.response.data == null || sent.response.data!.isEmpty))
      return;
    _interpret('/api/v1/social/location', sent.response, isMeEndpoint: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  /// Private, caller-only personality evidence. No candidate ID is accepted.
  Future<Map<String, Object?>> readOwnSocialPersonality(
    BackendSession session, {
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    final sent = await _send(
      'GET',
      '/api/v1/social/matching/personality/me',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final result = _interpretNotificationJson(sent.response, expectList: false);
    if (result is! Map<String, Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return result;
  }

  /// Explicit owner-only personality mutation; never automatically replay.
  Future<void> writeOwnSocialPersonality(
    BackendSession session, {
    required bool confirmation,
    required Map<String, Object?> body,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    final path = confirmation ? 'confirmation' : 'preferences';
    final sent = await _send(
      'PUT',
      '/api/v1/social/matching/personality/$path',
      session,
      body: body,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode == 204 &&
        (sent.response.data == null || sent.response.data!.isEmpty))
      return;
    _interpret(
      '/api/v1/social/matching/personality/$path',
      sent.response,
      isMeEndpoint: false,
    );
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  /// Full replacement of caller-owned matching preferences; no GET contract.
  /// Never replay writes after authentication failure.
  Future<Map<String, Object?>?> readSocialMatchingPreferences(
    BackendSession session, {
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeSocialSafety(session, authorizeAccess);
    authorize();
    final sent = await _send(
      'GET',
      '/api/v1/social/matching/preferences',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode == 404) return null;
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    const fields = {
      'discoverable',
      'showMe',
      'minAge',
      'maxAge',
      'minDistanceKm',
      'maxDistanceKm',
      'languages',
      'connectionGoals',
      'revision',
    };
    if (raw is! Map<String, Object?> ||
        raw.keys.toSet().difference(fields).isNotEmpty ||
        !fields.every(raw.containsKey) ||
        raw['discoverable'] is! bool ||
        !const {'All', 'Men', 'Women'}.contains(raw['showMe']) ||
        ![
          'minAge',
          'maxAge',
          'minDistanceKm',
          'maxDistanceKm',
          'revision',
        ].every((key) => raw[key] is int) ||
        (raw['minAge'] as int) < 18 ||
        (raw['maxAge'] as int) > 99 ||
        (raw['maxAge'] as int) < (raw['minAge'] as int) ||
        (raw['minDistanceKm'] as int) < 0 ||
        (raw['maxDistanceKm'] as int) > 999 ||
        (raw['maxDistanceKm'] as int) < (raw['minDistanceKm'] as int) ||
        (raw['revision'] as int) <= 0 ||
        !['languages', 'connectionGoals'].every(
          (key) =>
              raw[key] is List &&
              (raw[key] as List).every(
                (value) => value is String && value.trim().isNotEmpty,
              ),
        )) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map<String, Object?>.unmodifiable(raw);
  }

  Future<void> patchSocialDiscoveryPreferences(
    BackendSession session, {
    required String showMe,
    required int minAge,
    required int maxAge,
    required int maxDistanceKm,
    required List<String> languages,
    required List<String> connectionGoals,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeSocialSafety(session, authorizeAccess);
    authorize();
    if (!const {'All', 'Men', 'Women'}.contains(showMe) ||
        minAge < 18 ||
        maxAge > 99 ||
        maxAge < minAge ||
        maxDistanceKm < 0 ||
        maxDistanceKm > 999 ||
        languages.any((v) => v.trim().isEmpty) ||
        connectionGoals.any((v) => v.trim().isEmpty)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'PATCH',
      '/api/v1/social/matching/preferences',
      session,
      body: {
        'showMe': showMe,
        'minAge': minAge,
        'maxAge': maxAge,
        'maxDistanceKm': maxDistanceKm,
        'languages': languages,
        'connectionGoals': connectionGoals,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode == 204 &&
        (sent.response.data == null || sent.response.data!.isEmpty))
      return;
    _interpretNotificationJson(sent.response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  Future<void> updateSocialDiscoveryLanguages(
    BackendSession session, {
    required List<String> languages,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeSocialSafety(session, authorizeAccess);
    authorize();
    if (languages.isEmpty || languages.any((value) => value.trim().isEmpty)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'PATCH',
      '/api/v1/social/matching/preferences/languages',
      session,
      body: {'languages': List<String>.of(languages)},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode == 204 &&
        (sent.response.data == null || sent.response.data!.isEmpty))
      return;
    _interpretNotificationJson(sent.response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  Future<void> saveSocialMatchingPreferences(
    BackendSession session, {
    required bool discoverable,
    required String showMe,
    required int minAge,
    required int maxAge,
    required int minDistanceKm,
    required int maxDistanceKm,
    required List<String> languages,
    required List<String> connectionGoals,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    if (!const {'All', 'Men', 'Women'}.contains(showMe) ||
        minAge < 18 ||
        maxAge > 99 ||
        maxAge < minAge ||
        minDistanceKm < 0 ||
        maxDistanceKm > 999 ||
        maxDistanceKm < minDistanceKm ||
        languages.any((value) => value.trim().isEmpty) ||
        connectionGoals.any((value) => value.trim().isEmpty)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'PUT',
      '/api/v1/social/matching/preferences',
      session,
      body: {
        'discoverable': discoverable,
        'showMe': showMe,
        'minAge': minAge,
        'maxAge': maxAge,
        'minDistanceKm': minDistanceKm,
        'maxDistanceKm': maxDistanceKm,
        'languages': List<String>.of(languages),
        'connectionGoals': List<String>.of(connectionGoals),
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 204) {
      if (response.data == null || response.data!.isEmpty) return;
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    _interpretNotificationJson(response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  static const socialDisclosurePolicy =
      'AND-M5-LEAD-RECEIVED-LIKES-20261129-01';
  static const socialDisclosureNotice =
      'Your new positive likes can be visible to their recipients when you explicitly authorize disclosure.';

  bool _validSocialSafetyUuid(String value) {
    final trimmed = value.trim();
    if (trimmed != value ||
        trimmed.toLowerCase() == '00000000-0000-0000-0000-000000000000') {
      return false;
    }
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(trimmed);
  }

  void _authorizeSocialSafety(
    BackendSession session,
    VoidCallback authorizeAccess,
  ) {
    if (_session.backendSession != session ||
        _session.activeModule != 'social' ||
        !_session.isModuleHomeAuthorized('social')) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
    authorizeAccess();
  }

  /// Submits a Social-scoped abuse report with caller-supplied idempotent [reportId].
  /// Requires explicit 201 Created confirmation; never replays POST automatically.
  Future<Map<String, Object?>> submitSocialAbuseReport(
    BackendSession session, {
    required String reportId,
    required String reportedResourceId,
    required SocialReportedResourceType reportedResourceType,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeSocialSafety(session, authorizeAccess);
    authorize();
    if (!_validSocialSafetyUuid(reportId) ||
        !_validSocialSafetyUuid(reportedResourceId)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'POST',
      '/api/v1/social/safety/reports',
      session,
      body: {
        'reportId': reportId,
        'reportedResourceId': reportedResourceId,
        'reportedResourceType': reportedResourceType.wireValue,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode != 201) {
      _interpretNotificationJson(response, expectList: false);
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final raw = _object(response.data);
    if (raw == null ||
        raw.containsKey('accountId') ||
        raw['moduleScope'] != 'social' ||
        raw['reportId'] is! String ||
        (raw['reportId'] as String).toLowerCase() != reportId.toLowerCase() ||
        raw['reportedResourceId'] is! String ||
        (raw['reportedResourceId'] as String).toLowerCase() !=
            reportedResourceId.toLowerCase() ||
        raw['reportedResourceType'] != reportedResourceType.wireValue ||
        raw['submittedAtUtc'] is! String ||
        DateTime.tryParse(raw['submittedAtUtc'] as String) == null) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map<String, Object?>.unmodifiable(raw);
  }

  /// Reads an authorized Social abuse report owned by the current Social profile.
  /// Returns null on 404 (missing or foreign report hidden under RLS).
  Future<Map<String, Object?>?> getSocialAbuseReport(
    BackendSession session, {
    required String reportId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeSocialSafety(session, authorizeAccess);
    authorize();
    if (!_validSocialSafetyUuid(reportId)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'GET',
      '/api/v1/social/safety/reports/$reportId',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 404) return null;
    final raw = _interpretNotificationJson(response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw.containsKey('accountId') ||
        raw['moduleScope'] != 'social' ||
        raw['reportId'] is! String ||
        (raw['reportId'] as String).toLowerCase() != reportId.toLowerCase() ||
        raw['reporterProfileId'] is! String ||
        !_validSocialSafetyUuid(raw['reporterProfileId'] as String) ||
        raw['reportedResourceId'] is! String ||
        !_validSocialSafetyUuid(raw['reportedResourceId'] as String) ||
        SocialReportedResourceType.fromWire(raw['reportedResourceType']) ==
            null ||
        raw['submittedAtUtc'] is! String ||
        DateTime.tryParse(raw['submittedAtUtc'] as String) == null) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map<String, Object?>.unmodifiable(raw);
  }

  /// Commits a directional Social block on [targetProfileId]; requires exact 204.
  Future<void> blockSocialProfile(
    BackendSession session, {
    required String targetProfileId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeSocialSafety(session, authorizeAccess);
    authorize();
    if (!_validSocialSafetyUuid(targetProfileId)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'PUT',
      '/api/v1/social/safety/blocks/$targetProfileId',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 204 &&
        (response.data == null || response.data!.isEmpty)) {
      return;
    }
    _interpretNotificationJson(response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  /// Removes a directional Social block on [targetProfileId]; requires exact 204.
  Future<void> unblockSocialProfile(
    BackendSession session, {
    required String targetProfileId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeSocialSafety(session, authorizeAccess);
    authorize();
    if (!_validSocialSafetyUuid(targetProfileId)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'DELETE',
      '/api/v1/social/safety/blocks/$targetProfileId',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 204 &&
        (response.data == null || response.data!.isEmpty)) {
      return;
    }
    _interpretNotificationJson(response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  /// Sets a Social moderation restriction on [targetProfileId].
  /// Server enforces active Social moderation operator grant; requires exact 204.
  Future<void> setSocialRestriction(
    BackendSession session, {
    required String targetProfileId,
    required bool restricted,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeSocialSafety(session, authorizeAccess);
    authorize();
    if (!_validSocialSafetyUuid(targetProfileId)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'PUT',
      '/api/v1/social/safety/restrictions/$targetProfileId',
      session,
      body: {'restricted': restricted},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 204 &&
        (response.data == null || response.data!.isEmpty)) {
      return;
    }
    _interpretNotificationJson(response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  /// Explicit per-decision acknowledgement. Never automatically replay a write.
  Future<Map<String, Object?>> acknowledgeSocialDisclosure(
    BackendSession session, {
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    final sent = await _send(
      'POST',
      '/api/v1/social/relationships/disclosure-acknowledgements',
      session,
      body: {'policyVersion': socialDisclosurePolicy, 'acknowledged': true},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final result = _interpretNotificationJson(sent.response, expectList: false);
    if (result is! Map<String, Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return result;
  }

  /// Ranked Dating discovery and directional interest.
  /// Disclosure is included only with explicit, current acknowledgement evidence.
  Future<Object?> requestSocialDiscovery(
    BackendSession session, {
    String? targetProfileId,
    bool? isPositive,
    String? disclosureAcknowledgementId,
    int rotationOffset = 0,
    int limit = 20,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    final isRead = targetProfileId == null && isPositive == null;
    if (disclosureAcknowledgementId != null &&
        (isRead ||
            isPositive != true ||
            !_socialProfileId.hasMatch(disclosureAcknowledgementId) ||
            disclosureAcknowledgementId ==
                '00000000-0000-0000-0000-000000000000')) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    if (!isRead &&
        (targetProfileId == null ||
            isPositive == null ||
            !_socialProfileId.hasMatch(targetProfileId))) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    if (rotationOffset < 0 ||
        rotationOffset > 2147483647 ||
        limit < 1 ||
        limit > 100) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final method = isRead ? 'GET' : 'POST';
    final path = isRead
        ? '/api/v1/social/explore'
        : '/api/v1/social/relationships/interest';
    final query = isRead
        ? {'rotationOffset': '$rotationOffset', 'limit': '$limit'}
        : null;
    const headers = {'Cache-Control': 'no-store'};
    final sent = await _send(
      method,
      path,
      session,
      body: isRead
          ? null
          : {
              'targetProfileId': targetProfileId,
              'isPositive': isPositive,
              if (disclosureAcknowledgementId != null) ...{
                'disclosureAcknowledgementId': disclosureAcknowledgementId,
                'disclosurePolicyVersion': socialDisclosurePolicy,
              },
            },
      query: query,
      headers: headers,
      authorize: authorize,
    );
    final response = isRead
        ? await _retryNotificationReadAfter401(
            sent,
            method,
            path,
            session,
            query: query,
            headers: headers,
            authorize: authorize,
          )
        : sent.response;
    authorize();
    return _interpretNotificationJson(response, expectList: isRead);
  }

  static final _socialProfileId = RegExp(
    r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
  );

  /// Current Dating relationship evidence or explicit match revocation.
  /// Only the read is eligible for automatic credential-refresh replay.
  /// C01: server-authorized direct conversation creation, no implicit replay.
  Future<String> prepareSocialMatchConversation(
    BackendSession session, {
    required String matchId,
    required String peerProfileId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    _validateNotificationId(matchId);
    _validateNotificationId(peerProfileId);
    authorize();
    final status = await requestSocialRelationship(
      session,
      targetProfileId: peerProfileId,
      revoke: false,
      authorizeAccess: authorize,
    );
    final time = status['matchedAtUtc'];
    if (status['hasActiveMatch'] != true ||
        status['matchId'] != matchId ||
        time is! String ||
        DateTime.tryParse(time)?.isUtc != true) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
    authorize();
    final sent = await _send(
      'POST',
      '/api/v1/communication/chat/conversations',
      session,
      body: {
        'module': 'social',
        'conversationId': matchId,
        'peerProfileId': peerProfileId,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, dynamic> ||
        raw.length != 2 ||
        raw['module'] != 'social' ||
        raw['conversationId'] != matchId) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return matchId;
  }

  /// Persistent direct-chat HTTP transport, fixed to the Social module.
  /// History returns the latest bounded snapshot, not an invented cursor.
  Future<List<Object?>> readSocialMatchMessages(
    BackendSession session, {
    required String conversationId,
    required VoidCallback authorizeAccess,
  }) async {
    _validateNotificationId(conversationId);
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    const headers = {'Cache-Control': 'no-store'};
    const query = {'module': 'social', 'limit': '50'};
    final path =
        '/api/v1/communication/chat/conversations/$conversationId/messages';
    final sent = await _send(
      'GET',
      path,
      session,
      query: query,
      headers: headers,
      authorize: authorize,
    );
    final response = await _retryNotificationReadAfter401(
      sent,
      'GET',
      path,
      session,
      query: query,
      headers: headers,
      authorize: authorize,
    );
    authorize();
    final result = _interpretNotificationJson(response, expectList: true);
    if (result is! List || result.length > 50) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return List<Object?>.unmodifiable(result);
  }

  /// Only text; no fabricated delivery receipts, sender or MoodTone authority.
  /// Never replay a write automatically.
  Future<Map<String, Object?>> sendSocialMatchMessage(
    BackendSession session, {
    required String conversationId,
    required String messageId,
    required String text,
    required VoidCallback authorizeAccess,
  }) async {
    _validateNotificationId(conversationId);
    _validateNotificationId(messageId);
    if (text.trim().isEmpty) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    final sent = await _send(
      'POST',
      '/api/v1/communication/chat/conversations/$conversationId/messages',
      session,
      body: {'module': 'social', 'messageId': messageId, 'text': text},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(
      sent.response,
      expectList: false,
      expectedStatus: 201,
    );
    if (raw is! Map<String, Object?> ||
        raw.length != 5 ||
        raw['module'] != 'social' ||
        raw['conversationId'] != conversationId ||
        raw['messageId'] != messageId ||
        raw['text'] != text ||
        raw['createdAtUtc'] is! String ||
        DateTime.tryParse(raw['createdAtUtc'] as String)?.isUtc != true) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return raw;
  }

  /// Existing server-authorized C02 consent apply/status transport.
  /// No auto-replay, context content, ID generation, or evaluate/dispatch.
  /// Callers must independently obtain server-issued self-context references.
  /// Not wired to a route until the acquisition contract is available.
  Future<SocialContextualConsentResult> requestSocialContextualConsent(
    BackendSession session, {
    required SocialContextualConsentReference reference,
    required SocialContextualConsentAction action,
    String? requestId,
    String? offerRevision,
    String? evidenceId,
    required VoidCallback authorizeAccess,
  }) async {
    bool validId(Object? value) =>
        value is String &&
        RegExp(
          r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
        ).hasMatch(value) &&
        value != '00000000-0000-0000-0000-000000000000';

    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    authorize();
    final status = action == SocialContextualConsentAction.status;
    final decision =
        action == SocialContextualConsentAction.allow ||
        action == SocialContextualConsentAction.notNow;
    if (!validId(reference.conversationId) ||
        !validId(reference.operationId) ||
        !validId(reference.sessionEpoch) ||
        !validId(reference.moduleEpoch) ||
        (status ? requestId != null : !validId(requestId)) ||
        (decision ? !validId(offerRevision) : offerRevision != null) ||
        (decision
            ? !validId(evidenceId)
            : evidenceId != null &&
                  (action != SocialContextualConsentAction.offer ||
                      !validId(evidenceId)))) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }

    final sent = await _send(
      'POST',
      status
          ? '/api/v1/social/ai/contextual/consent/status'
          : '/api/v1/social/ai/contextual/consent/apply',
      session,
      headers: const {'Cache-Control': 'no-store'},
      body: {
        'conversationId': reference.conversationId,
        'operationId': reference.operationId,
        'sessionEpoch': reference.sessionEpoch,
        'moduleEpoch': reference.moduleEpoch,
        if (!status) 'action': action.wireValue,
        if (!status) 'requestId': requestId,
        if (offerRevision != null) 'offerRevision': offerRevision,
        if (evidenceId != null) 'evidenceId': evidenceId,
      },
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw.length != 3 ||
        !raw.containsKey('state') ||
        !raw.containsKey('revision') ||
        raw['outcome'] is! String) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final outcome = raw['outcome'] as String;
    final state = raw['state'];
    final revision = raw['revision'];
    const states = {
      'AwaitingConsent',
      'GrantedUnused',
      'Started',
      'Declined',
      'Expired',
      'Revoked',
      'Completed',
      'Failed',
    };
    const denied = {
      'Suppressed',
      'Denied',
      'Expired',
      'Revoked',
      'Conflict',
      'ReconciliationRequired',
      'CompletedWithdrawalPolicyPending',
    };
    if (denied.contains(outcome)) {
      if (state != null || revision != null) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      return SocialContextualConsentResult(
        outcome: outcome,
        state: null,
        revision: null,
      );
    }
    if (state is! String || !states.contains(state) || !validId(revision)) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final expected = switch (action) {
      SocialContextualConsentAction.offer =>
        outcome == 'Offered' && state == 'AwaitingConsent',
      SocialContextualConsentAction.allow =>
        outcome == 'DecisionRecorded' && state == 'GrantedUnused',
      SocialContextualConsentAction.notNow =>
        outcome == 'DecisionRecorded' && state == 'Declined',
      SocialContextualConsentAction.withdraw =>
        outcome == 'Withdrawn' && state == 'Revoked',
      SocialContextualConsentAction.status => outcome == 'Status',
    };
    if (!expected && (status || outcome != 'AlreadyRecorded')) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return SocialContextualConsentResult(
      outcome: outcome,
      state: state,
      revision: revision as String,
    );
  }

  static bool _validContextualId(Object? value) =>
      value is String &&
      _socialProfileId.hasMatch(value) &&
      value != '00000000-0000-0000-0000-000000000000';

  void _authorizeContextualAcquisition(
    BackendSession session,
    VoidCallback authorizeAccess,
  ) {
    if (_session.backendSession != session ||
        _session.activeModule != 'social' ||
        !_session.isModuleHomeAuthorized('social')) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
    authorizeAccess();
  }

  /// Invoke only after an explicit request for a private self-context offer.
  /// The backend supplies all reference and notice fields. No peer context,
  /// local UUID creation for authority, consent or generation is performed.
  Future<SocialContextualConsentOffer> acquireSocialContextualConsent(
    BackendSession session, {
    required String requestId,
    SocialContextualConsentReference? previous,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeContextualAcquisition(session, authorizeAccess);
    authorize();
    if (!_validContextualId(requestId) ||
        (previous != null &&
            (!_validContextualId(previous.conversationId) ||
                !_validContextualId(previous.operationId)))) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'POST',
      '/api/v1/social/ai/contextual/context/acquire',
      session,
      headers: const {'Cache-Control': 'no-store'},
      body: {
        'requestId': requestId,
        if (previous != null) 'previousConversationId': previous.conversationId,
        if (previous != null) 'previousOperationId': previous.operationId,
      },
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw.length != 10 ||
        (raw['outcome'] != 'Offered' && raw['outcome'] != 'AlreadyRecorded') ||
        raw['state'] != 'AwaitingConsent' ||
        !_validContextualId(raw['revision']) ||
        !_validContextualId(raw['conversationId']) ||
        !_validContextualId(raw['operationId']) ||
        !_validContextualId(raw['sessionEpoch']) ||
        !_validContextualId(raw['moduleEpoch']) ||
        raw['noticeRevision'] != 'social-contextual-ai-notice-v1' ||
        raw['recommendationDescription'] is! String ||
        (raw['recommendationDescription'] as String).trim().isEmpty ||
        raw['currentConversationUseDescription'] is! String ||
        (raw['currentConversationUseDescription'] as String).trim().isEmpty ||
        (previous != null &&
            (raw['conversationId'] != previous.conversationId ||
                raw['operationId'] == previous.operationId ||
                raw['sessionEpoch'] != previous.sessionEpoch ||
                raw['moduleEpoch'] != previous.moduleEpoch))) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return SocialContextualConsentOffer._(
      session: session,
      reference: SocialContextualConsentReference(
        conversationId: raw['conversationId'] as String,
        operationId: raw['operationId'] as String,
        sessionEpoch: raw['sessionEpoch'] as String,
        moduleEpoch: raw['moduleEpoch'] as String,
      ),
      revision: raw['revision'] as String,
      noticeRevision: raw['noticeRevision'] as String,
      recommendationDescription: raw['recommendationDescription'] as String,
      currentConversationUseDescription:
          raw['currentConversationUseDescription'] as String,
    );
  }

  /// Reads the current server-selected self context. Explicit reconciliation
  /// may finish the original committed request, never grant consent. Call it
  /// only after a user action. No client evidence or scope IDs are sent.
  /// Only an exact structured empty response is accepted as absence.
  Future<SocialContextualConsentRecovery?> recoverSocialContextualConsent(
    BackendSession session, {
    required VoidCallback authorizeAccess,
    bool reconcileInterrupted = false,
  }) async {
    void authorize() =>
        _authorizeContextualAcquisition(session, authorizeAccess);
    authorize();
    final sent = await _send(
      reconcileInterrupted ? 'POST' : 'GET',
      '/api/v1/social/ai/contextual/context/recover',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 404) {
      final empty = _interpretNotificationJson(
        response,
        expectList: false,
        expectedStatus: 404,
      );
      if (empty is Map<String, Object?> &&
          empty.length == 1 &&
          empty['error'] == 'no_selected_context') {
        return null;
      }
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final raw = _interpretNotificationJson(response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw.length != 10 ||
        !_validContextualId(raw['conversationId']) ||
        !_validContextualId(raw['operationId']) ||
        !_validContextualId(raw['sessionEpoch']) ||
        !_validContextualId(raw['moduleEpoch']) ||
        !raw.containsKey('revision') ||
        !raw.containsKey('noticeRevision') ||
        !raw.containsKey('recommendationDescription') ||
        !raw.containsKey('currentConversationUseDescription')) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final state = raw['state'];
    final outcome = raw['outcome'];
    final current = const {
      'AwaitingConsent',
      'GrantedUnused',
      'Declined',
    }.contains(state);
    if (state is! String ||
        !(current &&
                outcome == 'Status' &&
                _validContextualId(raw['revision']) ||
            const {'Expired', 'Revoked'}.contains(state) &&
                outcome == state &&
                raw['revision'] == null)) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final reference = SocialContextualConsentReference(
      conversationId: raw['conversationId'] as String,
      operationId: raw['operationId'] as String,
      sessionEpoch: raw['sessionEpoch'] as String,
      moduleEpoch: raw['moduleEpoch'] as String,
    );
    SocialContextualConsentOffer? offer;
    if (state == 'AwaitingConsent') {
      final description = raw['recommendationDescription'];
      final use = raw['currentConversationUseDescription'];
      if (raw['noticeRevision'] != 'social-contextual-ai-notice-v1' ||
          description is! String ||
          description.trim().isEmpty ||
          use is! String ||
          use.trim().isEmpty) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      offer = SocialContextualConsentOffer._(
        session: session,
        reference: reference,
        revision: raw['revision'] as String,
        noticeRevision: raw['noticeRevision'] as String,
        recommendationDescription: description,
        currentConversationUseDescription: use,
      );
    } else if (raw['noticeRevision'] != null ||
        raw['recommendationDescription'] != null ||
        raw['currentConversationUseDescription'] != null) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return SocialContextualConsentRecovery._(
      reference: reference,
      state: state,
      offer: offer,
    );
  }

  /// Only call after the exact returned notice was presented and the user
  /// explicitly chose Allow or Not now. Evidence is minted by the server.
  Future<SocialContextualConsentResult> decideSocialContextualConsent(
    BackendSession session, {
    required SocialContextualConsentOffer offer,
    required SocialContextualConsentAction action,
    required String requestId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeContextualAcquisition(session, authorizeAccess);
    authorize();
    if (offer._session != session ||
        !_validContextualId(requestId) ||
        (action != SocialContextualConsentAction.allow &&
            action != SocialContextualConsentAction.notNow)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'POST',
      '/api/v1/social/ai/contextual/consent/decision',
      session,
      headers: const {'Cache-Control': 'no-store'},
      body: {
        'requestId': requestId,
        'conversationId': offer.reference.conversationId,
        'operationId': offer.reference.operationId,
        'offerRevision': offer.revision,
        'noticeRevision': offer.noticeRevision,
        'action': action.wireValue,
      },
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw.length != 3 ||
        !raw.containsKey('state') ||
        !raw.containsKey('revision') ||
        raw['outcome'] is! String) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final outcome = raw['outcome'] as String;
    final state = raw['state'];
    final revision = raw['revision'];
    if (const {
      'Denied',
      'Suppressed',
      'Expired',
      'Revoked',
      'Conflict',
      'ReconciliationRequired',
      'CompletedWithdrawalPolicyPending',
    }.contains(outcome)) {
      if (state != null || revision != null) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      return SocialContextualConsentResult(
        outcome: outcome,
        state: null,
        revision: null,
      );
    }
    final expected = action == SocialContextualConsentAction.allow
        ? 'GrantedUnused'
        : 'Declined';
    if ((outcome != 'DecisionRecorded' && outcome != 'AlreadyRecorded') ||
        state != expected ||
        !_validContextualId(revision)) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return SocialContextualConsentResult(
      outcome: outcome,
      state: expected,
      revision: revision as String,
    );
  }

  /// Consumes the server-issued attempt once. An uncertain response is never
  /// retried with a client-supplied attempt or cached result.
  Future<SocialContextualMockResult> evaluateSocialContextualMock(
    BackendSession session, {
    required SocialContextualConsentReference reference,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeContextualAcquisition(session, authorizeAccess);
    authorize();
    if (!_validContextualId(reference.conversationId) ||
        !_validContextualId(reference.operationId)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'POST',
      '/api/v1/social/ai/contextual/mock/evaluate',
      session,
      headers: const {'Cache-Control': 'no-store'},
      body: {
        'conversationId': reference.conversationId,
        'operationId': reference.operationId,
      },
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw.length != 2 ||
        raw['kind'] != 'mock' ||
        raw['content'] is! String ||
        !(raw['content'] as String).startsWith(
          '[MOCK] Social AI test response.',
        ) ||
        (raw['content'] as String).length > 256) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return SocialContextualMockResult(raw['content'] as String);
  }

  /// Evaluates an admitted canonical contextual recommendation attempt once.
  /// Requires server-issued epochs, consentRevision, and attemptId.
  Future<SocialContextualRecommendationResult>
  evaluateSocialContextualRecommendation(
    BackendSession session, {
    required SocialContextualConsentReference reference,
    required String consentRevision,
    required String attemptId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeContextualAcquisition(session, authorizeAccess);
    authorize();
    if (!_validContextualId(reference.conversationId) ||
        !_validContextualId(reference.operationId) ||
        !_validContextualId(reference.sessionEpoch) ||
        !_validContextualId(reference.moduleEpoch) ||
        !_validContextualId(consentRevision) ||
        !_validContextualId(attemptId)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'POST',
      '/api/v1/social/ai/contextual/recommendations/evaluate',
      session,
      headers: const {'Cache-Control': 'no-store'},
      body: {
        'conversationId': reference.conversationId,
        'operationId': reference.operationId,
        'sessionEpoch': reference.sessionEpoch,
        'moduleEpoch': reference.moduleEpoch,
        'consentRevision': consentRevision,
        'attemptId': attemptId,
      },
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw.length != 2 ||
        raw['delivered'] is! bool ||
        raw['suppressed'] is! bool) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return SocialContextualRecommendationResult(
      delivered: raw['delivered'] as bool,
      suppressed: raw['suppressed'] as bool,
    );
  }

  Future<Map<String, Object?>> requestSocialRelationship(
    BackendSession session, {
    required String targetProfileId,
    required bool revoke,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    if (!_socialProfileId.hasMatch(targetProfileId) ||
        targetProfileId == '00000000-0000-0000-0000-000000000000') {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final method = revoke ? 'POST' : 'GET';
    final operation = revoke ? 'revoke' : 'status';
    final path = '/api/v1/social/relationships/$targetProfileId/$operation';
    const headers = {'Cache-Control': 'no-store'};
    final sent = await _send(
      method,
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    final response = revoke
        ? sent.response
        : await _retryNotificationReadAfter401(
            sent,
            method,
            path,
            session,
            headers: headers,
            authorize: authorize,
          );
    authorize();
    final result = _interpretNotificationJson(response, expectList: false);
    if (result is! Map<String, Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return result;
  }

  /// Reads one of the three approved caller-owned relationship lists.
  /// Cursors are opaque and must be reused only with the same operation.
  Future<Map<String, Object?>> requestSocialRelationshipList(
    BackendSession session, {
    required bool mutualConnections,
    bool receivedLikes = false,
    required int limit,
    String? cursor,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    if ((mutualConnections && receivedLikes) ||
        limit < 1 ||
        limit > 50 ||
        (cursor != null && !RegExp(r'^[A-Za-z0-9_-]{34}$').hasMatch(cursor))) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final operation = receivedLikes
        ? 'received-likes'
        : mutualConnections
        ? 'mutual-connections'
        : 'sent-likes';
    final path = '/api/v1/social/relationships/$operation';
    final query = {'limit': '$limit', if (cursor != null) 'cursor': cursor};
    const headers = {'Cache-Control': 'no-store'};
    final sent = await _send(
      'GET',
      path,
      session,
      query: query,
      headers: headers,
      authorize: authorize,
    );
    final response = await _retryNotificationReadAfter401(
      sent,
      'GET',
      path,
      session,
      query: query,
      headers: headers,
      authorize: authorize,
    );
    authorize();
    final result = _interpretNotificationJson(response, expectList: false);
    if (result is! Map<String, Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return result;
  }

  /// Server-authorized host admissions; use opaque request handles only.
  Future<Object?> requestSocialZoneAdmissions(
    BackendSession session, {
    required String groupId,
    String? requestId,
    bool? approve,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    _validateNotificationId(groupId);
    if ((requestId == null) != (approve == null)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    if (requestId != null) _validateNotificationId(requestId);
    final read = requestId == null;
    final path = '/api/v1/groups/$groupId/admissions';
    const query = {'module': 'social', 'groupKind': '3', 'maximum': '25'};
    const headers = {'Cache-Control': 'no-store'};
    final sent = await _send(
      read ? 'GET' : 'POST',
      path,
      session,
      query: read ? query : null,
      body: read
          ? null
          : {
              'module': 'social',
              'groupKind': 3,
              'requestId': requestId,
              'approve': approve,
            },
      headers: headers,
      authorize: authorize,
    );
    final response = read
        ? await _retryNotificationReadAfter401(
            sent,
            'GET',
            path,
            session,
            query: query,
            headers: headers,
            authorize: authorize,
          )
        : sent.response;
    authorize();
    if (response.statusCode == 409) {
      throw const HandoffFailure(HandoffIssue.conflict, statusCode: 409);
    }
    return _interpretNotificationJson(response, expectList: read);
  }

  /// Shared Groups Hobbies adapter for M3 integration. No UI activation.
  Future<Object?> requestHobbiesClub(
    SharedGroupOperation operation,
    BackendSession session, {
    String? groupId,
    String search = '',
    String? requestId,
    bool? approve,
    String? name,
    String? description,
    bool? discoverable,
    String? visibility,
    int? expectedRevision,
    required VoidCallback authorizeAccess,
  }) async {
    const scope = <String, Object>{'module': 'hobbies', 'groupKind': 2};
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'hobbies' ||
          !_session.isModuleHomeAuthorized('hobbies')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    authorize();
    final create = operation == SharedGroupOperation.create;
    final discover = operation == SharedGroupOperation.discover;
    final configure = operation == SharedGroupOperation.configure;
    final decide = operation == SharedGroupOperation.decideAdmission;
    if (create || discover) {
      if (groupId != null) throw const HandoffFailure(HandoffIssue.badRequest);
    } else {
      _validateNotificationId(groupId ?? '');
    }
    if (decide) {
      _validateNotificationId(requestId ?? '');
      if (approve == null) throw const HandoffFailure(HandoffIssue.badRequest);
    } else if (requestId != null || approve != null) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    if (create || configure) {
      if (name == null ||
          name.trim().isEmpty ||
          name.length > 160 ||
          (description != null && description.length > 2000) ||
          discoverable == null ||
          (visibility != 'private' && visibility != 'public') ||
          (configure
              ? expectedRevision == null || expectedRevision < 1
              : expectedRevision != null)) {
        throw const HandoffFailure(HandoffIssue.badRequest);
      }
    } else if (name != null ||
        description != null ||
        discoverable != null ||
        visibility != null ||
        expectedRevision != null) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    if (discover) {
      if (search.length > 200 || RegExp(r'[\x00-\x1f\x7f]').hasMatch(search)) {
        throw const HandoffFailure(HandoffIssue.badRequest);
      }
    } else if (search.isNotEmpty) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final query = <String, String>{'module': 'hobbies', 'groupKind': '2'};
    var path = '/api/v1/groups/${groupId ?? ''}';
    var method = 'GET';
    Object? body;
    var list = false;
    switch (operation) {
      case SharedGroupOperation.discover:
        path = '/api/v1/groups/discover';
        query.addAll({'search': search, 'maximum': '25'});
        list = true;
      case SharedGroupOperation.details:
        break;
      case SharedGroupOperation.participation:
        path += '/participation/me';
      case SharedGroupOperation.requestJoin:
        path += '/join-requests';
        method = 'POST';
        body = scope;
      case SharedGroupOperation.cancelJoin:
        path += '/join-requests/cancel';
        method = 'POST';
        body = scope;
      case SharedGroupOperation.admissions:
        path += '/admissions';
        query['maximum'] = '25';
        list = true;
      case SharedGroupOperation.decideAdmission:
        path += '/admissions';
        method = 'POST';
        body = {...scope, 'requestId': requestId, 'approve': approve};
      case SharedGroupOperation.create:
        path = '/api/v1/groups';
        method = 'POST';
        body = {
          ...scope,
          'name': name,
          'description': description,
          'isDiscoverable': discoverable,
          'visibility': visibility,
        };
      case SharedGroupOperation.configure:
        path += '/configuration';
        method = 'PUT';
        body = {
          ...scope,
          'name': name,
          'description': description,
          'isDiscoverable': discoverable,
          'visibility': visibility,
          'expectedRevision': expectedRevision,
        };
      case SharedGroupOperation.leave:
        path += '/leave';
        method = 'POST';
        body = scope;
    }
    const headers = {'Cache-Control': 'no-store'};
    final sent = await _send(
      method,
      path,
      session,
      body: body,
      query: method == 'GET' ? query : null,
      authorize: authorize,
      headers: headers,
    );
    final response = method == 'GET'
        ? await _retryNotificationReadAfter401(
            sent,
            method,
            path,
            session,
            query: query,
            authorize: authorize,
            headers: headers,
          )
        : sent.response;
    authorize();
    if (response.statusCode == 409) {
      throw const HandoffFailure(HandoffIssue.conflict, statusCode: 409);
    }
    final expected = create ? 201 : 200;
    if ((response.statusCode ?? 0) >= 200 &&
        (response.statusCode ?? 0) < 300 &&
        response.statusCode != expected) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return _interpretNotificationJson(
      response,
      expectList: list,
      expectedStatus: expected,
    );
  }

  /// Caller-only participation operations for Social Zone (kind 3).
  Future<Object?> requestSocialZoneParticipation(
    BackendSession session, {
    required String groupId,
    required SocialZoneParticipationOperation operation,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    _validateNotificationId(groupId);
    final read = operation == SocialZoneParticipationOperation.read;
    final suffix = switch (operation) {
      SocialZoneParticipationOperation.read => 'participation/me',
      SocialZoneParticipationOperation.requestJoin => 'join-requests',
      SocialZoneParticipationOperation.cancelJoin => 'join-requests/cancel',
      SocialZoneParticipationOperation.leave => 'leave',
    };
    final path = '/api/v1/groups/$groupId/$suffix';
    const query = {'module': 'social', 'groupKind': '3'};
    const headers = {'Cache-Control': 'no-store'};
    final sent = await _send(
      read ? 'GET' : 'POST',
      path,
      session,
      query: read ? query : null,
      body: read ? null : const {'module': 'social', 'groupKind': 3},
      headers: headers,
      authorize: authorize,
    );
    final response = read
        ? await _retryNotificationReadAfter401(
            sent,
            'GET',
            path,
            session,
            query: query,
            headers: headers,
            authorize: authorize,
          )
        : sent.response;
    authorize();
    if (response.statusCode == 409) {
      throw const HandoffFailure(HandoffIssue.conflict, statusCode: 409);
    }
    return _interpretNotificationJson(response, expectList: false);
  }

  /// Explicit Social/Zone creation or revision-bound configuration.
  /// Never replay a mutation or accept a different module's authority.
  Future<Object?> writeSocialZone(
    BackendSession session, {
    String? groupId,
    int? expectedRevision,
    required String name,
    required String? description,
    required bool discoverable,
    required String visibility,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    if (name.trim().isEmpty ||
        name.length > 160 ||
        (description != null && description.length > 2000) ||
        (visibility != 'private' && visibility != 'public') ||
        (groupId == null
            ? expectedRevision != null
            : expectedRevision == null || expectedRevision < 1)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    if (groupId != null) _validateNotificationId(groupId);
    final path = groupId == null
        ? '/api/v1/groups'
        : '/api/v1/groups/$groupId/configuration';
    final sent = await _send(
      groupId == null ? 'POST' : 'PUT',
      path,
      session,
      body: {
        'module': 'social',
        'groupKind': 3,
        'name': name,
        'description': description,
        'isDiscoverable': discoverable,
        'visibility': visibility,
        if (groupId != null) 'expectedRevision': expectedRevision,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 409) {
      throw const HandoffFailure(HandoffIssue.conflict, statusCode: 409);
    }
    if (response.statusCode == 200 ||
        response.statusCode == 201 ||
        response.statusCode == 204) {
      if (response.statusCode != (groupId == null ? 201 : 200)) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
    }
    return _interpretNotificationJson(
      response,
      expectList: false,
      expectedStatus: groupId == null ? 201 : 200,
    );
  }

  /// Read-only Social/Zone operations from shared-groups v1.1.0.
  Future<Object?> readSocialZones(
    BackendSession session, {
    String? groupId,
    String search = '',
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'social' ||
          !_session.isModuleHomeAuthorized('social')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
      authorizeAccess();
    }

    if (search.length > 200 || RegExp(r'[\x00-\x1f\x7f]').hasMatch(search)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    if (groupId != null) {
      _validateNotificationId(groupId);
    }
    final path = groupId == null
        ? '/api/v1/groups/discover'
        : '/api/v1/groups/$groupId';
    final query = {
      'module': 'social',
      'groupKind': '3',
      if (groupId == null) ...{'search': search, 'maximum': '25'},
    };
    const headers = {'Cache-Control': 'no-store'};
    final sent = await _send(
      'GET',
      path,
      session,
      query: query,
      headers: headers,
      authorize: authorize,
    );
    final response = await _retryNotificationReadAfter401(
      sent,
      'GET',
      path,
      session,
      query: query,
      headers: headers,
      authorize: authorize,
    );
    authorize();
    return _interpretNotificationJson(response, expectList: groupId == null);
  }

  /// Closed Learning/Classroom operations from shared-groups v1.1.0.
  /// Actor identity is resolved by the backend, never supplied by the caller.
  Future<Object?> requestClassroom(
    ClassroomOperation operation,
    BackendSession session, {
    String? groupId,
    String search = '',
    String? requestId,
    bool? approve,
  }) async {
    const scope = <String, Object>{'module': 'learning', 'groupKind': 1};
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'learning' ||
          !_session.isModuleHomeAuthorized('learning')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
    }

    final query = <String, String>{'module': 'learning', 'groupKind': '1'};
    if (operation != ClassroomOperation.discover)
      _validateNotificationId(groupId ?? '');
    var path = '/api/v1/groups/${groupId ?? ''}';
    var method = 'GET';
    Object? body;
    var list = false;
    switch (operation) {
      case ClassroomOperation.discover:
        if (search.length > 200 ||
            RegExp(r'[\x00-\x1f\x7f]').hasMatch(search)) {
          throw ArgumentError('Invalid Classroom search.');
        }
        path = '/api/v1/groups/discover';
        query.addAll({'search': search, 'maximum': '25'});
        list = true;
      case ClassroomOperation.details:
        break;
      case ClassroomOperation.participation:
        path += '/participation/me';
      case ClassroomOperation.requestJoin:
        path += '/join-requests';
        method = 'POST';
        body = scope;
      case ClassroomOperation.cancelJoin:
        path += '/join-requests/cancel';
        method = 'POST';
        body = scope;
      case ClassroomOperation.admissions:
        path += '/admissions';
        query['maximum'] = '25';
        list = true;
      case ClassroomOperation.decideAdmission:
        _validateNotificationId(requestId ?? '');
        if (approve == null)
          throw ArgumentError('Admission decision required.');
        path += '/admissions';
        method = 'POST';
        body = {...scope, 'requestId': requestId, 'approve': approve};
    }
    final sent = await _send(
      method,
      path,
      session,
      body: body,
      query: method == 'GET' ? query : null,
      authorize: authorize,
      headers: const {'Cache-Control': 'no-store'},
    );
    final response = method == 'GET'
        ? await _retryNotificationReadAfter401(
            sent,
            method,
            path,
            session,
            query: query,
            authorize: authorize,
            headers: const {'Cache-Control': 'no-store'},
          )
        : sent.response;
    authorize();
    if (response.statusCode == 409) {
      throw const HandoffFailure(HandoffIssue.conflict, statusCode: 409);
    }
    return _interpretNotificationJson(response, expectList: list);
  }

  void _authorizeModuleScope(
    BackendSession session,
    String module,
    VoidCallback authorizeAccess,
  ) {
    if (_session.backendSession != session ||
        _session.activeModule != module ||
        !_session.isModuleHomeAuthorized(module)) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
    authorizeAccess();
  }

  /// Registers or rotates a hashed push device token for the authenticated module.
  Future<Map<String, Object?>> registerNotificationDeviceToken(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String deviceRegistrationId,
    required String providerToken,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(deviceRegistrationId);
    if (providerToken.trim().isEmpty) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'POST',
      '/api/v1/notifications/${module.value}/devices',
      session,
      body: {
        'deviceRegistrationId': deviceRegistrationId,
        'providerToken': providerToken,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw['active'] != true ||
        raw['deviceRegistrationId']?.toString().toLowerCase() !=
            deviceRegistrationId.toLowerCase()) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map<String, Object?>.unmodifiable(raw);
  }

  /// Revokes a push device token registration; requires exact 204 or 404.
  Future<void> revokeNotificationDeviceToken(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String registrationId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(registrationId);
    final sent = await _send(
      'DELETE',
      '/api/v1/notifications/${module.value}/devices/$registrationId',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 204 &&
        (response.data == null || response.data!.isEmpty)) {
      return;
    }
    _interpretNotificationJson(response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  /// Reads module-scoped notification channel preferences.
  Future<Map<String, Object?>> getNotificationChannelPreferences(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    final path = '/api/v1/notifications/${module.value}/preferences';
    const headers = {'Cache-Control': 'no-store'};
    final sent = await _send(
      'GET',
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    final response = await _retryNotificationReadAfter401(
      sent,
      'GET',
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw['inAppEnabled'] is! bool ||
        raw['pushEnabled'] is! bool ||
        raw['emailEnabled'] is! bool) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map<String, Object?>.unmodifiable(raw);
  }

  /// Updates module-scoped notification channel preferences; requires exact 204.
  Future<void> setNotificationChannelPreferences(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required bool inAppEnabled,
    required bool pushEnabled,
    required bool emailEnabled,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    final sent = await _send(
      'PUT',
      '/api/v1/notifications/${module.value}/preferences',
      session,
      body: {
        'inAppEnabled': inAppEnabled,
        'pushEnabled': pushEnabled,
        'emailEnabled': emailEnabled,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 204 &&
        (response.data == null || response.data!.isEmpty)) {
      return;
    }
    _interpretNotificationJson(response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  /// Lists persisted chat conversations for an authorized module.
  Future<List<Object?>> listChatConversations(
    BackendSession session, {
    required NotificationModuleWireValue module,
    int limit = 50,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    if (limit < 1 || limit > 100) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'GET',
      '/api/v1/communication/chat/conversations',
      session,
      query: {'module': module.value, 'limit': '$limit'},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: true);
    if (raw is! List<Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return List<Object?>.unmodifiable(raw);
  }

  /// Creates or syncs a group chat conversation for an authorized module/group.
  Future<Map<String, Object?>> createOrSyncGroupChatConversation(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String groupId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(conversationId);
    _validateNotificationId(groupId);
    final sent = await _send(
      'POST',
      '/api/v1/communication/chat/conversations/group',
      session,
      body: {
        'conversationId': conversationId,
        'groupId': groupId,
        'module': module.value,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw['module'] != module.value ||
        raw['conversationId'] is! String ||
        raw['groupId']?.toString().toLowerCase() != groupId.toLowerCase()) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map<String, Object?>.unmodifiable(raw);
  }

  /// Resolves a server-authorized direct Social or Hobbies conversation. The
  /// caller-supplied UUID is only a proposed id; backend relationship checks
  /// remain authoritative.
  Future<Map<String, Object?>> createDirectChatConversation(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String peerProfileId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    if (module == NotificationModuleWireValue.learning) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
    _validateNotificationId(conversationId);
    _validateNotificationId(peerProfileId);
    final sent = await _send(
      'POST',
      '/api/v1/communication/chat/conversations',
      session,
      body: {
        'module': module.value,
        'conversationId': conversationId,
        'peerProfileId': peerProfileId,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw['module'] != module.value ||
        raw['conversationId'] != conversationId) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map<String, Object?>.unmodifiable(raw);
  }

  /// Reads persisted chat messages for an authorized module conversation.
  Future<List<Object?>> readChatMessages(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    DateTime? beforeUtc,
    int limit = 50,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(conversationId);
    if (limit < 1 || limit > 100) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'GET',
      '/api/v1/communication/chat/conversations/$conversationId/messages',
      session,
      query: {
        'module': module.value,
        'limit': '$limit',
        if (beforeUtc != null) 'beforeUtc': beforeUtc.toUtc().toIso8601String(),
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: true);
    if (raw is! List<Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return List<Object?>.unmodifiable(raw);
  }

  /// Sends a text message to an authorized module conversation. Non-null
  /// MoodTone is restricted to Social and remains subject to server vocabulary.
  Future<Map<String, Object?>> sendChatTextMessage(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String messageId,
    required String text,
    String? moodTone,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(conversationId);
    _validateNotificationId(messageId);
    if (text.trim().isEmpty || text.length > 4000) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    if (moodTone != null &&
        (module != NotificationModuleWireValue.social ||
            moodTone.isEmpty ||
            moodTone.length > 64)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'POST',
      '/api/v1/communication/chat/conversations/$conversationId/messages',
      session,
      body: {
        'module': module.value,
        'messageId': messageId,
        'text': text,
        'moodTone': moodTone,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode != 201) {
      _interpretNotificationJson(response, expectList: false);
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final raw = _object(response.data);
    if (raw == null ||
        raw.containsKey('accountId') ||
        raw['module'] != module.value ||
        raw['conversationId']?.toString().toLowerCase() !=
            conversationId.toLowerCase() ||
        raw['messageId'] is! String ||
        raw['text'] != text ||
        (raw['moodTone'] != moodTone) ||
        raw['createdAtUtc'] is! String) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map<String, Object?>.unmodifiable(raw);
  }

  Future<Map<String, Object?>> initiateCall(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String callId,
    required String calleeProfileId,
    required bool video,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    for (final id in [conversationId, callId, calleeProfileId]) {
      _validateNotificationId(id);
    }
    final sent = await _send(
      'POST',
      '/api/v1/communication/calls',
      session,
      body: {
        'module': module.value,
        'conversationId': conversationId,
        'callId': callId,
        'calleeProfileId': calleeProfileId,
        'callType': video ? 'video' : 'audio',
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode != 201) {
      _interpretNotificationJson(sent.response, expectList: false);
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final raw = _object(sent.response.data);
    if (raw == null ||
        raw['callId'] != callId ||
        raw['conversationId'] != conversationId ||
        raw['module'] != module.value ||
        raw['status'] != 'ringing' ||
        raw['version'] is! int ||
        (raw['version'] as int) < 1) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map.unmodifiable({
      'callId': callId,
      'conversationId': conversationId,
      'callType': video ? 'video' : 'audio',
      'status': raw['status'],
      'version': raw['version'],
    });
  }

  /// Lists only the authenticated caller's currently ringing calls in the
  /// active module profile. The opaque cursor is returned unchanged and is
  /// never persisted by the client.
  Future<List<Map<String, Object?>>> listIncomingCalls(
    BackendSession session, {
    required NotificationModuleWireValue module,
    int limit = 25,
    String? cursor,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    if (limit < 1 || limit > 100 || (cursor != null && cursor.length > 2048)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'GET',
      '/api/v1/communication/calls/incoming',
      session,
      query: {
        'module': module.value,
        'limit': '$limit',
        if (cursor != null) 'cursor': cursor,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw['items'] is! List<Object?> ||
        (raw['nextCursor'] != null && raw['nextCursor'] is! String)) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final items = <Map<String, Object?>>[];
    for (final value in raw['items'] as List<Object?>) {
      if (value is! Map<String, Object?> ||
          value['callId'] is! String ||
          value['conversationId'] is! String ||
          value['module'] != module.value ||
          !const {'audio', 'video'}.contains(value['callType']) ||
          value['status'] != 'ringing' ||
          value['version'] is! int ||
          (value['version'] as int) < 1 ||
          value['updatedAtUtc'] is! String ||
          DateTime.tryParse(value['updatedAtUtc'] as String)?.isUtc != true) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      _validateNotificationId(value['callId'] as String);
      _validateNotificationId(value['conversationId'] as String);
      items.add(Map<String, Object?>.unmodifiable(value));
    }
    return List<Map<String, Object?>>.unmodifiable(items);
  }

  Future<Map<String, Object?>> createLiveStream(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String idempotencyKey,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(conversationId);
    _validateNotificationId(idempotencyKey);
    final sent = await _send(
      'POST',
      '/api/v1/communication/streams',
      session,
      body: {
        'module': module.value,
        'conversationId': conversationId,
        'idempotencyKey': idempotencyKey,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode != 201) {
      _interpretNotificationJson(sent.response, expectList: false);
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final raw = _object(sent.response.data);
    if (raw == null ||
        raw['streamId'] is! String ||
        raw['module'] != module.value ||
        raw['conversationId'] != conversationId ||
        raw['status'] != 'pending' ||
        raw['version'] is! int ||
        (raw['version'] as int) < 1 ||
        raw['expiresAtUtc'] is! String ||
        DateTime.tryParse(raw['expiresAtUtc'] as String)?.isUtc != true) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    _validateNotificationId(raw['streamId'] as String);
    return Map<String, Object?>.unmodifiable(raw);
  }

  Future<Map<String, Object?>> getLiveStream(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String streamId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(conversationId);
    _validateNotificationId(streamId);
    final sent = await _send(
      'GET',
      '/api/v1/communication/streams/$streamId',
      session,
      query: {'module': module.value, 'conversationId': conversationId},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw['streamId'] != streamId ||
        raw['module'] != module.value ||
        raw['conversationId'] != conversationId ||
        raw['hostProfileId'] is! String ||
        raw['status'] is! String ||
        raw['version'] is! int ||
        (raw['version'] as int) < 1 ||
        raw['expiresAtUtc'] is! String ||
        DateTime.tryParse(raw['expiresAtUtc'] as String)?.isUtc != true) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    _validateNotificationId(raw['hostProfileId'] as String);
    return Map<String, Object?>.unmodifiable(raw);
  }

  Future<Map<String, Object?>> transitionLiveStream(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String streamId,
    required int expectedVersion,
    required bool start,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(conversationId);
    _validateNotificationId(streamId);
    if (expectedVersion < 1)
      throw const HandoffFailure(HandoffIssue.badRequest);
    final sent = await _send(
      'POST',
      '/api/v1/communication/streams/$streamId/${start ? 'start' : 'end'}',
      session,
      body: {
        'module': module.value,
        'conversationId': conversationId,
        'expectedVersion': expectedVersion,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    final status = start ? 'live' : 'ended';
    if (raw is! Map<String, Object?> ||
        raw['streamId'] != streamId ||
        raw['status'] != status ||
        raw['version'] is! int ||
        (raw['version'] as int) < expectedVersion) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map<String, Object?>.unmodifiable(raw);
  }

  Future<Map<String, Object?>> joinLiveStream(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String streamId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(conversationId);
    _validateNotificationId(streamId);
    final sent = await _send(
      'POST',
      '/api/v1/communication/streams/$streamId/join',
      session,
      body: {'module': module.value, 'conversationId': conversationId},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw['rtcEndpoint'] is! String ||
        raw['roomName'] is! String ||
        raw['identity'] is! String ||
        raw['token'] is! String ||
        raw['expiresAtUtc'] is! String ||
        !const {'host', 'viewer'}.contains(raw['role'])) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final endpoint = Uri.tryParse(raw['rtcEndpoint'] as String);
    final expiry = DateTime.tryParse(raw['expiresAtUtc'] as String);
    if (endpoint == null ||
        endpoint.scheme != 'wss' ||
        endpoint.host.isEmpty ||
        endpoint.userInfo.isNotEmpty ||
        endpoint.hasFragment ||
        (raw['roomName'] as String).isEmpty ||
        (raw['token'] as String).isEmpty ||
        expiry == null ||
        !expiry.isUtc ||
        !expiry.isAfter(DateTime.now().toUtc())) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map<String, Object?>.unmodifiable(raw);
  }

  Future<void> leaveLiveStream(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String streamId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(conversationId);
    _validateNotificationId(streamId);
    final sent = await _send(
      'POST',
      '/api/v1/communication/streams/$streamId/leave',
      session,
      body: {'module': module.value, 'conversationId': conversationId},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode != 204) {
      _interpretNotificationJson(sent.response, expectList: false);
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
  }

  Future<Map<String, Object?>> getCallSession(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String callId,
    required String conversationId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(callId);
    _validateNotificationId(conversationId);
    final sent = await _send(
      'GET',
      '/api/v1/communication/calls/' + callId,
      session,
      query: {'module': module.value},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw['callId'] != callId ||
        raw['conversationId'] != conversationId ||
        !const {'audio', 'video'}.contains(raw['callType']) ||
        !const {
          'initiated',
          'ringing',
          'accepted',
          'connecting',
          'active',
          'ended',
          'rejected',
          'cancelled',
          'missed',
          'failed',
          'disconnected',
        }.contains(raw['status']) ||
        raw['version'] is! int ||
        (raw['version'] as int) < 1 ||
        raw['updatedAtUtc'] is! String ||
        DateTime.tryParse(raw['updatedAtUtc'] as String)?.isUtc != true) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map.unmodifiable({
      for (final key in [
        'callId',
        'conversationId',
        'callType',
        'status',
        'version',
        'updatedAtUtc',
      ])
        key: raw[key],
    });
  }

  Future<Map<String, Object?>> transitionCall(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String callId,
    required CallAction action,
    required int expectedVersion,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(callId);
    if (expectedVersion < 1)
      throw const HandoffFailure(HandoffIssue.badRequest);
    final sent = await _send(
      'POST',
      '/api/v1/communication/calls/' + callId + '/' + action.name,
      session,
      body: {'module': module.value, 'expectedVersion': expectedVersion},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    final expected = switch (action) {
      CallAction.accept => 'accepted',
      CallAction.reject => 'rejected',
      CallAction.cancel => 'cancelled',
      CallAction.end => 'ended',
    };
    if (raw is! Map<String, Object?> ||
        raw['callId'] != callId ||
        raw['status'] != expected ||
        raw['version'] != expectedVersion + 1) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map.unmodifiable({
      'callId': callId,
      'status': raw['status'],
      'version': raw['version'],
    });
  }

  /// Fresh participant credential; callers must never persist/log the returned token.
  Future<Map<String, Object?>> getCallParticipantToken(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String callId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(callId);
    final sent = await _send(
      'POST',
      '/api/v1/communication/calls/' + callId + '/token',
      session,
      query: {'module': module.value},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw['endpoint'] is! String ||
        raw['room'] is! String ||
        raw['identity'] is! String ||
        raw['token'] is! String ||
        raw['expiresAtUtc'] is! String) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Map.unmodifiable({
      for (final key in [
        'endpoint',
        'room',
        'identity',
        'token',
        'expiresAtUtc',
      ])
        key: raw[key],
    });
  }

  /// Records a delivered or read receipt for an authorized conversation message.
  Future<void> recordChatMessageReceipt(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String messageId,
    required bool read,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(conversationId);
    _validateNotificationId(messageId);
    final sent = await _send(
      'POST',
      '/api/v1/communication/chat/conversations/$conversationId/messages/$messageId/receipts',
      session,
      body: {'module': module.value, 'read': read},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final response = sent.response;
    if (response.statusCode == 204 &&
        (response.data == null || response.data!.isEmpty)) {
      return;
    }
    _interpretNotificationJson(response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  /// Reads delivery/read receipts for an authorized conversation message.
  Future<List<Object?>> readChatMessageReceipts(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String conversationId,
    required String messageId,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(conversationId);
    _validateNotificationId(messageId);
    final sent = await _send(
      'GET',
      '/api/v1/communication/chat/conversations/$conversationId/messages/$messageId/receipts',
      session,
      query: {'module': module.value},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: true);
    if (raw is! List<Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return List<Object?>.unmodifiable(raw);
  }

  /// Fixed notification operations from the published v1 contract.
  /// The profile identity remains local request context and is never sent.
  Future<Object?> listNotifications({
    required NotificationModuleWireValue module,
    required int maxItems,
    required BackendSession session,
  }) async {
    if (maxItems < 1 || maxItems > 100) {
      throw ArgumentError.value(maxItems, 'maxItems', 'Must be 1–100.');
    }
    final path = '/api/v1/notifications/${module.value}';
    final initial = await _send(
      'GET',
      path,
      session,
      query: {'maxItems': '$maxItems'},
      headers: const {'Cache-Control': 'no-store'},
    );
    final response = await _retryNotificationReadAfter401(
      initial,
      'GET',
      path,
      session,
      query: {'maxItems': '$maxItems'},
      headers: const {'Cache-Control': 'no-store'},
    );
    return _interpretNotificationJson(response, expectList: true);
  }

  Future<Object?> getNotification({
    required NotificationModuleWireValue module,
    required String notificationId,
    required BackendSession session,
  }) async {
    _validateNotificationId(notificationId);
    final path = '/api/v1/notifications/${module.value}/$notificationId';
    final initial = await _send(
      'GET',
      path,
      session,
      headers: const {'Cache-Control': 'no-store'},
    );
    final response = await _retryNotificationReadAfter401(
      initial,
      'GET',
      path,
      session,
      headers: const {'Cache-Control': 'no-store'},
    );
    return _interpretNotificationJson(response, expectList: false);
  }

  Future<void> markNotificationRead({
    required NotificationModuleWireValue module,
    required String notificationId,
    required BackendSession session,
  }) async {
    _validateNotificationId(notificationId);
    final path = '/api/v1/notifications/${module.value}/$notificationId/read';
    final sent = await _send(
      'PATCH',
      path,
      session,
      headers: const {'Cache-Control': 'no-store'},
    );
    final response = sent.response;
    if (response.statusCode == 204) {
      if (response.data == null || response.data!.isEmpty) return;
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    _interpretNotificationJson(response, expectList: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  static void _validateNotificationId(String id) {
    if (!RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(id) ||
        id.toLowerCase() == '00000000-0000-0000-0000-000000000000') {
      throw ArgumentError.value(
        id,
        'notificationId',
        'Must be a nonempty UUID.',
      );
    }
  }

  Future<Response<String>> _retryNotificationReadAfter401(
    ({Response<String> response, BackendCredential credential}) initial,
    String method,
    String path,
    BackendSession session, {
    Map<String, String>? query,
    Map<String, String>? headers,
    VoidCallback? authorize,
  }) async {
    var response = initial.response;
    if (response.statusCode == 401 && method == 'GET') {
      final current = _credential(session);
      if (current.accessToken == initial.credential.accessToken) {
        await _refreshOnce(session, current);
      }
      final replacement = _credential(session);
      if (replacement.accessToken != initial.credential.accessToken) {
        response = (await _send(
          method,
          path,
          session,
          query: query,
          headers: headers,
          authorize: authorize,
        )).response;
      }
    }
    _credential(session);
    authorize?.call();
    return response;
  }

  Object? _interpretNotificationJson(
    Response<String> response, {
    required bool expectList,
    int expectedStatus = 200,
  }) {
    final status = response.statusCode;
    if (status == 204) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    if (status == expectedStatus) {
      final contentTypes = response.headers['content-type'];
      final mediaType = contentTypes?.length == 1
          ? contentTypes!.single.split(';').first.trim().toLowerCase()
          : null;
      if (mediaType != 'application/json' || response.data == null) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      try {
        final value = jsonDecode(response.data!);
        if (expectList ? value is List : value is Map<String, dynamic>) {
          return value;
        }
      } on FormatException {
        // Raw response bodies are intentionally not retained in diagnostics.
      }
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    switch (status) {
      case 400:
        throw HandoffFailure(HandoffIssue.badRequest, statusCode: status);
      case 401:
        throw HandoffFailure(
          HandoffIssue.reauthenticationRequired,
          statusCode: status,
        );
      case 403:
        throw HandoffFailure(HandoffIssue.forbidden, statusCode: status);
      case 404:
        throw HandoffFailure(HandoffIssue.unavailable, statusCode: status);
      default:
        throw HandoffFailure(HandoffIssue.unavailable, statusCode: status);
    }
  }

  Future<Map<String, Object?>> requestLearning(
    LearningEndpoint endpoint,
    BackendSession session, {
    Object? body,
    Map<String, String>? headers,
  }) => _sendAndInterpret(
    endpoint.method,
    endpoint.path,
    session,
    isMeEndpoint: false,
    body: body,
    headers: headers,
  );

  /// Bounded ordinary Learning people search. Query data is URI encoded by Uri.
  /// Private Learning XP read (GET /api/learning/xp). No award or client credit route.
  Future<Map<String, Object?>> requestLearningXp(
    BackendSession session, {
    int limit = 50,
    String? after,
  }) {
    if (limit < 1 || limit > 100) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    if (after != null && !_validSocialSafetyUuid(after)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    return _sendAndInterpret(
      'GET',
      '/api/learning/xp',
      session,
      isMeEndpoint: false,
      query: {
        'limit': '$limit',
        if (after != null) 'after': after,
      },
      headers: const {'Cache-Control': 'no-store'},
    );
  }

  Future<Map<String, Object?>> requestLearningPeople(
    String query,
    int limit,
    BackendSession session,
  ) {
    if (query.trim().isEmpty ||
        query.length > 500 ||
        limit < 1 ||
        limit > 100) {
      throw ArgumentError('Invalid Learning people search.');
    }
    return _sendAndInterpret(
      'GET',
      '/api/learning/people',
      session,
      isMeEndpoint: false,
      query: {'query': query, 'limit': '$limit'},
    );
  }

  void _authorizeLearningActivity(
    BackendSession session,
    VoidCallback authorizeAccess,
  ) {
    if (_session.backendSession != session ||
        _session.activeModule != 'learning' ||
        !_session.isModuleHomeAuthorized('learning')) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
    authorizeAccess();
  }

  Map<String, Object?> _interpretLearningActivityEnvelope(
    Response<String> response,
  ) {
    final json = _object(response.data);
    final status = response.statusCode;
    if (status == 200 && json != null && !json.containsKey('accountId')) {
      return Map<String, Object?>.unmodifiable(json);
    }
    if (status == 400) throw const HandoffFailure(HandoffIssue.badRequest);
    if (status == 401) {
      throw const HandoffFailure(HandoffIssue.reauthenticationRequired);
    }
    if (status == 403) throw const HandoffFailure(HandoffIssue.forbidden);
    if (status == 404) {
      throw const HandoffFailure(HandoffIssue.invalidResponse, statusCode: 404);
    }
    if (status == 409) throw const HandoffFailure(HandoffIssue.conflict);
    if (status == 429) throw const HandoffFailure(HandoffIssue.rateLimited);
    if (status == 503) throw const HandoffFailure(HandoffIssue.unavailable);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  Future<Map<String, Object?>> listLearningActivities(
    BackendSession session, {
    required LearningActivityKind kind,
    String? after,
    int limit = 50,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeLearningActivity(session, authorizeAccess);
    authorize();
    if (limit < 1 ||
        limit > 100 ||
        (after != null && !_validSocialSafetyUuid(after))) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'GET',
      '/api/learning/activities/${kind.wireValue}',
      session,
      query: {if (after != null) 'after': after, 'limit': '$limit'},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    return _interpretLearningActivityEnvelope(sent.response);
  }

  Future<Map<String, Object?>> readLearningActivity(
    BackendSession session, {
    required LearningActivityKind kind,
    required String id,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeLearningActivity(session, authorizeAccess);
    authorize();
    if (!_validSocialSafetyUuid(id)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'GET',
      '/api/learning/activities/${kind.wireValue}/$id',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    return _interpretLearningActivityEnvelope(sent.response);
  }

  Future<Map<String, Object?>> createLearningActivity(
    BackendSession session, {
    required LearningActivityKind kind,
    required Map<String, Object?> body,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeLearningActivity(session, authorizeAccess);
    authorize();
    final sent = await _send(
      'POST',
      '/api/learning/activities/${kind.wireValue}',
      session,
      body: body,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    return _interpretLearningActivityEnvelope(sent.response);
  }

  Future<Map<String, Object?>> changeLearningActivity(
    BackendSession session, {
    required LearningActivityKind kind,
    required String id,
    required Map<String, Object?> body,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() => _authorizeLearningActivity(session, authorizeAccess);
    authorize();
    if (!_validSocialSafetyUuid(id)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'POST',
      '/api/learning/activities/${kind.wireValue}/$id/commands',
      session,
      body: body,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    return _interpretLearningActivityEnvelope(sent.response);
  }

  Future<Map<String, Object?>> requestLearningPath(
    String method,
    String path,
    BackendSession session, {
    Object? body,
    Map<String, String>? headers,
  }) {
    // Dynamic identifiers select only existing approved resource operations. A
    // Learning prefix is not permission for arbitrary paths, queries or traversal.
    const id =
        r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}';
    final goal = RegExp(
      '^/api/v1/learning/setup/goals/($id)\$',
    ).firstMatch(path);
    final review = RegExp(
      '^/api/v1/learning/cv-imports/($id)/confirm\$',
    ).firstMatch(path);
    final selected = goal?.group(1) ?? review?.group(1);
    if (selected == null ||
        selected == '00000000-0000-0000-0000-000000000000' ||
        !((goal != null && (method == 'PUT' || method == 'DELETE')) ||
            (review != null && method == 'POST'))) {
      throw ArgumentError('Unsupported Learning resource operation.');
    }
    return _sendAndInterpret(
      method,
      path,
      session,
      isMeEndpoint: false,
      body: body,
      headers: headers,
    );
  }

  /// Fixed inventory-owned private document operations. No arbitrary URLs,
  /// owner/module arguments, credential override, redirects or write retries.
  Future<Map<String, Object?>> requestLearningDocument(
    String method,
    String path,
    BackendSession session, {
    Object? body,
  }) async {
    if (!_documentRoute(method, path, output: false)) {
      throw ArgumentError('Unsupported private Learning document operation.');
    }
    if (method == 'GET') {
      return _sendAndInterpret(method, path, session, isMeEndpoint: false);
    }
    final sent = await _send(method, path, session, body: body);
    if (sent.response.statusCode == 200 &&
        (sent.response.data == null || sent.response.data!.isEmpty)) {
      return const {};
    }
    return _interpret(path, sent.response, isMeEndpoint: false);
  }

  Future<Uint8List> readLearningDocumentOutput(
    String path,
    BackendSession session, {
    required bool pdf,
  }) async {
    if (!_documentRoute('GET', path, output: true) ||
        (pdf ? !path.endsWith('/pdf') : !path.endsWith('/preview'))) {
      throw ArgumentError('Unsupported private Learning output operation.');
    }
    _credential(session);
    final dispatch = _Dispatch(session);
    Response<List<int>> response;
    try {
      response = await _dio.requestUri<List<int>>(
        _origin.replace(path: path),
        options: Options(
          method: 'GET',
          responseType: ResponseType.bytes,
          headers: {'Accept': pdf ? 'application/pdf' : 'text/html'},
          extra: {_Dispatch.key: dispatch},
          validateStatus: (_) => true,
          followRedirects: false,
          maxRedirects: 0,
        ),
      );
    } catch (_) {
      _credential(session);
      throw const HandoffFailure(HandoffIssue.unavailable);
    }
    _credential(session);
    final type = response.headers['content-type'];
    final media = type?.length == 1
        ? type!.single.split(';').first.trim().toLowerCase()
        : null;
    final bytes = response.data;
    if (response.statusCode == 200 &&
        media == (pdf ? 'application/pdf' : 'text/html') &&
        bytes != null &&
        bytes.isNotEmpty) {
      if (pdf &&
          (bytes.length < 5 ||
              ascii.decode(bytes.take(5).toList(), allowInvalid: true) !=
                  '%PDF-')) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      return Uint8List.fromList(bytes);
    }
    // Status mapping remains the same sanitized boundary; never return error bytes.
    _interpret(
      path,
      Response<String>(
        requestOptions: response.requestOptions,
        statusCode: response.statusCode,
        headers: response.headers,
        data: bytes == null ? null : utf8.decode(bytes, allowMalformed: true),
      ),
      isMeEndpoint: false,
    );
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  static bool _documentRoute(
    String method,
    String path, {
    required bool output,
  }) {
    const id =
        r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}';
    if (path.contains('00000000-0000-0000-0000-000000000000')) return false;
    if (output)
      return method == 'GET' &&
          RegExp(
            '^/api/learning/(cvs/$id/(preview|pdf)|portfolios/$id/preview)\$',
          ).hasMatch(path);
    if (RegExp(r'^/api/learning/(cvs|portfolios)$').hasMatch(path))
      return method == 'GET' || method == 'POST';
    if (RegExp('^/api/learning/(cvs|portfolios)/$id\$').hasMatch(path)) {
      return method == 'GET' ||
          (method == 'DELETE' && path.startsWith('/api/learning/portfolios/'));
    }
    if (RegExp(
      '^/api/learning/cvs/$id/(template|contact-consent)\$',
    ).hasMatch(path))
      return method == 'PUT';
    if (RegExp(
      '^/api/learning/cvs/$id/sections/(PersonalInformation|ProfessionalSummary|Education|WorkExperience|Skills|Projects|CertificationsAndAchievements)/structured\$',
    ).hasMatch(path))
      return method == 'POST';
    if (RegExp(
      '^/api/learning/portfolios/$id/(template|project-order)\$',
    ).hasMatch(path))
      return method == 'PUT';
    if (RegExp('^/api/learning/portfolios/$id/projects\$').hasMatch(path))
      return method == 'POST';
    return method == 'PUT' &&
        RegExp('^/api/learning/portfolios/$id/projects/$id\$').hasMatch(path);
  }

  /// Fixed Learning Diary inventory; dates are literal ISO calendar values.
  Future<Map<String, Object?>?> requestLearningDiary(
    String method,
    BackendSession session, {
    required String date,
    String? through,
    Object? body,
  }) async {
    bool valid(String value) {
      if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
      final parsed = DateTime.tryParse(value);
      return parsed != null &&
          parsed.toIso8601String().substring(0, 10) == value;
    }

    if (!valid(date) ||
        !['GET', 'POST', 'PUT', 'DELETE'].contains(method) ||
        (through != null &&
            (method != 'GET' ||
                !valid(through) ||
                through.compareTo(date) < 0))) {
      throw ArgumentError('Unsupported Learning Diary operation.');
    }
    final path = through == null
        ? '/api/learning/diary/$date'
        : '/api/learning/diary';
    final sent = await _send(
      method,
      path,
      session,
      body: body,
      query: through == null ? null : {'from': date, 'through': through},
    );
    if (sent.response.statusCode == 404 && method == 'GET' && through == null)
      return null;
    if (sent.response.statusCode == 200 &&
        method != 'GET' &&
        (sent.response.data == null || sent.response.data!.isEmpty))
      return const {};
    return _interpret(path, sent.response, isMeEndpoint: false);
  }

  Future<Map<String, Object?>> _sendAndInterpret(
    String method,
    String path,
    BackendSession session, {
    required bool isMeEndpoint,
    Object? body,
    Map<String, String>? headers,
    Map<String, String>? query,
    VoidCallback? authorize,
  }) async {
    final initial = await _send(
      method,
      path,
      session,
      body: body,
      headers: headers,
      query: query,
      authorize: authorize,
    );
    final dispatched = initial.credential;
    var response = initial.response;
    // Automatic replay is limited to reads. An uncertain initialize can be
    // recovered by starting from the authoritative GET.
    if (response.statusCode == 401 && method == 'GET') {
      final current = _credential(session);
      if (current.accessToken == dispatched.accessToken) {
        await _refreshOnce(session, current);
      }
      final replacement = _credential(session);
      if (replacement.accessToken != dispatched.accessToken) {
        response = (await _send(
          method,
          path,
          session,
          body: body,
          headers: headers,
          query: query,
          authorize: authorize,
        )).response;
      }
    }
    authorize?.call();
    return _interpret(path, response, isMeEndpoint: isMeEndpoint);
  }

  Future<void> _refreshOnce(
    BackendSession session,
    BackendCredential rejected,
  ) {
    final active = _refresh;
    if (active != null &&
        active.session == session &&
        active.token == rejected.accessToken) {
      return active.done;
    }
    final done = _session
        .refreshBackendCredential(session, rejected)
        .timeout(const Duration(seconds: 12))
        .then<void>((_) {}, onError: (Object _, StackTrace __) {});
    _refresh = (session: session, token: rejected.accessToken, done: done);
    return done;
  }

  Future<({Response<String> response, BackendCredential credential})> _send(
    String method,
    String path,
    BackendSession session, {
    Object? body,
    Uint8List? binaryBody,
    ProgressCallback? onSendProgress,
    Map<String, String>? headers,
    Map<String, String>? query,
    VoidCallback? authorize,
  }) async {
    authorize?.call();
    _credential(session);
    final dispatch = _Dispatch(session, authorize: authorize);
    Response<String> response;
    try {
      final requestHeaders = <String, String>{
        'Accept': 'application/json, application/problem+json',
        if (headers != null) ...headers,
      };
      Object? data = binaryBody;
      if (body != null && binaryBody == null) {
        data = jsonEncode(body);
        requestHeaders['Content-Type'] = 'application/json';
      }
      response = await _dio.requestUri<String>(
        _origin.replace(path: path, queryParameters: query),
        data: data,
        onSendProgress: onSendProgress,
        options: Options(
          method: method,
          headers: requestHeaders,
          extra: {_Dispatch.key: dispatch},
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
          followRedirects: false,
          maxRedirects: 0,
        ),
      );
    } catch (_) {
      authorize?.call();
      _credential(session);
      throw const HandoffFailure(HandoffIssue.unavailable);
    }
    _credential(session);
    authorize?.call();
    return (response: response, credential: dispatch.credential!);
  }

  Map<String, Object?> _interpret(
    String path,
    Response<String> response, {
    required bool isMeEndpoint,
  }) {
    final status = response.statusCode;
    final contentTypes = response.headers['content-type'];
    final mediaType = contentTypes?.length == 1
        ? contentTypes!.single.split(';').first.trim().toLowerCase()
        : null;
    final json = _object(response.data);
    if (status == 200 && mediaType == 'application/json' && json != null) {
      return json;
    }
    if (status == 204) {
      return const <String, Object?>{};
    }
    final problem =
        mediaType == 'application/problem+json' && json?['status'] == status;
    switch (status) {
      case 400:
        throw HandoffFailure(HandoffIssue.badRequest, statusCode: status);
      case 401:
        throw HandoffFailure(
          HandoffIssue.reauthenticationRequired,
          statusCode: status,
        );
      case 403:
        throw HandoffFailure(
          problem && json?['title'] == 'Email confirmation required'
              ? HandoffIssue.verificationRequired
              : HandoffIssue.forbidden,
          statusCode: status,
        );
      case 404:
        if (isMeEndpoint &&
            problem &&
            json?['title'] == 'Account not initialized') {
          throw HandoffFailure(
            HandoffIssue.accountNotInitialized,
            statusCode: status,
          );
        }
        throw HandoffFailure(HandoffIssue.unavailable, statusCode: status);
      case 409:
        throw HandoffFailure(HandoffIssue.conflict, statusCode: status);
      case 429:
        final values = response.headers['retry-after'];
        final value = values?.length == 1 ? values!.single.trim() : null;
        final seconds = value != null && RegExp(r'^[0-9]{1,9}$').hasMatch(value)
            ? int.tryParse(value)
            : null;
        throw HandoffFailure(
          HandoffIssue.rateLimited,
          retryAfter: seconds == null ? null : Duration(seconds: seconds),
          statusCode: status,
        );
      case 200:
        throw HandoffFailure(HandoffIssue.invalidResponse, statusCode: status);
      default:
        throw HandoffFailure(HandoffIssue.unavailable, statusCode: status);
    }
  }

  static Map<String, Object?>? _object(String? body) {
    try {
      final decoded = body == null ? null : jsonDecode(body);
      return decoded is Map<String, Object?> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  /// Reads the active Hobbies profile preferences (`GET /api/v1/hobbies/preferences`).
  Future<Map<String, Object?>> getHobbiesPreferences(
    BackendSession session,
  ) async {
    const path = '/api/v1/hobbies/preferences';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'hobbies' ||
          !_session.isModuleHomeAuthorized('hobbies')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
    }

    return _sendAndInterpret(
      'GET',
      path,
      session,
      isMeEndpoint: false,
      headers: headers,
      authorize: authorize,
    );
  }

  /// Saves the active Hobbies profile preferences (`PUT /api/v1/hobbies/preferences`).
  Future<Map<String, Object?>> upsertHobbiesPreferences(
    BackendSession session, {
    required List<String> interests,
    String? activityStyle,
    required bool isDiscoverableForConnections,
    int? expectedRevision,
  }) async {
    const path = '/api/v1/hobbies/preferences';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'hobbies' ||
          !_session.isModuleHomeAuthorized('hobbies')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
    }

    return _sendAndInterpret(
      'PUT',
      path,
      session,
      isMeEndpoint: false,
      body: <String, Object?>{
        'interests': interests,
        'activityStyle': activityStyle,
        'isDiscoverableForConnections': isDiscoverableForConnections,
        'expectedRevision': expectedRevision,
      },
      headers: headers,
      authorize: authorize,
    );
  }

  /// Discovers Hobbies community members (`GET /api/v1/hobbies/people`).
  Future<Map<String, Object?>> discoverHobbiesPeople(
    BackendSession session, {
    String? query,
    int limit = 25,
  }) async {
    const path = '/api/v1/hobbies/people';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'hobbies' ||
          !_session.isModuleHomeAuthorized('hobbies')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
    }

    final queryParams = <String, String>{
      'limit': '$limit',
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    return _sendAndInterpret(
      'GET',
      path,
      session,
      isMeEndpoint: false,
      query: queryParams,
      headers: headers,
      authorize: authorize,
    );
  }

  /// Lists Hobbies connections and pending requests (`GET /api/v1/hobbies/connections`).
  Future<Map<String, Object?>> listHobbiesConnections(
    BackendSession session,
  ) async {
    const path = '/api/v1/hobbies/connections';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'hobbies' ||
          !_session.isModuleHomeAuthorized('hobbies')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
    }

    return _sendAndInterpret(
      'GET',
      path,
      session,
      isMeEndpoint: false,
      headers: headers,
      authorize: authorize,
    );
  }

  /// Sends a Hobbies connection request (`POST /api/v1/hobbies/connections`).
  Future<Map<String, Object?>> requestHobbiesConnection(
    BackendSession session,
    String targetProfileId,
  ) async {
    _validateNotificationId(targetProfileId);
    const path = '/api/v1/hobbies/connections';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'hobbies' ||
          !_session.isModuleHomeAuthorized('hobbies')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
    }

    return _sendAndInterpret(
      'POST',
      path,
      session,
      isMeEndpoint: false,
      body: <String, Object?>{'targetProfileId': targetProfileId},
      headers: headers,
      authorize: authorize,
    );
  }

  /// Transitions a Hobbies connection (`POST /api/v1/hobbies/connections/{connectionId}/action`).
  ///
  /// [action] follows `HobbiesConnectionAction` (1=Accept, 2=Decline, 3=Cancel, 4=Disconnect).
  Future<Map<String, Object?>> transitionHobbiesConnection(
    BackendSession session,
    String connectionId, {
    required int action,
    required int expectedRevision,
  }) async {
    _validateNotificationId(connectionId);
    final path = '/api/v1/hobbies/connections/$connectionId/action';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() {
      if (_session.backendSession != session ||
          _session.activeModule != 'hobbies' ||
          !_session.isModuleHomeAuthorized('hobbies')) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
    }

    return _sendAndInterpret(
      'POST',
      path,
      session,
      isMeEndpoint: false,
      body: <String, Object?>{
        'action': action,
        'expectedRevision': expectedRevision,
      },
      headers: headers,
      authorize: authorize,
    );
  }

  void _authorizeHobbies(BackendSession session) {
    if (_session.backendSession != session ||
        _session.activeModule != 'hobbies' ||
        !_session.isModuleHomeAuthorized('hobbies')) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
  }

  /// Lists owned Hobbies Gallery photos (`GET /api/v1/hobbies/gallery`).
  Future<List<Map<String, Object?>>> listHobbiesGalleryPhotos(
    BackendSession session,
  ) async {
    const path = '/api/v1/hobbies/gallery';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);
    final sent = await _send(
      'GET',
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    final response = await _retryNotificationReadAfter401(
      sent,
      'GET',
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    authorize();
    final decoded = _interpretNotificationJson(response, expectList: true);
    if (decoded is! List) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return decoded
        .whereType<Map<Object?, Object?>>()
        .map((e) => e.map((k, v) => MapEntry(k.toString(), v)))
        .toList(growable: false);
  }

  /// Uploads a private JPEG with a caller-retained idempotency key. Writes are
  /// never replayed automatically; the backend verifies bytes and storage.
  Future<String> uploadHobbiesGalleryPhoto(
    BackendSession session, {
    required Uint8List jpeg,
    required String operationId,
    ProgressCallback? onSendProgress,
  }) async {
    _validateNotificationId(operationId);
    if (jpeg.isEmpty) throw const HandoffFailure(HandoffIssue.badRequest);
    void authorize() => _authorizeHobbies(session);
    final sent = await _send(
      'POST',
      '/api/v1/hobbies/gallery/photos',
      session,
      binaryBody: jpeg,
      headers: {
        'Content-Type': 'image/jpeg',
        'Idempotency-Key': operationId,
        'Cache-Control': 'no-store',
      },
      authorize: authorize,
      onSendProgress: onSendProgress,
    );
    authorize();
    final result = _interpret(
      '/api/v1/hobbies/gallery/photos',
      sent.response,
      isMeEndpoint: false,
    );
    final id = result['mediaId'];
    if (sent.response.statusCode != 200 ||
        id is! String ||
        !_socialProfileId.hasMatch(id) ||
        id == '00000000-0000-0000-0000-000000000000') {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return id;
  }

  /// Reads a single owned Hobbies Gallery photo (`GET /api/v1/hobbies/gallery/{mediaId}`).
  Future<Map<String, Object?>> getHobbiesGalleryPhoto(
    BackendSession session,
    String mediaId,
  ) async {
    _validateNotificationId(mediaId);
    final path = '/api/v1/hobbies/gallery/$mediaId';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);
    final sent = await _send(
      'GET',
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    final response = await _retryNotificationReadAfter401(
      sent,
      'GET',
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    authorize();
    final decoded = _interpretNotificationJson(response, expectList: false);
    if (decoded is! Map<String, Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return decoded;
  }

  /// Resolves a short-lived signed access grant for an owned Hobbies Gallery photo
  /// (`GET /api/v1/hobbies/gallery/{mediaId}/access`).
  Future<Map<String, Object?>> getHobbiesGalleryMediaAccess(
    BackendSession session,
    String mediaId,
  ) async {
    _validateNotificationId(mediaId);
    final path = '/api/v1/hobbies/gallery/$mediaId/access';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);
    final sent = await _send(
      'GET',
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    final response = await _retryNotificationReadAfter401(
      sent,
      'GET',
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    authorize();
    final decoded = _interpretNotificationJson(response, expectList: false);
    if (decoded is! Map<String, Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return decoded;
  }

  /// Updates the title of an owned Hobbies Gallery photo (`PATCH /api/v1/hobbies/gallery/{mediaId}/title`).
  Future<void> updateHobbiesGalleryPhotoTitle(
    BackendSession session,
    String mediaId, {
    required String title,
  }) async {
    _validateNotificationId(mediaId);
    final path = '/api/v1/hobbies/gallery/$mediaId/title';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);
    final sent = await _send(
      'PATCH',
      path,
      session,
      body: <String, Object?>{'title': title},
      headers: headers,
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode == 200) {
      throw const HandoffFailure(HandoffIssue.invalidResponse, statusCode: 200);
    }
    _interpret(path, sent.response, isMeEndpoint: false);
  }

  /// Selects an owned Hobbies Gallery photo as the gallery cover (`PUT /api/v1/hobbies/gallery/{mediaId}/cover`).
  Future<void> selectHobbiesGalleryCover(
    BackendSession session,
    String mediaId,
  ) async {
    _validateNotificationId(mediaId);
    final path = '/api/v1/hobbies/gallery/$mediaId/cover';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);
    final sent = await _send(
      'PUT',
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode == 200) {
      throw const HandoffFailure(HandoffIssue.invalidResponse, statusCode: 200);
    }
    _interpret(path, sent.response, isMeEndpoint: false);
  }

  /// Logically deletes an owned Hobbies Gallery photo (`DELETE /api/v1/hobbies/gallery/{mediaId}`).
  Future<void> deleteHobbiesGalleryPhoto(
    BackendSession session,
    String mediaId,
  ) async {
    _validateNotificationId(mediaId);
    final path = '/api/v1/hobbies/gallery/$mediaId';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);
    final sent = await _send(
      'DELETE',
      path,
      session,
      headers: headers,
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode == 200) {
      throw const HandoffFailure(HandoffIssue.invalidResponse, statusCode: 200);
    }
    _interpret(path, sent.response, isMeEndpoint: false);
  }

  /// Starts an in-app Map capture session (`POST /api/v1/hobbies/map/capture-sessions`).
  Future<Map<String, Object?>> startHobbiesMapCaptureSession(
    BackendSession session, {
    required String attractionId,
  }) async {
    _validateNotificationId(attractionId);
    const path = '/api/v1/hobbies/map/capture-sessions';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);

    return _sendAndInterpret(
      'POST',
      path,
      session,
      isMeEndpoint: false,
      body: <String, Object?>{'attractionId': attractionId},
      headers: headers,
      authorize: authorize,
    );
  }

  /// Completes an in-app Map capture session (`POST /api/v1/hobbies/map/capture-sessions/{sessionId}/complete`).
  Future<void> completeHobbiesMapCaptureSession(
    BackendSession session,
    String captureSessionId, {
    required String attractionId,
  }) async {
    _validateNotificationId(captureSessionId);
    _validateNotificationId(attractionId);
    final path =
        '/api/v1/hobbies/map/capture-sessions/$captureSessionId/complete';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);

    final sent = await _send(
      'POST',
      path,
      session,
      body: <String, Object?>{'attractionId': attractionId},
      headers: headers,
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode == 200) {
      throw const HandoffFailure(HandoffIssue.invalidResponse, statusCode: 200);
    }
    _interpret(path, sent.response, isMeEndpoint: false);
  }

  /// Sends a private JPEG to the Map service. The receipt identifies the
  /// reservation and is not a contribution submission reference.
  Future<({String mediaId, String captureChallenge, DateTime expiresAtUtc})>
  uploadHobbiesMapCapturePhoto(
    BackendSession session, {
    required String captureSessionId,
    required String attractionId,
    required Uint8List jpeg,
  }) async {
    _validateNotificationId(captureSessionId);
    _validateNotificationId(attractionId);
    if (jpeg.isEmpty) throw const HandoffFailure(HandoffIssue.badRequest);
    final path = '/api/v1/hobbies/map/capture-sessions/$captureSessionId/photos';
    void authorize() => _authorizeHobbies(session);
    final sent = await _send(
      'POST',
      path,
      session,
      query: {'attractionId': attractionId},
      binaryBody: jpeg,
      headers: {'Content-Type': 'image/jpeg', 'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final dto = _interpret(path, sent.response, isMeEndpoint: false);
    final id = dto['mediaId'];
    final challenge = dto['captureChallenge'];
    final expiry = dto['uploadExpiresAtUtc'];
    final expiresAt = expiry is String ? DateTime.tryParse(expiry) : null;
    if (sent.response.statusCode != 200 ||
        id is! String ||
        !_socialProfileId.hasMatch(id) ||
        id == '00000000-0000-0000-0000-000000000000' ||
        challenge is! String ||
        !_socialProfileId.hasMatch(challenge) ||
        challenge == '00000000-0000-0000-0000-000000000000' ||
        expiresAt == null ||
        !expiresAt.isUtc) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return (mediaId: id, captureChallenge: challenge, expiresAtUtc: expiresAt);
  }

  /// Asks the server to verify the reserved photo. A successful response
  /// acknowledges verification only and carries no storage reference.
  Future<void> completeHobbiesMapCapturePhoto(
    BackendSession session, {
    required String captureSessionId,
    required String attractionId,
    required String mediaId,
  }) => _mutateHobbiesMapCapturePhoto(
    session, captureSessionId, attractionId, mediaId,
    complete: true,
  );

  Future<void> deleteUncommittedHobbiesMapCapturePhoto(
    BackendSession session, {
    required String captureSessionId,
    required String attractionId,
    required String mediaId,
  }) => _mutateHobbiesMapCapturePhoto(
    session, captureSessionId, attractionId, mediaId,
    complete: false,
  );

  Future<void> _mutateHobbiesMapCapturePhoto(
    BackendSession session,
    String captureSessionId,
    String attractionId,
    String mediaId, {
    required bool complete,
  }) async {
    _validateNotificationId(captureSessionId);
    _validateNotificationId(attractionId);
    _validateNotificationId(mediaId);
    final path = '/api/v1/hobbies/map/capture-sessions/$captureSessionId'
        '/photos/$mediaId${complete ? '/complete' : ''}';
    void authorize() => _authorizeHobbies(session);
    final sent = await _send(
      complete ? 'POST' : 'DELETE',
      path,
      session,
      query: {'attractionId': attractionId},
      headers: {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    if (sent.response.statusCode == 204) return;
    _interpret(path, sent.response, isMeEndpoint: false);
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  /// Discovers Map attractions (`GET /api/v1/hobbies/map/attractions`).
  Future<List<Map<String, Object?>>> listHobbiesMapAttractions(
    BackendSession session, {
    int offset = 0,
    int limit = 50,
  }) async {
    const path = '/api/v1/hobbies/map/attractions';
    const headers = {'Cache-Control': 'no-store'};
    final query = <String, String>{'offset': '$offset', 'limit': '$limit'};
    void authorize() => _authorizeHobbies(session);

    final sent = await _send(
      'GET',
      path,
      session,
      query: query,
      headers: headers,
      authorize: authorize,
    );
    final response = await _retryNotificationReadAfter401(
      sent,
      'GET',
      path,
      session,
      query: query,
      headers: headers,
      authorize: authorize,
    );
    authorize();
    final decoded = _interpretNotificationJson(response, expectList: true);
    if (decoded is! List) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return decoded
        .whereType<Map<Object?, Object?>>()
        .map((e) => e.map((k, v) => MapEntry(k.toString(), v)))
        .toList(growable: false);
  }

  /// Submits a verified Map contribution (`POST /api/v1/hobbies/map/contributions`).
  Future<Map<String, Object?>> submitHobbiesMapContribution(
    BackendSession session, {
    required String attractionId,
    required String captureSessionId,
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    required DateTime capturedAtUtc,
    String? privatePhotoStorageObjectKey,
    String? description,
  }) async {
    _validateNotificationId(attractionId);
    _validateNotificationId(captureSessionId);
    const path = '/api/v1/hobbies/map/contributions';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);

    final sent = await _send(
      'POST',
      path,
      session,
      body: <String, Object?>{
        'attractionId': attractionId,
        'captureSessionId': captureSessionId,
        'latitude': latitude,
        'longitude': longitude,
        'accuracyMeters': accuracyMeters,
        'capturedAtUtc': capturedAtUtc.toUtc().toIso8601String(),
        'privatePhotoStorageObjectKey': privatePhotoStorageObjectKey,
        'description': description,
      },
      headers: headers,
      authorize: authorize,
    );
    authorize();
    final dto = _interpret(path, sent.response, isMeEndpoint: false);
    final id = dto['contributionId'];
    if (sent.response.statusCode != 200 ||
        !const {'Created', 'ExistingAuthorized'}.contains(dto['outcome']) ||
        id is! String ||
        !_socialProfileId.hasMatch(id) ||
        id == '00000000-0000-0000-0000-000000000000') {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return dto;
  }

  /// Reads owner moderation status for a Map contribution
  /// (`GET /api/v1/hobbies/map/contributions/{contributionId}`).
  Future<Map<String, Object?>> getHobbiesMapContributionStatus(
    BackendSession session,
    String contributionId,
  ) async {
    _validateNotificationId(contributionId);
    final path = '/api/v1/hobbies/map/contributions/$contributionId';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);

    return _sendAndInterpret(
      'GET',
      path,
      session,
      isMeEndpoint: false,
      headers: headers,
      authorize: authorize,
    );
  }

  /// Reads Hobbies Flight Points balance (`GET /api/v1/hobbies/flight-points/balance`).
  Future<Map<String, Object?>> getHobbiesFlightPointsBalance(
    BackendSession session,
  ) async {
    const path = '/api/v1/hobbies/flight-points/balance';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);

    return _sendAndInterpret(
      'GET',
      path,
      session,
      isMeEndpoint: false,
      headers: headers,
      authorize: authorize,
    );
  }

  /// Reads Hobbies Flight Points ledger history (`GET /api/v1/hobbies/flight-points/history`).
  Future<Map<String, Object?>> getHobbiesFlightPointsHistory(
    BackendSession session, {
    int offset = 0,
    int limit = 20,
  }) async {
    const path = '/api/v1/hobbies/flight-points/history';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);

    return _sendAndInterpret(
      'GET',
      path,
      session,
      isMeEndpoint: false,
      query: <String, String>{'offset': '$offset', 'limit': '$limit'},
      headers: headers,
      authorize: authorize,
    );
  }

  /// Claims Flight Points for an approved Map contribution
  /// (`POST /api/v1/hobbies/flight-points/contributions/{contributionId}/claim`).
  Future<Map<String, Object?>> claimHobbiesFlightPoints(
    BackendSession session,
    String contributionId, {
    required String attractionId,
  }) async {
    _validateNotificationId(contributionId);
    _validateNotificationId(attractionId);
    final path =
        '/api/v1/hobbies/flight-points/contributions/$contributionId/claim';
    const headers = {'Cache-Control': 'no-store'};
    void authorize() => _authorizeHobbies(session);

    return _sendAndInterpret(
      'POST',
      path,
      session,
      isMeEndpoint: false,
      body: <String, Object?>{'attractionId': attractionId},
      headers: headers,
      authorize: authorize,
    );
  }

  /// Reads account privacy settings (`GET /api/v1/account/privacy`).
  Future<Map<String, Object?>> getAccountPrivacySettings(
    BackendSession session,
  ) async {
    const path = '/api/v1/account/privacy';
    const headers = {'Cache-Control': 'no-store'};
    return _sendAndInterpret(
      'GET',
      path,
      session,
      isMeEndpoint: false,
      headers: headers,
      authorize: () {
        if (_session.backendSession != session) {
          throw const HandoffFailure(HandoffIssue.forbidden);
        }
      },
    );
  }

  /// Updates account privacy settings (`PUT /api/v1/account/privacy`).
  Future<Map<String, Object?>> updateAccountPrivacySettings(
    BackendSession session, {
    required String profileDiscoverability,
    required bool ghostModeEnabled,
    required String directMessagingPolicy,
    required bool allowFriendRequests,
    required bool showActiveModule,
  }) async {
    const path = '/api/v1/account/privacy';
    const headers = {'Cache-Control': 'no-store'};
    return _sendAndInterpret(
      'PUT',
      path,
      session,
      isMeEndpoint: false,
      body: <String, Object?>{
        'profileDiscoverability': profileDiscoverability,
        'ghostModeEnabled': ghostModeEnabled,
        'directMessagingPolicy': directMessagingPolicy,
        'allowFriendRequests': allowFriendRequests,
        'showActiveModule': showActiveModule,
      },
      headers: headers,
      authorize: () {
        if (_session.backendSession != session) {
          throw const HandoffFailure(HandoffIssue.forbidden);
        }
      },
    );
  }

  /// Reads account owner lifecycle state (`GET /api/v1/account/lifecycle`).
  Future<Map<String, Object?>> getAccountLifecycle(
    BackendSession session,
  ) async {
    const path = '/api/v1/account/lifecycle';
    const headers = {'Cache-Control': 'no-store'};
    return _sendAndInterpret(
      'GET',
      path,
      session,
      isMeEndpoint: false,
      headers: headers,
      authorize: () {
        if (_session.backendSession != session) {
          throw const HandoffFailure(HandoffIssue.forbidden);
        }
      },
    );
  }

  /// Transitions account owner lifecycle state
  /// (`POST /api/v1/account/lifecycle/{deactivate|delete|reactivate}`).
  Future<Map<String, Object?>> transitionAccountLifecycle(
    BackendSession session, {
    required String operation,
    required String requestKey,
    required int expectedRevision,
    bool confirmDeletion = false,
  }) async {
    if (!const {'deactivate', 'delete', 'reactivate'}.contains(operation)) {
      throw ArgumentError.value(operation, 'operation');
    }
    _validateNotificationId(requestKey);
    final path = '/api/v1/account/lifecycle/$operation';
    const headers = {'Cache-Control': 'no-store'};
    return _sendAndInterpret(
      'POST',
      path,
      session,
      isMeEndpoint: false,
      body: <String, Object?>{
        'requestKey': requestKey,
        'expectedRevision': expectedRevision,
        'confirmDeletion': confirmDeletion,
      },
      headers: headers,
      authorize: () {
        if (_session.backendSession != session) {
          throw const HandoffFailure(HandoffIssue.forbidden);
        }
      },
    );
  }

  /// Reads account language preference (`GET /api/v1/account/preferences/language`).
  Future<Map<String, Object?>> getAccountLanguagePreference(
    BackendSession session,
  ) async {
    const path = '/api/v1/account/preferences/language';
    const headers = {'Cache-Control': 'no-store'};
    return _sendAndInterpret(
      'GET',
      path,
      session,
      isMeEndpoint: false,
      headers: headers,
      authorize: () {
        if (_session.backendSession != session) {
          throw const HandoffFailure(HandoffIssue.forbidden);
        }
      },
    );
  }

  /// Updates account language preference (`PATCH /api/v1/account/preferences/language`).
  Future<Map<String, Object?>> updateAccountLanguagePreference(
    BackendSession session, {
    required String language,
    required String mode,
  }) async {
    const path = '/api/v1/account/preferences/language';
    const headers = {'Cache-Control': 'no-store'};
    return _sendAndInterpret(
      'PATCH',
      path,
      session,
      isMeEndpoint: false,
      body: <String, Object?>{'language': language, 'mode': mode},
      headers: headers,
      authorize: () {
        if (_session.backendSession != session) {
          throw const HandoffFailure(HandoffIssue.forbidden);
        }
      },
    );
  }

  /// Active server catalogue. Category/icon keys never authorize a purchase.
  Future<List<Map<String, Object?>>> getVirtualGiftCatalog(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    final sent = await _send(
      'GET',
      '/api/v1/economy/gifts/catalog',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: true);
    if (raw is! List) throw const HandoffFailure(HandoffIssue.invalidResponse);
    final ids = <String>{};
    final result = <Map<String, Object?>>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic> ||
          item['giftId'] is! String ||
          (item['giftId'] as String).isEmpty ||
          !ids.add(item['giftId'] as String) ||
          item['name'] is! String ||
          item['description'] is! String ||
          item['coinCost'] is! int ||
          (item['coinCost'] as int) < 1 ||
          item['category'] is! String ||
          item['iconKey'] is! String ||
          item['isActive'] is! bool) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      result.add(Map<String, Object?>.unmodifiable(item));
    }
    return List.unmodifiable(result);
  }

  /// Phase04 settlement. Price is resolved by the backend; amount is never sent.
  /// The caller retains requestKey for explicit same-content reconciliation/retry.
  Future<Map<String, Object?>> sendVirtualGift(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String recipientProfile,
    required String product,
    required String requestKey,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(recipientProfile);
    _validateNotificationId(requestKey);
    if (product.trim().isEmpty || product != product.trim()) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'POST',
      '/api/v1/economy/modules/' + module.value + '/gifts',
      session,
      body: {
        'recipientProfile': recipientProfile,
        'requestKey': requestKey,
        'product': product,
      },
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final media = sent.response.headers['content-type'];
    final problem = _object(sent.response.data);
    if (sent.response.statusCode == 409 &&
        media?.length == 1 &&
        media!.single.split(';').first.trim().toLowerCase() ==
            'application/problem+json' &&
        problem?['status'] == 409 &&
        problem?['title'] == 'Insufficient coin balance') {
      throw const InsufficientGiftBalanceFailure();
    }
    final raw = _interpretNotificationJson(sent.response, expectList: false);
    if (raw is! Map<String, Object?> ||
        raw['id'] is! String ||
        raw['module'] != module.value ||
        raw['kind'] != 'Gift' ||
        raw['coins'] is! int ||
        (raw['coins'] as int) < 1 ||
        !const {
          'pending',
          'delivering',
          'delivered',
          'retryable_failure',
          'reconciliation_required',
        }.contains(raw['deliveryState']) ||
        raw['acceptedAt'] is! String ||
        DateTime.tryParse(raw['acceptedAt'] as String)?.isUtc != true) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    _validateNotificationId(raw['id'] as String);
    return Map.unmodifiable(raw);
  }

  /// Read-only correspondence for a confirmed sent gift in recent module history.
  /// Absence from this bounded page never resolves an uncertain settlement.
  Future<String?> readSentGiftDeliveryState(
    BackendSession session, {
    required NotificationModuleWireValue module,
    required String transactionId,
    required String recipientProfile,
    required int coins,
    required VoidCallback authorizeAccess,
  }) async {
    void authorize() =>
        _authorizeModuleScope(session, module.value, authorizeAccess);
    authorize();
    _validateNotificationId(transactionId);
    _validateNotificationId(recipientProfile);
    if (coins < 1) throw const HandoffFailure(HandoffIssue.badRequest);
    final sent = await _send(
      'GET',
      '/api/v1/economy/modules/${module.value}/transactions',
      session,
      query: const {'limit': '100', 'offset': '0'},
      headers: const {'Cache-Control': 'no-store'},
      authorize: authorize,
    );
    authorize();
    final raw = _interpretNotificationJson(sent.response, expectList: true);
    if (raw is! List || raw.length > 100) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final ids = <String>{};
    String? state;
    for (final row in raw) {
      if (row is! Map<String, dynamic> ||
          row['id'] is! String ||
          !ids.add(row['id'] as String)) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      _validateNotificationId(row['id'] as String);
      if (row['id'] != transactionId) continue;
      if (row['module'] != module.value ||
          row['kind'] != 'Gift' ||
          row['sent'] != true ||
          row['recipientProfile'] != recipientProfile ||
          row['coins'] != coins ||
          row['at'] is! String ||
          DateTime.tryParse(row['at'] as String)?.isUtc != true ||
          !const {
            'pending',
            'delivering',
            'delivered',
            'retryable_failure',
            'reconciliation_required',
          }.contains(row['deliveryState'])) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      state = row['deliveryState'] as String;
    }
    return state;
  }

  /// Reads the caller's coin wallet balance (`GET /api/v1/economy/wallet`).
  Future<Map<String, Object?>> getEconomyWallet(BackendSession session) async {
    return _sendAndInterpret(
      'GET',
      '/api/v1/economy/wallet',
      session,
      isMeEndpoint: false,
      headers: const {'Cache-Control': 'no-store'},
      authorize: () {
        if (_session.backendSession != session) {
          throw const HandoffFailure(HandoffIssue.forbidden);
        }
      },
    );
  }

  /// Reads the caller's coin wallet transaction history (`GET /api/v1/economy/wallet/history`).
  Future<List<Map<String, Object?>>> getEconomyWalletHistory(
    BackendSession session, {
    int limit = 20,
    int offset = 0,
  }) async {
    final sent = await _send(
      'GET',
      '/api/v1/economy/wallet/history',
      session,
      query: <String, String>{'limit': '$limit', 'offset': '$offset'},
      headers: const {'Cache-Control': 'no-store'},
      authorize: () {
        if (_session.backendSession != session) {
          throw const HandoffFailure(HandoffIssue.forbidden);
        }
      },
    );
    final decoded = _interpretNotificationJson(sent.response, expectList: true);
    if (decoded is! List)
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    return decoded
        .whereType<Map<String, dynamic>>()
        .map((e) => Map<String, Object?>.unmodifiable(e))
        .toList(growable: false);
  }

  /// Reads the caller's active Premium membership coverage (`GET /api/v1/economy/premium`).
  Future<List<Map<String, Object?>>> getEconomyPremiumCoverage(
    BackendSession session,
  ) async {
    final sent = await _send(
      'GET',
      '/api/v1/economy/premium',
      session,
      headers: const {'Cache-Control': 'no-store'},
      authorize: () {
        if (_session.backendSession != session) {
          throw const HandoffFailure(HandoffIssue.forbidden);
        }
      },
    );
    final decoded = _interpretNotificationJson(sent.response, expectList: true);
    if (decoded is! List)
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    return decoded
        .whereType<Map<String, dynamic>>()
        .map((e) => Map<String, Object?>.unmodifiable(e))
        .toList(growable: false);
  }

  void clearSession() => _refresh = null;

  void close() {
    _closed = true;
    clearSession();
    _dio.close(force: true);
  }
}

class _Dispatch {
  _Dispatch(this.session, {this.authorize});

  static const key = 'andril.backend.dispatch';
  final BackendSession session;
  final VoidCallback? authorize;
  BackendCredential? credential;
}

class _DispatchAdapter implements HttpClientAdapter {
  _DispatchAdapter(this._delegate, this._credentialFor);

  final HttpClientAdapter _delegate;
  final BackendCredential Function(BackendSession) _credentialFor;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    final dispatch = options.extra.remove(_Dispatch.key) as _Dispatch;
    dispatch.authorize?.call();
    final credential = _credentialFor(dispatch.session);
    dispatch.credential = credential;
    options.headers['Authorization'] = 'Bearer ' + credential.accessToken;
    return _delegate.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) => _delegate.close(force: force);
}
