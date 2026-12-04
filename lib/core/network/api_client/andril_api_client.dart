import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../constants/app_config.dart';
import '../../security/session/session_controller.dart';
import 'backend_tls_adapter_stub.dart'
    if (dart.library.io) 'backend_tls_adapter_io.dart' as backend_tls;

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
  sessionRevokePost('POST', '/api/v1/account/sessions/revoke');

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

enum ClassroomOperation {
  discover,
  details,
  participation,
  requestJoin,
  cancelJoin,
  admissions,
  decideAdmission
}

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

class AndrilApiClient {
  AndrilApiClient(AppConfig config, this._session, {HttpClientAdapter? adapter})
      : _origin = _validateOrigin(config.apiBaseUrl),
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
        RegExp(r'^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$')
                .stringMatch(credential.accessToken) !=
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
  }) =>
      _sendAndInterpret(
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
  }) =>
      _sendAndInterpret(
        endpoint.method,
        endpoint.path,
        session,
        isMeEndpoint: false,
        body: body,
      );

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
      r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}
  /// Never replay writes after authentication failure.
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
        minAge < 18 || maxAge > 99 || maxAge < minAge ||
        minDistanceKm < 0 || maxDistanceKm > 999 ||
        maxDistanceKm < minDistanceKm ||
        languages.any((value) => value.trim().isEmpty) ||
        connectionGoals.any((value) => value.trim().isEmpty)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'PUT', '/api/v1/social/matching/preferences', session,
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

  static const socialDisclosurePolicy = 'AND-M5-LEAD-RECEIVED-LIKES-20261129-01';
  static const socialDisclosureNotice =
      'Your new positive likes can be visible to their recipients when you explicitly authorize disclosure.';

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
      'POST', '/api/v1/social/relationships/disclosure-acknowledgements', session,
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
        (isRead || isPositive != true ||
            !_socialProfileId.hasMatch(disclosureAcknowledgementId) ||
            disclosureAcknowledgementId == '00000000-0000-0000-0000-000000000000')) {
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
            sent, method, path, session,
            query: query, headers: headers, authorize: authorize)
        : sent.response;
    authorize();
    return _interpretNotificationJson(response, expectList: isRead);
  }

  static final _socialProfileId = RegExp(
    r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
  );

  /// Current Dating relationship evidence or explicit match revocation.
  /// Only the read is eligible for automatic credential-refresh replay.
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
            sent, method, path, session,
            headers: headers, authorize: authorize);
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
        (cursor != null &&
            !RegExp(r'^[A-Za-z0-9_-]{34}$').hasMatch(cursor))) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final operation = receivedLikes
        ? 'received-likes'
        : mutualConnections ? 'mutual-connections' : 'sent-likes';
    final path = '/api/v1/social/relationships/$operation';
    final query = {
      'limit': '$limit',
      if (cursor != null) 'cursor': cursor,
    };
    const headers = {'Cache-Control': 'no-store'};
    final sent = await _send(
      'GET', path, session,
      query: query, headers: headers, authorize: authorize,
    );
    final response = await _retryNotificationReadAfter401(
      sent, 'GET', path, session,
      query: query, headers: headers, authorize: authorize,
    );
    authorize();
    final result = _interpretNotificationJson(response, expectList: false);
    if (result is! Map<String, Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return result;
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
    final sent = await _send(method, path, session,
        body: body,
        query: method == 'GET' ? query : null,
        authorize: authorize,
        headers: const {'Cache-Control': 'no-store'});
    final response = method == 'GET'
        ? await _retryNotificationReadAfter401(sent, method, path, session,
            query: query,
            authorize: authorize,
            headers: const {'Cache-Control': 'no-store'})
        : sent.response;
    authorize();
    if (response.statusCode == 409) {
      throw const HandoffFailure(HandoffIssue.conflict, statusCode: 409);
    }
    return _interpretNotificationJson(response, expectList: list);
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
        ))
            .response;
      }
    }
    _credential(session);
    authorize?.call();
    return response;
  }

  Object? _interpretNotificationJson(
    Response<String> response, {
    required bool expectList,
  }) {
    final status = response.statusCode;
    if (status == 204) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    if (status == 200) {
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
  }) =>
      _sendAndInterpret(
        endpoint.method,
        endpoint.path,
        session,
        isMeEndpoint: false,
        body: body,
        headers: headers,
      );

  /// Bounded ordinary Learning people search. Query data is URI encoded by Uri.
  Future<Map<String, Object?>> requestLearningPeople(
    String query,
    int limit,
    BackendSession session,
  ) {
    if (query.trim().isEmpty || query.length > 500 || limit < 1 || limit > 100) {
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
    final goal =
        RegExp('^/api/v1/learning/setup/goals/($id)\$').firstMatch(path);
    final review =
        RegExp('^/api/v1/learning/cv-imports/($id)/confirm\$').firstMatch(path);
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
    if (RegExp('^/api/learning/cvs/$id/(template|contact-consent)\$')
        .hasMatch(path)) return method == 'PUT';
    if (RegExp(
      '^/api/learning/cvs/$id/sections/(PersonalInformation|ProfessionalSummary|Education|WorkExperience|Skills|Projects|CertificationsAndAchievements)/structured\$',
    ).hasMatch(path)) return method == 'POST';
    if (RegExp('^/api/learning/portfolios/$id/(template|project-order)\$')
        .hasMatch(path)) return method == 'PUT';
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
    final path =
        through == null ? '/api/learning/diary/$date' : '/api/learning/diary';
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
  }) async {
    final initial = await _send(
      method,
      path,
      session,
      body: body,
      headers: headers,
      query: query,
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
        ))
            .response;
      }
    }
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
      String? data;
      if (body != null) {
        data = jsonEncode(body);
        requestHeaders['Content-Type'] = 'application/json';
      }
      response = await _dio.requestUri<String>(
        _origin.replace(path: path, queryParameters: query),
        data: data,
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
,
    );
    if (ids.any((id) =>
            !uuid.hasMatch(id) ||
            id == '00000000-0000-0000-0000-000000000000') ||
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

  /// Full replacement of caller-owned matching preferences; no GET contract.
  /// Never replay writes after authentication failure.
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
        minAge < 18 || maxAge > 99 || maxAge < minAge ||
        minDistanceKm < 0 || maxDistanceKm > 999 ||
        maxDistanceKm < minDistanceKm ||
        languages.any((value) => value.trim().isEmpty) ||
        connectionGoals.any((value) => value.trim().isEmpty)) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final sent = await _send(
      'PUT', '/api/v1/social/matching/preferences', session,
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

  static const socialDisclosurePolicy = 'AND-M5-LEAD-RECEIVED-LIKES-20261129-01';
  static const socialDisclosureNotice =
      'Your new positive likes can be visible to their recipients when you explicitly authorize disclosure.';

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
      'POST', '/api/v1/social/relationships/disclosure-acknowledgements', session,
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
        (isRead || isPositive != true ||
            !_socialProfileId.hasMatch(disclosureAcknowledgementId) ||
            disclosureAcknowledgementId == '00000000-0000-0000-0000-000000000000')) {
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
            sent, method, path, session,
            query: query, headers: headers, authorize: authorize)
        : sent.response;
    authorize();
    return _interpretNotificationJson(response, expectList: isRead);
  }

  static final _socialProfileId = RegExp(
    r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
  );

  /// Current Dating relationship evidence or explicit match revocation.
  /// Only the read is eligible for automatic credential-refresh replay.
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
            sent, method, path, session,
            headers: headers, authorize: authorize);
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
        (cursor != null &&
            !RegExp(r'^[A-Za-z0-9_-]{34}$').hasMatch(cursor))) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final operation = receivedLikes
        ? 'received-likes'
        : mutualConnections ? 'mutual-connections' : 'sent-likes';
    final path = '/api/v1/social/relationships/$operation';
    final query = {
      'limit': '$limit',
      if (cursor != null) 'cursor': cursor,
    };
    const headers = {'Cache-Control': 'no-store'};
    final sent = await _send(
      'GET', path, session,
      query: query, headers: headers, authorize: authorize,
    );
    final response = await _retryNotificationReadAfter401(
      sent, 'GET', path, session,
      query: query, headers: headers, authorize: authorize,
    );
    authorize();
    final result = _interpretNotificationJson(response, expectList: false);
    if (result is! Map<String, Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return result;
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
    final sent = await _send(method, path, session,
        body: body,
        query: method == 'GET' ? query : null,
        authorize: authorize,
        headers: const {'Cache-Control': 'no-store'});
    final response = method == 'GET'
        ? await _retryNotificationReadAfter401(sent, method, path, session,
            query: query,
            authorize: authorize,
            headers: const {'Cache-Control': 'no-store'})
        : sent.response;
    authorize();
    if (response.statusCode == 409) {
      throw const HandoffFailure(HandoffIssue.conflict, statusCode: 409);
    }
    return _interpretNotificationJson(response, expectList: list);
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
        ))
            .response;
      }
    }
    _credential(session);
    authorize?.call();
    return response;
  }

  Object? _interpretNotificationJson(
    Response<String> response, {
    required bool expectList,
  }) {
    final status = response.statusCode;
    if (status == 204) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    if (status == 200) {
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
  }) =>
      _sendAndInterpret(
        endpoint.method,
        endpoint.path,
        session,
        isMeEndpoint: false,
        body: body,
        headers: headers,
      );

  /// Bounded ordinary Learning people search. Query data is URI encoded by Uri.
  Future<Map<String, Object?>> requestLearningPeople(
    String query,
    int limit,
    BackendSession session,
  ) {
    if (query.trim().isEmpty || query.length > 500 || limit < 1 || limit > 100) {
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
    final goal =
        RegExp('^/api/v1/learning/setup/goals/($id)\$').firstMatch(path);
    final review =
        RegExp('^/api/v1/learning/cv-imports/($id)/confirm\$').firstMatch(path);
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
    if (RegExp('^/api/learning/cvs/$id/(template|contact-consent)\$')
        .hasMatch(path)) return method == 'PUT';
    if (RegExp(
      '^/api/learning/cvs/$id/sections/(PersonalInformation|ProfessionalSummary|Education|WorkExperience|Skills|Projects|CertificationsAndAchievements)/structured\$',
    ).hasMatch(path)) return method == 'POST';
    if (RegExp('^/api/learning/portfolios/$id/(template|project-order)\$')
        .hasMatch(path)) return method == 'PUT';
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
    final path =
        through == null ? '/api/learning/diary/$date' : '/api/learning/diary';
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
  }) async {
    final initial = await _send(
      method,
      path,
      session,
      body: body,
      headers: headers,
      query: query,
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
        ))
            .response;
      }
    }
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
      String? data;
      if (body != null) {
        data = jsonEncode(body);
        requestHeaders['Content-Type'] = 'application/json';
      }
      response = await _dio.requestUri<String>(
        _origin.replace(path: path, queryParameters: query),
        data: data,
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
