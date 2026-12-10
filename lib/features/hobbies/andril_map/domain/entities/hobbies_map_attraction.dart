import 'package:flutter/foundation.dart';

/// Immutable domain entity representing a discoverable attraction on Andril Map (HOB-02).
///
/// Privacy & Security Invariants:
/// - Publicly visible attraction details only expose [approvedPhotoUrls].
///   Pending or rejected contributions must never appear in public carousels.
/// - Redacts sensitive coordinates or internal payloads in [toString].
@immutable
class HobbiesMapAttraction {
  final String id;
  final String name;
  final String category;
  final String description;
  final double latitude;
  final double longitude;
  final String? coverImageUrl;
  final List<String> approvedPhotoUrls;
  final double? distanceMeters;
  final bool isFirstExplorerRewardAvailable;
  final int contributorCount;

  const HobbiesMapAttraction({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.latitude,
    required this.longitude,
    this.coverImageUrl,
    this.approvedPhotoUrls = const <String>[],
    this.distanceMeters,
    this.isFirstExplorerRewardAvailable = false,
    this.contributorCount = 0,
  });

  /// Whether the caller's reported position is within the approved 100m radius.
  bool get isWithin100mProximity =>
      distanceMeters != null &&
      distanceMeters!.isFinite &&
      distanceMeters! >= 0 &&
      distanceMeters! <= 100.0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HobbiesMapAttraction &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'HobbiesMapAttraction(id: $id)';
}
