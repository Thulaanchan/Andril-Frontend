import 'package:flutter/foundation.dart';

/// Direction of a Hobbies module connection request (CF-05).
enum HobbiesConnectionRequestDirection {
  /// Incoming request sent by peer to the current user (eligible for Accept / Decline).
  incoming,

  /// Outgoing request sent by the current user to a peer (eligible for Cancel).
  outgoing,
}

/// Represents a pending connection request within the Hobbies module (CF-05, BRD v2.4-R1).
@immutable
class HobbiesConnectionRequest {
  /// Unique request record identifier.
  final String id;

  /// Opaque user identifier of the peer.
  final String userId;

  /// Display name of the peer.
  final String displayName;

  /// Primary hobby interest.
  final String primaryHobby;

  /// Coarse location or city.
  final String city;

  /// Optional biographical statement.
  final String? bio;

  /// Shared interest tags between users.
  final List<String> mutualInterests;

  /// Whether the peer has an identity-verified badge.
  final bool isVerified;

  /// Direction of the request relative to the current user.
  final HobbiesConnectionRequestDirection direction;

  /// Timestamp when the request was initiated.
  final DateTime? createdAt;

  const HobbiesConnectionRequest({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.primaryHobby,
    required this.city,
    this.bio,
    this.mutualInterests = const <String>[],
    this.isVerified = false,
    required this.direction,
    this.createdAt,
  });

  HobbiesConnectionRequest copyWith({
    String? id,
    String? userId,
    String? displayName,
    String? primaryHobby,
    String? city,
    String? bio,
    List<String>? mutualInterests,
    bool? isVerified,
    HobbiesConnectionRequestDirection? direction,
    DateTime? createdAt,
  }) {
    return HobbiesConnectionRequest(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      primaryHobby: primaryHobby ?? this.primaryHobby,
      city: city ?? this.city,
      bio: bio ?? this.bio,
      mutualInterests: mutualInterests ?? this.mutualInterests,
      isVerified: isVerified ?? this.isVerified,
      direction: direction ?? this.direction,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HobbiesConnectionRequest &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId &&
          direction == other.direction;

  @override
  int get hashCode => id.hashCode ^ userId.hashCode ^ direction.hashCode;

  @override
  String toString() =>
      'HobbiesConnectionRequest(id: $id, userId: $userId, displayName: $displayName, direction: $direction)';
}
