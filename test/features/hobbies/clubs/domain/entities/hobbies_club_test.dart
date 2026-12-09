import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_member_preview.dart';

void main() {
  group('HobbiesClub Domain Entity Tests', () {
    test('1. Minimal construction leaves authorization and metadata fields explicitly unavailable', () {
      final club = HobbiesClub(
        id: 'club_unverified_01',
        name: 'Unverified Club',
        description: 'Pending server details',
        category: 'Photography',
      );

      expect(club.memberCount, isNull);
      expect(club.maxCapacity, isNull);
      expect(club.isPrivate, isNull);
      expect(club.isPremium, isNull);
      expect(club.isPremiumExpired, isNull);
      expect(club.isClosed, isNull);
      expect(club.membershipStatus, isNull);
      expect(club.canJoin, isNull);
      expect(club.canRequestJoin, isNull);
      expect(club.location, isNull);
      expect(club.createdAtYear, isNull);
      expect(club.hasCapacityData, isFalse);
      expect(club.spotsRemaining, isNull);
      expect(club.capacityRatio, isNull);
      expect(club.canJoinDirectly, isFalse);
      expect(club.requiresRequest, isFalse);
    });

    test('2. Capacity and joining calculations require verified capacity and explicit backend capability', () {
      final authorizedPublic = HobbiesClub(
        id: 'club_pub_01',
        name: 'Public Club',
        description: 'Test public club',
        category: 'Photography',
        memberCount: 20,
        maxCapacity: 50,
        isPrivate: false,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canJoin: true,
      );

      expect(authorizedPublic.hasCapacityData, isTrue);
      expect(authorizedPublic.isAtCapacity, isFalse);
      expect(authorizedPublic.spotsRemaining, equals(30));
      expect(authorizedPublic.capacityRatio, closeTo(0.4, 0.001));
      expect(authorizedPublic.canJoinDirectly, isTrue);
      expect(authorizedPublic.requiresRequest, isFalse);

      // Missing backend canJoin authority fails closed even on public open club
      final unauthorizedPublic = HobbiesClub(
        id: 'club_pub_unauth',
        name: 'Public Unauth Club',
        description: 'Missing backend join grant',
        category: 'Photography',
        memberCount: 20,
        maxCapacity: 50,
        isPrivate: false,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
      );
      expect(unauthorizedPublic.canJoinDirectly, isFalse);
      expect(unauthorizedPublic.requiresRequest, isFalse);

      final authorizedPrivate = HobbiesClub(
        id: 'club_priv_01',
        name: 'Private Club',
        description: 'Test private club',
        category: 'Outdoors',
        memberCount: 45,
        maxCapacity: 50,
        isPrivate: true,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canRequestJoin: true,
      );

      expect(authorizedPrivate.isAtCapacity, isFalse);
      expect(authorizedPrivate.spotsRemaining, equals(5));
      expect(authorizedPrivate.capacityRatio, closeTo(0.9, 0.001));
      expect(authorizedPrivate.canJoinDirectly, isFalse);
      expect(authorizedPrivate.requiresRequest, isTrue);

      final fullClub = HobbiesClub(
        id: 'club_full_01',
        name: 'Full Club',
        description: 'Test full club',
        category: 'Art',
        memberCount: 50,
        maxCapacity: 50,
        isPrivate: false,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canJoin: true,
      );

      expect(fullClub.isAtCapacity, isTrue);
      expect(fullClub.spotsRemaining, equals(0));
      expect(fullClub.isAdmissionProhibited, isTrue);
      expect(fullClub.canJoinDirectly, isFalse);
      expect(fullClub.requiresRequest, isFalse);
    });

    test('3. Expired Premium with 60 members and retained capacity 100 prohibits admission', () {
      final expiredPremiumClub = HobbiesClub(
        id: 'club_prem_exp',
        name: 'Expired Premium Circle',
        description: 'Retained 100 cap with 60 members',
        category: 'Music',
        memberCount: 60,
        maxCapacity: 100,
        isPrivate: false,
        isPremium: true,
        isPremiumExpired: true,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canJoin: true,
        canRequestJoin: true,
      );

      expect(expiredPremiumClub.isAtCapacity, isFalse);
      expect(expiredPremiumClub.isPremiumExpiredBlocked, isTrue);
      expect(expiredPremiumClub.isAdmissionProhibited, isTrue);
      expect(expiredPremiumClub.canJoinDirectly, isFalse);
      expect(expiredPremiumClub.requiresRequest, isFalse);
    });

    test('4. Rules and tags are defensively copied and immutable at construction and copyWith', () {
      final mutableTags = <String>['Guitar', 'Acoustic'];
      final mutableRules = <String>['Be respectful'];

      final original = HobbiesClub(
        id: 'club_orig',
        name: 'Original Club',
        description: 'Original description',
        category: 'Music',
        memberCount: 10,
        maxCapacity: 50,
        tags: mutableTags,
        rules: mutableRules,
      );

      // Mutating caller lists must not affect entity
      mutableTags.add('InjectedTag');
      mutableRules.add('InjectedRule');

      expect(original.tags, equals(<String>['Guitar', 'Acoustic']));
      expect(original.rules, equals(<String>['Be respectful']));

      // Entity lists themselves must throw on mutation attempts
      expect(() => original.tags.add('Mutate'), throwsUnsupportedError);
      expect(() => original.rules.add('Mutate'), throwsUnsupportedError);

      final updatedTags = <String>['Guitar', 'Electric'];
      final updated = original.copyWith(
        memberCount: 15,
        tags: updatedTags,
      );
      updatedTags.add('PostCopyMutation');

      expect(updated.id, equals('club_orig'));
      expect(updated.memberCount, equals(15));
      expect(updated.tags, equals(<String>['Guitar', 'Electric']));
      expect(() => updated.tags.add('Mutate'), throwsUnsupportedError);
      expect(original.memberCount, equals(10));
      expect(original.tags, equals(<String>['Guitar', 'Acoustic']));
    });

    test('5. Diagnostic toString omits identifiable Club fields', () {
      final club = HobbiesClub(
        id: 'club_test_01',
        name: 'Colombo Secret Photographers',
        description: 'Private weekly darkroom meetup',
        category: 'Photography',
        location: 'Bambalapitiya, Colombo',
        memberCount: 5,
        maxCapacity: 50,
        membershipStatus: HobbiesClubMembershipStatus.member,
        tags: <String>['DarkroomTag'],
        rules: <String>['PrivateRuleOne'],
      );

      final str = club.toString();
      expect(str, contains('club_test_01'));
      expect(str, contains('member'));
      expect(str, isNot(contains('Colombo Secret Photographers')));
      expect(str, isNot(contains('Private weekly darkroom meetup')));
      expect(str, isNot(contains('Bambalapitiya')));
      expect(str, isNot(contains('Photography')));
      expect(str, isNot(contains('DarkroomTag')));
      expect(str, isNot(contains('PrivateRuleOne')));
    });

    test('6. copyWith explicit null clears nullable authorization and metadata fields', () {
      final authorized = HobbiesClub(
        id: 'club_clear_01',
        name: 'Authorized Club',
        description: 'Initially authorized club',
        category: 'Photography',
        coverImageUrl: 'https://example.invalid/cover.png',
        memberCount: 24,
        maxCapacity: 50,
        isPrivate: false,
        isPremium: true,
        isPremiumExpired: false,
        isClosed: false,
        membershipStatus: HobbiesClubMembershipStatus.notMember,
        canJoin: true,
        canRequestJoin: false,
        location: 'Colombo',
        createdAtYear: 2026,
      );

      expect(authorized.canJoinDirectly, isTrue);

      final cleared = authorized.copyWith(
        coverImageUrl: null,
        memberCount: null,
        maxCapacity: null,
        isPrivate: null,
        isPremium: null,
        isPremiumExpired: null,
        isClosed: null,
        membershipStatus: null,
        canJoin: null,
        canRequestJoin: null,
        location: null,
        createdAtYear: null,
      );

      expect(cleared.id, equals('club_clear_01'));
      expect(cleared.coverImageUrl, isNull);
      expect(cleared.memberCount, isNull);
      expect(cleared.maxCapacity, isNull);
      expect(cleared.isPrivate, isNull);
      expect(cleared.isPremium, isNull);
      expect(cleared.isPremiumExpired, isNull);
      expect(cleared.isClosed, isNull);
      expect(cleared.membershipStatus, isNull);
      expect(cleared.canJoin, isNull);
      expect(cleared.canRequestJoin, isNull);
      expect(cleared.location, isNull);
      expect(cleared.createdAtYear, isNull);
      expect(cleared.canJoinDirectly, isFalse);
      expect(cleared.requiresRequest, isFalse);
      expect(cleared.hasCapacityData, isFalse);
    });

    test('7. HobbiesClubMemberPreview toString redacts identifiable display name', () {
      const preview = HobbiesClubMemberPreview(
        userId: 'user_opaque_99',
        displayName: 'Priyanka Fernando',
        role: HobbiesClubMemberRole.owner,
        primaryHobby: 'Photography',
      );

      final str = preview.toString();
      expect(str, contains('user_opaque_99'));
      expect(str, contains('owner'));
      expect(str, isNot(contains('Priyanka')));
      expect(str, isNot(contains('Fernando')));
    });
  });
}
