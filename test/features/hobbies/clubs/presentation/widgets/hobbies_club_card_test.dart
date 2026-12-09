import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/widgets/hobbies_club_card.dart';

void main() {
  Widget buildWrapper({required Widget child}) {
    return MaterialApp(
      theme: HobbiesTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: child,
          ),
        ),
      ),
    );
  }

  group('HobbiesClubCard Widget Tests', () {
    testWidgets('1. Renders authorized club information, badges, and enabled Join Club CTA', (WidgetTester tester) async {
      bool joinTapped = false;
      final club = HobbiesClub(
        id: 'club_01',
        name: 'Photography Enthusiasts',
        description: 'Street and landscape analog photography.',
        category: 'Photography',
        memberCount: 25,
        maxCapacity: 50,
        location: 'Colombo, Western Province',
        tags: const <String>['Film', 'Street'],
        isPrivate: false,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canJoin: true,
      );

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubCard(
            club: club,
            onActionTap: () => joinTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Photography Enthusiasts'), findsOneWidget);
      expect(find.text('Street and landscape analog photography.'), findsOneWidget);
      expect(find.text('Colombo, Western Province'), findsOneWidget);
      expect(find.text('Photography'), findsOneWidget);
      expect(find.text('Public Club'), findsOneWidget);
      expect(find.text('#Film'), findsOneWidget);
      expect(find.text('#Street'), findsOneWidget);
      expect(find.text('Join Club'), findsOneWidget);

      await tester.tap(find.byKey(const Key('hobbies_club_action_button_club_01')));
      await tester.pumpAndSettle();
      expect(joinTapped, isTrue);
    });

    testWidgets('2. Invokes onTap callback when card is tapped', (WidgetTester tester) async {
      bool cardTapped = false;
      final club = HobbiesClub(
        id: 'club_02',
        name: 'Tap Test Club',
        description: 'Test club description',
        category: 'Tech',
        memberCount: 10,
        maxCapacity: 50,
      );

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubCard(
            club: club,
            onTap: () => cardTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('hobbies_club_card_club_02')));
      await tester.pumpAndSettle();

      expect(cardTapped, isTrue);
    });

    testWidgets('3. Renders truthful enabled/disabled actions for owner, member, pending, closed, full, expired premium, and unverified states', (WidgetTester tester) async {
      // Authorized owner
      final ownerClub = HobbiesClub(
        id: 'club_owner',
        name: 'Owner Club',
        description: 'Owner description',
        category: 'Art',
        memberCount: 15,
        maxCapacity: 50,
        membershipStatus: HobbiesClubMembershipStatus.owner,
      );

      await tester.pumpWidget(
        buildWrapper(child: HobbiesClubCard(club: ownerClub, onActionTap: () {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your Club (Organizer)'), findsOneWidget);
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('hobbies_club_action_button_club_owner'))).onPressed,
        isNotNull,
      );

      // Authorized owner with null callback -> genuinely disabled
      await tester.pumpWidget(
        buildWrapper(child: HobbiesClubCard(club: ownerClub, onActionTap: null)),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('hobbies_club_action_button_club_owner'))).onPressed,
        isNull,
      );
      final ownerDisabledSemantics = tester.widget<Semantics>(
        find.ancestor(
          of: find.byKey(const Key('hobbies_club_action_button_club_owner')),
          matching: find.byType(Semantics),
        ).first,
      );
      expect(ownerDisabledSemantics.properties.enabled, isFalse);

      // Authorized member
      final memberClub = HobbiesClub(
        id: 'club_member',
        name: 'Member Club',
        description: 'Member description',
        category: 'Art',
        memberCount: 15,
        maxCapacity: 50,
        membershipStatus: HobbiesClubMembershipStatus.member,
      );

      await tester.pumpWidget(
        buildWrapper(child: HobbiesClubCard(club: memberClub, onActionTap: () {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('Open Discussions'), findsOneWidget);
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('hobbies_club_action_button_club_member'))).onPressed,
        isNotNull,
      );

      // Pending status
      final pendingClub = HobbiesClub(
        id: 'club_pending',
        name: 'Pending Club',
        description: 'Pending description',
        category: 'Art',
        memberCount: 15,
        maxCapacity: 50,
        isPrivate: true,
        membershipStatus: HobbiesClubMembershipStatus.pendingApproval,
      );

      await tester.pumpWidget(
        buildWrapper(child: HobbiesClubCard(club: pendingClub, onActionTap: () {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('Request Pending (Manage)'), findsOneWidget);

      // Closed club -> disabled even with callback
      final closedClub = HobbiesClub(
        id: 'club_closed',
        name: 'Closed Club',
        description: 'Closed description',
        category: 'Art',
        memberCount: 15,
        maxCapacity: 50,
        isPrivate: false,
        isClosed: true,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canJoin: true,
      );

      await tester.pumpWidget(
        buildWrapper(child: HobbiesClubCard(club: closedClub, onActionTap: () {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('Club Closed'), findsOneWidget);
      expect(find.text('Join Club'), findsNothing);
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('hobbies_club_action_button_club_closed'))).onPressed,
        isNull,
      );

      // Full club -> disabled even with callback
      final fullClub = HobbiesClub(
        id: 'club_full',
        name: 'Full Club',
        description: 'Full description',
        category: 'Art',
        memberCount: 50,
        maxCapacity: 50,
        isPrivate: false,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canJoin: true,
      );

      await tester.pumpWidget(
        buildWrapper(child: HobbiesClubCard(club: fullClub, onActionTap: () {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('Club Full'), findsOneWidget);
      expect(find.text('Join Club'), findsNothing);
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('hobbies_club_action_button_club_full'))).onPressed,
        isNull,
      );
    });

    testWidgets('4. Expired Premium with 60 members and retained capacity 100 never falls through to Join/Request', (WidgetTester tester) async {
      bool tapped = false;
      final expiredPublic = HobbiesClub(
        id: 'club_exp_pub',
        name: 'Expired Public Club',
        description: 'Expired premium with 60/100 members',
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
          child: HobbiesClubCard(
            club: expiredPublic,
            onActionTap: () => tapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Joining Paused (Limit Reached)'), findsOneWidget);
      expect(find.text('Join Club'), findsNothing);
      expect(find.text('Request to Join'), findsNothing);
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('hobbies_club_action_button_club_exp_pub'))).onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('hobbies_club_action_button_club_exp_pub')));
      await tester.pumpAndSettle();
      expect(tapped, isFalse);

      // Private expired premium also prohibits Request to Join fallthrough
      final expiredPrivate = expiredPublic.copyWith(
        id: 'club_exp_priv',
        isPrivate: true,
        canJoin: false,
        canRequestJoin: true,
      );
      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubCard(
            club: expiredPrivate,
            onActionTap: () => tapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Joining Paused (Limit Reached)'), findsOneWidget);
      expect(find.text('Request to Join'), findsNothing);
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('hobbies_club_action_button_club_exp_priv'))).onPressed,
        isNull,
      );
    });

    testWidgets('5. Missing admission authorization and unavailable metadata fail closed without Join/Request fallthrough', (WidgetTester tester) async {
      bool tapped = false;

      // Club with unverified/unavailable authorization & metadata
      final unverifiedClub = HobbiesClub(
        id: 'club_unauth',
        name: 'Unverified Metadata Club',
        description: 'Missing privacy, status, capacity, and capabilities',
        category: 'Outdoors',
      );

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubCard(
            club: unverifiedClub,
            onActionTap: () => tapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Location unavailable'), findsOneWidget);
      expect(find.text('Privacy Unavailable'), findsOneWidget);
      expect(find.text('Admission Unavailable'), findsOneWidget);
      expect(find.text('Join Club'), findsNothing);
      expect(find.text('Request to Join'), findsNothing);
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('hobbies_club_action_button_club_unauth'))).onPressed,
        isNull,
      );

      await tester.tap(find.byKey(const Key('hobbies_club_action_button_club_unauth')));
      await tester.pumpAndSettle();
      expect(tapped, isFalse);
    });

    testWidgets('6. Authorized Join Club and Request to Join stay disabled when onActionTap callback is null', (WidgetTester tester) async {
      final publicClub = HobbiesClub(
        id: 'club_pub_null_cb',
        name: 'Public Club Null Callback',
        description: 'Public club with null action callback',
        category: 'Art',
        memberCount: 10,
        maxCapacity: 50,
        isPrivate: false,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canJoin: true,
      );

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubCard(club: publicClub, onActionTap: null),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Join Club'), findsOneWidget);
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('hobbies_club_action_button_club_pub_null_cb'))).onPressed,
        isNull,
      );

      final privateClub = HobbiesClub(
        id: 'club_priv_null_cb',
        name: 'Private Club Null Callback',
        description: 'Private club with null action callback',
        category: 'Art',
        memberCount: 10,
        maxCapacity: 50,
        isPrivate: true,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canRequestJoin: true,
      );

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubCard(club: privateClub, onActionTap: null),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Request to Join'), findsOneWidget);
      expect(
        tester.widget<ButtonStyleButton>(find.byKey(const Key('hobbies_club_action_button_club_priv_null_cb'))).onPressed,
        isNull,
      );
    });
  });
}
