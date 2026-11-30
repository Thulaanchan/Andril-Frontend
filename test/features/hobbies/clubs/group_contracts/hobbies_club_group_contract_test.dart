import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/clubs/group_contracts/hobbies_club_group_contract.dart';

void main() {
  group('HobbiesClubGroupContract Tests', () {
    test('1. Contract constants adhere strictly to M5 Shared Groups specification', () {
      expect(HobbiesClubGroupContract.module, equals('hobbies'));
      expect(HobbiesClubGroupContract.groupKind, equals(GroupKind.club));
      expect(
        HobbiesClubGroupContract.creationEndpoint,
        equals('/api/v1/hobbies/clubs'),
      );
      expect(
        HobbiesClubGroupContract.discoveryEndpoint,
        equals('/api/v1/hobbies/clubs'),
      );
      expect(
        HobbiesClubGroupContract.joinRequestEndpoint('club_123'),
        equals('/api/v1/hobbies/clubs/club_123/join-requests'),
      );
      expect(
        HobbiesClubGroupContract.membersEndpoint('club_123'),
        equals('/api/v1/hobbies/clubs/club_123/members'),
      );
    });

    test('2. isCompatible verifies module scope and group kind strictly', () {
      expect(
        HobbiesClubGroupContract.isCompatible('hobbies', GroupKind.club),
        isTrue,
      );
      expect(
        HobbiesClubGroupContract.isCompatible('Hobbies', GroupKind.club),
        isTrue,
      );
      expect(
        HobbiesClubGroupContract.isCompatible('learning', GroupKind.club),
        isFalse,
      );
      expect(
        HobbiesClubGroupContract.isCompatible('hobbies', GroupKind.classroom),
        isFalse,
      );
      expect(
        HobbiesClubGroupContract.isCompatible('hobbies', GroupKind.zone),
        isFalse,
      );
    });
  });
}
