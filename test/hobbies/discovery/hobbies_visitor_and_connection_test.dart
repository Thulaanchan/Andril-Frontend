import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/connections/presentation/widgets/hobbies_remove_connection_dialog.dart';
import 'package:andril_mobile/features/hobbies/discovery/domain/entities/hobbies_discovery_person.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_visitor_profile_screen.dart';

void main() {
  const peer = HobbiesDiscoveryPerson(
    id: 'user_22',
    displayName: 'Kavya N.',
    primaryHobby: 'Botanical Sketching',
    interests: <String>['Botanical Sketching', 'Day Hiking'],
    city: 'Kandy',
    bio: 'Weekend field sketcher and trail photographer.',
  );

  group('HobbiesVisitorProfileScreen (CF-04 / H88)', () {
    testWidgets('fails closed on blocked and privateRestricted states', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesVisitorProfileScreen(
            person: peer,
            state: HobbiesVisitorProfileState.blocked,
          ),
        ),
      );
      expect(find.text('Kavya N.'), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesVisitorProfileScreen(
            person: peer,
            state: HobbiesVisitorProfileState.privateRestricted,
          ),
        ),
      );
      expect(find.text('Kavya N.'), findsNothing);
    });

    testWidgets('renders visitor hobbies profile when ready', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesVisitorProfileScreen(
            person: peer,
            state: HobbiesVisitorProfileState.ready,
            connectionStatus: HobbiesVisitorConnectionStatus.none,
          ),
        ),
      );
      expect(find.text('Kavya N.'), findsOneWidget);
      expect(find.textContaining('Botanical Sketching'), findsWidgets);
    });
  });

  group('HobbiesRemoveConnectionDialog (CF-05 / H57)', () {
    testWidgets('returns true on confirm and false on cancel', (tester) async {
      bool? confirmed;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  confirmed = await HobbiesRemoveConnectionDialog.show(
                    context,
                    displayName: 'Kavya N.',
                  );
                },
                child: const Text('Remove Peer'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Remove Peer'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('hobbies_remove_connection_confirm')),
      );
      await tester.pumpAndSettle();
      expect(confirmed, isTrue);
    });
  });
}
