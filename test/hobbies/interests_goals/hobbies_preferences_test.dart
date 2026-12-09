import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/interests_goals/domain/entities/hobbies_preferences.dart';
import 'package:andril_mobile/features/hobbies/interests_goals/presentation/screens/hobbies_preferences_screen.dart';

void main() {
  group('HobbiesPreferencesPolicy (Task 02 & T2-B05 Option A)', () {
    test(
        'provisional catalogue matches approved 12 categories / 60 interests / 10 goals',
        () {
      const cat = HobbiesPreferencesPolicy.provisionalSeedCatalogue;
      expect(cat.isAcceptedForProduction, isFalse);
      expect(
        cat.categories.length,
        HobbiesPreferencesPolicy.approvedCategoryCount,
      );
      expect(
        cat.allInterests.length,
        HobbiesPreferencesPolicy.approvedInterestCount,
      );
      expect(cat.goals.length, HobbiesPreferencesPolicy.approvedGoalCount);
      expect(HobbiesPreferencesPolicy.minimumSelections, 0);
    });

    test(
      'Skip completes initial empty setup with 0 selections and no auto-select',
      () {
        const empty = HobbiesPreferences();
        final skipped = HobbiesPreferencesPolicy.applySkip(empty);
        expect(skipped.hasCompletedSetup, isTrue);
        expect(skipped.selectedInterestIds, isEmpty);
        expect(skipped.selectedGoalIds, isEmpty);
      },
    );

    test(
      'T2-B05 Option A: Skip preserves existing nonempty saved selections',
      () {
        const existing = HobbiesPreferences(
          revision: 2,
          hasCompletedSetup: false,
          selectedInterestIds: <String>['street_photography'],
          selectedGoalIds: <String>['discover_places'],
          retiredPreservedInterestIds: <String>['legacy_retired_item'],
        );
        final skipped = HobbiesPreferencesPolicy.applySkip(existing);
        expect(skipped.hasCompletedSetup, isTrue);
        expect(skipped.selectedInterestIds, <String>['street_photography']);
        expect(skipped.selectedGoalIds, <String>['discover_places']);
        expect(skipped.retiredPreservedInterestIds, <String>[
          'legacy_retired_item',
        ]);
      },
    );

    test(
        'Explicit Clear resets selections separately from Skip and bumps revision',
        () {
      const existing = HobbiesPreferences(
        revision: 2,
        hasCompletedSetup: true,
        selectedInterestIds: <String>['chess'],
      );
      final cleared = HobbiesPreferencesPolicy.applyExplicitClear(existing);
      expect(cleared.selectedInterestIds, isEmpty);
      expect(cleared.revision, 3);
    });

    test(
        'applySave rejects provisional catalogue, cross-module, stale rev, and retired selection',
        () {
      const existing = HobbiesPreferences(revision: 1);
      const draft = HobbiesPreferences(selectedInterestIds: <String>['chess']);

      expect(
        () => HobbiesPreferencesPolicy.applySave(
          existing: existing,
          draft: draft,
          catalogue: HobbiesPreferencesPolicy.provisionalSeedCatalogue,
          expectedRevision: 1,
        ),
        throwsStateError,
      );

      const accepted = HobbiesPreferencesCatalogue(
        version: 'accepted-1',
        isAcceptedForProduction: true,
        categories: <HobbiesInterestCategory>[
          HobbiesInterestCategory(
            id: 'cat',
            title: 'Cat',
            interests: <HobbiesInterestItem>[
              HobbiesInterestItem(
                id: 'chess',
                label: 'Chess',
                categoryId: 'cat',
              ),
              HobbiesInterestItem(
                id: 'old_retired',
                label: 'Old',
                categoryId: 'cat',
                isRetired: true,
              ),
            ],
          ),
        ],
        goals: <HobbiesGoalItem>[],
      );

      expect(
        () => HobbiesPreferencesPolicy.applySave(
          existing: existing,
          draft: draft,
          catalogue: accepted,
          expectedRevision: 0,
        ),
        throwsStateError,
      );

      expect(
        () => HobbiesPreferencesPolicy.applySave(
          existing: existing,
          draft: const HobbiesPreferences(
            selectedInterestIds: <String>['old_retired'],
          ),
          catalogue: accepted,
          expectedRevision: 1,
        ),
        throwsArgumentError,
      );
    });
  });

  group('HobbiesPreferencesScreen', () {
    testWidgets(
      'shows provisional banner and keeps Save disabled when unaccepted',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesPreferencesScreen(
              screenState: HobbiesPreferencesScreenState.ready,
              onSkipPreferences: (_) {},
              onClearPreferences: (_) {},
            ),
          ),
        );
        expect(
          find.byKey(const Key('hobbies_preferences_provisional_banner')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('hobbies_preferences_save_button')),
          300.0,
        );
        final saveButton = tester.widget<FilledButton>(
          find.byKey(const Key('hobbies_preferences_save_button')),
        );
        expect(saveButton.onPressed, isNull);
      },
    );
  });
}
