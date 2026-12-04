import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import '../../domain/entities/personality_questionnaire.dart';

/// Categorized failure reasons for Personality Questionnaire operations.
enum QuestionnaireFailureType {
  /// Session missing or caller not authorized (401/403).
  unauthorized,

  /// Target endpoint is dormant or service currently unavailable (503/404).
  serviceUnavailable,

  /// Client-side invalid argument or bad request (400).
  badRequest,

  /// Network timeout or unexpected connectivity breakdown.
  networkError,

  /// Unknown or unexpected exception sanitized for caller consumption.
  unknown,
}

/// Typed result container representing either a successful data payload or a sanitized failure.
@immutable
class QuestionnaireResult<T> {
  final T? data;
  final String? errorMessage;
  final QuestionnaireFailureType? failureType;
  final bool isSuccess;

  const QuestionnaireResult.success(this.data)
      : errorMessage = null,
        failureType = null,
        isSuccess = true;

  const QuestionnaireResult.failure({
    required this.errorMessage,
    required this.failureType,
  })  : data = null,
        isSuccess = false;

  bool get isFailure => !isSuccess;
}

/// Authoritative repository abstraction for Personality Questionnaire operations.
abstract class IPersonalityQuestionnaireRepository {
  /// Fetches the authoritative active personality questionnaire definition (GET /api/v1/social/questionnaires/active).
  Future<QuestionnaireResult<PersonalityQuestionnaire>>
      getActiveQuestionnaire();

  /// Submits the caller's answers to the active questionnaire (POST /api/v1/social/questionnaires/responses).
  Future<QuestionnaireResult<bool>> submitAnswers(
    PersonalityAnswerDraft draft, {
    bool skip = false,
  });

  /// Retrieves the caller's saved active questionnaire answers (GET /api/v1/social/questionnaires/responses/me).
  Future<QuestionnaireResult<PersonalityAnswerDraft>> getSavedAnswers();
}

/// Implementation of [IPersonalityQuestionnaireRepository] adhering to M5 API readiness & Task 151:
/// - Connects to active endpoint: `GET /api/v1/social/questionnaires/active` via authenticated [AndrilApiClient].
/// - Fails closed if session or configuration is missing or invalid.
/// - Does not use any hard-coded fallback hosts.
/// - Uses the configured API origin and active session's approved authenticated transport.
/// - Redirects do not forward bearer credentials (followRedirects: false, maxRedirects: 0).
/// - Discards responses if session changes or invalidates during the request.
/// - Keeps request and response handling private, safe, and no-store (Cache-Control: no-store).
/// - Redacts credentials, tokens, and raw response bodies from logs and diagnostics.
class PersonalityQuestionnaireRepository
    implements IPersonalityQuestionnaireRepository {
  final SessionController _sessionController;
  final AndrilApiClient? _apiClient;
  final bool _ownsApiClient;
  final bool Function()? _isAuthorized;

  PersonalityQuestionnaireRepository({
    required SessionController sessionController,
    AndrilApiClient? apiClient,
    AppConfig? config,
    HttpClientAdapter? adapter,
    bool Function()? isAuthorized,
  })  : _isAuthorized = isAuthorized,
        _sessionController = sessionController,
        _apiClient =
            apiClient ?? _createApiClient(config, sessionController, adapter),
        _ownsApiClient = apiClient == null;

  static AndrilApiClient? _createApiClient(
    AppConfig? config,
    SessionController session,
    HttpClientAdapter? adapter,
  ) {
    if (config == null) return null;
    try {
      return AndrilApiClient(config, session, adapter: adapter);
    } catch (_) {
      return null;
    }
  }

  bool _current(BackendSession session) =>
      _sessionController.backendSession == session &&
      (_isAuthorized == null ||
          (_sessionController.activeModule == 'social' &&
              _sessionController.isModuleHomeAuthorized('social') &&
              _isAuthorized()));

  void _authorize(BackendSession session) {
    if (!_current(session)) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
  }

  bool get isCurrent {
    final session = _sessionController.backendSession;
    return session != null && _current(session);
  }

  static bool _validResponseId(Object? value) =>
      value is String &&
      RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
          .hasMatch(value) &&
      value != '00000000-0000-0000-0000-000000000000';

  @override
  Future<QuestionnaireResult<PersonalityQuestionnaire>>
      getActiveQuestionnaire() async {
    // 1. Verify caller session standing
    if (_sessionController.phase != SessionPhase.signedIn) {
      return const QuestionnaireResult.failure(
        errorMessage: 'Caller must be signed in to access questionnaire.',
        failureType: QuestionnaireFailureType.unauthorized,
      );
    }

    final session = _sessionController.backendSession;
    if (session == null) {
      return const QuestionnaireResult.failure(
        errorMessage: 'Active backend session unavailable.',
        failureType: QuestionnaireFailureType.unauthorized,
      );
    }

    // 2. Verify API client configuration (fails closed if missing or invalid)
    final client = _apiClient;
    if (client == null) {
      return const QuestionnaireResult.failure(
        errorMessage:
            'Questionnaire API client is not configured or origin is invalid.',
        failureType: QuestionnaireFailureType.serviceUnavailable,
      );
    }

    try {
      final json = await client.requestSocial(
        SocialEndpoint.activeQuestionnaire,
        session,
        authorizeAccess: () => _authorize(session),
      );

      // 3. Verify session did not change or invalidate during the request
      if (!_current(session)) {
        return const QuestionnaireResult.failure(
          errorMessage: 'Session changed during questionnaire request.',
          failureType: QuestionnaireFailureType.unauthorized,
        );
      }

      // 4. Decode payload into domain entity
      try {
        final questionnaire = PersonalityQuestionnaire.fromJson(json);
        return QuestionnaireResult.success(questionnaire);
      } catch (_) {
        return const QuestionnaireResult.failure(
          errorMessage: 'Malformed questionnaire definition format.',
          failureType: QuestionnaireFailureType.unknown,
        );
      }
    } on HandoffFailure catch (failure) {
      // Session change during dispatch
      if (!_current(session)) {
        return const QuestionnaireResult.failure(
          errorMessage: 'Session changed during questionnaire request.',
          failureType: QuestionnaireFailureType.unauthorized,
        );
      }
      return _mapHandoffFailure<PersonalityQuestionnaire>(failure);
    } catch (_) {
      return const QuestionnaireResult.failure(
        errorMessage:
            'An unexpected error occurred while loading questionnaire.',
        failureType: QuestionnaireFailureType.unknown,
      );
    }
  }

  @override
  Future<QuestionnaireResult<bool>> submitAnswers(
    PersonalityAnswerDraft draft, {
    bool skip = false,
  }) async {
    // 1. Verify caller session standing
    if (_sessionController.phase != SessionPhase.signedIn) {
      return const QuestionnaireResult.failure(
        errorMessage: 'Caller must be signed in to submit questionnaire answers.',
        failureType: QuestionnaireFailureType.unauthorized,
      );
    }

    final session = _sessionController.backendSession;
    if (session == null) {
      return const QuestionnaireResult.failure(
        errorMessage: 'Active backend session unavailable.',
        failureType: QuestionnaireFailureType.unauthorized,
      );
    }

    // 2. Verify API client configuration (fails closed if missing or invalid)
    final client = _apiClient;
    if (client == null) {
      return const QuestionnaireResult.failure(
        errorMessage:
            'Questionnaire API client is not configured or origin is invalid.',
        failureType: QuestionnaireFailureType.serviceUnavailable,
      );
    }

    final payload = <String, Object?>{
      'version': draft.questionnaireVersion,
      'skip': skip,
      'answers': (skip ? const <String, String>{} : draft.answers).entries
          .map((e) => <String, String>{
                'questionId': e.key,
                'optionId': e.value,
              })
          .toList(),
    };

    try {
      final result = await client.requestSocial(
        SocialEndpoint.submitQuestionnaireResponse,
        session,
        body: payload,
        authorizeAccess: () => _authorize(session),
      );

      // 3. Verify session continuity
      if (!_current(session)) {
        return const QuestionnaireResult.failure(
          errorMessage: 'Session changed during questionnaire submission.',
          failureType: QuestionnaireFailureType.unauthorized,
        );
      }

      if (!_validResponseId(result['responseId']) ||
          result['status'] != (skip ? 'Skipped' : 'Completed')) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      return const QuestionnaireResult.success(true);
    } on HandoffFailure catch (failure) {
      if (!_current(session)) {
        return const QuestionnaireResult.failure(
          errorMessage: 'Session changed during questionnaire submission.',
          failureType: QuestionnaireFailureType.unauthorized,
        );
      }
      return _mapHandoffFailure<bool>(failure);
    } catch (_) {
      return const QuestionnaireResult.failure(
        errorMessage:
            'An unexpected error occurred while submitting questionnaire answers.',
        failureType: QuestionnaireFailureType.unknown,
      );
    }
  }

  @override
  Future<QuestionnaireResult<PersonalityAnswerDraft>> getSavedAnswers() async {
    // 1. Verify caller session standing
    if (_sessionController.phase != SessionPhase.signedIn) {
      return const QuestionnaireResult.failure(
        errorMessage: 'Caller must be signed in to retrieve saved answers.',
        failureType: QuestionnaireFailureType.unauthorized,
      );
    }

    final session = _sessionController.backendSession;
    if (session == null) {
      return const QuestionnaireResult.failure(
        errorMessage: 'Active backend session unavailable.',
        failureType: QuestionnaireFailureType.unauthorized,
      );
    }

    // 2. Verify API client configuration
    final client = _apiClient;
    if (client == null) {
      return const QuestionnaireResult.failure(
        errorMessage:
            'Questionnaire API client is not configured or origin is invalid.',
        failureType: QuestionnaireFailureType.serviceUnavailable,
      );
    }

    try {
      final json = await client.requestSocial(
        SocialEndpoint.myQuestionnaireResponse,
        session,
        authorizeAccess: () => _authorize(session),
      );

      // 3. Verify session continuity
      if (!_current(session)) {
        return const QuestionnaireResult.failure(
          errorMessage: 'Session changed during saved answers retrieval.',
          failureType: QuestionnaireFailureType.unauthorized,
        );
      }

      // 4. Decode payload
      try {
        final version = json['version'];
        final rawAnswers = json['answers'];
        final status = json['status'];
        final created = json['createdAtUtc'];
        if (!_validResponseId(json['responseId']) ||
            version is! String || version.trim().isEmpty ||
            rawAnswers is! List ||
            (status != 'Completed' && status != 'Skipped') ||
            created is! String ||
            DateTime.tryParse(created)?.isUtc != true ||
            (status == 'Skipped' && rawAnswers.isNotEmpty)) {
          throw const FormatException('Invalid current response.');
        }
        final answers = <String, String>{};
        for (final item in rawAnswers) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Invalid answer.');
          }
          final qId = item['questionId'];
          final optId = item['optionId'];
          if (qId is! String || qId.trim().isEmpty ||
              optId is! String || optId.trim().isEmpty ||
              answers.containsKey(qId)) {
            throw const FormatException('Invalid answer.');
          }
          answers[qId] = optId;
        }
        return QuestionnaireResult.success(PersonalityAnswerDraft(
          questionnaireVersion: version,
          answers: answers,
          recordedStatus: status as String,
        ));
      } catch (_) {
        return const QuestionnaireResult.failure(
          errorMessage: 'Malformed saved questionnaire answers format.',
          failureType: QuestionnaireFailureType.unknown,
        );
      }
    } on HandoffFailure catch (failure) {
      if (!_current(session)) {
        return const QuestionnaireResult.failure(
          errorMessage: 'Session changed during saved answers retrieval.',
          failureType: QuestionnaireFailureType.unauthorized,
        );
      }
      return _mapHandoffFailure<PersonalityAnswerDraft>(failure);
    } catch (_) {
      return const QuestionnaireResult.failure(
        errorMessage:
            'An unexpected error occurred while loading saved questionnaire answers.',
        failureType: QuestionnaireFailureType.unknown,
      );
    }
  }

  QuestionnaireResult<T> _mapHandoffFailure<T>(
      HandoffFailure failure) {
    switch (failure.issue) {
      case HandoffIssue.reauthenticationRequired:
      case HandoffIssue.forbidden:
      case HandoffIssue.verificationRequired:
      case HandoffIssue.sessionChanged:
        return const QuestionnaireResult.failure(
          errorMessage: 'Access denied to personality questionnaire.',
          failureType: QuestionnaireFailureType.unauthorized,
        );
      case HandoffIssue.unavailable:
      case HandoffIssue.rateLimited:
      case HandoffIssue.accountNotInitialized:
        return const QuestionnaireResult.failure(
          errorMessage:
              'Personality questionnaire service is currently unavailable.',
          failureType: QuestionnaireFailureType.serviceUnavailable,
        );
      case HandoffIssue.invalidResponse:
        return const QuestionnaireResult.failure(
          errorMessage: 'Malformed questionnaire definition format.',
          failureType: QuestionnaireFailureType.unknown,
        );
      case HandoffIssue.badRequest:
        return const QuestionnaireResult.failure(
          errorMessage: 'Invalid questionnaire request.',
          failureType: QuestionnaireFailureType.badRequest,
        );
      case HandoffIssue.conflict:
        return const QuestionnaireResult.failure(
          errorMessage: 'Conflict encountered during questionnaire request.',
          failureType: QuestionnaireFailureType.unknown,
        );
    }
  }

  /// Closes owned resources if this repository created its own API client.
  void dispose() {
    if (_ownsApiClient) {
      _apiClient?.close();
    }
  }
}
