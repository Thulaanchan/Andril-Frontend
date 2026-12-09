import 'package:andril_mobile/features/hobbies/discovery/domain/entities/hobbies_discovery_person.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HobbiesDiscoveryPerson Entity Tests', () {
    test('instantiates with required fields and correct defaults', () {
      const person = HobbiesDiscoveryPerson(
        id: 'creator_01',
        displayName: 'Priyanka Creator',
        primaryHobby: 'Photography',
        city: 'Colombo',
      );

      expect(person.id, equals('creator_01'));
      expect(person.displayName, equals('Priyanka Creator'));
      expect(person.primaryHobby, equals('Photography'));
      expect(person.city, equals('Colombo'));
      expect(person.bio, isEmpty);
      expect(person.interests, isEmpty);
      expect(person.isConnected, isFalse);
      expect(person.isPendingOutgoing, isFalse);
      expect(person.isVerified, isFalse);
      expect(person.avatarAssetPath, isNull);
    });

    test('value equality and hashCode are consistent', () {
      const p1 = HobbiesDiscoveryPerson(
        id: 'creator_01',
        displayName: 'Priyanka Creator',
        primaryHobby: 'Photography',
        interests: ['Analog', 'Portrait'],
        city: 'Colombo',
        bio: 'Analog shooter',
        isVerified: true,
      );

      const p2 = HobbiesDiscoveryPerson(
        id: 'creator_01',
        displayName: 'Priyanka Creator',
        primaryHobby: 'Photography',
        interests: ['Analog', 'Portrait'],
        city: 'Colombo',
        bio: 'Analog shooter',
        isVerified: true,
      );

      const p3 = HobbiesDiscoveryPerson(
        id: 'creator_02',
        displayName: 'Different Creator',
        primaryHobby: 'Hiking',
        city: 'Kandy',
      );

      expect(p1, equals(p2));
      expect(p1.hashCode, equals(p2.hashCode));
      expect(p1, isNot(equals(p3)));
    });

    test('copyWith updates specified fields while retaining others', () {
      const original = HobbiesDiscoveryPerson(
        id: 'creator_01',
        displayName: 'Priyanka',
        primaryHobby: 'Photography',
        city: 'Colombo',
        isConnected: false,
      );

      final updated = original.copyWith(
        isConnected: true,
        isPendingOutgoing: false,
        bio: 'Updated bio',
      );

      expect(updated.id, equals('creator_01'));
      expect(updated.displayName, equals('Priyanka'));
      expect(updated.isConnected, isTrue);
      expect(updated.isPendingOutgoing, isFalse);
      expect(updated.bio, equals('Updated bio'));
    });
  });
}
