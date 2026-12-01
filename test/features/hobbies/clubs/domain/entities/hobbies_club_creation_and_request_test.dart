import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_creation_policy.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_join_request_preview.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_member_preview.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_management_screen.dart';

void main() {
  group('HobbiesClubCreationQuota & JoinRequestPreview Domain Tests', () {
    test('1. Default quota construction fails closed with unavailable fields', () {
      const quota = HobbiesClubCreationQuota();

      expect(quota.isPremium, isNull);
      expect(quota.createdClubsCount, isNull);
      expect(quota.maxCreationLimit, isNull);
      expect(quota.isUnlimited, isNull);
      expect(quota.canCreate, isNull);
      expect(quota.hasQuotaData, isFalse);
      expect(quota.isQuotaReached, isFalse);
      expect(quota.isCreationAuthorized, isFalse);
      expect(quota.remainingCreations, isNull);
    });

    test('2. Free quota enforces 5-club creation limit and explicit canCreate capability', () {
      const available = HobbiesClubCreationQuota.sampleAvailableFreeQuota;
      expect(available.hasQuotaData, isTrue);
      expect(available.isQuotaReached, isFalse);
      expect(available.remainingCreations, equals(3));
      expect(available.isCreationAuthorized, isTrue);

      const reached = HobbiesClubCreationQuota.sampleFreeLimitReachedQuota;
      expect(reached.hasQuotaData, isTrue);
      expect(reached.isQuotaReached, isTrue);
      expect(reached.remainingCreations, equals(0));
      expect(reached.isCreationAuthorized, isFalse);

      // Even if counts show 2/5, missing or false canCreate denies creation.
      const missingCapability = HobbiesClubCreationQuota(
        isPremium: false,
        createdClubsCount: 2,
        maxCreationLimit: 5,
        isUnlimited: false,
        canCreate: false,
      );
      expect(missingCapability.hasQuotaData, isTrue);
      expect(missingCapability.isCreationAuthorized, isFalse);
    });

    test('3. Premium quota authorizes unlimited creation when trusted canCreate is true', () {
      const premium = HobbiesClubCreationQuota.sampleUnlimitedPremiumQuota;
      expect(premium.hasQuotaData, isTrue);
      expect(premium.isQuotaReached, isFalse);
      expect(premium.remainingCreations, isNull);
      expect(premium.isCreationAuthorized, isTrue);

      final revoked = premium.copyWith(
        isPremium: null,
        isUnlimited: null,
        canCreate: null,
        createdClubsCount: null,
      );
      expect(revoked.hasQuotaData, isFalse);
      expect(revoked.isCreationAuthorized, isFalse);
    });

    test('4. Creation draft and join request preview redact sensitive fields in toString', () {
      final draft = HobbiesClubCreationDraft(
        name: 'Secret Photography Circle',
        description: 'Private description text',
        category: 'Photography',
        isPrivate: true,
        bannerIndex: 0,
        tags: const <String>['35mm'],
        rules: const <String>['Rule 1'],
      );
      final draftString = draft.toString();
      expect(draftString, isNot(contains('Secret Photography Circle')));
      expect(draftString, isNot(contains('Private description text')));
      expect(draftString, isNot(contains('Rule 1')));

      const request = HobbiesClubJoinRequestPreview(
        requestId: 'req_101',
        clubId: 'club_55',
        userId: 'user_77',
        displayName: 'Priyanka Fernando',
        primaryHobby: 'Guitar',
        message: 'Personal intro message',
        requestedAt: '1h ago',
        status: HobbiesClubJoinRequestStatus.pending,
      );
      final reqString = request.toString();
      expect(reqString, contains('req_101'));
      expect(reqString, contains('club_55'));
      expect(reqString, isNot(contains('Priyanka')));
      expect(reqString, isNot(contains('Personal intro message')));
    });

    test('5. Trusted management authorization requires explicit grant, verified non-closed status, owner role, and matching Club ID', () {
      final ownerClub = HobbiesClub.samplePreviewMyClubs.first;
      final memberClub = HobbiesClub.samplePreviewMyClubs.last;

      expect(
        HobbiesClubManagementScreen.isTrustedManagementAuthorized(
          club: ownerClub,
          canManageClub: true,
          expectedClubId: ownerClub.id,
        ),
        isTrue,
      );
      expect(
        HobbiesClubManagementScreen.isTrustedManagementAuthorized(
          club: ownerClub,
          canManageClub: null,
          expectedClubId: ownerClub.id,
        ),
        isFalse,
      );
      expect(
        HobbiesClubManagementScreen.isTrustedManagementAuthorized(
          club: ownerClub,
          canManageClub: false,
          expectedClubId: ownerClub.id,
        ),
        isFalse,
      );
      expect(
        HobbiesClubManagementScreen.isTrustedManagementAuthorized(
          club: ownerClub.copyWith(isClosed: null),
          canManageClub: true,
          expectedClubId: ownerClub.id,
        ),
        isFalse,
      );
      expect(
        HobbiesClubManagementScreen.isTrustedManagementAuthorized(
          club: memberClub,
          canManageClub: true,
          expectedClubId: memberClub.id,
        ),
        isFalse,
      );
      expect(
        HobbiesClubManagementScreen.isTrustedManagementAuthorized(
          club: ownerClub,
          canManageClub: true,
          expectedClubId: 'mismatched_club_id',
        ),
        isFalse,
      );

      const unverifiedMember = HobbiesClubMemberPreview(
        userId: 'u_1',
        displayName: 'Test User',
      );
      expect(unverifiedMember.clubId, isNull);
      expect(unverifiedMember.isVerifiedMembership, isNull);
    });
  });
}
