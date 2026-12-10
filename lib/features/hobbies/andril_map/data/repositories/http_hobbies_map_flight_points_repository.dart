import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';

import '../../../flight_points/domain/entities/hobbies_flight_point_transaction.dart';
import '../../domain/entities/hobbies_map_attraction.dart';

/// HTTP repository for Hobbies Map capture, discovery, contributions, and Flight Points.
class HttpHobbiesMapFlightPointsRepository {
  HttpHobbiesMapFlightPointsRepository({
    required SessionController sessionController,
    required AndrilApiClient apiClient,
  }) : _sessionController = sessionController,
       _apiClient = apiClient;

  final SessionController _sessionController;
  final AndrilApiClient _apiClient;

  BackendSession _requireAuthorizedSession() {
    final session = _sessionController.backendSession;
    if (session == null ||
        _sessionController.phase != SessionPhase.signedIn ||
        _sessionController.activeModule != 'hobbies' ||
        !_sessionController.isModuleHomeAuthorized('hobbies')) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
    return session;
  }

  Future<Map<String, Object?>> startCaptureSession(String attractionId) async {
    final session = _requireAuthorizedSession();
    return _apiClient.startHobbiesMapCaptureSession(
      session,
      attractionId: attractionId,
    );
  }

  Future<void> completeCaptureSession(
    String captureSessionId, {
    required String attractionId,
  }) async {
    final session = _requireAuthorizedSession();
    await _apiClient.completeHobbiesMapCaptureSession(
      session,
      captureSessionId,
      attractionId: attractionId,
    );
  }

  Future<List<HobbiesMapAttraction>> discoverAttractions({
    int offset = 0,
    int limit = 50,
  }) async {
    final session = _requireAuthorizedSession();
    final raw = await _apiClient.listHobbiesMapAttractions(
      session,
      offset: offset,
      limit: limit,
    );
    return raw.map(_mapAttraction).toList(growable: false);
  }

  Future<Map<String, Object?>> submitContribution({
    required String attractionId,
    required String captureSessionId,
    required double latitude,
    required double longitude,
    required double accuracyMeters,
    required DateTime capturedAtUtc,
    String? privatePhotoStorageObjectKey,
    String? description,
  }) async {
    final session = _requireAuthorizedSession();
    return _apiClient.submitHobbiesMapContribution(
      session,
      attractionId: attractionId,
      captureSessionId: captureSessionId,
      latitude: latitude,
      longitude: longitude,
      accuracyMeters: accuracyMeters,
      capturedAtUtc: capturedAtUtc,
      privatePhotoStorageObjectKey: privatePhotoStorageObjectKey,
      description: description,
    );
  }

  Future<String> getContributionModerationStatus(String contributionId) async {
    final session = _requireAuthorizedSession();
    final json = await _apiClient.getHobbiesMapContributionStatus(
      session,
      contributionId,
    );
    final status = json['moderationStatus'];
    if (json['contributionId'] != contributionId ||
        status is! String ||
        status.trim().isEmpty) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return status;
  }

  Future<HobbiesFlightPointsSummary> getFlightPointsSummary() async {
    final session = _requireAuthorizedSession();
    final balanceJson = await _apiClient.getHobbiesFlightPointsBalance(session);
    final netRaw = balanceJson['netBalance'];
    final netBalance = netRaw is int
        ? netRaw
        : int.tryParse(netRaw?.toString() ?? '');
    if (netBalance == null) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return HobbiesFlightPointsSummary(
      currentBalance: netBalance,
      lifetimeEarned: null,
      approvedPlacesCount: null,
      isAuthoritative: true,
    );
  }

  Future<List<HobbiesFlightPointTransaction>> getFlightPointsHistory({
    int offset = 0,
    int limit = 20,
  }) async {
    final session = _requireAuthorizedSession();
    final json = await _apiClient.getHobbiesFlightPointsHistory(
      session,
      offset: offset,
      limit: limit,
    );
    final items = json['items'];
    if (items is! List) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return items
        .whereType<Map<Object?, Object?>>()
        .map(_mapTransaction)
        .toList(growable: false);
  }

  Future<Map<String, Object?>> claimContributionReward(
    String contributionId, {
    required String attractionId,
  }) async {
    final session = _requireAuthorizedSession();
    return _apiClient.claimHobbiesFlightPoints(
      session,
      contributionId,
      attractionId: attractionId,
    );
  }

  static HobbiesMapAttraction _mapAttraction(Map<String, Object?> raw) {
    final latitude = raw['latitude'];
    final longitude = raw['longitude'];
    if (latitude is! num ||
        longitude is! num ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final photosRaw = raw['approvedPhotoUrls'];
    final photos = photosRaw is List
        ? photosRaw.map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    return HobbiesMapAttraction(
      id: (raw['id'] ?? raw['attractionId'])?.toString() ?? '',
      name: raw['name']?.toString() ?? '',
      category: raw['category']?.toString() ?? '',
      description: raw['description']?.toString() ?? '',
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
      coverImageUrl: raw['coverImageUrl']?.toString(),
      approvedPhotoUrls: photos,
      distanceMeters: (raw['distanceMeters'] as num?)?.toDouble(),
      isFirstExplorerRewardAvailable:
          raw['isFirstExplorerRewardAvailable'] == true,
      contributorCount: (raw['contributorCount'] as num?)?.toInt() ?? 0,
    );
  }

  static HobbiesFlightPointTransaction _mapTransaction(
    Map<Object?, Object?> raw,
  ) {
    // The published runtime ledger uses these exact fields and numeric enums.
    if (raw.containsKey('ledgerEntryId')) {
      if (raw['ledgerEntryId'] is! String ||
          raw['contributionId'] is! String ||
          raw['pointsDelta'] is! int ||
          !const {1, 2, 'Grant', 'Reversal'}.contains(raw['entryType']) ||
          !const {
            1,
            2,
            'FirstEligibleContribution',
            'FirstExplorer',
          }.contains(raw['rewardType']) ||
          raw['createdAtUtc'] is! String ||
          DateTime.tryParse(raw['createdAtUtc'] as String)?.isUtc != true) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
    }
    final delta = (raw['pointsDelta'] ?? raw['amount'] as num?) is num
        ? ((raw['pointsDelta'] ?? raw['amount']) as num).toInt()
        : int.tryParse(
                (raw['pointsDelta'] ?? raw['amount'])?.toString() ?? '',
              ) ??
              0;
    final typeRaw = raw['entryType'] == 2 || raw['entryType'] == 'Reversal'
        ? 'Reversal'
        : raw['rewardType'] == 2 || raw['rewardType'] == 'FirstExplorer'
        ? 'FirstExplorerBonus'
        : (raw['type'] ?? raw['entryType'])?.toString() ?? '';
    final type = switch (typeRaw) {
      'firstExplorerBonus' || 'FirstExplorerBonus' =>
        HobbiesFlightPointTransactionType.firstExplorerBonus,
      'fraudReversal' ||
      'FraudReversal' ||
      'Reversal' => HobbiesFlightPointTransactionType.fraudReversal,
      'pendingReview' ||
      'PendingReview' => HobbiesFlightPointTransactionType.pendingReview,
      _ => HobbiesFlightPointTransactionType.approvedContribution,
    };
    final tsRaw = (raw['createdAtUtc'] ?? raw['timestamp'])?.toString();
    return HobbiesFlightPointTransaction(
      id:
          (raw['ledgerEntryId'] ?? raw['id'] ?? raw['entryId'])?.toString() ??
          '',
      type: type,
      pointsDelta: delta,
      title: raw['title']?.toString() ?? 'Flight Points',
      description: raw['description']?.toString() ?? '',
      timestamp:
          (tsRaw == null ? null : DateTime.tryParse(tsRaw)) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      referenceId:
          (raw['referenceId'] ?? raw['contributionId'])?.toString() ?? '',
      attractionName: raw['attractionName']?.toString(),
    );
  }
}
