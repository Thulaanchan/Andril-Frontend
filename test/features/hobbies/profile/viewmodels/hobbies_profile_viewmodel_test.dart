import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/gallery/domain/entities/hobbies_media.dart';
import 'package:andril_mobile/features/hobbies/profile/domain/entities/hobbies_profile.dart';
import 'package:andril_mobile/features/hobbies/profile/viewmodels/hobbies_profile_viewmodel.dart';

void main() {
  group('HobbiesProfileViewModel Security & Lifecycle (M3-CP-03E-09)', () {
    final HobbiesMedia galleryItem = HobbiesMedia(
      id: 'media_1',
      title: 'Clay Bowl Glazing',
      hobbyTag: 'Pottery',
      createdAt: DateTime(2026, 11, 20),
    );

    test(
        'P01-T03 & P01-T04 & P01-T05 & P01-T13: Missing auth, activation, or identity resolver denies loading with 0 resolver invocations',
        () async {
      int profileCalls = 0;
      int galleryCalls = 0;

      // P01-T03: Missing authentication resolver
      final missingAuthVm = HobbiesProfileViewModel(
        profileLoader: () async {
          profileCalls++;
          return HobbiesProfile.samplePreviewProfile();
        },
        galleryPreviewLoader: () async {
          galleryCalls++;
          return <HobbiesMedia>[galleryItem];
        },
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );
      await missingAuthVm.loadProfile();
      expect(missingAuthVm.status, HobbiesProfileStatus.accessDenied);
      expect(missingAuthVm.profile, isNull);
      missingAuthVm.dispose();

      // P01-T04: Missing activation resolver
      final missingActVm = HobbiesProfileViewModel(
        profileLoader: () async {
          profileCalls++;
          return HobbiesProfile.samplePreviewProfile();
        },
        galleryPreviewLoader: () async {
          galleryCalls++;
          return <HobbiesMedia>[galleryItem];
        },
        isAuthenticatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );
      await missingActVm.loadProfile();
      expect(missingActVm.status, HobbiesProfileStatus.accessDenied);
      expect(missingActVm.profile, isNull);
      missingActVm.dispose();

      // P01-T05: Missing or blank expectedHobbiesUserIdResolver
      final missingIdVm = HobbiesProfileViewModel(
        profileLoader: () async {
          profileCalls++;
          return HobbiesProfile.samplePreviewProfile();
        },
        galleryPreviewLoader: () async {
          galleryCalls++;
          return <HobbiesMedia>[galleryItem];
        },
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
      );
      await missingIdVm.loadProfile();
      expect(missingIdVm.status, HobbiesProfileStatus.accessDenied);
      missingIdVm.dispose();

      final blankIdVm = HobbiesProfileViewModel(
        profileLoader: () async {
          profileCalls++;
          return HobbiesProfile.samplePreviewProfile();
        },
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => '   ',
      );
      await blankIdVm.loadProfile();
      expect(blankIdVm.status, HobbiesProfileStatus.accessDenied);
      blankIdVm.dispose();

      // P01-T13: Confirm loaders were never invoked
      expect(profileCalls, 0);
      expect(galleryCalls, 0);
    });

    test('enters unavailable state when authorized identity lacks profileLoader',
        () async {
      final vm = HobbiesProfileViewModel(
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );

      await vm.loadProfile();

      expect(vm.status, HobbiesProfileStatus.unavailable);
      expect(vm.profile, isNull);
      expect(vm.galleryPreview, isEmpty);
      vm.dispose();
    });

    test(
        'P01-T14: Loads authorized profile and gallery preview for matching identity',
        () async {
      final vm = HobbiesProfileViewModel(
        profileLoader: () async => HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_user_01',
        ),
        galleryPreviewLoader: () async => <HobbiesMedia>[galleryItem],
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );

      await vm.loadProfile();

      expect(vm.status, HobbiesProfileStatus.ready);
      expect(vm.profile?.displayName, 'Nethmi Perera');
      expect(vm.galleryPreview, hasLength(1));
      expect(vm.isGalleryUnavailable, isFalse);
      vm.dispose();
    });

    test(
        'P01-T08: Denies access on cross-module active scope or mismatched user ID',
        () async {
      final wrongModuleVm = HobbiesProfileViewModel(
        profileLoader: () async => HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_user_01',
        ),
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
        activeModuleIdResolver: () => 'learning',
      );

      await wrongModuleVm.loadProfile();
      expect(wrongModuleVm.status, HobbiesProfileStatus.accessDenied);
      expect(wrongModuleVm.profile, isNull);
      wrongModuleVm.dispose();

      final mismatchedUserVm = HobbiesProfileViewModel(
        profileLoader: () async => HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'other_user',
        ),
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );

      await mismatchedUserVm.loadProfile();
      expect(mismatchedUserVm.status, HobbiesProfileStatus.accessDenied);
      expect(mismatchedUserVm.profile, isNull);
      mismatchedUserVm.dispose();
    });

    test(
        'P01-T09: Authorization withdrawal during async request rejects stale response',
        () async {
      final completer = Completer<HobbiesProfile?>();
      bool isActivated = true;
      bool galleryCalled = false;

      final vm = HobbiesProfileViewModel(
        profileLoader: () => completer.future,
        galleryPreviewLoader: () async {
          galleryCalled = true;
          return <HobbiesMedia>[galleryItem];
        },
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => isActivated,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );

      final loadFuture = vm.loadProfile();
      expect(vm.status, HobbiesProfileStatus.loading);

      isActivated = false;
      vm.handleAuthorizationChange();
      expect(vm.status, HobbiesProfileStatus.accessDenied);

      completer.complete(
        HobbiesProfile.samplePreviewProfile(hobbiesUserId: 'hobbies_user_01'),
      );
      await loadFuture;

      expect(vm.status, HobbiesProfileStatus.accessDenied);
      expect(vm.profile, isNull);
      expect(vm.galleryPreview, isEmpty);
      expect(galleryCalled, isFalse);
      vm.dispose();
    });

    test(
        'P01-T10: Identity replacement during async request rejects previous identity response',
        () async {
      final completer = Completer<HobbiesProfile?>();
      String activeUserId = 'hobbies_user_A';
      bool galleryCalled = false;

      final vm = HobbiesProfileViewModel(
        profileLoader: () => completer.future,
        galleryPreviewLoader: () async {
          galleryCalled = true;
          return <HobbiesMedia>[galleryItem];
        },
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => activeUserId,
      );

      final loadFuture = vm.loadProfile();
      expect(vm.status, HobbiesProfileStatus.loading);

      activeUserId = 'hobbies_user_B';
      completer.complete(
        HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_user_A',
          displayName: 'User A',
        ),
      );
      await loadFuture;

      expect(vm.status, HobbiesProfileStatus.accessDenied);
      expect(vm.profile, isNull);
      expect(vm.galleryPreview, isEmpty);
      expect(galleryCalled, isFalse);
      vm.dispose();
    });

    test(
        'P01-T12: Older async responses cannot overwrite a newer authorized request',
        () async {
      final completerOld = Completer<HobbiesProfile?>();
      final completerNew = Completer<HobbiesProfile?>();
      int call = 0;

      final vm = HobbiesProfileViewModel(
        profileLoader: () {
          call++;
          return call == 1 ? completerOld.future : completerNew.future;
        },
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );

      final oldFuture = vm.loadProfile();
      final newFuture = vm.loadProfile();

      completerNew.complete(
        HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_user_01',
          displayName: 'Fresh Name',
        ),
      );
      await newFuture;
      expect(vm.status, HobbiesProfileStatus.ready);
      expect(vm.profile?.displayName, 'Fresh Name');

      completerOld.complete(
        HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_user_01',
          displayName: 'Stale Name',
        ),
      );
      await oldFuture;

      expect(vm.status, HobbiesProfileStatus.ready);
      expect(vm.profile?.displayName, 'Fresh Name');
      vm.dispose();
    });

    test('purges profile and gallery state safely on clearProtectedData and error',
        () async {
      bool shouldThrow = false;
      final vm = HobbiesProfileViewModel(
        profileLoader: () async {
          if (shouldThrow) throw StateError('network error');
          return HobbiesProfile.samplePreviewProfile(
            hobbiesUserId: 'hobbies_user_01',
          );
        },
        galleryPreviewLoader: () async => <HobbiesMedia>[galleryItem],
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );

      await vm.loadProfile();
      expect(vm.status, HobbiesProfileStatus.ready);
      expect(vm.profile, isNotNull);

      shouldThrow = true;
      await vm.loadProfile();
      expect(vm.status, HobbiesProfileStatus.error);
      expect(vm.profile, isNull);
      expect(vm.galleryPreview, isEmpty);
      expect(vm.errorMessage, isNotNull);

      vm.clearProtectedData();
      expect(vm.status, HobbiesProfileStatus.accessDenied);
      expect(vm.profile, isNull);
      vm.dispose();
    });

    test('safe when disposed while async profile load completes', () async {
      final completer = Completer<HobbiesProfile?>();
      final vm = HobbiesProfileViewModel(
        profileLoader: () => completer.future,
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );

      final future = vm.loadProfile();
      vm.dispose();
      completer.complete(
        HobbiesProfile.samplePreviewProfile(hobbiesUserId: 'hobbies_user_01'),
      );
      await future;
      expect(vm.profile, isNull);
    });
  });
}
