import 'dart:async';

import 'package:flutter/foundation.dart';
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
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_user_01',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[galleryItem],
          );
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
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_user_01',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[galleryItem],
          );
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
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_user_01',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[galleryItem],
          );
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
        galleryPreviewLoader: () async => HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_user_01',
          isAuthorizedByBoundary: true,
          items: <HobbiesMedia>[galleryItem],
        ),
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
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_user_01',
            moduleId: 'hobbies',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[galleryItem],
          );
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
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_user_A',
            moduleId: 'hobbies',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[galleryItem],
          );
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
        galleryPreviewLoader: () async => HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_user_01',
          isAuthorizedByBoundary: true,
          items: <HobbiesMedia>[galleryItem],
        ),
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

  group('HobbiesProfileViewModel P06 Async Identity-Transition Safety', () {
    final HobbiesMedia galleryItemA = const HobbiesMedia(
      id: 'media_a1',
      title: 'User A Ceramic',
      hobbyTag: 'Pottery',
    );

    test('P06-1: A -> B transition while profile load is pending purges and rejects A response',
        () async {
      final completer = Completer<HobbiesProfile?>();
      final authSignal = ChangeNotifier();
      addTearDown(authSignal.dispose);
      String currentUser = 'hobbies_user_A';
      bool galleryCalled = false;

      final vm = HobbiesProfileViewModel(
        profileLoader: () => completer.future,
        galleryPreviewLoader: () async {
          galleryCalled = true;
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_user_A',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[galleryItemA],
          );
        },
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => currentUser,
        authorizationListenable: authSignal,
      );

      final loadFuture = vm.loadProfile();
      expect(vm.status, HobbiesProfileStatus.loading);
      expect(vm.profile, isNull);

      currentUser = 'hobbies_user_B';
      authSignal.notifyListeners();
      expect(vm.status, HobbiesProfileStatus.accessDenied);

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
        'P06-2: A -> B -> A transition while _profile is null permanently invalidates original A request',
        () async {
      final completer = Completer<HobbiesProfile?>();
      final authSignal = ChangeNotifier();
      addTearDown(authSignal.dispose);
      String currentUser = 'hobbies_user_A';
      bool galleryCalled = false;

      final vm = HobbiesProfileViewModel(
        profileLoader: () => completer.future,
        galleryPreviewLoader: () async {
          galleryCalled = true;
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_user_A',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[galleryItemA],
          );
        },
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => currentUser,
        authorizationListenable: authSignal,
      );

      final preTransitionFuture = vm.loadProfile();
      expect(vm.status, HobbiesProfileStatus.loading);

      // Identity transitions A -> B -> A before completer finishes while _profile == null.
      currentUser = 'hobbies_user_B';
      authSignal.notifyListeners();
      expect(vm.status, HobbiesProfileStatus.accessDenied);

      currentUser = 'hobbies_user_A';
      authSignal.notifyListeners();

      completer.complete(
        HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_user_A',
          displayName: 'Stale User A',
        ),
      );
      await preTransitionFuture;

      expect(vm.status, HobbiesProfileStatus.accessDenied);
      expect(vm.profile, isNull);
      expect(vm.galleryPreview, isEmpty);
      expect(galleryCalled, isFalse);
      vm.dispose();
    });

    test(
        'P06-3: Identity transition (A -> B and A -> B -> A) during gallery loading rejects both profile and gallery',
        () async {
      final galleryCompleter =
          Completer<HobbiesProfileGalleryPreviewResult?>();
      final authSignal = ChangeNotifier();
      addTearDown(authSignal.dispose);
      String currentUser = 'hobbies_user_A';

      final vm = HobbiesProfileViewModel(
        profileLoader: () async => HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_user_A',
          displayName: 'User A',
        ),
        galleryPreviewLoader: () => galleryCompleter.future,
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => currentUser,
        authorizationListenable: authSignal,
      );

      final loadFuture = vm.loadProfile();
      await Future<void>.delayed(Duration.zero);

      currentUser = 'hobbies_user_B';
      authSignal.notifyListeners();
      expect(vm.status, HobbiesProfileStatus.accessDenied);

      // Revert back to A before gallery completer resolves.
      currentUser = 'hobbies_user_A';
      authSignal.notifyListeners();

      galleryCompleter.complete(
        HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_user_A',
          isAuthorizedByBoundary: true,
          items: <HobbiesMedia>[galleryItemA],
        ),
      );
      await loadFuture;

      expect(vm.status, HobbiesProfileStatus.accessDenied);
      expect(vm.profile, isNull);
      expect(vm.galleryPreview, isEmpty);
      vm.dispose();
    });

    test(
        'P06-4: Logout and reauthentication during async load invalidates in-flight request',
        () async {
      final completer = Completer<HobbiesProfile?>();
      bool isAuthenticated = true;
      bool galleryCalled = false;

      final vm = HobbiesProfileViewModel(
        profileLoader: () => completer.future,
        galleryPreviewLoader: () async {
          galleryCalled = true;
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_user_01',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[galleryItemA],
          );
        },
        isAuthenticatedResolver: () => isAuthenticated,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );

      final loadFuture = vm.loadProfile();
      expect(vm.status, HobbiesProfileStatus.loading);

      isAuthenticated = false;
      vm.handleAuthorizationChange();
      expect(vm.status, HobbiesProfileStatus.accessDenied);

      // Reauthenticate before the stale request resolves.
      isAuthenticated = true;
      vm.handleAuthorizationChange();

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
        'P06-5: Activation withdrawal and restoration invalidates in-flight load while allowing subsequent reload',
        () async {
      final completer = Completer<HobbiesProfile?>();
      bool isActivated = true;
      int loadCalls = 0;

      final vm = HobbiesProfileViewModel(
        profileLoader: () {
          loadCalls++;
          return loadCalls == 1
              ? completer.future
              : Future<HobbiesProfile?>.value(
                  HobbiesProfile.samplePreviewProfile(
                    hobbiesUserId: 'hobbies_user_01',
                    displayName: 'Restored Profile',
                  ),
                );
        },
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => isActivated,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );

      final staleFuture = vm.loadProfile();
      isActivated = false;
      vm.handleAuthorizationChange();
      expect(vm.status, HobbiesProfileStatus.accessDenied);

      isActivated = true;
      vm.handleAuthorizationChange();

      completer.complete(
        HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_user_01',
          displayName: 'Stale Pre-Withdrawal',
        ),
      );
      await staleFuture;

      expect(vm.status, HobbiesProfileStatus.accessDenied);
      expect(vm.profile, isNull);

      await vm.loadProfile();
      expect(vm.status, HobbiesProfileStatus.ready);
      expect(vm.profile?.displayName, 'Restored Profile');
      vm.dispose();
    });

    test('P06-6: Newer authorized request supersedes older request even when older errors',
        () async {
      final oldCompleter = Completer<HobbiesProfile?>();
      final newCompleter = Completer<HobbiesProfile?>();
      int calls = 0;

      final vm = HobbiesProfileViewModel(
        profileLoader: () {
          calls++;
          return calls == 1 ? oldCompleter.future : newCompleter.future;
        },
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
      );

      final oldFuture = vm.loadProfile();
      final newFuture = vm.loadProfile();

      newCompleter.complete(
        HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_user_01',
          displayName: 'Latest Authorized',
        ),
      );
      await newFuture;

      oldCompleter.completeError(StateError('stale error'));
      await oldFuture;

      expect(vm.status, HobbiesProfileStatus.ready);
      expect(vm.profile?.displayName, 'Latest Authorized');
      expect(vm.errorMessage, isNull);
      vm.dispose();
    });

    test('P06-7: Disposal during asynchronous gallery loading throws nothing and strips listeners',
        () async {
      final galleryCompleter =
          Completer<HobbiesProfileGalleryPreviewResult?>();
      final authSignal = ChangeNotifier();
      addTearDown(authSignal.dispose);

      final vm = HobbiesProfileViewModel(
        profileLoader: () async => HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_user_01',
        ),
        galleryPreviewLoader: () => galleryCompleter.future,
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
        authorizationListenable: authSignal,
      );

      final future = vm.loadProfile();
      await Future<void>.delayed(Duration.zero);
      vm.dispose();

      // Firing external signal and completing gallery after dispose must not notify or leak.
      authSignal.notifyListeners();
      galleryCompleter.complete(
        HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_user_01',
          isAuthorizedByBoundary: true,
          items: <HobbiesMedia>[galleryItemA],
        ),
      );
      await future;

      expect(vm.profile, isNull);
      expect(vm.galleryPreview, isEmpty);
    });

    test(
        'P06-8: Valid unchanged authorization permits normal rendering across notifications',
        () async {
      final completer = Completer<HobbiesProfile?>();
      final authSignal = ChangeNotifier();
      addTearDown(authSignal.dispose);

      final vm = HobbiesProfileViewModel(
        profileLoader: () => completer.future,
        galleryPreviewLoader: () async => HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_user_01',
          isAuthorizedByBoundary: true,
          items: <HobbiesMedia>[galleryItemA],
        ),
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => 'hobbies_user_01',
        authorizationListenable: authSignal,
      );

      final loadFuture = vm.loadProfile();
      authSignal.notifyListeners();
      expect(vm.status, HobbiesProfileStatus.loading);

      completer.complete(
        HobbiesProfile.samplePreviewProfile(hobbiesUserId: 'hobbies_user_01'),
      );
      await loadFuture;

      authSignal.notifyListeners();
      expect(vm.status, HobbiesProfileStatus.ready);
      expect(vm.profile?.displayName, 'Nethmi Perera');
      expect(vm.galleryPreview, <HobbiesMedia>[galleryItemA]);
      expect(vm.isGalleryAuthorized, isTrue);
      vm.dispose();
    });
  });

  group('HobbiesProfileViewModel P07 Gallery Identity-Bound Authorization', () {
    final List<HobbiesMedia> fiveItems = List<HobbiesMedia>.generate(
      5,
      (int i) => HobbiesMedia(
        id: 'm_$i',
        title: 'Protected Media $i',
        hobbyTag: 'Pottery',
      ),
    );

    HobbiesProfileViewModel buildGalleryVm({
      required HobbiesProfileGalleryPreviewResult? galleryResult,
      HobbiesProfile? profile,
      String expectedUserId = 'hobbies_user_01',
    }) {
      return HobbiesProfileViewModel(
        profileLoader: () async =>
            profile ??
            HobbiesProfile.samplePreviewProfile(hobbiesUserId: expectedUserId),
        galleryPreviewLoader: () async => galleryResult,
        isAuthenticatedResolver: () => true,
        isHobbiesActivatedResolver: () => true,
        expectedHobbiesUserIdResolver: () => expectedUserId,
      );
    }

    test(
        'P07-1..4: Withholds gallery on missing, blank, mismatched, cross-module, and non-boundary responses while keeping valid profile',
        () async {
      final scenarios = <HobbiesProfileGalleryPreviewResult>[
        HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: null,
          isAuthorizedByBoundary: true,
          items: fiveItems,
        ),
        HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: '   ',
          isAuthorizedByBoundary: true,
          items: fiveItems,
        ),
        HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'different_user_02',
          isAuthorizedByBoundary: true,
          items: fiveItems,
        ),
        HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_user_01',
          moduleId: 'social',
          isAuthorizedByBoundary: true,
          items: fiveItems,
        ),
        HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_user_01',
          moduleId: 'hobbies',
          isAuthorizedByBoundary: false,
          items: fiveItems,
        ),
      ];

      for (final scenario in scenarios) {
        final vm = buildGalleryVm(galleryResult: scenario);
        await vm.loadProfile();

        expect(vm.status, HobbiesProfileStatus.ready);
        expect(vm.profile?.hobbiesUserId, 'hobbies_user_01');
        expect(vm.galleryPreview, isEmpty);
        expect(vm.isGalleryAccessDenied, isTrue);
        expect(vm.isGalleryUnavailable, isFalse);
        expect(vm.isGalleryAuthorized, isFalse);
        vm.dispose();
      }
    });

    test('P07-5: Unavailable gallery contract marks preview unavailable with zero items',
        () async {
      final vmNull = buildGalleryVm(galleryResult: null);
      await vmNull.loadProfile();
      expect(vmNull.status, HobbiesProfileStatus.ready);
      expect(vmNull.galleryPreview, isEmpty);
      expect(vmNull.isGalleryUnavailable, isTrue);
      expect(vmNull.isGalleryAccessDenied, isFalse);
      expect(vmNull.isGalleryAuthorized, isFalse);
      vmNull.dispose();

      final vmUnavailable = buildGalleryVm(
        galleryResult: HobbiesProfileGalleryPreviewResult.unavailable(),
      );
      await vmUnavailable.loadProfile();
      expect(vmUnavailable.galleryPreview, isEmpty);
      expect(vmUnavailable.isGalleryUnavailable, isTrue);
      expect(vmUnavailable.isGalleryAccessDenied, isFalse);
      vmUnavailable.dispose();
    });

    test('P07-6: Authorized matching gallery returns immutable 3-item preview',
        () async {
      final vm = buildGalleryVm(
        galleryResult: HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_user_01',
          moduleId: HobbiesProfile.moduleScope,
          isAuthorizedByBoundary: true,
          items: fiveItems,
        ),
      );
      await vm.loadProfile();

      expect(vm.status, HobbiesProfileStatus.ready);
      expect(vm.isGalleryAccessDenied, isFalse);
      expect(vm.isGalleryUnavailable, isFalse);
      expect(vm.isGalleryAuthorized, isTrue);
      expect(vm.galleryPreview, hasLength(3));
      expect(
        () => vm.galleryPreview.add(fiveItems.last),
        throwsUnsupportedError,
      );
      vm.dispose();
    });
  });
}
