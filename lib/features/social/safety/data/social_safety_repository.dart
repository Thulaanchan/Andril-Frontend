import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';

/// Categorized, sanitized failure types for Social safety operations.
enum SocialSafetyFailureType {
  unauthorized,
  forbidden,
  notFound,
  conflict,
  badRequest,
  serviceUnavailable,
  sessionExpired,
  duplicateInFlight,
  unknown,
}

/// Verified server receipt for a Social-scoped abuse report.
/// Contains only module-scoped identifiers; never exposes accountId or cross-module data.
@immutable
class SocialAbuseReportReceipt {
  final String reportId;
  final String reportedResourceId;
  final SocialReportedResourceType reportedResourceType;
  final String moduleScope;
  final DateTime submittedAtUtc;
  final String? reporterProfileId;

  const SocialAbuseReportReceipt({
    required this.reportId,
    required this.reportedResourceId,
    required this.reportedResourceType,
    required this.moduleScope,
    required this.submittedAtUtc,
    this.reporterProfileId,
  });
}

/// Discriminated result for Social safety operations.
@immutable
class SocialSafetyResult<T> {
  final T? data;
  final SocialSafetyFailureType? failureType;
  final String? errorMessage;
  final bool isSuccess;

  const SocialSafetyResult.success(this.data)
      : failureType = null,
        errorMessage = null,
        isSuccess = true;

  const SocialSafetyResult.failure({
    required this.failureType,
    required this.errorMessage,
  })  : data = null,
        isSuccess = false;

  bool get isFailure => !isSuccess;
}

/// Authoritative contract for M5 Social safety operations:
/// - Abuse report submission (`POST /api/v1/social/safety/reports`)
/// - Authorized report status retrieval (`GET /api/v1/social/safety/reports/{reportId}`)
/// - Directional block (`PUT /api/v1/social/safety/blocks/{targetProfileId}`)
/// - Directional unblock (`DELETE /api/v1/social/safety/blocks/{targetProfileId}`)
/// - Operator restriction (`PUT /api/v1/social/safety/restrictions/{targetProfileId}`)
abstract class ISocialSafetyRepository {
  Future<SocialSafetyResult<SocialAbuseReportReceipt>> submitReport({
    String? reportId,
    required String reportedResourceId,
    required SocialReportedResourceType reportedResourceType,
  });

  Future<SocialSafetyResult<SocialAbuseReportReceipt>> getReportStatus({
    required String reportId,
  });

  Future<SocialSafetyResult<void>> blockProfile({
    required String targetProfileId,
  });

  Future<SocialSafetyResult<void>> unblockProfile({
    required String targetProfileId,
  });

  Future<SocialSafetyResult<void>> setRestriction({
    required String targetProfileId,
    required bool restricted,
  });
}

/// Fail-closed HTTP implementation of [ISocialSafetyRepository].
///
/// Enforces active Social module admission and session ownership before dispatch
/// and after response receipt, prevents duplicate concurrent submissions, supports
/// idempotent caller-supplied report IDs, and invokes [onBlockCommitted] only
/// after confirmed server 204 commitment.
class SocialSafetyRepository implements ISocialSafetyRepository {
  SocialSafetyRepository({
    required AndrilApiClient api,
    required SessionController session,
    required bool Function() isAuthorized,
    VoidCallback? onBlockCommitted,
  })  : _api = api,
        _session = session,
        _isAuthorized = isAuthorized,
        _onBlockCommitted = onBlockCommitted;

  final AndrilApiClient _api;
  final SessionController _session;
  final bool Function() _isAuthorized;
  final VoidCallback? _onBlockCommitted;
  final Set<String> _inFlight = <String>{};

  BackendSession? _currentAuthorizedSession() {
    final owner = _session.backendSession;
    if (owner == null ||
        _session.phase != SessionPhase.signedIn ||
        _session.activeModule != 'social' ||
        !_session.isModuleHomeAuthorized('social') ||
        !_isAuthorized()) {
      return null;
    }
    return owner;
  }

  void _requireSameSession(BackendSession owner) {
    if (_session.backendSession != owner ||
        _session.phase != SessionPhase.signedIn ||
        _session.activeModule != 'social' ||
        !_session.isModuleHomeAuthorized('social') ||
        !_isAuthorized()) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
  }

  SocialSafetyResult<T> _mapFailure<T>(Object error) {
    if (error is HandoffFailure) {
      return switch (error.issue) {
        HandoffIssue.reauthenticationRequired ||
        HandoffIssue.verificationRequired =>
          SocialSafetyResult<T>.failure(
            failureType: SocialSafetyFailureType.unauthorized,
            errorMessage: 'Authentication is required for Social safety actions.',
          ),
        HandoffIssue.sessionChanged => SocialSafetyResult<T>.failure(
            failureType: SocialSafetyFailureType.sessionExpired,
            errorMessage: 'Session or Social module access changed.',
          ),
        HandoffIssue.forbidden => SocialSafetyResult<T>.failure(
            failureType: SocialSafetyFailureType.forbidden,
            errorMessage: 'This Social safety action is not permitted.',
          ),
        HandoffIssue.badRequest => SocialSafetyResult<T>.failure(
            failureType: SocialSafetyFailureType.badRequest,
            errorMessage: 'Invalid Social safety request.',
          ),
        HandoffIssue.conflict => SocialSafetyResult<T>.failure(
            failureType: SocialSafetyFailureType.conflict,
            errorMessage: 'The report could not be accepted due to a conflict.',
          ),
        HandoffIssue.unavailable ||
        HandoffIssue.rateLimited ||
        HandoffIssue.accountNotInitialized ||
        HandoffIssue.invalidResponse =>
          SocialSafetyResult<T>.failure(
            failureType: SocialSafetyFailureType.serviceUnavailable,
            errorMessage: 'Social safety service is currently unavailable.',
          ),
      };
    }
    return SocialSafetyResult<T>.failure(
      failureType: SocialSafetyFailureType.unknown,
      errorMessage: 'Social safety action could not be completed.',
    );
  }

  SocialAbuseReportReceipt? _parseReceipt(Map<String, Object?> raw) {
    final reportId = raw['reportId'];
    final resourceId = raw['reportedResourceId'];
    final resourceType =
        SocialReportedResourceType.fromWire(raw['reportedResourceType']);
    final moduleScope = raw['moduleScope'];
    final submittedRaw = raw['submittedAtUtc'];
    final reporterProfileId = raw['reporterProfileId'];
    if (reportId is! String ||
        resourceId is! String ||
        resourceType == null ||
        moduleScope != 'social' ||
        submittedRaw is! String) {
      return null;
    }
    final submittedAt = DateTime.tryParse(submittedRaw)?.toUtc();
    if (submittedAt == null) return null;
    if (reporterProfileId != null && reporterProfileId is! String) return null;
    return SocialAbuseReportReceipt(
      reportId: reportId,
      reportedResourceId: resourceId,
      reportedResourceType: resourceType,
      moduleScope: moduleScope as String,
      submittedAtUtc: submittedAt,
      reporterProfileId: reporterProfileId as String?,
    );
  }

  @override
  Future<SocialSafetyResult<SocialAbuseReportReceipt>> submitReport({
    String? reportId,
    required String reportedResourceId,
    required SocialReportedResourceType reportedResourceType,
  }) async {
    final owner = _currentAuthorizedSession();
    if (owner == null) {
      return const SocialSafetyResult.failure(
        failureType: SocialSafetyFailureType.forbidden,
        errorMessage: 'Active Social module admission is required.',
      );
    }
    final effectiveReportId = reportId ?? const Uuid().v4();
    final key = 'report:${reportedResourceType.wireValue}:$reportedResourceId';
    if (!_inFlight.add(key)) {
      return const SocialSafetyResult.failure(
        failureType: SocialSafetyFailureType.duplicateInFlight,
        errorMessage: 'A report for this target is already being submitted.',
      );
    }
    try {
      final raw = await _api.submitSocialAbuseReport(
        owner,
        reportId: effectiveReportId,
        reportedResourceId: reportedResourceId,
        reportedResourceType: reportedResourceType,
        authorizeAccess: () => _requireSameSession(owner),
      );
      _requireSameSession(owner);
      final receipt = _parseReceipt(raw);
      if (receipt == null) {
        return const SocialSafetyResult.failure(
          failureType: SocialSafetyFailureType.serviceUnavailable,
          errorMessage: 'Report confirmation could not be verified.',
        );
      }
      return SocialSafetyResult.success(receipt);
    } catch (error) {
      return _mapFailure<SocialAbuseReportReceipt>(error);
    } finally {
      _inFlight.remove(key);
    }
  }

  @override
  Future<SocialSafetyResult<SocialAbuseReportReceipt>> getReportStatus({
    required String reportId,
  }) async {
    final owner = _currentAuthorizedSession();
    if (owner == null) {
      return const SocialSafetyResult.failure(
        failureType: SocialSafetyFailureType.forbidden,
        errorMessage: 'Active Social module admission is required.',
      );
    }
    try {
      final raw = await _api.getSocialAbuseReport(
        owner,
        reportId: reportId,
        authorizeAccess: () => _requireSameSession(owner),
      );
      _requireSameSession(owner);
      if (raw == null) {
        return const SocialSafetyResult.failure(
          failureType: SocialSafetyFailureType.notFound,
          errorMessage: 'Report was not found.',
        );
      }
      final receipt = _parseReceipt(raw);
      if (receipt == null) {
        return const SocialSafetyResult.failure(
          failureType: SocialSafetyFailureType.serviceUnavailable,
          errorMessage: 'Report status could not be verified.',
        );
      }
      return SocialSafetyResult.success(receipt);
    } catch (error) {
      return _mapFailure<SocialAbuseReportReceipt>(error);
    }
  }

  @override
  Future<SocialSafetyResult<void>> blockProfile({
    required String targetProfileId,
  }) async {
    final owner = _currentAuthorizedSession();
    if (owner == null) {
      return const SocialSafetyResult.failure(
        failureType: SocialSafetyFailureType.forbidden,
        errorMessage: 'Active Social module admission is required.',
      );
    }
    final key = 'block:$targetProfileId';
    if (!_inFlight.add(key)) {
      return const SocialSafetyResult.failure(
        failureType: SocialSafetyFailureType.duplicateInFlight,
        errorMessage: 'Block request is already in progress.',
      );
    }
    try {
      await _api.blockSocialProfile(
        owner,
        targetProfileId: targetProfileId,
        authorizeAccess: () => _requireSameSession(owner),
      );
      _requireSameSession(owner);
      _onBlockCommitted?.call();
      return const SocialSafetyResult.success(null);
    } catch (error) {
      return _mapFailure<void>(error);
    } finally {
      _inFlight.remove(key);
    }
  }

  @override
  Future<SocialSafetyResult<void>> unblockProfile({
    required String targetProfileId,
  }) async {
    final owner = _currentAuthorizedSession();
    if (owner == null) {
      return const SocialSafetyResult.failure(
        failureType: SocialSafetyFailureType.forbidden,
        errorMessage: 'Active Social module admission is required.',
      );
    }
    final key = 'unblock:$targetProfileId';
    if (!_inFlight.add(key)) {
      return const SocialSafetyResult.failure(
        failureType: SocialSafetyFailureType.duplicateInFlight,
        errorMessage: 'Unblock request is already in progress.',
      );
    }
    try {
      await _api.unblockSocialProfile(
        owner,
        targetProfileId: targetProfileId,
        authorizeAccess: () => _requireSameSession(owner),
      );
      _requireSameSession(owner);
      return const SocialSafetyResult.success(null);
    } catch (error) {
      return _mapFailure<void>(error);
    } finally {
      _inFlight.remove(key);
    }
  }

  @override
  Future<SocialSafetyResult<void>> setRestriction({
    required String targetProfileId,
    required bool restricted,
  }) async {
    final owner = _currentAuthorizedSession();
    if (owner == null) {
      return const SocialSafetyResult.failure(
        failureType: SocialSafetyFailureType.forbidden,
        errorMessage: 'Active Social module admission is required.',
      );
    }
    final key = 'restrict:$targetProfileId';
    if (!_inFlight.add(key)) {
      return const SocialSafetyResult.failure(
        failureType: SocialSafetyFailureType.duplicateInFlight,
        errorMessage: 'Restriction request is already in progress.',
      );
    }
    try {
      await _api.setSocialRestriction(
        owner,
        targetProfileId: targetProfileId,
        restricted: restricted,
        authorizeAccess: () => _requireSameSession(owner),
      );
      _requireSameSession(owner);
      return const SocialSafetyResult.success(null);
    } catch (error) {
      return _mapFailure<void>(error);
    } finally {
      _inFlight.remove(key);
    }
  }
}
