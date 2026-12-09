import 'package:flutter/foundation.dart';

/// Moderation lifecycle status for an Andril Map photo contribution (HOB-03).
enum HobbiesMapContributionStatus { pending, approved, rejected }

/// Immutable domain entity for a user's Andril Map photo contribution (HOB-03).
///
/// Server Authority Invariant:
/// - [awardedFlightPoints] is server-authoritative (`0` while pending/rejected,
///   `5` base on first approved contribution for a place, `15` with First
///   Explorer `+10` bonus). Never computed or credited client-side.
@immutable
class HobbiesMapContribution {
  final String id;
  final String attractionId;
  final String attractionName;
  final String? photoUrl;
  final String caption;
  final HobbiesMapContributionStatus status;
  final String? rejectionReason;
  final int awardedFlightPoints;
  final bool isFirstExplorer;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final double capturedGpsLat;
  final double capturedGpsLng;
  final double gpsAccuracyMeters;

  const HobbiesMapContribution({
    required this.id,
    required this.attractionId,
    required this.attractionName,
    this.photoUrl,
    required this.caption,
    required this.status,
    this.rejectionReason,
    this.awardedFlightPoints = 0,
    this.isFirstExplorer = false,
    required this.submittedAt,
    this.reviewedAt,
    required this.capturedGpsLat,
    required this.capturedGpsLng,
    required this.gpsAccuracyMeters,
  });

  bool get isPending => status == HobbiesMapContributionStatus.pending;
  bool get isApproved => status == HobbiesMapContributionStatus.approved;
  bool get isRejected => status == HobbiesMapContributionStatus.rejected;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HobbiesMapContribution &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'HobbiesMapContribution(id: $id, status: ${status.name})';
}
