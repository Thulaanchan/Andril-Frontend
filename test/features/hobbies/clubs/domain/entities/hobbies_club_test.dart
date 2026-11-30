import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';

void main() {
  group('HobbiesClub Domain Entity Tests', () {
    test('1. Capacity and joining calculations adhere to approved business rules', () {
      const publicClub = HobbiesClub(
        id: 'club_pub_01',
        name: 'Public Club',
        description: 'Test public club',
        category: 'Photography',
        memberCount: 20,
        maxCapacity: 50,
        isPrivate: false,
      );

      expect(publicClub.isAtCapacity, isFalse);
      expect(publicClub.spotsRemaining, equals(30));
      expect(publicClub.capacityRatio, closeTo(0.4, 0.001));
      expect(publicClub.canJoinDirectly, isTrue);
      expect(publicClub.requiresRequest, isFalse);

      const privateClub = HobbiesClub(
        id: 'club_priv_01',
        name: 'Private Club',
        description: 'Test private club',
        category: 'Outdoors',
        memberCount: 45,
        maxCapacity: 50,
        isPrivate: true,
      );

      expect(privateClub.isAtCapacity, isFalse);
      expect(privateClub.spotsRemaining, equals(5));
      expect(privateClub.capacityRatio, closeTo(0.9, 0.001));
      expect(privateClub.canJoinDirectly, isFalse);
      expect(privateClub.requiresRequest, isTrue);

      const fullClub = HobbiesClub(
        id: 'club_full_01',
        name: 'Full Club',
        description: 'Test full club',
        category: 'Art',
        memberCount: 50,
        maxCapacity: 50,
        isPrivate: false,
      );

      expect(fullClub.isAtCapacity, isTrue);
      expect(fullClub.spotsRemaining, equals(0));
      expect(fullClub.canJoinDirectly, isFalse);
      expect(fullClub.requiresRequest, isFalse);
    });

    test('2. copyWith preserves immutability and updates fields defensively', () {
      const original = HobbiesClub(
        id: 'club_orig',
        name: 'Original Club',
        description: 'Original description',
        category: 'Music',
        memberCount: 10,
        tags: ['Guitar', 'Acoustic'],
        rules: ['Be respectful'],
      );

      final updated = original.copyWith(
        memberCount: 15,
        tags: ['Guitar', 'Electric'],
      );

      expect(updated.id, equals('club_orig'));
      expect(updated.memberCount, equals(15));
      expect(updated.tags, equals(['Guitar', 'Electric']));
      expect(original.memberCount, equals(10));
      expect(original.tags, equals(['Guitar', 'Acoustic']));
    });

    test('3. toString redacts internal sensitive fields for privacy', () {
      const club = HobbiesClub(
        id: 'club_test_01',
        name: 'Privacy Test Club',
        description: 'Secret internal description',
        category: 'Tech',
        memberCount: 5,
        maxCapacity: 50,
        rules: ['Rule 1', 'Rule 2'],
      );

      final str = club.toString();
      expect(str.contains('Privacy Test Club'), isTrue);
      expect(str.contains('Secret internal description'), isFalse);
      expect(str.contains('Rule 1'), isFalse);
    });
  });
}
