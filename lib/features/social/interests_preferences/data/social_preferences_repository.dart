import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import '../domain/social_preferences_model.dart';

/// Categorized failure reasons for Social Preferences & Language operations.
enum SocialPreferencesFailureType {
  /// Session missing or caller not authorized (401/403).
  unauthorized,

  /// Target endpoint is dormant or service currently unavailable (503/404).
  serviceUnavailable,

  /// Client-side invalid argument or bad request (400).
  badRequest,

  /// Conflict or invariant violation (409).
  conflict,

  /// Network timeout or unexpected connectivity breakdown.
  networkError,

  /// Inflight session context switch or expiration.
  sessionExpired,

  /// Unknown or unexpected exception sanitized for caller consumption.
  unknown,
}

/// Typed result container representing either a successful data payload or a sanitized failure.
@immutable
class SocialPreferencesResult<T> {
  final T? data;
  final String? errorMessage;
  final SocialPreferencesFailureType? failureType;
  final bool isSuccess;

  const SocialPreferencesResult.success(this.data)
      : errorMessage = null,
        failureType = null,
        isSuccess = true;

  const SocialPreferencesResult.failure({
    required this.errorMessage,
    required this.failureType,
  })  : data = null,
        isSuccess = false;

  bool get isFailure => !isSuccess;
}

/// Authoritative repository abstraction for Social Interests, Preferences, and Languages.
abstract class ISocialPreferencesRepository {
  /// Reads authoritative owner matching preferences; account language is independent.
  Future<SocialPreferencesResult<SocialPreferencesModel>> getPreferences();

  /// Updates and persists user's Social preferences.
  Future<SocialPreferencesResult<SocialPreferencesModel>> updatePreferences(
      SocialPreferencesModel preferences);

  /// Retrieves the active account language preference from the authorized endpoint.
  Future<SocialPreferencesResult<String>> getAccountLanguage();

  /// Updates the active account language preference via PATCH.
  Future<SocialPreferencesResult<String>> updateAccountLanguage(String languageCode);
}

/// Implementation of [ISocialPreferencesRepository] adhering to M5 API readiness & Task 153:
/// - Connects to active endpoint: `GET` & `PATCH` `/api/v1/account/preferences/language`.
/// - Records explicit backend blocker: `/api/v1/social/preferences` endpoint is not registered in backend controller suite.
/// - Preserves defensive immutability and validates 18+ age range and non-empty interests.
/// - Reuses configured API origin and active session's approved authenticated transport.
/// - Fails closed if session or configuration is missing or invalid.
/// - Redirects do not forward bearer credentials (followRedirects: false, maxRedirects: 0).
/// - Discards responses if session changes or invalidates during the request.
/// - Redacts credentials, tokens, and raw response bodies from logs and diagnostics.
class SocialPreferencesRepository implements ISocialPreferencesRepository {
  final SessionController _sessionController;
  final AndrilApiClient? _apiClient;
  final Dio? _dio;
  final String? _boundSubject;
  SocialPreferencesModel _cachedPreferences;

  SocialPreferencesRepository({
    required SessionController sessionController,
    AndrilApiClient? apiClient,
    AppConfig? config,
    HttpClientAdapter? adapter,
    String? boundSubject,
    SocialPreferencesModel? initialPreferences,
  })  : _sessionController = sessionController,
        _apiClient = apiClient,
        _boundSubject = boundSubject ?? _extractSubject(sessionController),
        _cachedPreferences = initialPreferences ?? const SocialPreferencesModel.empty(),
        _dio = config != null ? _createDio(config, adapter) : null;

  static String? _extractSubject(SessionController session) {
    try {
      return session.subject;
    } catch (_) {
      return null;
    }
  }

  static Dio _createDio(AppConfig config, HttpClientAdapter? adapter) {
    final dio = Dio(
      BaseOptions(
        baseUrl: config.apiBaseUrl.toString(),
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        followRedirects: false,
        maxRedirects: 0,
        validateStatus: (status) => status != null && status >= 200 && status < 300,
        headers: {
          'Accept': 'application/json, application/problem+json',
        },
      ),
    );
    if (adapter != null) {
      dio.httpClientAdapter = adapter;
    }
    return dio;
  }

  @override
  Future<SocialPreferencesResult<String>> getAccountLanguage() async {
    // 1. Session standing check
    if (_sessionController.phase != SessionPhase.signedIn) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Caller is not authenticated.',
        failureType: SocialPreferencesFailureType.unauthorized,
      );
    }

    try {
      if (_boundSubject != null && _sessionController.subject != _boundSubject) {
        return const SocialPreferencesResult.failure(
          errorMessage: 'Account context mismatch detected.',
          failureType: SocialPreferencesFailureType.unauthorized,
        );
      }
    } catch (_) {}

    final session = _sessionController.backendSession;
    if (session == null) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Active backend session unavailable.',
        failureType: SocialPreferencesFailureType.unauthorized,
      );
    }

    final dio = _dio;
    if (dio == null) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Preferences API client is not configured.',
        failureType: SocialPreferencesFailureType.serviceUnavailable,
      );
    }

    final credential = _sessionController.credentialFor(session);
    if (credential == null) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Session credential unavailable.',
        failureType: SocialPreferencesFailureType.unauthorized,
      );
    }

    try {
      final response = await dio.get<Map<String, dynamic>>(
        '/api/v1/account/preferences/language',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${credential.accessToken}',
            'Cache-Control': 'no-store',
          },
        ),
      );

      // Session continuity check
      if (_sessionController.backendSession != session) {
        return const SocialPreferencesResult.failure(
          errorMessage: 'Session changed during language preference fetch.',
          failureType: SocialPreferencesFailureType.sessionExpired,
        );
      }

      final data = response.data;
      if (data == null) {
        return const SocialPreferencesResult.failure(
          errorMessage: 'Empty response returned from language preference service.',
          failureType: SocialPreferencesFailureType.unknown,
        );
      }

      final language = data['language'] as String? ?? 'en';
      return SocialPreferencesResult.success(language);
    } on DioException catch (dioErr) {
      if (_sessionController.backendSession != session) {
        return const SocialPreferencesResult.failure(
          errorMessage: 'Session changed during language preference fetch.',
          failureType: SocialPreferencesFailureType.sessionExpired,
        );
      }
      return _mapDioError(dioErr);
    } catch (_) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Failed to retrieve account language preference.',
        failureType: SocialPreferencesFailureType.unknown,
      );
    }
  }

  @override
  Future<SocialPreferencesResult<String>> updateAccountLanguage(String languageCode) async {
    // 1. Session standing check
    if (_sessionController.phase != SessionPhase.signedIn) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Caller is not authenticated.',
        failureType: SocialPreferencesFailureType.unauthorized,
      );
    }

    // Validate supported language codes
    final code = languageCode.trim().toLowerCase();
    if (code != 'en' && code != 'ta' && code != 'si') {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Language must be en, ta, or si.',
        failureType: SocialPreferencesFailureType.badRequest,
      );
    }

    final session = _sessionController.backendSession;
    if (session == null) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Active backend session unavailable.',
        failureType: SocialPreferencesFailureType.unauthorized,
      );
    }

    final dio = _dio;
    if (dio == null) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Preferences API client is not configured.',
        failureType: SocialPreferencesFailureType.serviceUnavailable,
      );
    }

    final credential = _sessionController.credentialFor(session);
    if (credential == null) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Session credential unavailable.',
        failureType: SocialPreferencesFailureType.unauthorized,
      );
    }

    try {
      final response = await dio.patch<Map<String, dynamic>>(
        '/api/v1/account/preferences/language',
        data: {
          'language': code,
          'mode': 'settings',
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer ${credential.accessToken}',
            'Content-Type': 'application/json',
            'Cache-Control': 'no-store',
          },
        ),
      );

      if (_sessionController.backendSession != session) {
        return const SocialPreferencesResult.failure(
          errorMessage: 'Session changed during language preference update.',
          failureType: SocialPreferencesFailureType.sessionExpired,
        );
      }

      final data = response.data;
      final savedLang = data?['language'] as String? ?? code;
      return SocialPreferencesResult.success(savedLang);
    } on DioException catch (dioErr) {
      if (_sessionController.backendSession != session) {
        return const SocialPreferencesResult.failure(
          errorMessage: 'Session changed during language preference update.',
          failureType: SocialPreferencesFailureType.sessionExpired,
        );
      }
      return _mapDioError(dioErr);
    } catch (_) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Failed to update account language preference.',
        failureType: SocialPreferencesFailureType.unknown,
      );
    }
  }

  @override
  Future<SocialPreferencesResult<SocialPreferencesModel>> getPreferences() async {
    // 1. Session standing check
    if (_sessionController.phase != SessionPhase.signedIn) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Caller is not authenticated.',
        failureType: SocialPreferencesFailureType.unauthorized,
      );
    }

    final api = _apiClient;
    final owner = _sessionController.backendSession;
    if (api == null || owner == null) {
      return const SocialPreferencesResult.failure(errorMessage: 'Saved Social preferences are unavailable.',
        failureType: SocialPreferencesFailureType.serviceUnavailable);
    }
    void authorize() {
      if (_sessionController.backendSession != owner || _sessionController.activeModule != 'social' ||
          !_sessionController.isModuleHomeAuthorized('social') ||
          (_boundSubject != null && _extractSubject(_sessionController) != _boundSubject)) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
    }
    try {
      authorize();
      final saved = await api.readSocialMatchingPreferences(owner, authorizeAccess: authorize);
      authorize();
      if (saved == null) return const SocialPreferencesResult.failure(
        errorMessage: 'Matching preferences have not been configured.', failureType: SocialPreferencesFailureType.serviceUnavailable);
      // Interests use their separate owner-scoped API; this readback represents matching settings only.
      final model = SocialPreferencesModel(selectedInterests: _cachedPreferences.selectedInterests,
        minAge: saved['minAge'] as int, maxAge: saved['maxAge'] as int,
        maxDistanceKm: saved['maxDistanceKm'] as int,
        languages: (saved['languages'] as List).cast<String>(),
        relationshipGoals: (saved['connectionGoals'] as List).cast<String>(),
        showMe: saved['showMe'] == 'All' ? 'Everyone' : saved['showMe'] as String);
      _cachedPreferences = model;
      return SocialPreferencesResult.success(model);
    } on HandoffFailure catch (_) {
      return const SocialPreferencesResult.failure(errorMessage: 'Saved Social preferences could not be loaded.',
        failureType: SocialPreferencesFailureType.serviceUnavailable);
    }
  }

  @override
  Future<SocialPreferencesResult<SocialPreferencesModel>> updatePreferences(
      SocialPreferencesModel preferences) async {
    // 1. Session standing check
    if (_sessionController.phase != SessionPhase.signedIn) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Caller is not authenticated.',
        failureType: SocialPreferencesFailureType.unauthorized,
      );
    }

    // 2. Validate client-side boundaries
    if (preferences.minAge < 18) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Minimum age must be 18 or older.',
        failureType: SocialPreferencesFailureType.badRequest,
      );
    }

    if (preferences.maxAge < preferences.minAge) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Maximum age must be greater than or equal to minimum age.',
        failureType: SocialPreferencesFailureType.badRequest,
      );
    }

    if (preferences.maxDistanceKm <= 0) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Maximum distance must be positive.',
        failureType: SocialPreferencesFailureType.badRequest,
      );
    }

    if (preferences.selectedInterests.isEmpty) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Please select at least one interest.',
        failureType: SocialPreferencesFailureType.badRequest,
      );
    }

    // Persist matching preferences when authenticated Social API client is available
    final apiClient = _apiClient;
    if (apiClient != null) {
      final session = _sessionController.backendSession;
      if (session == null ||
          _sessionController.activeModule != 'social' ||
          !_sessionController.isModuleHomeAuthorized('social')) {
        return const SocialPreferencesResult.failure(
          errorMessage: 'Caller is not authorized.',
          failureType: SocialPreferencesFailureType.unauthorized,
        );
      }
      final mappedShowMe = switch (preferences.showMe) {
        'Women' => 'Women',
        'Men' => 'Men',
        _ => 'All',
      };
      final languages = preferences.languages
          .where((l) => l.trim().isNotEmpty)
          .toList(growable: false);
      final goals = preferences.relationshipGoals
          .where((g) => g.trim().isNotEmpty)
          .toList(growable: false);
      try {
        await apiClient.patchSocialDiscoveryPreferences(
          session,
          showMe: mappedShowMe,
          minAge: preferences.minAge,
          maxAge: preferences.maxAge,
          maxDistanceKm: preferences.maxDistanceKm,
          languages: languages,
          connectionGoals: goals,
          authorizeAccess: () {
            if ((_boundSubject != null && _extractSubject(_sessionController) != _boundSubject) ||
                _sessionController.phase != SessionPhase.signedIn ||
                _sessionController.backendSession != session ||
                _sessionController.activeModule != 'social' ||
                !_sessionController.isModuleHomeAuthorized('social')) {
              throw const HandoffFailure(HandoffIssue.forbidden);
            }
          },
        );
      } on HandoffFailure catch (err) {
        return SocialPreferencesResult.failure(
          errorMessage: err.issue == HandoffIssue.forbidden ||
                  err.issue == HandoffIssue.reauthenticationRequired ||
                  err.issue == HandoffIssue.verificationRequired
              ? 'Caller is not authorized.'
              : 'Failed to persist Social matching preferences.',
          failureType: switch (err.issue) {
            HandoffIssue.reauthenticationRequired ||
            HandoffIssue.verificationRequired ||
            HandoffIssue.forbidden =>
              SocialPreferencesFailureType.unauthorized,
            HandoffIssue.badRequest => SocialPreferencesFailureType.badRequest,
            HandoffIssue.conflict => SocialPreferencesFailureType.conflict,
            HandoffIssue.unavailable =>
              SocialPreferencesFailureType.serviceUnavailable,
            _ => SocialPreferencesFailureType.unknown,
          },
        );
      }
    }

    if (apiClient == null) {
      return const SocialPreferencesResult.failure(errorMessage: 'Preferences service is unavailable.',
        failureType: SocialPreferencesFailureType.serviceUnavailable);
    }
    _cachedPreferences = preferences;
    final verified = await getPreferences();
    if (!verified.isSuccess || verified.data == null) return verified;
    final actual = verified.data!;
    if (actual.minAge != preferences.minAge || actual.maxAge != preferences.maxAge ||
        actual.maxDistanceKm != preferences.maxDistanceKm || actual.showMe != preferences.showMe ||
        !setEquals(actual.languages.toSet(), preferences.languages.toSet()) ||
        !setEquals(actual.relationshipGoals.toSet(), preferences.relationshipGoals.toSet())) {
      return const SocialPreferencesResult.failure(errorMessage: 'Preferences could not be verified as saved.',
        failureType: SocialPreferencesFailureType.conflict);
    }
    return verified;
  }

  SocialPreferencesResult<T> _mapDioError<T>(DioException err) {
    final status = err.response?.statusCode;
    if (status == 401 || status == 403) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Caller is not authorized.',
        failureType: SocialPreferencesFailureType.unauthorized,
      );
    }
    if (status == 400) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Invalid preferences request format.',
        failureType: SocialPreferencesFailureType.badRequest,
      );
    }
    if (status == 404 || status == 503) {
      return const SocialPreferencesResult.failure(
        errorMessage: 'Preferences service is currently unavailable.',
        failureType: SocialPreferencesFailureType.serviceUnavailable,
      );
    }
    return const SocialPreferencesResult.failure(
      errorMessage: 'Preferences operation failed due to a network or server error.',
      failureType: SocialPreferencesFailureType.networkError,
    );
  }

  void dispose() {
    _dio?.close();
  }
}
