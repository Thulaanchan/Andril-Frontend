import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/gallery/domain/entities/hobbies_media.dart';
import 'package:andril_mobile/features/hobbies/profile/domain/entities/hobbies_profile.dart';

void main() {
  group('HobbiesProfile Domain Entity (M3-CP-03E-09)', () {
    test('constructs immutable Hobbies-scoped profile and caps photos to 3', () {
      final profile = HobbiesProfile(
        hobbiesUserId: ' hobbies_user_01 ',
        isHobbiesActivated: true,
        displayName: ' Nethmi ',
        aboutMe: 'Ceramic glazing & acoustic guitar',
        city: 'Kandy',
        interests: const <String>['Pottery', ' ', 'Guitar'],
        preferredLanguages: const <String>['English', 'Sinhala'],
        preferenceTags: const <String>['Morning Sessions'],
        hobbyPhotoUrls: const <String>[
          'https://cdn.example.internal/1.jpg',
          'https://cdn.example.internal/2.jpg',
          'https://cdn.example.internal/3.jpg',
          'https://cdn.example.internal/4.jpg',
        ],
        hobbiesXp: 350,
        targetXp: 500,
        hobbiesLevel: 2,
        flightPoints: 90,
      );

      expect(profile.hobbiesUserId, 'hobbies_user_01');
      expect(profile.moduleId, 'hobbies');
      expect(profile.displayName, 'Nethmi');
      expect(profile.interests, equals(const <String>['Pottery', 'Guitar']));
      expect(profile.hobbyPhotoUrls.length, 3);
      expect(() => profile.interests.add('Chess'), throwsUnsupportedError);
      expect(
        () => profile.hobbyPhotoUrls.add('extra'),
        throwsUnsupportedError,
      );
      expect(profile.hasProfileContent, isTrue);
    });

    test(
        'P01-T08: Rejects empty hobbiesUserId and cross-module identifiers cleanly',
        () {
      expect(
        () => HobbiesProfile(hobbiesUserId: '   '),
        throwsArgumentError,
      );
      expect(
        () => HobbiesProfile(
          hobbiesUserId: 'learning_user_01',
          moduleId: 'learning',
        ),
        throwsArgumentError,
      );
      expect(
        () => HobbiesProfile(
          hobbiesUserId: 'social_user_01',
          moduleId: 'social',
        ),
        throwsArgumentError,
      );
    });

    test(
        'P02: Normalizes missing optional and invalid negative numeric fields to null',
        () {
      final emptyProfile = HobbiesProfile(
        hobbiesUserId: 'hobbies_user_02',
        isHobbiesActivated: true,
        displayName: '   ',
        aboutMe: '',
        city: null,
        hobbiesXp: -10,
        targetXp: 0,
        hobbiesLevel: 0,
        flightPoints: -5,
      );

      expect(emptyProfile.displayName, isNull);
      expect(emptyProfile.aboutMe, isNull);
      expect(emptyProfile.city, isNull);
      expect(emptyProfile.hobbiesXp, isNull);
      expect(emptyProfile.targetXp, isNull);
      expect(emptyProfile.hobbiesLevel, isNull);
      expect(emptyProfile.flightPoints, isNull);
      expect(emptyProfile.hasProfileContent, isFalse);
    });

    test(
        'P01-T01 & P01-T02 & P01-T08 & P01-T14: isTrustedProfile enforces auth, activation, module scope, and non-blank exact identity match',
        () {
      final profile = HobbiesProfile.samplePreviewProfile(
        hobbiesUserId: 'hobbies_owner_01',
      );
      final inactiveProfile = profile.copyWith(isHobbiesActivated: false);

      // P01-T01: Missing (null) expected identity denies validation.
      expect(
        HobbiesProfile.isTrustedProfile(
          profile,
          expectedHobbiesUserId: null,
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isFalse,
      );

      // P01-T02: Blank or mismatched expected identity denies validation.
      expect(
        HobbiesProfile.isTrustedProfile(
          profile,
          expectedHobbiesUserId: '   ',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isFalse,
      );
      expect(
        HobbiesProfile.isTrustedProfile(
          profile,
          expectedHobbiesUserId: 'other_hobbies_user',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isFalse,
      );

      // Explicit boundary auth/activation required (defaults are fail-closed false).
      expect(
        HobbiesProfile.isTrustedProfile(
          profile,
          expectedHobbiesUserId: 'hobbies_owner_01',
        ),
        isFalse,
      );
      expect(
        HobbiesProfile.isTrustedProfile(
          profile,
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: false,
        ),
        isFalse,
      );
      expect(
        HobbiesProfile.isTrustedProfile(
          inactiveProfile,
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isFalse,
      );

      // P01-T08: Cross-module rejection at runtime boundary.
      expect(
        HobbiesProfile.isTrustedProfile(
          profile,
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: true,
          activeModuleId: 'social',
        ),
        isFalse,
      );

      // P01-T14: Explicitly authorized matching identity passes.
      expect(
        HobbiesProfile.isTrustedProfile(
          profile,
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isTrue,
      );
    });

    test('toString is redacted and excludes sensitive profile values', () {
      final profile = HobbiesProfile.samplePreviewProfile(
        hobbiesUserId: 'secret_hobbies_id_99',
        displayName: 'Secret Name',
      );
      final summary = profile.toString();
      expect(summary, contains('HobbiesProfile'));
      expect(summary, isNot(contains('secret_hobbies_id_99')));
      expect(summary, isNot(contains('Secret Name')));
      expect(summary, isNot(contains('Kandy')));
    });
  });

  group('HobbiesProfileGalleryPreviewResult Contract (P07)', () {
    final List<HobbiesMedia> fiveItems = List<HobbiesMedia>.generate(
      5,
      (int i) => HobbiesMedia(
        id: 'media_$i',
        title: 'Hobby Shot $i',
        hobbyTag: 'Pottery',
      ),
    );

    test(
        'preserves immutable 3-item inline collection without exposing sensitive values in toString',
        () {
      final result = HobbiesProfileGalleryPreviewResult(
        hobbiesUserId: ' hobbies_owner_01 ',
        moduleId: 'hobbies',
        isAuthorizedByBoundary: true,
        items: fiveItems,
      );

      expect(result.hobbiesUserId, 'hobbies_owner_01');
      expect(result.moduleId, 'hobbies');
      expect(result.items, hasLength(3));
      expect(() => result.items.add(fiveItems.first), throwsUnsupportedError);
      expect(result.toString(), isNot(contains('hobbies_owner_01')));
      expect(result.toString(), isNot(contains('Hobby Shot')));
    });

    test(
        'isTrustedGalleryPreview rejects missing, blank, mismatched, cross-module, unavailable, and unauthenticated/non-boundary payloads',
        () {
      // Missing gallery identity
      expect(
        HobbiesProfileGalleryPreviewResult.isTrustedGalleryPreview(
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: null,
            isAuthorizedByBoundary: true,
            items: fiveItems,
          ),
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isFalse,
      );

      // Blank gallery identity
      expect(
        HobbiesProfileGalleryPreviewResult.isTrustedGalleryPreview(
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: '   ',
            isAuthorizedByBoundary: true,
            items: fiveItems,
          ),
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isFalse,
      );

      // Mismatched gallery identity
      expect(
        HobbiesProfileGalleryPreviewResult.isTrustedGalleryPreview(
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'other_user',
            isAuthorizedByBoundary: true,
            items: fiveItems,
          ),
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isFalse,
      );

      // Cross-module scope
      expect(
        HobbiesProfileGalleryPreviewResult.isTrustedGalleryPreview(
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_owner_01',
            moduleId: 'learning',
            isAuthorizedByBoundary: true,
            items: fiveItems,
          ),
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isFalse,
      );

      // Arbitrary owner ID without trusted M2 boundary authorization
      expect(
        HobbiesProfileGalleryPreviewResult.isTrustedGalleryPreview(
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_owner_01',
            isAuthorizedByBoundary: false,
            items: fiveItems,
          ),
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isFalse,
      );

      // Unavailable sentinel
      expect(
        HobbiesProfileGalleryPreviewResult.isTrustedGalleryPreview(
          HobbiesProfileGalleryPreviewResult.unavailable(),
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isFalse,
      );

      // Trusted boundary + matching identity passes
      expect(
        HobbiesProfileGalleryPreviewResult.isTrustedGalleryPreview(
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_owner_01',
            isAuthorizedByBoundary: true,
            items: fiveItems,
          ),
          expectedHobbiesUserId: 'hobbies_owner_01',
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        isTrue,
      );
    });
  });
}
