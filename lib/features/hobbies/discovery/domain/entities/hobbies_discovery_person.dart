import 'package:flutter/foundation.dart';

/// ANDRIL Hobbies Discoverable Creator Entity (CF-02, CF-04, HOB-01).
///
/// Encapsulates a creator eligible for discovery within the Hobbies module.
///
/// PRIVACY & ISOLATION INVARIANTS:
/// - Strictly scoped to Hobbies identity; zero Learning or Social profile leakage.
/// - Coarse city/regional location only; never stores or exposes raw GPS coordinates.
/// - Unactivated, hidden, or blocked creators are fail-closed and excluded from discovery.
@immutable
class HobbiesDiscoveryPerson {
  /// Opaque unique profile identifier.
  final String id;

  /// Hobbies-scoped public display name.
  final String displayName;

  /// Primary hobby interest category (e.g., 'Photography', 'Hiking', 'Cooking').
  final String primaryHobby;

  /// Additional interest taxonomy tags.
  final List<String> interests;

  /// Coarse city or regional indicator (e.g., 'Colombo', 'Kandy', 'Galle').
  final String city;

  /// Brief creator bio or statement (Hobbies-only).
  final String bio;

  /// Whether the creator is already connected to the current user.
  final bool isConnected;

  /// Whether a connection request is currently pending outgoing.
  final bool isPendingOutgoing;

  /// Whether the creator account is verified.
  final bool isVerified;

  /// Optional asset path for creator avatar image.
  final String? avatarAssetPath;

  /// Creates a [HobbiesDiscoveryPerson].
  const HobbiesDiscoveryPerson({
    required this.id,
    required this.displayName,
    required this.primaryHobby,
    this.interests = const <String>[],
    required this.city,
    this.bio = '',
    this.isConnected = false,
    this.isPendingOutgoing = false,
    this.isVerified = false,
    this.avatarAssetPath,
  });

  /// Creates a copy of this entity with specified fields updated.
  HobbiesDiscoveryPerson copyWith({
    String? id,
    String? displayName,
    String? primaryHobby,
    List<String>? interests,
    String? city,
    String? bio,
    bool? isConnected,
    bool? isPendingOutgoing,
    bool? isVerified,
    String? avatarAssetPath,
  }) {
    return HobbiesDiscoveryPerson(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      primaryHobby: primaryHobby ?? this.primaryHobby,
      interests: interests ?? this.interests,
      city: city ?? this.city,
      bio: bio ?? this.bio,
      isConnected: isConnected ?? this.isConnected,
      isPendingOutgoing: isPendingOutgoing ?? this.isPendingOutgoing,
      isVerified: isVerified ?? this.isVerified,
      avatarAssetPath: avatarAssetPath ?? this.avatarAssetPath,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HobbiesDiscoveryPerson &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          displayName == other.displayName &&
          primaryHobby == other.primaryHobby &&
          listEquals(interests, other.interests) &&
          city == other.city &&
          bio == other.bio &&
          isConnected == other.isConnected &&
          isPendingOutgoing == other.isPendingOutgoing &&
          isVerified == other.isVerified &&
          avatarAssetPath == other.avatarAssetPath;

  @override
  int get hashCode => Object.hash(
        id,
        displayName,
        primaryHobby,
        Object.hashAll(interests),
        city,
        bio,
        isConnected,
        isPendingOutgoing,
        isVerified,
        avatarAssetPath,
      );
}
