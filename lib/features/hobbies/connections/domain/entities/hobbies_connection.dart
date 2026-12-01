import 'package:flutter/foundation.dart';

/// Represents an established mutual connection within the Hobbies module (CF-05, BRD v2.4-R1).
///
/// Hobbies-scoped and privacy-hardened: does not expose credentials,
/// cross-module sessions, or private user telemetry.
@immutable
class HobbiesConnection {
  /// Unique connection record identifier.
  final String id;

  /// Opaque user identifier of the connected peer.
  final String userId;

  /// Display name of the connected peer.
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

  /// Optional snippet of the latest conversation message.
  final String? lastMessageSnippet;

  /// Timestamp when the connection was established.
  final DateTime? connectedAt;

  const HobbiesConnection({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.primaryHobby,
    required this.city,
    this.bio,
    this.mutualInterests = const <String>[],
    this.isVerified = false,
    this.lastMessageSnippet,
    this.connectedAt,
  });

  HobbiesConnection copyWith({
    String? id,
    String? userId,
    String? displayName,
    String? primaryHobby,
    String? city,
    String? bio,
    List<String>? mutualInterests,
    bool? isVerified,
    String? lastMessageSnippet,
    DateTime? connectedAt,
  }) {
    return HobbiesConnection(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      primaryHobby: primaryHobby ?? this.primaryHobby,
      city: city ?? this.city,
      bio: bio ?? this.bio,
      mutualInterests: mutualInterests ?? this.mutualInterests,
      isVerified: isVerified ?? this.isVerified,
      lastMessageSnippet: lastMessageSnippet ?? this.lastMessageSnippet,
      connectedAt: connectedAt ?? this.connectedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HobbiesConnection &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId;

  @override
  int get hashCode => id.hashCode ^ userId.hashCode;

  @override
  String toString() =>
      'HobbiesConnection(id: $id, userId: $userId, displayName: $displayName, primaryHobby: $primaryHobby)';
}
