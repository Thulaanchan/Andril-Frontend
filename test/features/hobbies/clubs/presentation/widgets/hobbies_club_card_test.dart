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
    testWidgets('1. Renders club information and badges accurately', (WidgetTester tester) async {
      const club = HobbiesClub(
        id: 'club_01',
        name: 'Photography Enthusiasts',
        description: 'Street and landscape analog photography.',
        category: 'Photography',
        memberCount: 25,
        maxCapacity: 50,
        location: 'Colombo, Western Province',
        tags: ['Film', 'Street'],
        isPrivate: false,
      );

      await tester.pumpWidget(buildWrapper(child: const HobbiesClubCard(club: club)));
      await tester.pumpAndSettle();

      expect(find.text('Photography Enthusiasts'), findsOneWidget);
      expect(find.text('Street and landscape analog photography.'), findsOneWidget);
      expect(find.text('Colombo, Western Province'), findsOneWidget);
      expect(find.text('Photography'), findsOneWidget);
      expect(find.text('Public Club'), findsOneWidget);
      expect(find.text('#Film'), findsOneWidget);
      expect(find.text('#Street'), findsOneWidget);
      expect(find.text('Join Club'), findsOneWidget);
    });

    testWidgets('2. Invokes onTap callback when card is tapped', (WidgetTester tester) async {
      bool cardTapped = false;
      const club = HobbiesClub(
        id: 'club_02',
        name: 'Tap Test Club',
        description: 'Test club description',
        category: 'Tech',
        memberCount: 10,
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

    testWidgets('3. Renders truthful button for different membership statuses', (WidgetTester tester) async {
      // Owner status
      const ownerClub = HobbiesClub(
        id: 'club_owner',
        name: 'Owner Club',
        description: 'Owner description',
        category: 'Art',
        memberCount: 15,
        membershipStatus: HobbiesClubMembershipStatus.owner,
      );

      await tester.pumpWidget(buildWrapper(child: const HobbiesClubCard(club: ownerClub)));
      await tester.pumpAndSettle();
      expect(find.text('Your Club (Organizer)'), findsOneWidget);

      // Member status
      const memberClub = HobbiesClub(
        id: 'club_member',
        name: 'Member Club',
        description: 'Member description',
        category: 'Art',
        memberCount: 15,
        membershipStatus: HobbiesClubMembershipStatus.member,
      );

      await tester.pumpWidget(buildWrapper(child: const HobbiesClubCard(club: memberClub)));
      await tester.pumpAndSettle();
      expect(find.text('Open Discussions'), findsOneWidget);

      // Pending status
      const pendingClub = HobbiesClub(
        id: 'club_pending',
        name: 'Pending Club',
        description: 'Pending description',
        category: 'Art',
        memberCount: 15,
        membershipStatus: HobbiesClubMembershipStatus.pendingApproval,
      );

      await tester.pumpWidget(buildWrapper(child: const HobbiesClubCard(club: pendingClub)));
      await tester.pumpAndSettle();
      expect(find.text('Request Pending (Manage)'), findsOneWidget);

      // Closed status
      const closedClub = HobbiesClub(
        id: 'club_closed',
        name: 'Closed Club',
        description: 'Closed description',
        category: 'Art',
        memberCount: 15,
        isClosed: true,
      );

      await tester.pumpWidget(buildWrapper(child: const HobbiesClubCard(club: closedClub)));
      await tester.pumpAndSettle();
      expect(find.text('Club Closed'), findsOneWidget);

      // Full status
      const fullClub = HobbiesClub(
        id: 'club_full',
        name: 'Full Club',
        description: 'Full description',
        category: 'Art',
        memberCount: 50,
        maxCapacity: 50,
      );

      await tester.pumpWidget(buildWrapper(child: const HobbiesClubCard(club: fullClub)));
      await tester.pumpAndSettle();
      expect(find.text('Club Full'), findsOneWidget);
    });
  });
}
