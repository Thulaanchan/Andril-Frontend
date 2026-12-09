import 'package:flutter/foundation.dart';

/// Optional per-interest skill level (`Task 02`, `T2-B04`).
enum HobbiesInterestExperienceLevel {
  beginner('beginner', 'Beginner'),
  intermediate('intermediate', 'Intermediate'),
  advanced('advanced', 'Advanced');

  const HobbiesInterestExperienceLevel(this.wireName, this.label);

  final String wireName;
  final String label;
}

/// Optional activity style preference within the Hobbies module.
enum HobbiesActivityPreference {
  solo('solo', 'Solo'),
  groupClubs('group_clubs', 'Clubs & Groups'),
  mapExploration('map_exploration', 'Local Map Exploration');

  const HobbiesActivityPreference(this.wireName, this.label);

  final String wireName;
  final String label;
}

/// Optional schedule availability within the Hobbies module.
enum HobbiesAvailabilityPreference {
  weekdays('weekdays', 'Weekdays'),
  weekends('weekends', 'Weekends'),
  evenings('evenings', 'Evenings'),
  flexible('flexible', 'Flexible');

  const HobbiesAvailabilityPreference(this.wireName, this.label);

  final String wireName;
  final String label;
}

/// Immutable interest catalogue item.
@immutable
class HobbiesInterestItem {
  const HobbiesInterestItem({
    required this.id,
    required this.label,
    required this.categoryId,
    this.isRetired = false,
  });

  final String id;
  final String label;
  final String categoryId;
  final bool isRetired;
}

/// Immutable interest category in the Hobbies preference catalogue.
@immutable
class HobbiesInterestCategory {
  const HobbiesInterestCategory({
    required this.id,
    required this.title,
    required this.interests,
  });

  final String id;
  final String title;
  final List<HobbiesInterestItem> interests;
}

/// Immutable optional goal in the Hobbies preference catalogue.
@immutable
class HobbiesGoalItem {
  const HobbiesGoalItem({
    required this.id,
    required this.title,
    this.isRetired = false,
  });

  final String id;
  final String title;
  final bool isRetired;
}

/// Version-controlled Hobbies preference catalogue (`Task 02 / T2-B04`).
///
/// Provisional seed catalogues (`isAcceptedForProduction = false`) must never
/// be activated for production persistence without exact-record backend sign-off.
@immutable
class HobbiesPreferencesCatalogue {
  const HobbiesPreferencesCatalogue({
    required this.version,
    required this.categories,
    required this.goals,
    this.isAcceptedForProduction = false,
  });

  final String version;
  final List<HobbiesInterestCategory> categories;
  final List<HobbiesGoalItem> goals;

  /// Explicit gate required before production save/onboarding activation.
  final bool isAcceptedForProduction;

  Iterable<HobbiesInterestItem> get allInterests sync* {
    for (final category in categories) {
      yield* category.interests;
    }
  }

  HobbiesInterestItem? findInterestById(String id) {
    for (final interest in allInterests) {
      if (interest.id == id) return interest;
    }
    return null;
  }

  HobbiesGoalItem? findGoalById(String id) {
    for (final goal in goals) {
      if (goal.id == id) return goal;
    }
    return null;
  }
}

/// Saved or staged Hobbies preferences scoped strictly to the Hobbies module.
@immutable
class HobbiesPreferences {
  const HobbiesPreferences({
    this.moduleScope = 'hobbies',
    this.isDiscoverableForConnections = false,
    this.revision = 0,
    this.hasCompletedSetup = false,
    this.selectedInterestIds = const <String>[],
    this.experienceLevelsByInterest =
        const <String, HobbiesInterestExperienceLevel>{},
    this.selectedGoalIds = const <String>[],
    this.activityPreferences = const <HobbiesActivityPreference>{},
    this.availabilityPreferences = const <HobbiesAvailabilityPreference>{},
    this.retiredPreservedInterestIds = const <String>[],
    this.retiredPreservedGoalIds = const <String>[],
  });

  final String moduleScope;
  final bool isDiscoverableForConnections;
  final int revision;
  final bool hasCompletedSetup;
  final List<String> selectedInterestIds;
  final Map<String, HobbiesInterestExperienceLevel> experienceLevelsByInterest;
  final List<String> selectedGoalIds;
  final Set<HobbiesActivityPreference> activityPreferences;
  final Set<HobbiesAvailabilityPreference> availabilityPreferences;
  final List<String> retiredPreservedInterestIds;
  final List<String> retiredPreservedGoalIds;

  bool get hasAnySelection =>
      selectedInterestIds.isNotEmpty ||
      selectedGoalIds.isNotEmpty ||
      activityPreferences.isNotEmpty ||
      availabilityPreferences.isNotEmpty ||
      retiredPreservedInterestIds.isNotEmpty ||
      retiredPreservedGoalIds.isNotEmpty;

  HobbiesPreferences copyWith({
    String? moduleScope,
    bool? isDiscoverableForConnections,
    int? revision,
    bool? hasCompletedSetup,
    List<String>? selectedInterestIds,
    Map<String, HobbiesInterestExperienceLevel>? experienceLevelsByInterest,
    List<String>? selectedGoalIds,
    Set<HobbiesActivityPreference>? activityPreferences,
    Set<HobbiesAvailabilityPreference>? availabilityPreferences,
    List<String>? retiredPreservedInterestIds,
    List<String>? retiredPreservedGoalIds,
  }) {
    return HobbiesPreferences(
      moduleScope: moduleScope ?? this.moduleScope,
      isDiscoverableForConnections:
          isDiscoverableForConnections ?? this.isDiscoverableForConnections,
      revision: revision ?? this.revision,
      hasCompletedSetup: hasCompletedSetup ?? this.hasCompletedSetup,
      selectedInterestIds: selectedInterestIds ?? this.selectedInterestIds,
      experienceLevelsByInterest:
          experienceLevelsByInterest ?? this.experienceLevelsByInterest,
      selectedGoalIds: selectedGoalIds ?? this.selectedGoalIds,
      activityPreferences: activityPreferences ?? this.activityPreferences,
      availabilityPreferences:
          availabilityPreferences ?? this.availabilityPreferences,
      retiredPreservedInterestIds:
          retiredPreservedInterestIds ?? this.retiredPreservedInterestIds,
      retiredPreservedGoalIds:
          retiredPreservedGoalIds ?? this.retiredPreservedGoalIds,
    );
  }
}

/// Binding Task 02 & T2-B05 Option A policy evaluator for Hobbies preferences.
abstract final class HobbiesPreferencesPolicy {
  static const int approvedCategoryCount = 12;
  static const int approvedInterestCount = 60;
  static const int approvedGoalCount = 10;

  /// Approved rule: zero minimum selections (`Task 02`, `T2-B04`).
  static const int minimumSelections = 0;

  static const String provisionalCatalogueNotice =
      'Provisional Hobbies catalogue labels are pending exact-record backend acceptance. Saving to production remains unavailable until backend preference contracts are published.';

  /// Provisional 12 categories / 60 interests / 10 optional goals structure
  /// matching approved Task 02 counts (`isAcceptedForProduction = false`).
  static const HobbiesPreferencesCatalogue
  provisionalSeedCatalogue = HobbiesPreferencesCatalogue(
    version: '2026.12-provisional-v1',
    isAcceptedForProduction: false,
    categories: <HobbiesInterestCategory>[
      HobbiesInterestCategory(
        id: 'photography_visual',
        title: 'Photography & Visual Arts',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'street_photography',
            label: 'Street Photography',
            categoryId: 'photography_visual',
          ),
          HobbiesInterestItem(
            id: 'nature_wildlife_photo',
            label: 'Nature Photography',
            categoryId: 'photography_visual',
          ),
          HobbiesInterestItem(
            id: 'film_photography',
            label: 'Film Photography',
            categoryId: 'photography_visual',
          ),
          HobbiesInterestItem(
            id: 'portrait_photography',
            label: 'Portrait Photography',
            categoryId: 'photography_visual',
          ),
          HobbiesInterestItem(
            id: 'urban_sketching',
            label: 'Urban Sketching',
            categoryId: 'photography_visual',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'arts_crafts',
        title: 'Fine Arts & Crafts',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'watercolor_painting',
            label: 'Watercolor Painting',
            categoryId: 'arts_crafts',
          ),
          HobbiesInterestItem(
            id: 'pottery_ceramics',
            label: 'Pottery & Ceramics',
            categoryId: 'arts_crafts',
          ),
          HobbiesInterestItem(
            id: 'calligraphy',
            label: 'Calligraphy',
            categoryId: 'arts_crafts',
          ),
          HobbiesInterestItem(
            id: 'origami_papercraft',
            label: 'Origami & Papercraft',
            categoryId: 'arts_crafts',
          ),
          HobbiesInterestItem(
            id: 'textile_embroidery',
            label: 'Embroidery',
            categoryId: 'arts_crafts',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'music_audio',
        title: 'Music & Audio',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'acoustic_guitar',
            label: 'Acoustic Guitar',
            categoryId: 'music_audio',
          ),
          HobbiesInterestItem(
            id: 'piano_keyboard',
            label: 'Piano & Keyboard',
            categoryId: 'music_audio',
          ),
          HobbiesInterestItem(
            id: 'vinyl_collecting',
            label: 'Vinyl Collecting',
            categoryId: 'music_audio',
          ),
          HobbiesInterestItem(
            id: 'indie_music_jams',
            label: 'Indie Jam Sessions',
            categoryId: 'music_audio',
          ),
          HobbiesInterestItem(
            id: 'field_recording',
            label: 'Field Recording',
            categoryId: 'music_audio',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'outdoors_trails',
        title: 'Outdoors & Trails',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'day_hiking',
            label: 'Day Hiking',
            categoryId: 'outdoors_trails',
          ),
          HobbiesInterestItem(
            id: 'birdwatching',
            label: 'Birdwatching',
            categoryId: 'outdoors_trails',
          ),
          HobbiesInterestItem(
            id: 'stargazing',
            label: 'Stargazing',
            categoryId: 'outdoors_trails',
          ),
          HobbiesInterestItem(
            id: 'scenic_walking',
            label: 'Scenic City Walks',
            categoryId: 'outdoors_trails',
          ),
          HobbiesInterestItem(
            id: 'cycling_trails',
            label: 'Trail Cycling',
            categoryId: 'outdoors_trails',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'gardening_botany',
        title: 'Gardening & Botany',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'urban_gardening',
            label: 'Urban Gardening',
            categoryId: 'gardening_botany',
          ),
          HobbiesInterestItem(
            id: 'houseplants_care',
            label: 'Houseplants & Terrariums',
            categoryId: 'gardening_botany',
          ),
          HobbiesInterestItem(
            id: 'bonsai_art',
            label: 'Bonsai Care',
            categoryId: 'gardening_botany',
          ),
          HobbiesInterestItem(
            id: 'herb_growing',
            label: 'Kitchen Herbs',
            categoryId: 'gardening_botany',
          ),
          HobbiesInterestItem(
            id: 'botanical_walks',
            label: 'Botanical Gardens',
            categoryId: 'gardening_botany',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'culinary_baking',
        title: 'Culinary & Baking',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'artisan_baking',
            label: 'Sourdough & Baking',
            categoryId: 'culinary_baking',
          ),
          HobbiesInterestItem(
            id: 'specialty_coffee',
            label: 'Specialty Coffee',
            categoryId: 'culinary_baking',
          ),
          HobbiesInterestItem(
            id: 'tea_tasting',
            label: 'Tea Blending',
            categoryId: 'culinary_baking',
          ),
          HobbiesInterestItem(
            id: 'regional_cooking',
            label: 'Regional Cooking',
            categoryId: 'culinary_baking',
          ),
          HobbiesInterestItem(
            id: 'pastry_making',
            label: 'Pastry Making',
            categoryId: 'culinary_baking',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'reading_writing',
        title: 'Reading & Writing',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'book_clubs',
            label: 'Book Clubs',
            categoryId: 'reading_writing',
          ),
          HobbiesInterestItem(
            id: 'creative_writing',
            label: 'Creative Writing',
            categoryId: 'reading_writing',
          ),
          HobbiesInterestItem(
            id: 'poetry_circles',
            label: 'Poetry Circles',
            categoryId: 'reading_writing',
          ),
          HobbiesInterestItem(
            id: 'analog_journaling',
            label: 'Analog Journaling',
            categoryId: 'reading_writing',
          ),
          HobbiesInterestItem(
            id: 'comic_zines',
            label: 'Zines & Illustration',
            categoryId: 'reading_writing',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'games_puzzles',
        title: 'Strategy Games & Puzzles',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'chess',
            label: 'Chess',
            categoryId: 'games_puzzles',
          ),
          HobbiesInterestItem(
            id: 'modern_board_games',
            label: 'Board Games',
            categoryId: 'games_puzzles',
          ),
          HobbiesInterestItem(
            id: 'jigsaw_puzzles',
            label: 'Jigsaw Puzzles',
            categoryId: 'games_puzzles',
          ),
          HobbiesInterestItem(
            id: 'crosswords_logic',
            label: 'Logic Puzzles',
            categoryId: 'games_puzzles',
          ),
          HobbiesInterestItem(
            id: 'trivia_nights',
            label: 'Quiz & Trivia',
            categoryId: 'games_puzzles',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'diy_making',
        title: 'DIY & Maker Crafts',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'woodworking',
            label: 'Woodworking',
            categoryId: 'diy_making',
          ),
          HobbiesInterestItem(
            id: 'leathercraft',
            label: 'Leathercraft',
            categoryId: 'diy_making',
          ),
          HobbiesInterestItem(
            id: 'model_building',
            label: 'Scale Model Building',
            categoryId: 'diy_making',
          ),
          HobbiesInterestItem(
            id: 'retro_restoration',
            label: 'Restoration Crafts',
            categoryId: 'diy_making',
          ),
          HobbiesInterestItem(
            id: '3d_printing_craft',
            label: '3D Printed Crafts',
            categoryId: 'diy_making',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'movement_wellness',
        title: 'Movement & Mindful Recreation',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'recreational_running',
            label: 'Social Running',
            categoryId: 'movement_wellness',
          ),
          HobbiesInterestItem(
            id: 'outdoor_yoga',
            label: 'Park Yoga',
            categoryId: 'movement_wellness',
          ),
          HobbiesInterestItem(
            id: 'casual_badminton',
            label: 'Badminton',
            categoryId: 'movement_wellness',
          ),
          HobbiesInterestItem(
            id: 'swimming_laps',
            label: 'Recreational Swimming',
            categoryId: 'movement_wellness',
          ),
          HobbiesInterestItem(
            id: 'social_dance',
            label: 'Social Dance',
            categoryId: 'movement_wellness',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'heritage_exploration',
        title: 'Architecture & Local Heritage',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'historic_architecture',
            label: 'Historic Architecture',
            categoryId: 'heritage_exploration',
          ),
          HobbiesInterestItem(
            id: 'museum_visits',
            label: 'Museums & Galleries',
            categoryId: 'heritage_exploration',
          ),
          HobbiesInterestItem(
            id: 'cultural_trails',
            label: 'Cultural Trails',
            categoryId: 'heritage_exploration',
          ),
          HobbiesInterestItem(
            id: 'street_murals',
            label: 'Street Art & Murals',
            categoryId: 'heritage_exploration',
          ),
          HobbiesInterestItem(
            id: 'local_landmarks',
            label: 'Hidden Landmarks',
            categoryId: 'heritage_exploration',
          ),
        ],
      ),
      HobbiesInterestCategory(
        id: 'collecting_curating',
        title: 'Collecting & Archiving',
        interests: <HobbiesInterestItem>[
          HobbiesInterestItem(
            id: 'postcards_stamps',
            label: 'Postcards & Stamps',
            categoryId: 'collecting_curating',
          ),
          HobbiesInterestItem(
            id: 'vintage_cameras',
            label: 'Vintage Cameras',
            categoryId: 'collecting_curating',
          ),
          HobbiesInterestItem(
            id: 'mineral_fossils',
            label: 'Minerals & Rocks',
            categoryId: 'collecting_curating',
          ),
          HobbiesInterestItem(
            id: 'mechanical_keyboards',
            label: 'Mechanical Keyboards',
            categoryId: 'collecting_curating',
          ),
          HobbiesInterestItem(
            id: 'fountain_pens',
            label: 'Fountain Pens & Inks',
            categoryId: 'collecting_curating',
          ),
        ],
      ),
    ],
    goals: <HobbiesGoalItem>[
      HobbiesGoalItem(
        id: 'discover_places',
        title: 'Discover local hobby spots',
      ),
      HobbiesGoalItem(id: 'join_club', title: 'Join a welcoming hobby club'),
      HobbiesGoalItem(
        id: 'share_photos',
        title: 'Share verified map & gallery photos',
      ),
      HobbiesGoalItem(id: 'learn_new_craft', title: 'Try a new creative craft'),
      HobbiesGoalItem(
        id: 'weekend_consistency',
        title: 'Build a weekend hobby routine',
      ),
      HobbiesGoalItem(
        id: 'connect_peers',
        title: 'Meet peers with shared interests',
      ),
      HobbiesGoalItem(
        id: 'document_progress',
        title: 'Log creative milestones privately',
      ),
      HobbiesGoalItem(
        id: 'start_local_club',
        title: 'Co-organize a small hobby club',
      ),
      HobbiesGoalItem(
        id: 'explore_nature',
        title: 'Spend more time on outdoor trails',
      ),
      HobbiesGoalItem(
        id: 'digital_detox',
        title: 'Enjoy mindful offline hobby time',
      ),
    ],
  );

  /// Applies `T2-B05 Option A` Skip semantics:
  /// - Initial setup (`!existing.hasAnySelection`) -> completes with 0 selections.
  /// - Existing nonempty preferences -> preserves all saved selections intact.
  /// Never clears, resets, or auto-selects preferences.
  static HobbiesPreferences applySkip(HobbiesPreferences existing) {
    if (existing.moduleScope != 'hobbies') {
      throw StateError('Cross-module preferences mutation is forbidden.');
    }
    if (!existing.hasAnySelection) {
      return existing.copyWith(hasCompletedSetup: true);
    }
    return existing.copyWith(hasCompletedSetup: true);
  }

  /// Separate explicit Clear action (`T2-B05`). Preserves revision lineage
  /// while removing active selections; requires explicit user confirmation.
  static HobbiesPreferences applyExplicitClear(HobbiesPreferences existing) {
    if (existing.moduleScope != 'hobbies') {
      throw StateError('Cross-module preferences mutation is forbidden.');
    }
    return HobbiesPreferences(
      moduleScope: existing.moduleScope,
      revision: existing.revision + 1,
      hasCompletedSetup: existing.hasCompletedSetup,
      selectedInterestIds: const <String>[],
      experienceLevelsByInterest:
          const <String, HobbiesInterestExperienceLevel>{},
      selectedGoalIds: const <String>[],
      activityPreferences: const <HobbiesActivityPreference>{},
      availabilityPreferences: const <HobbiesAvailabilityPreference>{},
      retiredPreservedInterestIds: const <String>[],
      retiredPreservedGoalIds: const <String>[],
    );
  }

  /// Validates and applies a save request strictly inside Hobbies without
  /// touching retired selection preservation or cross-module state.
  static HobbiesPreferences applySave({
    required HobbiesPreferences existing,
    required HobbiesPreferences draft,
    required HobbiesPreferencesCatalogue catalogue,
    required int expectedRevision,
  }) {
    if (existing.moduleScope != 'hobbies' || draft.moduleScope != 'hobbies') {
      throw StateError('Cross-module preference updates are rejected.');
    }
    if (!catalogue.isAcceptedForProduction) {
      throw StateError(
        'Provisional preference catalogue is not yet accepted for production saves.',
      );
    }
    if (expectedRevision != existing.revision) {
      throw StateError(
        'Stale preference revision ($expectedRevision != ${existing.revision}).',
      );
    }

    for (final interestId in draft.selectedInterestIds) {
      final item = catalogue.findInterestById(interestId);
      if (item == null || item.isRetired) {
        throw ArgumentError.value(
          interestId,
          'selectedInterestIds',
          'Unknown or retired interest cannot be newly selected.',
        );
      }
    }
    for (final goalId in draft.selectedGoalIds) {
      final goal = catalogue.findGoalById(goalId);
      if (goal == null || goal.isRetired) {
        throw ArgumentError.value(
          goalId,
          'selectedGoalIds',
          'Unknown or retired goal cannot be newly selected.',
        );
      }
    }

    final allowedIds = draft.selectedInterestIds.toSet();
    final filteredLevels = <String, HobbiesInterestExperienceLevel>{
      for (final entry in draft.experienceLevelsByInterest.entries)
        if (allowedIds.contains(entry.key)) entry.key: entry.value,
    };

    return draft.copyWith(
      moduleScope: 'hobbies',
      revision: existing.revision + 1,
      hasCompletedSetup: true,
      experienceLevelsByInterest: filteredLevels,
      retiredPreservedInterestIds: existing.retiredPreservedInterestIds,
      retiredPreservedGoalIds: existing.retiredPreservedGoalIds,
    );
  }
}
