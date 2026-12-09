import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Client-side pre-flight eligibility evaluation for Andril Map contributions.
///
/// Note: Server-side validation remains authoritative; client checks provide
/// immediate UX feedback only and never guarantee approval or reward grants.
@immutable
class HobbiesMapEligibilityResult {
  final bool isEligible;
  final bool isProximityValid;
  final bool isGpsAccuracyValid;
  final bool isCameraPermissionGranted;
  final bool isDuplicateReward;
  final double? distanceMeters;
  final double? accuracyMeters;
  final String? failureMessage;

  const HobbiesMapEligibilityResult({
    required this.isEligible,
    required this.isProximityValid,
    required this.isGpsAccuracyValid,
    this.isCameraPermissionGranted = true,
    this.isDuplicateReward = false,
    this.distanceMeters,
    this.accuracyMeters,
    this.failureMessage,
  });
}

/// Approved Andril Map photo contribution and Flight Points baseline rules (HOB-03 / HOB-04).
abstract final class HobbiesMapContributionPolicy {
  HobbiesMapContributionPolicy._();

  /// Maximum allowed capture session duration (2 minutes = 120 seconds, LOC-03 / BRD v2.4-R1).
  static const int maxCaptureWindowSeconds = 120;

  /// Maximum geodesic distance from target attraction (100 meters, MAP-02).
  static const double maxProximityMeters = 100.0;

  /// Maximum horizontal GPS uncertainty allowed (30 meters, MAP-03).
  static const double maxGpsAccuracyMeters = 30.0;

  /// Live in-app camera capture only; gallery upload substitutes are prohibited (MAP-01).
  static const bool requiresLiveInAppCameraOnly = true;

  /// Baseline server-authoritative Flight Points awards (granted only after admin approval).
  static const int baseApprovalFlightPoints = 5;
  static const int firstExplorerBonusFlightPoints = 10;
  static const int combinedFirstExplorerFlightPoints = 15;

  /// Computes great-circle distance in meters using the Haversine formula.
  static double distanceMetersBetween({
    required double lat1,
    required double lng1,
    required double lat2,
    required double lng2,
  }) {
    const double earthRadiusMeters = 6371000.0;
    final double dLat = _degToRad(lat2 - lat1);
    final double dLng = _degToRad(lng2 - lng1);
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// Evaluates pre-flight contribution eligibility against approved HOB-03 thresholds.
  static HobbiesMapEligibilityResult evaluateEligibility({
    required double? distanceMeters,
    required double? accuracyMeters,
    required bool isCameraPermissionGranted,
    bool isAlreadyRewardedForPlace = false,
  }) {
    if (!isCameraPermissionGranted) {
      return HobbiesMapEligibilityResult(
        isEligible: false,
        isProximityValid:
            distanceMeters != null && distanceMeters <= maxProximityMeters,
        isGpsAccuracyValid:
            accuracyMeters != null && accuracyMeters <= maxGpsAccuracyMeters,
        isCameraPermissionGranted: false,
        isDuplicateReward: isAlreadyRewardedForPlace,
        distanceMeters: distanceMeters,
        accuracyMeters: accuracyMeters,
        failureMessage:
            'Camera permission is required for live in-app photo capture.',
      );
    }

    if (accuracyMeters == null ||
        !accuracyMeters.isFinite ||
        accuracyMeters < 0 ||
        accuracyMeters > maxGpsAccuracyMeters) {
      return HobbiesMapEligibilityResult(
        isEligible: false,
        isProximityValid:
            distanceMeters != null && distanceMeters <= maxProximityMeters,
        isGpsAccuracyValid: false,
        isCameraPermissionGranted: true,
        isDuplicateReward: isAlreadyRewardedForPlace,
        distanceMeters: distanceMeters,
        accuracyMeters: accuracyMeters,
        failureMessage:
            'GPS accuracy must be ${maxGpsAccuracyMeters.toInt()}m or better.',
      );
    }

    if (distanceMeters == null ||
        !distanceMeters.isFinite ||
        distanceMeters < 0 ||
        distanceMeters > maxProximityMeters) {
      return HobbiesMapEligibilityResult(
        isEligible: false,
        isProximityValid: false,
        isGpsAccuracyValid: true,
        isCameraPermissionGranted: true,
        isDuplicateReward: isAlreadyRewardedForPlace,
        distanceMeters: distanceMeters,
        accuracyMeters: accuracyMeters,
        failureMessage:
            'You must be within ${maxProximityMeters.toInt()}m of the attraction.',
      );
    }

    return HobbiesMapEligibilityResult(
      isEligible: true,
      isProximityValid: true,
      isGpsAccuracyValid: true,
      isCameraPermissionGranted: true,
      isDuplicateReward: isAlreadyRewardedForPlace,
      distanceMeters: distanceMeters,
      accuracyMeters: accuracyMeters,
    );
  }

  /// Validates submission evidence locally prior to calling an authorized backend service.
  static String? validateSubmission({
    required int elapsedSeconds,
    required double? accuracyMeters,
    required double? distanceMeters,
    required bool capturedViaLiveCamera,
    required String caption,
    int? captionLimit,
  }) {
    if (!capturedViaLiveCamera) {
      return 'Only a fresh in-app camera photo is permitted. Gallery uploads are not allowed.';
    }
    if (elapsedSeconds < 0 || elapsedSeconds > maxCaptureWindowSeconds) {
      return 'Capture session expired. Contributions must complete within $maxCaptureWindowSeconds seconds.';
    }
    if (accuracyMeters == null ||
        !accuracyMeters.isFinite ||
        accuracyMeters < 0 ||
        accuracyMeters > maxGpsAccuracyMeters) {
      return 'GPS accuracy exceeds ${maxGpsAccuracyMeters.toInt()}m maximum threshold.';
    }
    if (distanceMeters == null ||
        !distanceMeters.isFinite ||
        distanceMeters < 0 ||
        distanceMeters > maxProximityMeters) {
      return 'Location exceeds ${maxProximityMeters.toInt()}m proximity boundary.';
    }
    if (caption.trim().isEmpty) {
      return 'Add a short description of this attraction.';
    }
    if (captionLimit != null && caption.trim().length > captionLimit) {
      return 'Description must be $captionLimit characters or fewer.';
    }
    return null;
  }
}
