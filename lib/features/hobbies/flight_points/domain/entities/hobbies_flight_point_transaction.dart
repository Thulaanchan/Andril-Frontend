import 'package:flutter/foundation.dart';

/// Ledger entry types for Flight Points (HOB-04 / FP-03).
enum HobbiesFlightPointTransactionType {
  approvedContribution,
  firstExplorerBonus,
  fraudReversal,
  pendingReview,
}

/// Server-authoritative Flight Points balance summary (HOB-04).
///
/// Security & Economy Invariants:
/// - Distinct from Hobbies XP and purchased Coins.
/// - Balance is never calculated or credited on the client.
@immutable
class HobbiesFlightPointsSummary {
  final int currentBalance;
  final int lifetimeEarned;
  final int approvedPlacesCount;
  final int pendingContributionsCount;
  final bool isAuthoritative;

  const HobbiesFlightPointsSummary({
    required this.currentBalance,
    required this.lifetimeEarned,
    required this.approvedPlacesCount,
    this.pendingContributionsCount = 0,
    this.isAuthoritative = true,
  });

  @override
  String toString() =>
      'HobbiesFlightPointsSummary(authoritative: $isAuthoritative)';
}

/// Immutable Flight Points transaction ledger record (HOB-04 / H36).
@immutable
class HobbiesFlightPointTransaction {
  final String id;
  final HobbiesFlightPointTransactionType type;
  final int pointsDelta;
  final String title;
  final String description;
  final DateTime timestamp;
  final String referenceId;
  final String? attractionName;

  const HobbiesFlightPointTransaction({
    required this.id,
    required this.type,
    required this.pointsDelta,
    required this.title,
    required this.description,
    required this.timestamp,
    required this.referenceId,
    this.attractionName,
  });

  bool get isCredit => pointsDelta > 0;
  bool get isReversal =>
      type == HobbiesFlightPointTransactionType.fraudReversal ||
      pointsDelta < 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HobbiesFlightPointTransaction &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'HobbiesFlightPointTransaction(id: $id, type: ${type.name})';
}
