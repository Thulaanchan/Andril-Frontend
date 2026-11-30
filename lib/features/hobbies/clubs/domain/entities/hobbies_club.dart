import 'package:flutter/foundation.dart';

/// Presentation standing of the current user within a Hobbies Club.
enum HobbiesClubMembershipStatus {
  notMember,
  pendingApproval,
  member,
  owner,
  clubFull,
  closed;

  bool get isMemberOrOwner =>
      this == HobbiesClubMembershipStatus.member ||
      this == HobbiesClubMembershipStatus.owner;

  bool get isPending => this == HobbiesClubMembershipStatus.pendingApproval;
}

/// Club privacy model (CF-06 / CF-07).
enum HobbiesClubPrivacy {
  public,
  private;

  String get label =>
      this == HobbiesClubPrivacy.public ? 'Public Club' : 'Private Club';
}

/// Immutable domain entity representing a Hobbies Club (CF-06, CF-07, BRD v2.4-R1 §07.1).
///
/// Complies with:
/// - M5 Shared Groups Governance: Club represents an interest-based community.
/// - Defensive immutability: tags and rules are unmodifiable lists.
/// - Redacts internal diagnostic information in [toString] for privacy.
/// - Includes approved BRD limits (Free cap: 50, Premium: 100) as display references
///   without fabricating local mutation authority.
@immutable
class HobbiesClub {
  final String id;
  final String name;
  final String description;
  final String category;
  final String? coverImageUrl;
  final int bannerIndex;
  final int memberCount;
  final int maxCapacity;
  final bool isPrivate;
  final bool isPremium;
  final bool isPremiumExpired;
  final bool isClosed;
  final HobbiesClubMembershipStatus membershipStatus;
  final List<String> rules;
  final List<String> tags;
  final String location;
  final int createdAtYear;

  const HobbiesClub({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.coverImageUrl,
    this.bannerIndex = 0,
    required this.memberCount,
    this.maxCapacity = 50,
    this.isPrivate = false,
    this.isPremium = false,
    this.isPremiumExpired = false,
    this.isClosed = false,
    this.membershipStatus = HobbiesClubMembershipStatus.notMember,
    this.rules = const <String>[],
    this.tags = const <String>[],
    this.location = 'Colombo, Sri Lanka',
    this.createdAtYear = 2026,
  });

  /// True when the club has reached or exceeded its maximum allowed member limit.
  bool get isAtCapacity => memberCount >= maxCapacity;

  /// True when the club's premium status expired and existing members >= free cap (50).
  bool get isPremiumExpiredBlocked => isPremiumExpired && memberCount >= 50;

  /// True if user can join directly without organizer approval.
  bool get canJoinDirectly =>
      !isPrivate &&
      !isAtCapacity &&
      !isPremiumExpiredBlocked &&
      !isClosed &&
      membershipStatus == HobbiesClubMembershipStatus.notMember;

  /// True if joining requires sending a join request for organizer review.
  bool get requiresRequest =>
      isPrivate &&
      !isAtCapacity &&
      !isPremiumExpiredBlocked &&
      !isClosed &&
      membershipStatus == HobbiesClubMembershipStatus.notMember;

  /// Returns remaining available member spots.
  int get spotsRemaining => (maxCapacity - memberCount).clamp(0, maxCapacity);

  /// Capacity occupancy ratio between 0.0 and 1.0.
  double get capacityRatio =>
      maxCapacity > 0 ? (memberCount / maxCapacity).clamp(0.0, 1.0) : 0.0;

  HobbiesClub copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    String? coverImageUrl,
    int? bannerIndex,
    int? memberCount,
    int? maxCapacity,
    bool? isPrivate,
    bool? isPremium,
    bool? isPremiumExpired,
    bool? isClosed,
    HobbiesClubMembershipStatus? membershipStatus,
    List<String>? rules,
    List<String>? tags,
    String? location,
    int? createdAtYear,
  }) {
    return HobbiesClub(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      bannerIndex: bannerIndex ?? this.bannerIndex,
      memberCount: memberCount ?? this.memberCount,
      maxCapacity: maxCapacity ?? this.maxCapacity,
      isPrivate: isPrivate ?? this.isPrivate,
      isPremium: isPremium ?? this.isPremium,
      isPremiumExpired: isPremiumExpired ?? this.isPremiumExpired,
      isClosed: isClosed ?? this.isClosed,
      membershipStatus: membershipStatus ?? this.membershipStatus,
      rules: rules != null ? List<String>.unmodifiable(rules) : this.rules,
      tags: tags != null ? List<String>.unmodifiable(tags) : this.tags,
      location: location ?? this.location,
      createdAtYear: createdAtYear ?? this.createdAtYear,
    );
  }

  @override
  String toString() {
    return 'HobbiesClub(id: $id, name: $name, category: $category, members: $memberCount/$maxCapacity)';
  }

  /// Sample mock clubs strictly restricted to test fixtures and preview contexts.
  static const List<HobbiesClub> samplePreviewClubs = <HobbiesClub>[
    HobbiesClub(
      id: 'hobbies_club_01',
      name: 'Colombo Analog Photographers',
      description:
          'A community of film and analog photography enthusiasts exploring street, architecture, and portraiture.',
      category: 'Photography',
      bannerIndex: 0,
      memberCount: 28,
      maxCapacity: 50,
      isPrivate: false,
      location: 'Colombo, Western Province',
      tags: ['Film', '35mm', 'Street'],
      rules: ['Respect fellow photographers', 'Share original work only'],
      membershipStatus: HobbiesClubMembershipStatus.notMember,
    ),
    HobbiesClub(
      id: 'hobbies_club_02',
      name: 'Highland Trail Hikers',
      description:
          'Weekend mountain hiking, trail running, and nature conservation trips across the Central Highlands.',
      category: 'Outdoors',
      bannerIndex: 1,
      memberCount: 45,
      maxCapacity: 50,
      isPrivate: true,
      location: 'Kandy, Central Province',
      tags: ['Hiking', 'Trails', 'Highlands'],
      rules: ['Leave no trace', 'Follow safety leader guidance'],
      membershipStatus: HobbiesClubMembershipStatus.pendingApproval,
    ),
    HobbiesClub(
      id: 'hobbies_club_03',
      name: 'Southern Coast Ceramic Studio',
      description:
          'Terracotta, stoneware, and glaze experimentation club with collaborative kiln firings.',
      category: 'Art & Craft',
      bannerIndex: 2,
      memberCount: 50,
      maxCapacity: 50,
      isPrivate: false,
      location: 'Galle, Southern Province',
      tags: ['Ceramics', 'Pottery', 'Glaze'],
      rules: ['Clean workstations after firings'],
      membershipStatus: HobbiesClubMembershipStatus.clubFull,
    ),
  ];

  /// Sample mock clubs joined by current user, strictly for tests and preview.
  static const List<HobbiesClub> samplePreviewMyClubs = <HobbiesClub>[
    HobbiesClub(
      id: 'hobbies_my_club_01',
      name: 'Island Acoustic Guitar Circle',
      description:
          'Weekly acoustic jam sessions, fingerstyle practice, and songwriting circles for local musicians.',
      category: 'Music & Sound',
      bannerIndex: 3,
      memberCount: 16,
      maxCapacity: 50,
      isPrivate: false,
      location: 'Colombo, Western Province',
      tags: ['Acoustic', 'Guitar', 'Fingerstyle'],
      membershipStatus: HobbiesClubMembershipStatus.owner,
    ),
    HobbiesClub(
      id: 'hobbies_my_club_02',
      name: 'Urban Gardening Collective',
      description:
          'Rooftop gardening, balcony planters, organic composting, and seed exchange in metropolitan spaces.',
      category: 'Gardening',
      bannerIndex: 4,
      memberCount: 34,
      maxCapacity: 50,
      isPrivate: false,
      location: 'Colombo, Western Province',
      tags: ['UrbanGarden', 'Plants', 'Composting'],
      membershipStatus: HobbiesClubMembershipStatus.member,
    ),
  ];
}
