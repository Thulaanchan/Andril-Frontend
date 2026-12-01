import 'package:flutter/foundation.dart';

const Object _unset = Object();

/// Authoritative Club creation quota and entitlement status (CF-06, CF-07, BRD v2.4-R1 §07.1).
///
/// Approved rules:
/// - Free tier accounts may create up to [freeCreationLimit] (5) Clubs.
/// - Premium tier accounts have unlimited Club creations ([isUnlimited] == true).
/// - Free Clubs support up to [freeMemberCapacity] (50) members; Premium Clubs
///   support up to [premiumMemberCapacity] (100) members. All roles count toward capacity.
///
/// Security & Privacy invariants:
/// - Fails closed when [canCreate], [createdClubsCount], or [maxCreationLimit]
///   are unavailable (`null`). Never fabricates `0/5` or client-side entitlement.
@immutable
class HobbiesClubCreationQuota {
  static const int freeCreationLimit = 5;
  static const int freeMemberCapacity = 50;
  static const int premiumMemberCapacity = 100;

  final bool? isPremium;
  final int? createdClubsCount;
  final int? maxCreationLimit;
  final bool? isUnlimited;
  final bool? canCreate;

  const HobbiesClubCreationQuota({
    this.isPremium,
    this.createdClubsCount,
    this.maxCreationLimit,
    this.isUnlimited,
    this.canCreate,
  });

  /// True when quota information is present from a trusted source.
  bool get hasQuotaData =>
      isUnlimited == true ||
      (createdClubsCount != null &&
          createdClubsCount! >= 0 &&
          maxCreationLimit != null &&
          maxCreationLimit! > 0);

  /// True when a finite creation limit has been reached or exceeded.
  bool get isQuotaReached =>
      isUnlimited != true &&
      createdClubsCount != null &&
      maxCreationLimit != null &&
      createdClubsCount! >= maxCreationLimit!;

  /// True only when backend capability explicitly authorizes creation and quota allows.
  bool get isCreationAuthorized =>
      canCreate == true && hasQuotaData && !isQuotaReached;

  /// Remaining club creations when a finite limit is available; `null` when
  /// unlimited or unavailable.
  int? get remainingCreations =>
      (isUnlimited != true &&
              createdClubsCount != null &&
              maxCreationLimit != null)
          ? (maxCreationLimit! - createdClubsCount!).clamp(0, maxCreationLimit!)
          : null;

  HobbiesClubCreationQuota copyWith({
    Object? isPremium = _unset,
    Object? createdClubsCount = _unset,
    Object? maxCreationLimit = _unset,
    Object? isUnlimited = _unset,
    Object? canCreate = _unset,
  }) {
    return HobbiesClubCreationQuota(
      isPremium: identical(isPremium, _unset)
          ? this.isPremium
          : isPremium as bool?,
      createdClubsCount: identical(createdClubsCount, _unset)
          ? this.createdClubsCount
          : createdClubsCount as int?,
      maxCreationLimit: identical(maxCreationLimit, _unset)
          ? this.maxCreationLimit
          : maxCreationLimit as int?,
      isUnlimited: identical(isUnlimited, _unset)
          ? this.isUnlimited
          : isUnlimited as bool?,
      canCreate: identical(canCreate, _unset)
          ? this.canCreate
          : canCreate as bool?,
    );
  }

  /// Redacts detailed usage counts in diagnostic logs.
  @override
  String toString() =>
      'HobbiesClubCreationQuota(canCreate: $canCreate, hasQuotaData: $hasQuotaData, isUnlimited: $isUnlimited)';

  /// Fixture for Free tier account with remaining creation quota (tests only).
  static const HobbiesClubCreationQuota sampleAvailableFreeQuota =
      HobbiesClubCreationQuota(
    isPremium: false,
    createdClubsCount: 2,
    maxCreationLimit: freeCreationLimit,
    isUnlimited: false,
    canCreate: true,
  );

  /// Fixture for Free tier account that has reached the 5-club limit (tests only).
  static const HobbiesClubCreationQuota sampleFreeLimitReachedQuota =
      HobbiesClubCreationQuota(
    isPremium: false,
    createdClubsCount: 5,
    maxCreationLimit: freeCreationLimit,
    isUnlimited: false,
    canCreate: false,
  );

  /// Fixture for Premium tier account with unlimited creation capability (tests only).
  static const HobbiesClubCreationQuota sampleUnlimitedPremiumQuota =
      HobbiesClubCreationQuota(
    isPremium: true,
    createdClubsCount: 6,
    maxCreationLimit: null,
    isUnlimited: true,
    canCreate: true,
  );
}

/// Immutable user-submitted draft payload for Club creation.
///
/// Used purely to hand off validated form inputs to an injected trusted
/// submission callback; never fabricates Club IDs, authority, or success state.
@immutable
class HobbiesClubCreationDraft {
  final String name;
  final String description;
  final String category;
  final bool isPrivate;
  final int bannerIndex;
  final List<String> tags;
  final List<String> rules;

  HobbiesClubCreationDraft({
    required this.name,
    required this.description,
    required this.category,
    required this.isPrivate,
    required this.bannerIndex,
    List<String> tags = const <String>[],
    List<String> rules = const <String>[],
  })  : tags = List<String>.unmodifiable(tags),
        rules = List<String>.unmodifiable(rules);

  /// Redacts club identity, description, and rule text from diagnostics.
  @override
  String toString() =>
      'HobbiesClubCreationDraft(category: $category, isPrivate: $isPrivate, tagCount: ${tags.length}, ruleCount: ${rules.length})';
}

/// Immutable user-submitted draft payload for Club configuration updates.
@immutable
class HobbiesClubEditDraft {
  final String name;
  final String description;
  final String category;
  final List<String> tags;

  HobbiesClubEditDraft({
    required this.name,
    required this.description,
    required this.category,
    List<String> tags = const <String>[],
  }) : tags = List<String>.unmodifiable(tags);

  /// Redacts club identity and description from diagnostics.
  @override
  String toString() =>
      'HobbiesClubEditDraft(category: $category, tagCount: ${tags.length})';
}

/// Supported Hobbies Club categories aligned with [HobbiesClubsDiscoveryScreen].
abstract final class HobbiesClubCategories {
  HobbiesClubCategories._();

  static const List<String> supported = <String>[
    'Photography',
    'Outdoors',
    'Art & Craft',
    'Music & Sound',
    'Gardening',
    'Sports & Fitness',
    'Technology',
    'Reading & Writing',
  ];

  static const List<String> defaultSeedRules = <String>[
    'Be respectful and supportive of fellow enthusiasts.',
    'Keep posts and discussions relevant to this hobby.',
    'No commercial advertisements or spam without organizer approval.',
  ];
}
