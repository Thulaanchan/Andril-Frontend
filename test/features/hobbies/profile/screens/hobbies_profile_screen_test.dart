import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/gallery/domain/entities/hobbies_media.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:andril_mobile/features/hobbies/profile/domain/entities/hobbies_profile.dart';
import 'package:andril_mobile/features/hobbies/profile/screens/hobbies_profile_screen.dart';

Widget _wrapProfileApp(Widget child) {
  return MaterialApp(
    theme: HobbiesTheme.lightTheme,
    home: child,
  );
}

void main() {
  group('HobbiesProfileScreen Presentation & Security Tests (M3-CP-03E-09)',
      () {
    final HobbiesMedia sampleMedia = HobbiesMedia(
      id: 'media_01',
      title: 'Ceramic Vase Glaze',
      hobbyTag: 'Pottery',
      createdAt: DateTime(2026, 11, 20),
    );

    testWidgets(
      'P01-T14: Explicitly authorized matching identity renders profile, interests, gallery, indicators, and invokes callbacks',
      (WidgetTester tester) async {
        bool editTapped = false;
        bool prefsTapped = false;
        bool galleryTapped = false;
        bool clubsTapped = false;

        final profile = HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_owner_01',
        );

        await tester.pumpWidget(
          _wrapProfileApp(
            HobbiesProfileScreen(
              profile: profile,
              state: HobbiesProfileState.ready,
              galleryPreviewResult: HobbiesProfileGalleryPreviewResult(
                hobbiesUserId: 'hobbies_owner_01',
                isAuthorizedByBoundary: true,
                items: <HobbiesMedia>[sampleMedia],
              ),
              isAuthenticated: true,
              isHobbiesActivated: true,
              currentHobbiesUserId: 'hobbies_owner_01',
              onEditProfileTap: () => editTapped = true,
              onEditPreferencesTap: () => prefsTapped = true,
              onGalleryTap: () => galleryTapped = true,
              onClubsTap: () => clubsTapped = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('hobbies_profile_ready')), findsOneWidget);
        expect(find.text('Nethmi Perera'), findsOneWidget);
        expect(find.text('Kandy, Sri Lanka'), findsOneWidget);
        expect(find.text('Pottery'), findsNWidgets(2));
        expect(find.text('Ceramic Vase Glaze'), findsOneWidget);
        expect(find.text('185 FP'), findsOneWidget);
        expect(find.text('420 / 600 XP'), findsOneWidget);

        await tester.tap(find.byKey(const Key('hobbies_profile_edit_button')));
        expect(editTapped, isTrue);

        final prefsBtn =
            find.byKey(const Key('hobbies_profile_preferences_button'));
        await tester.ensureVisible(prefsBtn);
        await tester.tap(prefsBtn);
        expect(prefsTapped, isTrue);

        final galleryBtn =
            find.byKey(const Key('hobbies_profile_gallery_button'));
        await tester.ensureVisible(galleryBtn);
        await tester.tap(galleryBtn);
        expect(galleryTapped, isTrue);

        final clubsLink = find.byKey(const Key('hobbies_profile_clubs_link'));
        await tester.ensureVisible(clubsLink);
        await tester.tap(clubsLink);
        expect(clubsTapped, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'P01-T06: Profile screen without explicit authorization or caller identity exposes no protected content',
      (WidgetTester tester) async {
        final profile = HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_owner_01',
        );

        // Omitted isAuthenticated / isHobbiesActivated / currentHobbiesUserId defaults fail closed.
        await tester.pumpWidget(
          _wrapProfileApp(
            HobbiesProfileScreen(
              profile: profile,
              state: HobbiesProfileState.ready,
              galleryPreviewResult: HobbiesProfileGalleryPreviewResult(
                hobbiesUserId: 'hobbies_owner_01',
                isAuthorizedByBoundary: true,
                items: <HobbiesMedia>[sampleMedia],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_profile_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Nethmi Perera'), findsNothing);
        expect(find.text('Ceramic Vase Glaze'), findsNothing);
        expect(find.text('185 FP'), findsNothing);
        expect(find.text('420 / 600 XP'), findsNothing);
        expect(find.byType(HobbiesBottomNavBar), findsNothing);

        // Explicit auth & activation but missing (null) currentHobbiesUserId still denies.
        await tester.pumpWidget(
          _wrapProfileApp(
            HobbiesProfileScreen(
              profile: profile,
              state: HobbiesProfileState.ready,
              galleryPreviewResult: HobbiesProfileGalleryPreviewResult(
                hobbiesUserId: 'hobbies_owner_01',
                isAuthorizedByBoundary: true,
                items: <HobbiesMedia>[sampleMedia],
              ),
              isAuthenticated: true,
              isHobbiesActivated: true,
              currentHobbiesUserId: null,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_profile_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Nethmi Perera'), findsNothing);
        expect(find.byType(HobbiesBottomNavBar), findsNothing);
      },
    );

    testWidgets(
      'P02 & P04: Keeps missing profile fields unavailable and disables unintegrated M2 edit controls',
      (WidgetTester tester) async {
        final minimalProfile = HobbiesProfile(
          hobbiesUserId: 'hobbies_user_minimal',
          isHobbiesActivated: true,
          displayName: 'Kavindu',
        );

        await tester.pumpWidget(
          _wrapProfileApp(
            HobbiesProfileScreen(
              profile: minimalProfile,
              state: HobbiesProfileState.ready,
              isAuthenticated: true,
              isHobbiesActivated: true,
              currentHobbiesUserId: 'hobbies_user_minimal',
              isGalleryUnavailable: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kavindu'), findsOneWidget);
        expect(find.text('Alex Morgan'), findsNothing);
        expect(find.text('San Francisco, CA'), findsNothing);
        expect(
          find.byKey(const Key('hobbies_profile_city_unavailable')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_profile_about_me_unavailable')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_profile_edit_pending_notice')),
          findsOneWidget,
        );
        expect(find.text('Unavailable'), findsOneWidget);
        expect(find.text('XP Unavailable'), findsOneWidget);

        final editBtn = tester.widget<OutlinedButton>(
          find.byKey(const Key('hobbies_profile_edit_button')),
        );
        expect(editBtn.onPressed, isNull);

        final prefsBtn = tester.widget<OutlinedButton>(
          find.byKey(const Key('hobbies_profile_preferences_button')),
        );
        expect(prefsBtn.onPressed, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'P01-T08: Covers authorized loading, empty, unavailable, error (with retry), and cross-module denial states',
      (WidgetTester tester) async {
        // Loading
        await tester.pumpWidget(
          _wrapProfileApp(
            const HobbiesProfileScreen(
              state: HobbiesProfileState.loading,
              isAuthenticated: true,
              isHobbiesActivated: true,
              currentHobbiesUserId: 'hobbies_owner_01',
            ),
          ),
        );
        expect(
          find.byKey(const Key('hobbies_profile_loading')),
          findsOneWidget,
        );

        // Empty
        await tester.pumpWidget(
          _wrapProfileApp(
            const HobbiesProfileScreen(
              state: HobbiesProfileState.empty,
              isAuthenticated: true,
              isHobbiesActivated: true,
              currentHobbiesUserId: 'hobbies_owner_01',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('hobbies_profile_empty')), findsOneWidget);

        // Unavailable
        await tester.pumpWidget(
          _wrapProfileApp(
            const HobbiesProfileScreen(
              state: HobbiesProfileState.unavailable,
              isAuthenticated: true,
              isHobbiesActivated: true,
              currentHobbiesUserId: 'hobbies_owner_01',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_profile_unavailable')),
          findsOneWidget,
        );

        // Error with Retry & withheld bottom nav bar
        bool retried = false;
        await tester.pumpWidget(
          _wrapProfileApp(
            HobbiesProfileScreen(
              state: HobbiesProfileState.error,
              errorMessage: 'Profile service unreachable.',
              isAuthenticated: true,
              isHobbiesActivated: true,
              currentHobbiesUserId: 'hobbies_owner_01',
              onRetry: () => retried = true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('hobbies_profile_error')), findsOneWidget);
        expect(find.byType(HobbiesBottomNavBar), findsNothing);
        await tester.tap(find.byKey(const Key('hobbies_profile_retry_button')));
        expect(retried, isTrue);

        // P01-T08: Cross-module / empty identity denial
        await tester.pumpWidget(
          _wrapProfileApp(
            HobbiesProfileScreen(
              profile: HobbiesProfile.samplePreviewProfile(
                hobbiesUserId: 'hobbies_owner_01',
              ),
              state: HobbiesProfileState.ready,
              isAuthenticated: true,
              isHobbiesActivated: true,
              activeModuleId: 'learning',
              currentHobbiesUserId: 'hobbies_owner_01',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_profile_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Nethmi Perera'), findsNothing);
        expect(find.byType(HobbiesBottomNavBar), findsNothing);
      },
    );

    testWidgets(
      'P01-T11: Reactive mounted-screen revocation purges all protected fields, media, and bound callbacks',
      (WidgetTester tester) async {
        bool activeSession = true;
        String currentUserId = 'hobbies_owner_01';
        int editCalls = 0;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return _wrapProfileApp(
                Column(
                  children: <Widget>[
                    TextButton(
                      key: const Key('revoke_profile_auth'),
                      onPressed: () => setState(() => activeSession = false),
                      child: const Text('Revoke'),
                    ),
                    TextButton(
                      key: const Key('swap_profile_identity'),
                      onPressed: () =>
                          setState(() => currentUserId = 'other_user_99'),
                      child: const Text('Swap'),
                    ),
                    Expanded(
                      child: HobbiesProfileScreen(
                        profile: HobbiesProfile.samplePreviewProfile(
                          hobbiesUserId: 'hobbies_owner_01',
                        ),
                        state: HobbiesProfileState.ready,
                        galleryPreviewResult:
                            HobbiesProfileGalleryPreviewResult(
                          hobbiesUserId: 'hobbies_owner_01',
                          isAuthorizedByBoundary: true,
                          items: <HobbiesMedia>[sampleMedia],
                        ),
                        isAuthenticated: activeSession,
                        isHobbiesActivated: true,
                        currentHobbiesUserId: currentUserId,
                        onEditProfileTap: () => editCalls++,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nethmi Perera'), findsOneWidget);
        expect(find.text('Ceramic Vase Glaze'), findsOneWidget);
        expect(find.text('185 FP'), findsOneWidget);
        expect(find.text('420 / 600 XP'), findsOneWidget);
        expect(find.byType(HobbiesBottomNavBar), findsOneWidget);

        await tester.tap(find.byKey(const Key('revoke_profile_auth')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_profile_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Nethmi Perera'), findsNothing);
        expect(find.text('Ceramic Vase Glaze'), findsNothing);
        expect(find.text('185 FP'), findsNothing);
        expect(find.text('420 / 600 XP'), findsNothing);
        expect(find.byKey(const Key('hobbies_profile_edit_button')), findsNothing);
        expect(find.byType(HobbiesBottomNavBar), findsNothing);
        expect(editCalls, 0);
      },
    );

    testWidgets(
      'P01-T11b: Identity swap purges previous identity cache until newly authorized profile matches',
      (WidgetTester tester) async {
        String currentUserId = 'hobbies_owner_01';

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return _wrapProfileApp(
                Column(
                  children: <Widget>[
                    TextButton(
                      key: const Key('swap_profile_identity'),
                      onPressed: () =>
                          setState(() => currentUserId = 'other_user_99'),
                      child: const Text('Swap'),
                    ),
                    Expanded(
                      child: HobbiesProfileScreen(
                        profile: HobbiesProfile.samplePreviewProfile(
                          hobbiesUserId: 'hobbies_owner_01',
                        ),
                        state: HobbiesProfileState.ready,
                        galleryPreviewResult:
                            HobbiesProfileGalleryPreviewResult(
                          hobbiesUserId: 'hobbies_owner_01',
                          isAuthorizedByBoundary: true,
                          items: <HobbiesMedia>[sampleMedia],
                        ),
                        isAuthenticated: true,
                        isHobbiesActivated: true,
                        currentHobbiesUserId: currentUserId,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Nethmi Perera'), findsOneWidget);

        await tester.tap(find.byKey(const Key('swap_profile_identity')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_profile_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Nethmi Perera'), findsNothing);
        expect(find.text('Ceramic Vase Glaze'), findsNothing);
        expect(find.byType(HobbiesBottomNavBar), findsNothing);
      },
    );

    for (final Size size in const <Size>[
      Size(320, 568),
      Size(390, 844),
      Size(412, 915),
      Size(800, 600),
    ]) {
      testWidgets(
        'P05: Responsive layout renders without overflow at ${size.width.toInt()}x${size.height.toInt()}',
        (WidgetTester tester) async {
          tester.view.physicalSize = Size(size.width * 2, size.height * 2);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            MaterialApp(
              theme: HobbiesTheme.lightTheme,
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.5),
                ),
                child: HobbiesProfileScreen(
                  profile: HobbiesProfile.samplePreviewProfile(
                    hobbiesUserId: 'hobbies_owner_01',
                  ),
                  state: HobbiesProfileState.ready,
                  galleryPreviewResult: HobbiesProfileGalleryPreviewResult(
                    hobbiesUserId: 'hobbies_owner_01',
                    isAuthorizedByBoundary: true,
                    items: <HobbiesMedia>[sampleMedia],
                  ),
                  isAuthenticated: true,
                  isHobbiesActivated: true,
                  currentHobbiesUserId: 'hobbies_owner_01',
                  onBackTap: () {},
                  onEditProfileTap: () {},
                  onEditPreferencesTap: () {},
                  onGalleryTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('hobbies_profile_ready')),
            findsOneWidget,
          );
        },
      );
    }

    testWidgets(
      'P07: Profile screen withholds untrusted/mismatched/blank/missing/cross-module gallery items and actions while preserving trusted profile photos',
      (WidgetTester tester) async {
        final HobbiesProfile profileWithInlinePhotos =
            HobbiesProfile.samplePreviewProfile(
          hobbiesUserId: 'hobbies_owner_01',
        );
        final HobbiesMedia leakedGalleryItem = const HobbiesMedia(
          id: 'leaked_media_99',
          title: 'Private Foreign Artwork',
          hobbyTag: 'Sculpture',
        );

        final List<HobbiesProfileGalleryPreviewResult> untrustedCases =
            <HobbiesProfileGalleryPreviewResult>[
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: null,
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[leakedGalleryItem],
          ),
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: '   ',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[leakedGalleryItem],
          ),
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'other_hobbies_user',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[leakedGalleryItem],
          ),
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_owner_01',
            moduleId: 'learning',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[leakedGalleryItem],
          ),
          HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_owner_01',
            isAuthorizedByBoundary: false,
            items: <HobbiesMedia>[leakedGalleryItem],
          ),
        ];

        for (final HobbiesProfileGalleryPreviewResult scenario in untrustedCases) {
          await tester.pumpWidget(
            _wrapProfileApp(
              HobbiesProfileScreen(
                profile: profileWithInlinePhotos,
                state: HobbiesProfileState.ready,
                galleryPreviewResult: scenario,
                isAuthenticated: true,
                isHobbiesActivated: true,
                currentHobbiesUserId: 'hobbies_owner_01',
                onGalleryTap: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Independently trusted profile & its 2 inline profile photo URLs remain visible.
          expect(find.text('Nethmi Perera'), findsOneWidget);
          expect(find.text('Hobby Photo 1'), findsOneWidget);
          expect(find.text('Hobby Photo 2'), findsOneWidget);

          // Untrusted gallery payload and gallery action are completely absent.
          expect(find.text('Private Foreign Artwork'), findsNothing);
          expect(
            find.byKey(const Key('hobbies_profile_gallery_access_denied')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('hobbies_profile_gallery_button')),
            findsNothing,
          );
          expect(find.text('Open Hobbies Gallery'), findsNothing);
        }
      },
    );

    testWidgets(
      'P07: Authoritative matching gallery renders up to 3 preview slots without exposing 4th or 5th items',
      (WidgetTester tester) async {
        final List<HobbiesMedia> fiveItems = List<HobbiesMedia>.generate(
          5,
          (int i) => HobbiesMedia(
            id: 'auth_media_$i',
            title: 'Authorized Shot $i',
            hobbyTag: 'Photography',
          ),
        );

        await tester.pumpWidget(
          _wrapProfileApp(
            HobbiesProfileScreen(
              profile: HobbiesProfile.samplePreviewProfile(
                hobbiesUserId: 'hobbies_owner_01',
              ),
              state: HobbiesProfileState.ready,
              galleryPreviewResult: HobbiesProfileGalleryPreviewResult(
                hobbiesUserId: 'hobbies_owner_01',
                moduleId: HobbiesProfile.moduleScope,
                isAuthorizedByBoundary: true,
                items: fiveItems,
              ),
              isAuthenticated: true,
              isHobbiesActivated: true,
              currentHobbiesUserId: 'hobbies_owner_01',
              onGalleryTap: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('3/3'), findsOneWidget);
        expect(find.text('Authorized Shot 0'), findsOneWidget);
        expect(find.text('Authorized Shot 1'), findsOneWidget);
        expect(find.text('Authorized Shot 2'), findsOneWidget);
        expect(find.text('Authorized Shot 3'), findsNothing);
        expect(find.text('Authorized Shot 4'), findsNothing);
        expect(find.text('Open Hobbies Gallery'), findsOneWidget);
      },
    );
  });
}
