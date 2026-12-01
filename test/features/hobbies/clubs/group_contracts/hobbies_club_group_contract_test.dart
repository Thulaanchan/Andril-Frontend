import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/clubs/group_contracts/hobbies_club_group_contract.dart';

void main() {
  group('HobbiesClubGroupContract Tests', () {
    test('1. Contract preserves Hobbies module and Club kind boundaries with pending integration status', () {
      expect(HobbiesClubGroupContract.module, equals('hobbies'));
      expect(HobbiesClubGroupContract.groupKind, equals(GroupKind.club));
      expect(
        HobbiesClubGroupContract.isEndpointIntegrationAuthorized,
        isFalse,
      );
      expect(
        HobbiesClubGroupContract.integrationStatus,
        equals('pending_openapi_authorization'),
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
        HobbiesClubGroupContract.isCompatible('social', GroupKind.club),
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
