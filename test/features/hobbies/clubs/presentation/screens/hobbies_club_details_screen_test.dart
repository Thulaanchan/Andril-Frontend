import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_member_preview.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_details_screen.dart';

void main() {
  Widget buildWrapper({
    required Widget child,
    Size viewport = const Size(390, 844),
  }) {
    return MaterialApp(
      theme: HobbiesTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(size: viewport),
        child: child,
      ),
    );
  }

  group('HobbiesClubDetailsScreen Presentation & Acceptance Tests', () {
    testWidgets('1. Renders authorized Club Details sections and safe back navigation',
        (WidgetTester tester) async {
      bool backTapped = false;
      final club = HobbiesClub.samplePreviewClubs.first;

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubDetailsScreen(
            club: club,
            onBackTap: () => backTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hobbies_club_details_hero_card')),
          findsOneWidget);
      expect(find.text('Colombo Analog Photographers'), findsOneWidget);
      expect(find.text('Photography'), findsOneWidget);
      expect(find.text('Public Club'), findsOneWidget);
      expect(find.text('Colombo, Western Province'), findsOneWidget);
      expect(find.text('Est. 2026'), findsOneWidget);
      expect(find.byKey(const Key('hobbies_club_details_capacity_section')),
          findsOneWidget);
      expect(find.byKey(const Key('hobbies_club_details_about_section')),
          findsOneWidget);
      expect(find.byKey(const Key('hobbies_club_details_rules_section')),
          findsOneWidget);
      expect(find.text('Respect fellow photographers'), findsOneWidget);
      expect(find.text('#Film'), findsOneWidget);
      expect(find.byKey(const Key('hobbies_club_details_membership_section')),
          findsOneWidget);
      expect(find.text('Your Status: Not a Member'), findsOneWidget);
      expect(find.byKey(const Key('hobbies_club_details_discussions_section')),
          findsOneWidget);
      expect(
        find.text('Club discussions and moments are visible only to active members.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('hobbies_club_details_back_button')));
      await tester.pumpAndSettle();
      expect(backTapped, isTrue);
    });

    testWidgets('2. Gates member roster and discussions behind active member/owner status',
        (WidgetTester tester) async {
      // Non-member does NOT see member roster names even if members passed
      final publicClub = HobbiesClub.samplePreviewClubs.first;
      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubDetailsScreen(
            club: publicClub,
            members: HobbiesClubMemberPreview.samplePreviewMembers,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hobbies_club_details_members_roster')),
          findsNothing);
      expect(find.text('Arjun'), findsNothing);
      expect(
        find.text('Member roster is visible only to active club members.'),
        findsOneWidget,
      );

      // Active member sees member roster and pending discussions notice
      final memberClub = HobbiesClub.samplePreviewMyClubs.last;
      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubDetailsScreen(
            club: memberClub,
            members: HobbiesClubMemberPreview.samplePreviewMembers,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hobbies_club_details_members_roster')),
          findsOneWidget);
      expect(find.text('Arjun'), findsOneWidget);
      expect(find.text('Your Status: Active Member'), findsOneWidget);
      expect(
        find.text('Club discussions feed is pending M5 messaging integration.'),
        findsOneWidget,
      );

      // With null callbacks, member actions are genuinely disabled
      final discussionsBtn = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('hobbies_club_details_discussions_action')),
      );
      expect(discussionsBtn.onPressed, isNull);
      final leaveBtn = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('hobbies_club_details_leave_action')),
      );
      expect(leaveBtn.onPressed, isNull);
    });

    testWidgets('3. Pending approval shows status banner and disabled cancel button when callback null',
        (WidgetTester tester) async {
      final pendingClub = HobbiesClub.samplePreviewClubs[1];

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubDetailsScreen(club: pendingClub),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hobbies_club_details_pending_banner')),
          findsOneWidget);
      expect(find.text('Membership Request Pending'), findsOneWidget);
      expect(
        find.text('Discussion access is locked while your join request is pending.'),
        findsOneWidget,
      );
      expect(find.text('Request Pending (Cancel)'), findsOneWidget);
      expect(
        tester.widget<ButtonStyleButton>(
          find.byKey(const Key('hobbies_club_details_primary_action')),
        ).onPressed,
        isNull,
      );
    });

    testWidgets('4. Closed club withholds content and keeps admission action disabled',
        (WidgetTester tester) async {
      bool joinCalled = false;
      final closedClub = HobbiesClub(
        id: 'club_closed_det',
        name: 'Closed Secret Club',
        description: 'Should not be exposed when closed',
        category: 'Art',
        memberCount: 12,
        maxCapacity: 50,
        isPrivate: false,
        isClosed: true,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canJoin: true,
        rules: const <String>['Secret Rule'],
        tags: const <String>['HiddenTag'],
      );

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubDetailsScreen(
            club: closedClub,
            members: HobbiesClubMemberPreview.samplePreviewMembers,
            onJoinClubTap: () => joinCalled = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hobbies_club_details_closed_notice')),
          findsOneWidget);
      expect(find.text('Should not be exposed when closed'), findsNothing);
      expect(find.text('Secret Rule'), findsNothing);
      expect(find.text('#HiddenTag'), findsNothing);
      expect(find.text('Arjun'), findsNothing);
      expect(find.text('Join Club'), findsNothing);
      expect(
        tester.widget<ButtonStyleButton>(
          find.byKey(const Key('hobbies_club_details_primary_action')),
        ).onPressed,
        isNull,
      );
      expect(joinCalled, isFalse);
    });

    testWidgets('5. Expired Premium (60/100), Full club, and missing authorization keep admission disabled',
        (WidgetTester tester) async {
      final expiredClub = HobbiesClub(
        id: 'club_exp_det',
        name: 'Expired Premium Club',
        description: 'Retained capacity 100 with 60 members',
        category: 'Music',
        memberCount: 60,
        maxCapacity: 100,
        isPrivate: false,
        isPremium: true,
        isPremiumExpired: true,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canJoin: true,
      );

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubDetailsScreen(
            club: expiredClub,
            onJoinClubTap: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_club_details_premium_expired_banner')),
        findsOneWidget,
      );
      expect(find.text('Joining Paused (Limit Reached)'), findsOneWidget);
      expect(find.text('Join Club'), findsNothing);
      expect(
        tester.widget<ButtonStyleButton>(
          find.byKey(const Key('hobbies_club_details_primary_action')),
        ).onPressed,
        isNull,
      );

      // Missing backend admission authorization -> Admission Unavailable disabled
      final unverifiedClub = HobbiesClub(
        id: 'club_unauth_det',
        name: 'Unverified Authority Club',
        description: 'Missing privacy, capacity, and capability authority',
        category: 'Tech',
      );

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubDetailsScreen(
            club: unverifiedClub,
            onJoinClubTap: () {},
            onRequestJoinTap: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Location unavailable'), findsOneWidget);
      expect(find.text('Established date unavailable'), findsOneWidget);
      expect(find.text('Admission Unavailable'), findsOneWidget);
      expect(find.text('Join Club'), findsNothing);
      expect(find.text('Request to Join Club'), findsNothing);
      expect(
        tester.widget<ButtonStyleButton>(
          find.byKey(const Key('hobbies_club_details_primary_action')),
        ).onPressed,
        isNull,
      );
    });

    testWidgets('6. Truthful loading, unavailable, empty, error, and access-denied states',
        (WidgetTester tester) async {
      // Loading
      await tester.pumpWidget(
        buildWrapper(
          child: const HobbiesClubDetailsScreen(
            state: HobbiesClubDetailsState.loading,
          ),
        ),
      );
      expect(find.byKey(const Key('hobbies_club_details_loading_skeleton')),
          findsOneWidget);
      expect(find.byKey(const Key('hobbies_club_details_action_bar')),
          findsNothing);

      // Unavailable / fail-closed when club is null
      await tester.pumpWidget(
        buildWrapper(
          child: const HobbiesClubDetailsScreen(
            club: null,
            state: HobbiesClubDetailsState.ready,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hobbies_club_details_unavailable_state')),
          findsOneWidget);

      // Empty
      await tester.pumpWidget(
        buildWrapper(
          child: const HobbiesClubDetailsScreen(
            state: HobbiesClubDetailsState.empty,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hobbies_club_details_empty_state')),
          findsOneWidget);

      // Error + retry
      bool retried = false;
      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubDetailsScreen(
            state: HobbiesClubDetailsState.error,
            errorMessage: 'Failed to load club record',
            onRetry: () => retried = true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hobbies_club_details_error_banner')),
          findsOneWidget);
      expect(find.text('Failed to load club record'), findsOneWidget);
      await tester.tap(find.byKey(const Key('hobbies_club_details_retry_button')));
      await tester.pumpAndSettle();
      expect(retried, isTrue);

      // Access denied / blocked withholds club details completely
      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubDetailsScreen(
            club: HobbiesClub.samplePreviewClubs.first,
            isAccessBlocked: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hobbies_club_details_access_denied')),
          findsOneWidget);
      expect(find.text('Colombo Analog Photographers'), findsNothing);
      expect(find.byKey(const Key('hobbies_club_details_action_bar')),
          findsNothing);
    });

    testWidgets('7. Reactive authorization withdrawal immediately purges displayed club details',
        (WidgetTester tester) async {
      HobbiesClub? dynamicClub = HobbiesClub.samplePreviewMyClubs.first;
      var dynamicMembers = HobbiesClubMemberPreview.samplePreviewMembers;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return MaterialApp(
              theme: HobbiesTheme.lightTheme,
              home: Scaffold(
                body: Column(
                  children: <Widget>[
                    TextButton(
                      key: const Key('revoke_club_auth_btn'),
                      onPressed: () => setState(() {
                        dynamicClub = null;
                        dynamicMembers = const <HobbiesClubMemberPreview>[];
                      }),
                      child: const Text('Revoke'),
                    ),
                    Expanded(
                      child: HobbiesClubDetailsScreen(
                        club: dynamicClub,
                        members: dynamicMembers,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Island Acoustic Guitar Circle'), findsOneWidget);
      expect(find.text('Arjun'), findsOneWidget);

      await tester.tap(find.byKey(const Key('revoke_club_auth_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Island Acoustic Guitar Circle'), findsNothing);
      expect(find.text('Arjun'), findsNothing);
      expect(find.byKey(const Key('hobbies_club_details_unavailable_state')),
          findsOneWidget);
    });

    for (final size in const <Size>[
      Size(320, 568),
      Size(390, 844),
      Size(412, 915),
    ]) {
      testWidgets(
          '8. Responsive layout renders cleanly at ${size.width.toInt()}x${size.height.toInt()} without overflow',
          (WidgetTester tester) async {
        tester.view.physicalSize = Size(size.width * 2, size.height * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // Owner club (2-button action bar stacks cleanly at 320dp)
        await tester.pumpWidget(
          buildWrapper(
            viewport: size,
            child: HobbiesClubDetailsScreen(
              key: ValueKey('details_owner_${size.width}_${size.height}'),
              club: HobbiesClub.samplePreviewMyClubs.first,
              members: HobbiesClubMemberPreview.samplePreviewMembers,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Island Acoustic Guitar Circle'), findsOneWidget);

        // Unavailable / access denied placeholder
        await tester.pumpWidget(
          buildWrapper(
            viewport: size,
            child: HobbiesClubDetailsScreen(
              key: ValueKey('details_denied_${size.width}_${size.height}'),
              state: HobbiesClubDetailsState.accessDenied,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('hobbies_club_details_access_denied')),
            findsOneWidget);
      });
    }
  });
}
