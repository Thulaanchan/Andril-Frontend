import 'package:flutter/foundation.dart';

import 'package:andril_mobile/features/hobbies/gallery/domain/entities/hobbies_media.dart';

/// Immutable, module-scoped Hobbies identity and profile projection (CF-01 / CF-02).
///
/// Security & Isolation Invariants:
/// - Strictly scoped to [moduleScope] (`'hobbies'`). Constructing with any other
///   module identifier throws [ArgumentError] to enforce fail-closed isolation.
/// - Account-wide identifiers are excluded so global account identity is never
///   disclosed through Hobbies profile surfaces.
/// - Missing optional fields remain `null` rather than substituting fabricated
///   demo defaults.
/// - [toString] is redacted so no personal identity, bio, city, or media URLs
///   leak into logs or diagnostics.
@immutable
class HobbiesProfile {
  /// Canonical module scope for Hobbies profiles.
  static const String moduleScope = 'hobbies';

  /// Maximum character guidance aligned with M2 initial Hobbies profile setup.
  static const int maxAboutMeLength = 100;

  /// Maximum inline profile hobby photo slots aligned with Screen 14 setup.
  static const int maxHobbyPhotos = 3;

  /// Trusted Hobbies-scoped user identifier issued by M2 authority.
  final String hobbiesUserId;

  /// Module scope identifier (invariant: strictly `'hobbies'`).
  final String moduleId;

  /// Authoritative Hobbies activation flag from M2 access boundary.
  final bool isHobbiesActivated;

  /// Authorized Hobbies module display name, or `null` if unavailable.
  final String? displayName;

  /// Optional Hobbies biography text, or `null` if omitted/unavailable.
  final String? aboutMe;

  /// Optional city or region label, or `null` if hidden/unavailable.
  final String? city;

  /// Optional authorized avatar URL/URI, or `null` if no photo is set.
  final String? avatarUrl;

  /// Optional avatar preset key (e.g. `'explorer'`, `'photographer'`).
  final String? avatarPresetKey;

  /// Optional Hobbies skill/experience level indicator (CF-02).
  final String? skillLevel;

  /// Optional weekly hobby time goal summary (CF-02).
  final String? weeklyGoalSummary;

  /// Optional preferred availability window (CF-02).
  final String? preferredAvailability;

  /// Unmodifiable list of authorized Hobbies interests (CF-02).
  final List<String> interests;

  /// Unmodifiable list of authorized communication languages (CF-02).
  final List<String> preferredLanguages;

  /// Unmodifiable list of additional preference labels (CF-02).
  final List<String> preferenceTags;

  /// Unmodifiable list of up to 3 authorized Hobbies photo URIs.
  final List<String> hobbyPhotoUrls;

  /// Optional M2-supplied discoverability visibility flag.
  final bool? isDiscoverable;

  /// Optional M2-supplied connections-only visibility flag.
  final bool? isConnectionsOnly;

  /// Optional M2-supplied city-on-map contribution visibility flag.
  final bool? allowMapCityVisibility;

  /// Optional server-authoritative Hobbies XP balance (`null` when unavailable).
  final int? hobbiesXp;

  /// Optional server-authoritative next-milestone XP target.
  final int? targetXp;

  /// Optional server-authoritative Hobbies level (`null` when unavailable).
  final int? hobbiesLevel;

  /// Optional server-authoritative Flight Points balance (`null` when unavailable).
  final int? flightPoints;

  HobbiesProfile({
    required String hobbiesUserId,
    String moduleId = moduleScope,
    this.isHobbiesActivated = false,
    String? displayName,
    String? aboutMe,
    String? city,
    String? avatarUrl,
    String? avatarPresetKey,
    String? skillLevel,
    String? weeklyGoalSummary,
    String? preferredAvailability,
    List<String> interests = const <String>[],
    List<String> preferredLanguages = const <String>[],
    List<String> preferenceTags = const <String>[],
    List<String> hobbyPhotoUrls = const <String>[],
    this.isDiscoverable,
    this.isConnectionsOnly,
    this.allowMapCityVisibility,
    int? hobbiesXp,
    int? targetXp,
    int? hobbiesLevel,
    int? flightPoints,
  })  : hobbiesUserId = _requireNonEmptyId(hobbiesUserId),
        moduleId = _requireHobbiesModule(moduleId),
        displayName = _normalizeNullableText(displayName),
        aboutMe = _normalizeNullableText(aboutMe),
        city = _normalizeNullableText(city),
        avatarUrl = _normalizeNullableText(avatarUrl),
        avatarPresetKey = _normalizeNullableText(avatarPresetKey),
        skillLevel = _normalizeNullableText(skillLevel),
        weeklyGoalSummary = _normalizeNullableText(weeklyGoalSummary),
        preferredAvailability = _normalizeNullableText(preferredAvailability),
        interests = _normalizeList(interests),
        preferredLanguages = _normalizeList(preferredLanguages),
        preferenceTags = _normalizeList(preferenceTags),
        hobbyPhotoUrls = _normalizePhotoUrls(hobbyPhotoUrls),
        hobbiesXp = (hobbiesXp != null && hobbiesXp >= 0) ? hobbiesXp : null,
        targetXp = (targetXp != null && targetXp > 0) ? targetXp : null,
        hobbiesLevel =
            (hobbiesLevel != null && hobbiesLevel > 0) ? hobbiesLevel : null,
        flightPoints =
            (flightPoints != null && flightPoints >= 0) ? flightPoints : null;

  static String _requireNonEmptyId(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        value,
        'hobbiesUserId',
        'hobbiesUserId must not be empty or whitespace-only.',
      );
    }
    return trimmed;
  }

  static String _requireHobbiesModule(String value) {
    final String normalized = value.trim();
    if (normalized != moduleScope) {
      throw ArgumentError.value(
        value,
        'moduleId',
        'HobbiesProfile moduleId must strictly equal "$moduleScope".',
      );
    }
    return normalized;
  }

  static String? _normalizeNullableText(String? value) {
    if (value == null) return null;
    final String trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static List<String> _normalizeList(List<String> values) {
    return List<String>.unmodifiable(
      values
          .map((String item) => item.trim())
          .where((String item) => item.isNotEmpty),
    );
  }

  static List<String> _normalizePhotoUrls(List<String> urls) {
    return List<String>.unmodifiable(
      urls
          .map((String url) => url.trim())
          .where((String url) => url.isNotEmpty)
          .take(maxHobbyPhotos),
    );
  }

  /// Whether at least one Hobbies-specific profile presentation field is populated.
  bool get hasProfileContent =>
      displayName != null ||
      aboutMe != null ||
      city != null ||
      avatarUrl != null ||
      avatarPresetKey != null ||
      skillLevel != null ||
      weeklyGoalSummary != null ||
      preferredAvailability != null ||
      interests.isNotEmpty ||
      preferredLanguages.isNotEmpty ||
      preferenceTags.isNotEmpty ||
      hobbyPhotoUrls.isNotEmpty;

  /// Verifies strict scope, explicit boundary authorization, and exact caller
  /// identity matching before exposing profile data.
  ///
  /// Fails closed if [isAuthenticated] or [isHobbiesActivated] is false, if
  /// [activeModuleId] != [moduleScope] (`'hobbies'`), if [expectedHobbiesUserId]
  /// is null or blank, or if [profile] lacks matching trusted identity.
  static bool isTrustedProfile(
    HobbiesProfile? profile, {
    required String? expectedHobbiesUserId,
    bool isAuthenticated = false,
    bool isHobbiesActivated = false,
    String activeModuleId = moduleScope,
  }) {
    if (!isAuthenticated || !isHobbiesActivated) return false;
    if (activeModuleId.trim() != moduleScope) return false;
    if (profile == null) return false;
    if (profile.moduleId != moduleScope) return false;
    if (!profile.isHobbiesActivated) return false;
    final String profileUserId = profile.hobbiesUserId.trim();
    if (profileUserId.isEmpty) return false;
    if (expectedHobbiesUserId == null) return false;
    final String expectedTrimmed = expectedHobbiesUserId.trim();
    if (expectedTrimmed.isEmpty) return false;
    return profileUserId == expectedTrimmed;
  }

  /// Explicit preview fixture strictly for automated tests and isolated previews.
  static HobbiesProfile samplePreviewProfile({
    String hobbiesUserId = 'hobbies_user_01',
    String displayName = 'Nethmi Perera',
  }) {
    return HobbiesProfile(
      hobbiesUserId: hobbiesUserId,
      isHobbiesActivated: true,
      displayName: displayName,
      aboutMe: 'Acoustic guitar, ceramic glazing, and weekend botanical walks.',
      city: 'Kandy, Sri Lanka',
      avatarPresetKey: 'photographer',
      skillLevel: 'Intermediate',
      weeklyGoalSummary: '3-5 hrs/week',
      preferredAvailability: 'Weekends & Evenings',
      interests: const <String>[
        'Photography',
        'Pottery',
        'Acoustic Music',
      ],
      preferredLanguages: const <String>['English', 'Sinhala'],
      preferenceTags: const <String>['Small-Group Workshops', 'Outdoor Trails'],
      hobbyPhotoUrls: const <String>[
        'https://cdn.example.internal/hobbies/photo_1.jpg',
        'https://cdn.example.internal/hobbies/photo_2.jpg',
      ],
      isDiscoverable: true,
      isConnectionsOnly: false,
      allowMapCityVisibility: true,
      hobbiesXp: 420,
      targetXp: 600,
      hobbiesLevel: 3,
      flightPoints: 185,
    );
  }

  HobbiesProfile copyWith({
    String? hobbiesUserId,
    bool? isHobbiesActivated,
    String? displayName,
    bool clearDisplayName = false,
    String? aboutMe,
    bool clearAboutMe = false,
    String? city,
    bool clearCity = false,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    String? avatarPresetKey,
    bool clearAvatarPresetKey = false,
    String? skillLevel,
    bool clearSkillLevel = false,
    String? weeklyGoalSummary,
    bool clearWeeklyGoalSummary = false,
    String? preferredAvailability,
    bool clearPreferredAvailability = false,
    List<String>? interests,
    List<String>? preferredLanguages,
    List<String>? preferenceTags,
    List<String>? hobbyPhotoUrls,
    bool? isDiscoverable,
    bool clearIsDiscoverable = false,
    bool? isConnectionsOnly,
    bool clearIsConnectionsOnly = false,
    bool? allowMapCityVisibility,
    bool clearAllowMapCityVisibility = false,
    int? hobbiesXp,
    bool clearHobbiesXp = false,
    int? targetXp,
    bool clearTargetXp = false,
    int? hobbiesLevel,
    bool clearHobbiesLevel = false,
    int? flightPoints,
    bool clearFlightPoints = false,
  }) {
    return HobbiesProfile(
      hobbiesUserId: hobbiesUserId ?? this.hobbiesUserId,
      moduleId: moduleScope,
      isHobbiesActivated: isHobbiesActivated ?? this.isHobbiesActivated,
      displayName: clearDisplayName ? null : (displayName ?? this.displayName),
      aboutMe: clearAboutMe ? null : (aboutMe ?? this.aboutMe),
      city: clearCity ? null : (city ?? this.city),
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      avatarPresetKey: clearAvatarPresetKey
          ? null
          : (avatarPresetKey ?? this.avatarPresetKey),
      skillLevel: clearSkillLevel ? null : (skillLevel ?? this.skillLevel),
      weeklyGoalSummary: clearWeeklyGoalSummary
          ? null
          : (weeklyGoalSummary ?? this.weeklyGoalSummary),
      preferredAvailability: clearPreferredAvailability
          ? null
          : (preferredAvailability ?? this.preferredAvailability),
      interests: interests ?? this.interests,
      preferredLanguages: preferredLanguages ?? this.preferredLanguages,
      preferenceTags: preferenceTags ?? this.preferenceTags,
      hobbyPhotoUrls: hobbyPhotoUrls ?? this.hobbyPhotoUrls,
      isDiscoverable:
          clearIsDiscoverable ? null : (isDiscoverable ?? this.isDiscoverable),
      isConnectionsOnly: clearIsConnectionsOnly
          ? null
          : (isConnectionsOnly ?? this.isConnectionsOnly),
      allowMapCityVisibility: clearAllowMapCityVisibility
          ? null
          : (allowMapCityVisibility ?? this.allowMapCityVisibility),
      hobbiesXp: clearHobbiesXp ? null : (hobbiesXp ?? this.hobbiesXp),
      targetXp: clearTargetXp ? null : (targetXp ?? this.targetXp),
      hobbiesLevel:
          clearHobbiesLevel ? null : (hobbiesLevel ?? this.hobbiesLevel),
      flightPoints:
          clearFlightPoints ? null : (flightPoints ?? this.flightPoints),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HobbiesProfile &&
        other.hobbiesUserId == hobbiesUserId &&
        other.moduleId == moduleId &&
        other.isHobbiesActivated == isHobbiesActivated &&
        other.displayName == displayName &&
        other.aboutMe == aboutMe &&
        other.city == city &&
        other.avatarUrl == avatarUrl &&
        other.avatarPresetKey == avatarPresetKey &&
        other.skillLevel == skillLevel &&
        other.weeklyGoalSummary == weeklyGoalSummary &&
        other.preferredAvailability == preferredAvailability &&
        listEquals(other.interests, interests) &&
        listEquals(other.preferredLanguages, preferredLanguages) &&
        listEquals(other.preferenceTags, preferenceTags) &&
        listEquals(other.hobbyPhotoUrls, hobbyPhotoUrls) &&
        other.isDiscoverable == isDiscoverable &&
        other.isConnectionsOnly == isConnectionsOnly &&
        other.allowMapCityVisibility == allowMapCityVisibility &&
        other.hobbiesXp == hobbiesXp &&
        other.targetXp == targetXp &&
        other.hobbiesLevel == hobbiesLevel &&
        other.flightPoints == flightPoints;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
        hobbiesUserId,
        moduleId,
        isHobbiesActivated,
        displayName,
        aboutMe,
        city,
        avatarUrl,
        avatarPresetKey,
        skillLevel,
        weeklyGoalSummary,
        preferredAvailability,
        Object.hashAll(interests),
        Object.hashAll(preferredLanguages),
        Object.hashAll(preferenceTags),
        Object.hashAll(hobbyPhotoUrls),
        isDiscoverable,
        isConnectionsOnly,
        allowMapCityVisibility,
        hobbiesXp,
        targetXp,
        hobbiesLevel,
        flightPoints,
      ]);

  @override
  String toString() =>
      'HobbiesProfile(isHobbiesActivated: $isHobbiesActivated, interestCount: ${interests.length})';
}

/// Ownership-bound inline gallery preview contract scoped strictly to Hobbies
/// Profile presentation (`M3-CP-03E-09-R04` / P07).
///
/// Security & Ownership Invariants:
/// - Does not modify [HobbiesMedia] or cap the full HOB-01 Gallery view.
/// - Preserves an immutable collection of at most [HobbiesProfile.maxHobbyPhotos]
///   inline preview items.
/// - Requires explicit identity binding ([hobbiesUserId]), `'hobbies'` module
///   scope ([moduleId]), and boundary authorization ([isAuthorizedByBoundary])
///   matching the trusted active M2 session/module boundary.
@immutable
class HobbiesProfileGalleryPreviewResult {
  /// Trusted Hobbies-scoped user identifier associated with this preview.
  final String? hobbiesUserId;

  /// Module scope associated with this preview (must equal `'hobbies'`).
  final String? moduleId;

  /// Immutable inline preview items (at most [HobbiesProfile.maxHobbyPhotos]).
  final List<HobbiesMedia> items;

  /// Explicit evidence from the trusted M2 session/backend boundary that this
  /// preview was retrieved for an authorized caller. An arbitrary [hobbiesUserId]
  /// string alone never proves backend authorization.
  final bool isAuthorizedByBoundary;

  /// Whether upstream Hobbies media integration is connected.
  final bool isIntegrationAvailable;

  HobbiesProfileGalleryPreviewResult({
    String? hobbiesUserId,
    String? moduleId = HobbiesProfile.moduleScope,
    List<HobbiesMedia> items = const <HobbiesMedia>[],
    this.isAuthorizedByBoundary = false,
    this.isIntegrationAvailable = true,
  })  : hobbiesUserId = hobbiesUserId?.trim(),
        moduleId = moduleId?.trim(),
        items = List<HobbiesMedia>.unmodifiable(
          items.take(HobbiesProfile.maxHobbyPhotos),
        );

  /// Fail-closed unavailable sentinel when upstream gallery integration is
  /// unconnected or disabled.
  HobbiesProfileGalleryPreviewResult.unavailable()
      : hobbiesUserId = null,
        moduleId = null,
        items = const <HobbiesMedia>[],
        isAuthorizedByBoundary = false,
        isIntegrationAvailable = false;

  /// Validates explicit M2 boundary authorization, module scope, and matching
  /// Hobbies user identity before exposing inline gallery preview items.
  static bool isTrustedGalleryPreview(
    HobbiesProfileGalleryPreviewResult? preview, {
    required String? expectedHobbiesUserId,
    bool isAuthenticated = false,
    bool isHobbiesActivated = false,
    String activeModuleId = HobbiesProfile.moduleScope,
  }) {
    if (!isAuthenticated || !isHobbiesActivated) return false;
    if (activeModuleId.trim() != HobbiesProfile.moduleScope) return false;
    if (preview == null) return false;
    if (!preview.isIntegrationAvailable) return false;
    if (!preview.isAuthorizedByBoundary) return false;
    if (preview.moduleId != HobbiesProfile.moduleScope) return false;

    final String? previewUserId = preview.hobbiesUserId;
    if (previewUserId == null || previewUserId.isEmpty) return false;
    if (expectedHobbiesUserId == null) return false;
    final String expectedTrimmed = expectedHobbiesUserId.trim();
    if (expectedTrimmed.isEmpty) return false;
    return previewUserId == expectedTrimmed;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HobbiesProfileGalleryPreviewResult &&
        other.hobbiesUserId == hobbiesUserId &&
        other.moduleId == moduleId &&
        other.isAuthorizedByBoundary == isAuthorizedByBoundary &&
        other.isIntegrationAvailable == isIntegrationAvailable &&
        listEquals(other.items, items);
  }

  @override
  int get hashCode => Object.hash(
        hobbiesUserId,
        moduleId,
        isAuthorizedByBoundary,
        isIntegrationAvailable,
        Object.hashAll(items),
      );

  @override
  String toString() =>
      'HobbiesProfileGalleryPreviewResult(isIntegrationAvailable: $isIntegrationAvailable, itemCount: ${items.length})';
}
