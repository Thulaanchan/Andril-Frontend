import 'package:flutter/foundation.dart';
import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import '../domain/social_candidate.dart';
import '../../interests_preferences/domain/social_preferences_model.dart';

/// Sealed failure categorization for Social Discovery operations.
enum DiscoveryFailureType {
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
class DiscoveryResult<T> {
  final T? data;
  final String? errorMessage;
  final DiscoveryFailureType? failureType;
  final bool isSuccess;

  const DiscoveryResult.success(this.data)
    : errorMessage = null,
      failureType = null,
      isSuccess = true;

  const DiscoveryResult.failure({
    required this.errorMessage,
    required this.failureType,
  }) : data = null,
       isSuccess = false;

  bool get isFailure => !isSuccess;
}

/// Lightweight model capturing the outcome of recording directional interest (CF-20).
@immutable
class SocialInterestResult {
  final bool success;
  final bool matchCreated;
  final String? matchId;
  final String visibleState;

  const SocialInterestResult({
    required this.success,
    required this.matchCreated,
    this.matchId,
    required this.visibleState,
  });

  factory SocialInterestResult.fromJson(Map<String, dynamic> json) {
    return SocialInterestResult(
      success: json['success'] == true,
      matchCreated: json['matchCreated'] == true,
      matchId: json['matchId']?.toString(),
      visibleState: json['visibleState']?.toString() ?? 'Pending',
    );
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'matchCreated': matchCreated,
    if (matchId != null) 'matchId': matchId,
    'visibleState': visibleState,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SocialInterestResult &&
          runtimeType == other.runtimeType &&
          success == other.success &&
          matchCreated == other.matchCreated &&
          matchId == other.matchId &&
          visibleState == other.visibleState;

  @override
  int get hashCode => Object.hash(success, matchCreated, matchId, visibleState);

  @override
  String toString() =>
      'SocialInterestResult(success: $success, matched: $matchCreated, matchId: $matchId, state: $visibleState)';
}

/// Authoritative repository interface for Social Ranked Discovery and Decisions.
abstract class ISocialDiscoveryRepository {
  /// Fetches a ranked, privacy-safe explore feed for the authenticated caller.
  Future<DiscoveryResult<List<SocialCandidate>>> getExploreFeed({
    int rotationOffset = 0,
    int limit = 20,
  });

  /// Records directional interest (Like = true, Pass = false) toward a target candidate.
  Future<DiscoveryResult<SocialInterestResult>> recordInterest({
    required String targetProfileId,
    required bool isPositive,
  });
}

/// Authenticated, module-scoped transport for the Social matching v1 contract.
class SocialDiscoveryRepository implements ISocialDiscoveryRepository {
  final bool isBackendActivated;
  final AndrilApiClient? api;
  final SessionController? sessionController;
  final bool Function()? isAuthorized;

  const SocialDiscoveryRepository({
    this.isBackendActivated = false,
    this.api,
    this.sessionController,
    this.isAuthorized,
  });

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
  );

  static bool _isId(Object? value) =>
      value is String &&
      _uuid.hasMatch(value) &&
      value != '00000000-0000-0000-0000-000000000000';

  bool get _available =>
      isBackendActivated && api != null && sessionController != null;

  void _authorize(BackendSession owner) {
    final session = sessionController;
    if (session == null ||
        session.backendSession != owner ||
        session.activeModule != 'social' ||
        !session.isModuleHomeAuthorized('social') ||
        isAuthorized?.call() != true) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
  }

  Future<DiscoveryResult<T>> _execute<T>(
    Future<T> Function(AndrilApiClient client, BackendSession owner) action,
  ) async {
    if (!_available) {
      return const DiscoveryResult.failure(
        errorMessage: 'Dating discovery service is currently unavailable.',
        failureType: DiscoveryFailureType.serviceUnavailable,
      );
    }
    try {
      final owner = sessionController!.backendSession;
      if (owner == null) {
        throw const HandoffFailure(HandoffIssue.reauthenticationRequired);
      }
      _authorize(owner);
      final result = await action(api!, owner);
      _authorize(owner);
      return DiscoveryResult.success(result);
    } on HandoffFailure catch (error) {
      return DiscoveryResult.failure(
        errorMessage: 'Dating discovery request could not be completed.',
        failureType: switch (error.issue) {
          HandoffIssue.reauthenticationRequired ||
          HandoffIssue.verificationRequired ||
          HandoffIssue.forbidden ||
          HandoffIssue.sessionChanged => DiscoveryFailureType.unauthorized,
          HandoffIssue.badRequest => DiscoveryFailureType.badRequest,
          HandoffIssue.invalidResponse => DiscoveryFailureType.unknown,
          _ => DiscoveryFailureType.serviceUnavailable,
        },
      );
    } on FormatException {
      return const DiscoveryResult.failure(
        errorMessage: 'Dating discovery response could not be verified.',
        failureType: DiscoveryFailureType.unknown,
      );
    }
  }

  static Never _invalid() =>
      throw const HandoffFailure(HandoffIssue.invalidResponse);

  /// Returns the submitted draft only after the server commits HTTP 204.
  /// This is not a readback of authoritative stored preferences.
  Future<DiscoveryResult<SocialPreferencesModel>> saveMatchingPreferences(
    SocialPreferencesModel draft, {
    required int minDistanceKm,
    required bool discoverable,
    required VoidCallback authorizeSave,
  }) => _execute((client, owner) async {
    final showMe = switch (draft.showMe) {
      'Everyone' => 'All',
      'Men' => 'Men',
      'Women' => 'Women',
      _ => throw const HandoffFailure(HandoffIssue.badRequest),
    };
    await client.saveSocialMatchingPreferences(
      owner,
      discoverable: discoverable,
      showMe: showMe,
      minAge: draft.minAge,
      maxAge: draft.maxAge,
      minDistanceKm: minDistanceKm,
      maxDistanceKm: draft.maxDistanceKm,
      languages: draft.languages,
      connectionGoals: draft.relationshipGoals,
      authorizeAccess: () {
        _authorize(owner);
        authorizeSave();
      },
    );
    return draft;
  });

  @override
  Future<DiscoveryResult<List<SocialCandidate>>> getExploreFeed({
    int rotationOffset = 0,
    int limit = 20,
  }) async {
    if (rotationOffset < 0 ||
        rotationOffset > 2147483647 ||
        limit < 1 ||
        limit > 100) {
      return const DiscoveryResult.failure(
        errorMessage: 'Invalid pagination arguments.',
        failureType: DiscoveryFailureType.badRequest,
      );
    }
    return _execute((client, owner) async {
      final response = await client.requestSocialDiscovery(
        owner,
        rotationOffset: rotationOffset,
        limit: limit,
        authorizeAccess: () => _authorize(owner),
      );
      if (response is! List || response.length > limit) _invalid();
      final seen = <String>{};
      final cards = <SocialCandidate>[];
      for (final item in response) {
        if (item is! Map<String, dynamic>) _invalid();
        final id = item['candidateProfileId'];
        final name = item['displayName'];
        final age = item['age'];
        final distance = item['approximateDistanceKm'];
        final languages = item['sharedLanguages'];
        final goals = item['sharedConnectionGoals'];
        if (!_isId(id) ||
            !seen.add((id as String).toLowerCase()) ||
            name is! String ||
            name.trim().isEmpty ||
            age is! int ||
            age < 18 ||
            !item.containsKey('approximateDistanceKm') ||
            (distance != null && (distance is! int || distance < 0)) ||
            languages is! List ||
            languages.any((value) => value is! String) ||
            goals is! List ||
            goals.any((value) => value is! String)) {
          _invalid();
        }
        // Explicit projection: no account ID, photo, precise GPS, raw answers
        // or other fields outside the approved ExploreCard contract.
        cards.add(
          SocialCandidate(
            id: id,
            displayName: name,
            age: age,
            approximateDistanceKm: distance as int?,
            sharedLanguages: languages.cast<String>(),
            sharedConnectionGoals: goals.cast<String>(),
          ),
        );
      }
      return List<SocialCandidate>.unmodifiable(cards);
    });
  }

  @override
  Future<DiscoveryResult<SocialInterestResult>> recordInterest({
    required String targetProfileId,
    required bool isPositive,
  }) =>
      _recordInterest(targetProfileId: targetProfileId, isPositive: isPositive);

  /// Called only after the user selects disclosure for this specific Like.
  /// Acknowledgement evidence stays in this operation, never in local storage.
  Future<DiscoveryResult<SocialInterestResult>> recordDisclosedInterest({
    required String targetProfileId,
    required VoidCallback authorizeDecision,
  }) => _recordInterest(
    targetProfileId: targetProfileId,
    isPositive: true,
    authorizeDisclosure: authorizeDecision,
  );

  Future<DiscoveryResult<SocialInterestResult>> _recordInterest({
    required String targetProfileId,
    required bool isPositive,
    VoidCallback? authorizeDisclosure,
  }) async {
    if (!_isId(targetProfileId)) {
      return const DiscoveryResult.failure(
        errorMessage: 'Invalid target profile identity.',
        failureType: DiscoveryFailureType.badRequest,
      );
    }
    return _execute((client, owner) async {
      void authorize() {
        _authorize(owner);
        authorizeDisclosure?.call();
      }

      String? acknowledgementId;
      if (authorizeDisclosure != null) {
        authorize();
        final acknowledgement = await client.acknowledgeSocialDisclosure(
          owner,
          authorizeAccess: authorize,
        );
        authorize();
        final id = acknowledgement['acknowledgementId'];
        final rawDate = acknowledgement['acknowledgedAtUtc'];
        final date = rawDate is String ? DateTime.tryParse(rawDate) : null;
        if (acknowledgement.length != 4 ||
            !_isId(id) ||
            acknowledgement['policyVersion'] !=
                AndrilApiClient.socialDisclosurePolicy ||
            acknowledgement['notice'] !=
                AndrilApiClient.socialDisclosureNotice ||
            date == null ||
            !date.isUtc) {
          _invalid();
        }
        acknowledgementId = id as String;
      }
      final response = await client.requestSocialDiscovery(
        owner,
        targetProfileId: targetProfileId,
        isPositive: isPositive,
        disclosureAcknowledgementId: acknowledgementId,
        authorizeAccess: authorize,
      );
      if (response is! Map<String, dynamic>) _invalid();
      final success = response['success'];
      final created = response['matchCreated'];
      final matchId = response['matchId'];
      final state = response['visibleState'];
      if (success != true ||
          created is! bool ||
          state is! String ||
          !const {
            'None',
            'PendingUnilateral',
            'Matched',
            'Passed',
          }.contains(state) ||
          !response.containsKey('matchId') ||
          (state == 'Matched' ? !_isId(matchId) : matchId != null) ||
          (created && (!isPositive || state != 'Matched'))) {
        _invalid();
      }
      return SocialInterestResult(
        success: true,
        matchCreated: created,
        matchId: matchId as String?,
        visibleState: state,
      );
    });
  }
}
