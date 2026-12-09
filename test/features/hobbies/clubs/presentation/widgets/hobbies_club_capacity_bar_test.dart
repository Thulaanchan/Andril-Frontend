import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/widgets/hobbies_club_capacity_bar.dart';

void main() {
  Widget buildWrapper(Widget child) {
    return MaterialApp(
      theme: HobbiesTheme.lightTheme,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: child,
          ),
        ),
      ),
    );
  }

  group('HobbiesClubCapacityBar Component Tests', () {
    testWidgets('1. Displays normal capacity text and remaining spots', (WidgetTester tester) async {
      final club = HobbiesClub(
        id: 'c1',
        name: 'Club 1',
        description: 'Desc',
        category: 'Tech',
        memberCount: 20,
        maxCapacity: 50,
      );

      await tester.pumpWidget(buildWrapper(HobbiesClubCapacityBar(club: club)));
      await tester.pumpAndSettle();

      expect(find.text('20 / 50 Members'), findsOneWidget);
      expect(find.text('30 spots left'), findsOneWidget);
    });

    testWidgets('2. Displays At Capacity text when full', (WidgetTester tester) async {
      final club = HobbiesClub(
        id: 'c2',
        name: 'Club 2',
        description: 'Desc',
        category: 'Tech',
        memberCount: 50,
        maxCapacity: 50,
      );

      await tester.pumpWidget(buildWrapper(HobbiesClubCapacityBar(club: club)));
      await tester.pumpAndSettle();

      expect(find.text('At Capacity (50/50)'), findsOneWidget);
      expect(find.text('0 spots left'), findsNothing);
    });

    testWidgets('3. Displays unavailable capacity truthfully without fabricating defaults', (WidgetTester tester) async {
      final club = HobbiesClub(
        id: 'c3',
        name: 'Club 3',
        description: 'Desc',
        category: 'Tech',
      );

      await tester.pumpWidget(buildWrapper(HobbiesClubCapacityBar(club: club)));
      await tester.pumpAndSettle();

      expect(find.text('Capacity Unavailable'), findsOneWidget);
      expect(find.textContaining('spots left'), findsNothing);
    });

    testWidgets('4. Displays expired premium state with 60 members and retained capacity 100', (WidgetTester tester) async {
      final club = HobbiesClub(
        id: 'c4',
        name: 'Club 4',
        description: 'Desc',
        category: 'Tech',
        memberCount: 60,
        maxCapacity: 100,
        isPremium: true,
        isPremiumExpired: true,
      );

      await tester.pumpWidget(buildWrapper(HobbiesClubCapacityBar(club: club)));
      await tester.pumpAndSettle();

      expect(find.text('60 / 100 Members (Premium Expired)'), findsOneWidget);
      expect(find.textContaining('spots left'), findsNothing);
    });
  });
}
