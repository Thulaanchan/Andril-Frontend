import 'package:flutter/foundation.dart';

const Object _unset = Object();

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
/// - No fabricated authorization-relevant defaults: location, creation year,
///   privacy, capacity, membership status, and join capabilities default to
///   `null` (explicitly unavailable) unless supplied by a trusted source.
/// - Defensive immutability: [rules] and [tags] are copied into unmodifiable
///   lists at construction.
/// - Explicit clearing: [copyWith] uses an unset sentinel so explicit `null`
///   values clear prior fields instead of silently retaining stale authorization.
/// - Privacy-safe diagnostics: [toString] excludes identifiable Club fields.
@immutable
class HobbiesClub {
  final String id;
  final String name;
  final String description;
  final String category;
  final String? coverImageUrl;
  final int bannerIndex;
  final int? memberCount;
  final int? maxCapacity;
  final bool? isPrivate;
  final bool? isPremium;
  final bool? isPremiumExpired;
  final bool? isClosed;
  final HobbiesClubMembershipStatus? membershipStatus;
  final bool? canJoin;
  final bool? canRequestJoin;
  final List<String> rules;
  final List<String> tags;
  final String? location;
  final int? createdAtYear;

  /// Creates a [HobbiesClub] with required core identity/content fields and
  /// nullable unverified/authorization fields. Defensively copies [rules] and
  /// [tags] into unmodifiable lists at construction.
  HobbiesClub({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.coverImageUrl,
    this.bannerIndex = 0,
    this.memberCount,
    this.maxCapacity,
    this.isPrivate,
    this.isPremium,
    this.isPremiumExpired,
    this.isClosed,
    this.membershipStatus,
    this.canJoin,
    this.canRequestJoin,
    List<String> rules = const <String>[],
    List<String> tags = const <String>[],
    this.location,
    this.createdAtYear,
  })  : rules = List<String>.unmodifiable(rules),
        tags = List<String>.unmodifiable(tags);

  /// Internal compile-time constructor strictly for explicit const preview fixtures
  /// where all list literals are already constant unmodifiable lists.
  const HobbiesClub._preview({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.bannerIndex = 0,
    required this.memberCount,
    required this.maxCapacity,
    required this.isPrivate,
    required this.isPremium,
    required this.isPremiumExpired,
    required this.isClosed,
    required this.membershipStatus,
    required this.canJoin,
    required this.canRequestJoin,
    this.rules = const <String>[],
    this.tags = const <String>[],
    required this.location,
    required this.createdAtYear,
  }) : coverImageUrl = null;

  /// True when both current member count and effective capacity cap are available.
  bool get hasCapacityData =>
      memberCount != null && maxCapacity != null && maxCapacity! > 0;

  /// True when the club has reached or exceeded its verified maximum member limit.
  bool get isAtCapacity =>
      memberCount != null &&
      maxCapacity != null &&
      memberCount! >= maxCapacity!;

  /// True when the club's premium status expired and existing members >= free cap (50),
  /// or when member count is unavailable under expired premium state (fail-closed).
  bool get isPremiumExpiredBlocked =>
      isPremiumExpired == true && (memberCount == null || memberCount! >= 50);

  /// True when club admission is explicitly prohibited by lifecycle/capacity state.
  bool get isAdmissionProhibited =>
      isClosed == true ||
      membershipStatus == HobbiesClubMembershipStatus.closed ||
      membershipStatus == HobbiesClubMembershipStatus.clubFull ||
      isAtCapacity ||
      isPremiumExpiredBlocked;

  /// True when user has verified, backend-authorized direct join capability.
  bool get canJoinDirectly =>
      !isAdmissionProhibited &&
      isPrivate == false &&
      isClosed == false &&
      memberCount != null &&
      maxCapacity != null &&
      membershipStatus == HobbiesClubMembershipStatus.notMember &&
      canJoin == true;

  /// True when user has verified, backend-authorized join request capability.
  bool get requiresRequest =>
      !isAdmissionProhibited &&
      isPrivate == true &&
      isClosed == false &&
      memberCount != null &&
      maxCapacity != null &&
      membershipStatus == HobbiesClubMembershipStatus.notMember &&
      canRequestJoin == true;

  /// Returns remaining available member spots when capacity data is available,
  /// otherwise `null`.
  int? get spotsRemaining => (memberCount != null && maxCapacity != null)
      ? (maxCapacity! - memberCount!).clamp(0, maxCapacity!)
      : null;

  /// Capacity occupancy ratio between 0.0 and 1.0 when capacity data is available,
  /// otherwise `null`.
  double? get capacityRatio =>
      (memberCount != null && maxCapacity != null && maxCapacity! > 0)
          ? (memberCount! / maxCapacity!).clamp(0.0, 1.0)
          : null;

  /// Returns a copy of this club with updated fields.
  ///
  /// Passing explicit `null` for nullable fields clears the existing value
  /// rather than silently retaining stale state or authorization.
  HobbiesClub copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    Object? coverImageUrl = _unset,
    int? bannerIndex,
    Object? memberCount = _unset,
    Object? maxCapacity = _unset,
    Object? isPrivate = _unset,
    Object? isPremium = _unset,
    Object? isPremiumExpired = _unset,
    Object? isClosed = _unset,
    Object? membershipStatus = _unset,
    Object? canJoin = _unset,
    Object? canRequestJoin = _unset,
    List<String>? rules,
    List<String>? tags,
    Object? location = _unset,
    Object? createdAtYear = _unset,
  }) {
    return HobbiesClub(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      coverImageUrl: identical(coverImageUrl, _unset)
          ? this.coverImageUrl
          : coverImageUrl as String?,
      bannerIndex: bannerIndex ?? this.bannerIndex,
      memberCount: identical(memberCount, _unset)
          ? this.memberCount
          : memberCount as int?,
      maxCapacity: identical(maxCapacity, _unset)
          ? this.maxCapacity
          : maxCapacity as int?,
      isPrivate: identical(isPrivate, _unset)
          ? this.isPrivate
          : isPrivate as bool?,
      isPremium: identical(isPremium, _unset)
          ? this.isPremium
          : isPremium as bool?,
      isPremiumExpired: identical(isPremiumExpired, _unset)
          ? this.isPremiumExpired
          : isPremiumExpired as bool?,
      isClosed:
          identical(isClosed, _unset) ? this.isClosed : isClosed as bool?,
      membershipStatus: identical(membershipStatus, _unset)
          ? this.membershipStatus
          : membershipStatus as HobbiesClubMembershipStatus?,
      canJoin: identical(canJoin, _unset) ? this.canJoin : canJoin as bool?,
      canRequestJoin: identical(canRequestJoin, _unset)
          ? this.canRequestJoin
          : canRequestJoin as bool?,
      rules: rules ?? this.rules,
      tags: tags ?? this.tags,
      location: identical(location, _unset)
          ? this.location
          : location as String?,
      createdAtYear: identical(createdAtYear, _unset)
          ? this.createdAtYear
          : createdAtYear as int?,
    );
  }

  /// Redacts identifiable Club fields (name, description, location, tags, rules)
  /// from diagnostic output.
  @override
  String toString() {
    return 'HobbiesClub(id: $id, status: ${membershipStatus?.name ?? 'unavailable'})';
  }

  /// Sample mock clubs strictly restricted to test fixtures and preview contexts.
  static const List<HobbiesClub> samplePreviewClubs = <HobbiesClub>[
    HobbiesClub._preview(
      id: 'hobbies_club_01',
      name: 'Colombo Analog Photographers',
      description:
          'A community of film and analog photography enthusiasts exploring street, architecture, and portraiture.',
      category: 'Photography',
      bannerIndex: 0,
      memberCount: 28,
      maxCapacity: 50,
      isPrivate: false,
      isPremium: false,
      isPremiumExpired: false,
      isClosed: false,
      location: 'Colombo, Western Province',
      createdAtYear: 2026,
      tags: <String>['Film', '35mm', 'Street'],
      rules: <String>[
        'Respect fellow photographers',
        'Share original work only',
      ],
      membershipStatus: HobbiesClubMembershipStatus.notMember,
      canJoin: true,
      canRequestJoin: false,
    ),
    HobbiesClub._preview(
      id: 'hobbies_club_02',
      name: 'Highland Trail Hikers',
      description:
          'Weekend mountain hiking, trail running, and nature conservation trips across the Central Highlands.',
      category: 'Outdoors',
      bannerIndex: 1,
      memberCount: 45,
      maxCapacity: 50,
      isPrivate: true,
      isPremium: false,
      isPremiumExpired: false,
      isClosed: false,
      location: 'Kandy, Central Province',
      createdAtYear: 2026,
      tags: <String>['Hiking', 'Trails', 'Highlands'],
      rules: <String>['Leave no trace', 'Follow safety leader guidance'],
      membershipStatus: HobbiesClubMembershipStatus.pendingApproval,
      canJoin: false,
      canRequestJoin: false,
    ),
    HobbiesClub._preview(
      id: 'hobbies_club_03',
      name: 'Southern Coast Ceramic Studio',
      description:
          'Terracotta, stoneware, and glaze experimentation club with collaborative kiln firings.',
      category: 'Art & Craft',
      bannerIndex: 2,
      memberCount: 50,
      maxCapacity: 50,
      isPrivate: false,
      isPremium: false,
      isPremiumExpired: false,
      isClosed: false,
      location: 'Galle, Southern Province',
      createdAtYear: 2026,
      tags: <String>['Ceramics', 'Pottery', 'Glaze'],
      rules: <String>['Clean workstations after firings'],
      membershipStatus: HobbiesClubMembershipStatus.clubFull,
      canJoin: false,
      canRequestJoin: false,
    ),
  ];

  /// Sample mock clubs joined by current user, strictly for tests and preview.
  static const List<HobbiesClub> samplePreviewMyClubs = <HobbiesClub>[
    HobbiesClub._preview(
      id: 'hobbies_my_club_01',
      name: 'Island Acoustic Guitar Circle',
      description:
          'Weekly acoustic jam sessions, fingerstyle practice, and songwriting circles for local musicians.',
      category: 'Music & Sound',
      bannerIndex: 3,
      memberCount: 16,
      maxCapacity: 50,
      isPrivate: false,
      isPremium: false,
      isPremiumExpired: false,
      isClosed: false,
      location: 'Colombo, Western Province',
      createdAtYear: 2026,
      tags: <String>['Acoustic', 'Guitar', 'Fingerstyle'],
      membershipStatus: HobbiesClubMembershipStatus.owner,
      canJoin: false,
      canRequestJoin: false,
    ),
    HobbiesClub._preview(
      id: 'hobbies_my_club_02',
      name: 'Urban Gardening Collective',
      description:
          'Rooftop gardening, balcony planters, organic composting, and seed exchange in metropolitan spaces.',
      category: 'Gardening',
      bannerIndex: 4,
      memberCount: 34,
      maxCapacity: 50,
      isPrivate: false,
      isPremium: false,
      isPremiumExpired: false,
      isClosed: false,
      location: 'Colombo, Western Province',
      createdAtYear: 2026,
      tags: <String>['UrbanGarden', 'Plants', 'Composting'],
      membershipStatus: HobbiesClubMembershipStatus.member,
      canJoin: false,
      canRequestJoin: false,
    ),
  ];
}
