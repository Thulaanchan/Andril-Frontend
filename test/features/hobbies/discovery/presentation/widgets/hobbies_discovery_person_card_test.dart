import 'package:andril_mobile/features/hobbies/discovery/domain/entities/hobbies_discovery_person.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/widgets/hobbies_discovery_person_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HobbiesDiscoveryPersonCard Widget Tests', () {
    const testPerson = HobbiesDiscoveryPerson(
      id: 'creator_01',
      displayName: 'Arjun Perera',
      primaryHobby: 'Photography',
      interests: ['Analog', 'Street'],
      city: 'Colombo',
      isVerified: true,
    );

    testWidgets('renders creator identity, verified badge, and location',
        (WidgetTester tester) async {
      bool cardTapped = false;
      bool connectTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                child: HobbiesDiscoveryPersonCard(
                  person: testPerson,
                  onTap: () => cardTapped = true,
                  onConnect: () => connectTapped = true,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Arjun Perera'), findsOneWidget);
      expect(find.text('Colombo'), findsOneWidget);
      expect(find.text('Photography'), findsOneWidget);
      expect(find.byIcon(Icons.verified_rounded), findsOneWidget);

      // Tap card
      await tester.tap(find.byKey(const Key('hobbies_person_card_creator_01')));
      await tester.pump();
      expect(cardTapped, isTrue);

      // Tap connect button
      final connectBtn =
          find.byKey(const Key('hobbies_person_connect_btn_creator_01'));
      expect(connectBtn, findsOneWidget);
      await tester.tap(connectBtn);
      await tester.pump();
      expect(connectTapped, isTrue);
    });

    testWidgets('toggles bookmark state and invokes callback',
        (WidgetTester tester) async {
      bool? bookmarkState;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                child: HobbiesDiscoveryPersonCard(
                  person: testPerson,
                  onBookmarkChanged: (val) => bookmarkState = val,
                ),
              ),
            ),
          ),
        ),
      );

      final bookmarkBtn =
          find.byKey(const Key('hobbies_person_bookmark_creator_01'));
      expect(bookmarkBtn, findsOneWidget);

      await tester.tap(bookmarkBtn);
      await tester.pump();
      expect(bookmarkState, isTrue);
    });

    testWidgets('displays Pending state when isPendingOutgoing is true',
        (WidgetTester tester) async {
      final pendingPerson = testPerson.copyWith(isPendingOutgoing: true);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                child: HobbiesDiscoveryPersonCard(person: pendingPerson),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Pending'), findsOneWidget);
    });

    testWidgets('displays Connected state when isConnected is true',
        (WidgetTester tester) async {
      final connectedPerson = testPerson.copyWith(isConnected: true);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                child: HobbiesDiscoveryPersonCard(person: connectedPerson),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Connected'), findsOneWidget);
    });

    testWidgets('unwired profile actions are visibly unavailable',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: HobbiesDiscoveryPersonCard(person: testPerson),
        ),
      ));
      final connect = tester.widget<OutlinedButton>(
        find.byKey(const Key('hobbies_person_connect_btn_creator_01')),
      );
      final bookmark = tester.widget<IconButton>(
        find.byKey(const Key('hobbies_person_bookmark_creator_01')),
      );
      expect(connect.onPressed, isNull);
      expect(bookmark.onPressed, isNull);
      expect(find.text('Unavailable'), findsOneWidget);
    });
  });
}
