import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_creation_policy.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_join_request_preview.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_member_preview.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_management_screen.dart';

void main() {
  Widget buildWrapper({
    required Widget child,
    Size viewport = const Size(390, 844),
  }) {
    return MaterialApp(
      theme: HobbiesTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(size: viewport),
        child: child,
      ),
    );
  }

  group('HobbiesClubManagementScreen Presentation & Acceptance Tests', () {
    testWidgets(
      '1. D11: Null, false, non-owner, unknown closure, and closed clubs fail closed',
      (WidgetTester tester) async {
        final ownerClub = HobbiesClub.samplePreviewMyClubs.first;

        // 1a. Missing explicit canManageClub (null) denies even owner standing
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: null,
              members: HobbiesClubMemberPreview.sampleManageableMembers,
              joinRequests:
                  HobbiesClubJoinRequestPreview.samplePreviewJoinRequests,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_manage_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Island Acoustic Guitar Circle'), findsNothing);
        expect(find.text('Arjun Perera'), findsNothing);
        expect(find.text('Kavindu Perera'), findsNothing);

        // 1b. Explicit false denies even owner standing
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: false,
              members: HobbiesClubMemberPreview.sampleManageableMembers,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_manage_access_denied')),
          findsOneWidget,
        );

        // 1c. Non-owner regular member denied even with canManageClub: true
        final memberClub = HobbiesClub.samplePreviewMyClubs.last;
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: memberClub,
              canManageClub: true,
              members: HobbiesClubMemberPreview.sampleManageableMembers,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_manage_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Urban Gardening Collective'), findsNothing);

        // 1d. Unknown closure status (isClosed: null) denies management
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub.copyWith(isClosed: null),
              canManageClub: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_manage_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Island Acoustic Guitar Circle'), findsNothing);

        // 1e. Closed club (isClosed: true) denies management
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub.copyWith(isClosed: true),
              canManageClub: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_manage_access_denied')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '2. Distinguishes null unavailable data from authorized empty lists for members and join requests',
      (WidgetTester tester) async {
        final ownerClub = HobbiesClub.samplePreviewMyClubs.first;

        // Null lists -> Integration pending messages
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: true,
              currentHobbiesUserId: 'hobbies_owner_01',
              members: null,
              joinRequests: null,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_manage_members_unavailable')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_club_manage_requests_unavailable')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_club_manage_members_empty')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_club_manage_requests_empty')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_club_manage_requests_count_badge')),
          findsNothing,
        );

        // Authorized empty lists -> Empty messages
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: true,
              currentHobbiesUserId: 'hobbies_owner_01',
              members: const <HobbiesClubMemberPreview>[],
              joinRequests: const <HobbiesClubJoinRequestPreview>[],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_manage_members_empty')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_club_manage_requests_empty')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '3. D13: Join requests separate null status from pending, ignore approved/declined, and exclude mismatched Club IDs',
      (WidgetTester tester) async {
        final ownerClub = HobbiesClub.samplePreviewMyClubs.first;
        String? approvedId;
        String? declinedId;

        final requests = <HobbiesClubJoinRequestPreview>[
          // Verified pending for active club -> actionable
          const HobbiesClubJoinRequestPreview(
            requestId: 'req_pending_1',
            clubId: 'hobbies_my_club_01',
            userId: 'u_pending',
            displayName: 'Kavindu Pending',
            primaryHobby: 'Guitar',
            requestedAt: '1h ago',
            status: HobbiesClubJoinRequestStatus.pending,
          ),
          // Unavailable status (null) -> non-actionable, never counted as pending
          const HobbiesClubJoinRequestPreview(
            requestId: 'req_null_1',
            clubId: 'hobbies_my_club_01',
            userId: 'u_null',
            displayName: 'Unverified Status User',
            primaryHobby: 'Drums',
            requestedAt: '2h ago',
            status: null,
          ),
          // Already approved / declined -> excluded from pending actions
          const HobbiesClubJoinRequestPreview(
            requestId: 'req_approved_1',
            clubId: 'hobbies_my_club_01',
            userId: 'u_approved',
            displayName: 'Already Approved User',
            primaryHobby: 'Bass',
            requestedAt: '1d ago',
            status: HobbiesClubJoinRequestStatus.approved,
          ),
          const HobbiesClubJoinRequestPreview(
            requestId: 'req_declined_1',
            clubId: 'hobbies_my_club_01',
            userId: 'u_declined',
            displayName: 'Already Declined User',
            primaryHobby: 'Flute',
            requestedAt: '2d ago',
            status: HobbiesClubJoinRequestStatus.declined,
          ),
          // Foreign Club -> strictly excluded
          const HobbiesClubJoinRequestPreview(
            requestId: 'req_foreign',
            clubId: 'other_club_99',
            userId: 'u_foreign',
            displayName: 'Foreign Club Leak User',
            primaryHobby: 'Sculpture',
            requestedAt: '1h ago',
            status: HobbiesClubJoinRequestStatus.pending,
          ),
        ];

        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: true,
              currentHobbiesUserId: 'hobbies_owner_01',
              joinRequests: requests,
              onApproveJoinRequest: (id) => approvedId = id,
              onDeclineJoinRequest: (id) => declinedId = id,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kavindu Pending'), findsOneWidget);
        expect(find.text('1 Verified Pending'), findsOneWidget);
        expect(
          find.byKey(
            const Key('hobbies_club_manage_requests_status_unavailable_notice'),
          ),
          findsOneWidget,
        );
        // Never exposes foreign club, approved/declined, or actionable buttons for null status
        expect(find.text('Foreign Club Leak User'), findsNothing);
        expect(find.text('Already Approved User'), findsNothing);
        expect(find.text('Already Declined User'), findsNothing);
        expect(
          find.byKey(const Key('hobbies_club_manage_approve_req_null_1')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_club_manage_decline_req_null_1')),
          findsNothing,
        );

        // Null-only list never fabricates '0 Pending'
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: true,
              joinRequests: <HobbiesClubJoinRequestPreview>[requests[1]],
              onApproveJoinRequest: (id) => approvedId = id,
              onDeclineJoinRequest: (id) => declinedId = id,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Status Unavailable'), findsOneWidget);
        expect(find.text('0 Pending'), findsNothing);

        // Positive pending request actions invoke callbacks without optimistic removal
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: true,
              joinRequests: <HobbiesClubJoinRequestPreview>[requests[0]],
              onApproveJoinRequest: (id) => approvedId = id,
              onDeclineJoinRequest: (id) => declinedId = id,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('hobbies_club_manage_approve_req_pending_1')),
        );
        await tester.pumpAndSettle();
        expect(approvedId, equals('req_pending_1'));

        await tester.tap(
          find.byKey(const Key('hobbies_club_manage_decline_req_pending_1')),
        );
        await tester.pumpAndSettle();
        expect(declinedId, equals('req_pending_1'));
        expect(find.text('Kavindu Pending'), findsOneWidget);
      },
    );

    testWidgets(
      '4. D13: Unknown capacity, unknown lifecycle, and expired-premium restrictions block join approval',
      (WidgetTester tester) async {
        final expiredOwnerClub = HobbiesClub(
          id: 'hobbies_my_club_01',
          name: 'Island Acoustic Guitar Circle',
          description: 'Acoustic music community',
          category: 'Music & Sound',
          memberCount: 60,
          maxCapacity: 100,
          isPrivate: true,
          isPremium: true,
          isPremiumExpired: true,
          isClosed: false,
          membershipStatus: HobbiesClubMembershipStatus.owner,
        );

        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: expiredOwnerClub,
              canManageClub: true,
              joinRequests:
                  HobbiesClubJoinRequestPreview.samplePreviewJoinRequests,
              onApproveJoinRequest: (_) {},
              onDeclineJoinRequest: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const Key('hobbies_club_manage_admission_paused_notice'),
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_manage_approve_join_req_01')),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_manage_decline_join_req_01')),
              )
              .onPressed,
          isNotNull,
        );

        // Unknown capacity (memberCount: null) must also block approval
        final unknownCapClub = expiredOwnerClub.copyWith(
          memberCount: null,
          maxCapacity: null,
          isPremiumExpired: false,
        );
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: unknownCapClub,
              canManageClub: true,
              joinRequests:
                  HobbiesClubJoinRequestPreview.samplePreviewJoinRequests,
              onApproveJoinRequest: (_) {},
              onDeclineJoinRequest: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_manage_approve_join_req_01')),
              )
              .onPressed,
          isNull,
        );
      },
    );

    testWidgets(
      '5. D14: Unavailable callbacks stay disabled, cross-club members excluded, and missing identity/role/club verification fails closed',
      (WidgetTester tester) async {
        final ownerClub = HobbiesClub.samplePreviewMyClubs.first;

        // 5a. Null callbacks keep all controls genuinely disabled
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: true,
              currentHobbiesUserId: 'hobbies_owner_01',
              members: HobbiesClubMemberPreview.sampleManageableMembers,
              joinRequests:
                  HobbiesClubJoinRequestPreview.samplePreviewJoinRequests,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_manage_approve_join_req_01')),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_manage_edit_info_button')),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_manage_edit_rules_button')),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(
                  const Key('hobbies_club_manage_member_role_member_02'),
                ),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(
                  const Key('hobbies_club_manage_member_remove_member_02'),
                ),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_manage_close_club_button')),
              )
              .onPressed,
          isNull,
        );
        // Owner never renders role/remove controls
        expect(
          find.byKey(
            const Key('hobbies_club_manage_member_role_hobbies_owner_01'),
          ),
          findsNothing,
        );

        // 5b. With active callbacks: fail closed if currentHobbiesUserId is null
        const protectedMembers = <HobbiesClubMemberPreview>[
          HobbiesClubMemberPreview(
            userId: 'm_verified',
            displayName: 'Verified Member',
            role: HobbiesClubMemberRole.member,
            clubId: 'hobbies_my_club_01',
            isVerifiedMembership: true,
          ),
          HobbiesClubMemberPreview(
            userId: 'm_null_role',
            displayName: 'Null Role Member',
            role: null,
            clubId: 'hobbies_my_club_01',
            isVerifiedMembership: true,
          ),
          HobbiesClubMemberPreview(
            userId: 'm_unverified_club',
            displayName: 'Unverified Membership',
            role: HobbiesClubMemberRole.member,
            clubId: null,
            isVerifiedMembership: true,
          ),
          HobbiesClubMemberPreview(
            userId: 'm_unverified_flag',
            displayName: 'Unverified Flag',
            role: HobbiesClubMemberRole.member,
            clubId: 'hobbies_my_club_01',
            isVerifiedMembership: false,
          ),
          HobbiesClubMemberPreview(
            userId: 'm_foreign_club',
            displayName: 'Foreign Club Member',
            role: HobbiesClubMemberRole.member,
            clubId: 'other_club_88',
            isVerifiedMembership: true,
          ),
        ];

        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: true,
              currentHobbiesUserId: null,
              members: protectedMembers,
              onChangeMemberRole: (_, __) {},
              onRemoveMember: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Foreign club member excluded
        expect(find.text('Foreign Club Member'), findsNothing);
        // Missing module identity disables verified member actions too
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(
                  const Key('hobbies_club_manage_member_role_m_verified'),
                ),
              )
              .onPressed,
          isNull,
        );

        // 5c. With valid Hobbies module identity matching m_verified -> self & unverified/null-role stay blocked!
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: true,
              currentHobbiesUserId: 'hobbies_owner_01',
              members: protectedMembers,
              onChangeMemberRole: (_, __) {},
              onRemoveMember: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(
                  const Key('hobbies_club_manage_member_role_m_verified'),
                ),
              )
              .onPressed,
          isNotNull,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(
                  const Key('hobbies_club_manage_member_role_m_null_role'),
                ),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(
                  const Key('hobbies_club_manage_member_role_m_unverified_club'),
                ),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(
                  const Key('hobbies_club_manage_member_role_m_unverified_flag'),
                ),
              )
              .onPressed,
          isNull,
        );

        // Self target never displays action buttons
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: true,
              currentHobbiesUserId: 'm_verified',
              members: protectedMembers,
              onChangeMemberRole: (_, __) {},
              onRemoveMember: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_manage_member_role_m_verified')),
          findsNothing,
        );
      },
    );

    testWidgets(
      '6. F03: Sensitive management actions confirm/cancel cleanly at default 800x600 without unreachable sheet buttons or optimistic mutation',
      (WidgetTester tester) async {
        final ownerClub = HobbiesClub.samplePreviewMyClubs.first;
        String? removedUserId;
        String? roleUpdatedUser;
        HobbiesClubMemberRole? roleUpdatedTo;
        bool closureConfirmed = false;
        HobbiesClubEditDraft? savedDraft;
        List<String>? savedRules;
        bool? privacyToggledTo;

        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: true,
              currentHobbiesUserId: 'hobbies_owner_01',
              members: HobbiesClubMemberPreview.sampleManageableMembers,
              onSaveClubInfo: (draft) => savedDraft = draft,
              onSaveRules: (rules) => savedRules = rules,
              onPrivacyChangeRequested: (next) => privacyToggledTo = next,
              onChangeMemberRole: (uid, role) {
                roleUpdatedUser = uid;
                roleUpdatedTo = role;
              },
              onRemoveMember: (uid) => removedUserId = uid,
              onCloseClubConfirmed: () => closureConfirmed = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Roles Matrix sheet: Close button must be reachable directly at 800x600 and dismiss cleanly
        final matrixBtn = find.byKey(
          const Key('hobbies_club_manage_roles_matrix_button'),
        );
        await tester.ensureVisible(matrixBtn);
        await tester.pumpAndSettle();
        await tester.tap(matrixBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_roles_matrix_sheet')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('hobbies_club_roles_matrix_close_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_roles_matrix_sheet')),
          findsNothing,
        );

        // Role Change: Cancel first -> sheet dismisses and no callback fires
        final roleBtn = find.byKey(
          const Key('hobbies_club_manage_member_role_member_03'),
        );
        await tester.ensureVisible(roleBtn);
        await tester.pumpAndSettle();
        await tester.tap(roleBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_role_change_sheet')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('hobbies_club_role_cancel_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_role_change_sheet')),
          findsNothing,
        );
        expect(roleUpdatedUser, isNull);

        // Role Change: Select Admin & Save -> callback fires without optimistic roster mutation
        await tester.tap(roleBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_role_option_admin')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_role_save_button')),
        );
        await tester.pumpAndSettle();
        expect(roleUpdatedUser, equals('member_03'));
        expect(roleUpdatedTo, equals(HobbiesClubMemberRole.admin));

        // Remove Member: Cancel first -> Confirm second
        final removeBtn = find.byKey(
          const Key('hobbies_club_manage_member_remove_member_03'),
        );
        await tester.ensureVisible(removeBtn);
        await tester.pumpAndSettle();
        await tester.tap(removeBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_remove_cancel_button')),
        );
        await tester.pumpAndSettle();
        expect(removedUserId, isNull);

        await tester.tap(removeBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_remove_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(removedUserId, equals('member_03'));
        expect(find.text('Dilan Silva'), findsOneWidget);

        // Two-step Club Closure: Cancel -> Exact Name Confirm
        final closeBtn = find.byKey(
          const Key('hobbies_club_manage_close_club_button'),
        );
        await tester.ensureVisible(closeBtn);
        await tester.pumpAndSettle();
        await tester.tap(closeBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_closure_keep_button')),
        );
        await tester.pumpAndSettle();
        expect(closureConfirmed, isFalse);

        await tester.tap(closeBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_closure_proceed_button')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('hobbies_club_closure_name_input')),
          'Island Acoustic Guitar Circle',
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_closure_final_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(closureConfirmed, isTrue);

        // Edit Info & Edit Rules & Privacy Toggle
        final editInfoBtn = find.byKey(
          const Key('hobbies_club_manage_edit_info_button'),
        );
        await tester.ensureVisible(editInfoBtn);
        await tester.pumpAndSettle();
        await tester.tap(editInfoBtn);
        await tester.pumpAndSettle();
        final editCancelBtn = find.byKey(
          const Key('hobbies_club_edit_cancel_button'),
        );
        await tester.ensureVisible(editCancelBtn);
        await tester.pumpAndSettle();
        await tester.tap(editCancelBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_edit_info_dialog')),
          findsNothing,
        );
        expect(savedDraft, isNull);

        final editRulesBtn = find.byKey(
          const Key('hobbies_club_manage_edit_rules_button'),
        );
        await tester.ensureVisible(editRulesBtn);
        await tester.pumpAndSettle();
        await tester.tap(editRulesBtn);
        await tester.pumpAndSettle();
        final rulesSaveBtn = find.byKey(
          const Key('hobbies_club_rules_dialog_save_button'),
        );
        await tester.ensureVisible(rulesSaveBtn);
        await tester.pumpAndSettle();
        await tester.tap(rulesSaveBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_rules_editor_dialog')),
          findsNothing,
        );
        expect(savedRules, isNotNull);

        final privacySwitch = find.byKey(
          const Key('hobbies_club_manage_privacy_switch'),
        );
        await tester.ensureVisible(privacySwitch);
        await tester.pumpAndSettle();
        await tester.tap(privacySwitch);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_privacy_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(privacyToggledTo, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '7. D12: Revoking authority or replacing Club mid-confirmation dismisses modals and drops stale callbacks across all 6 operations',
      (WidgetTester tester) async {
        final ownerClub = HobbiesClub.samplePreviewMyClubs.first;

        // Direct explicit test of all 6 operations with controller state mutation
        for (final _StaleCase testCase in const <_StaleCase>[
          _StaleCase(
            name: 'Edit Info on authority revocation',
            triggerKey: Key('hobbies_club_manage_edit_info_button'),
            modalKey: Key('hobbies_club_edit_info_dialog'),
            revokeKind: _RevokeKind.authorityFalse,
          ),
          _StaleCase(
            name: 'Edit Rules on club replacement',
            triggerKey: Key('hobbies_club_manage_edit_rules_button'),
            modalKey: Key('hobbies_club_rules_editor_dialog'),
            revokeKind: _RevokeKind.clubSwap,
          ),
          _StaleCase(
            name: 'Privacy Toggle on authority revocation',
            triggerKey: Key('hobbies_club_manage_privacy_switch'),
            modalKey: Key('hobbies_club_privacy_confirm_dialog'),
            revokeKind: _RevokeKind.authorityFalse,
          ),
          _StaleCase(
            name: 'Change Role on Hobbies identity withdrawal',
            triggerKey: Key('hobbies_club_manage_member_role_member_03'),
            modalKey: Key('hobbies_club_role_change_sheet'),
            revokeKind: _RevokeKind.identityNull,
          ),
          _StaleCase(
            name: 'Remove Member on target removal',
            triggerKey: Key('hobbies_club_manage_member_remove_member_03'),
            modalKey: Key('hobbies_club_remove_member_dialog'),
            revokeKind: _RevokeKind.targetRemoved,
          ),
          _StaleCase(
            name: 'Club Closure Step 2 on authority revocation',
            triggerKey: Key('hobbies_club_manage_close_club_button'),
            modalKey: Key('hobbies_club_closure_confirm_dialog'),
            revokeKind: _RevokeKind.authorityFalse,
            isTwoStepClosure: true,
          ),
        ]) {
          bool activeAuthority = true;
          HobbiesClub activeClub = ownerClub;
          String? activeHobbiesUser = 'hobbies_owner_01';
          List<HobbiesClubMemberPreview> activeMembers =
              HobbiesClubMemberPreview.sampleManageableMembers;
          int callbackCalls = 0;

          late StateSetter capturedSetState;
          await tester.pumpWidget(
            StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                capturedSetState = setState;
                return MaterialApp(
                  theme: HobbiesTheme.lightTheme,
                  home: HobbiesClubManagementScreen(
                    key: ValueKey('stale_${testCase.name}'),
                    club: activeClub,
                    canManageClub: activeAuthority,
                    currentHobbiesUserId: activeHobbiesUser,
                    members: activeMembers,
                    onSaveClubInfo: (_) => callbackCalls++,
                    onSaveRules: (_) => callbackCalls++,
                    onPrivacyChangeRequested: (_) => callbackCalls++,
                    onChangeMemberRole: (_, __) => callbackCalls++,
                    onRemoveMember: (_) => callbackCalls++,
                    onCloseClubConfirmed: () => callbackCalls++,
                  ),
                );
              },
            ),
          );
          await tester.pumpAndSettle();

          final trigger = find.byKey(testCase.triggerKey);
          await tester.ensureVisible(trigger);
          await tester.pumpAndSettle();
          await tester.tap(trigger);
          await tester.pumpAndSettle();

          if (testCase.isTwoStepClosure) {
            await tester.tap(
              find.byKey(const Key('hobbies_club_closure_proceed_button')),
            );
            await tester.pumpAndSettle();
          }

          expect(
            find.byKey(testCase.modalKey),
            findsOneWidget,
            reason: '${testCase.name} modal should be open before revocation',
          );

          capturedSetState(() {
            switch (testCase.revokeKind) {
              case _RevokeKind.authorityFalse:
                activeAuthority = false;
                break;
              case _RevokeKind.clubSwap:
                activeClub = ownerClub.copyWith(id: 'other_club_replaced');
                break;
              case _RevokeKind.identityNull:
                activeHobbiesUser = null;
                break;
              case _RevokeKind.targetRemoved:
                activeMembers = <HobbiesClubMemberPreview>[
                  HobbiesClubMemberPreview.sampleManageableMembers.first,
                ];
                break;
            }
          });
          await tester.pumpAndSettle();

          expect(
            find.byKey(testCase.modalKey),
            findsNothing,
            reason: '${testCase.name} modal must dismiss on revocation',
          );
          expect(
            callbackCalls,
            equals(0),
            reason: '${testCase.name} must never invoke stale callback',
          );
        }
      },
    );

    testWidgets(
      '8. Reactive authorization withdrawal immediately purges management, member, and request state',
      (WidgetTester tester) async {
        HobbiesClub? activeClub = HobbiesClub.samplePreviewMyClubs.first;
        bool activeAuthority = true;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return MaterialApp(
                theme: HobbiesTheme.lightTheme,
                home: Scaffold(
                  body: Column(
                    children: <Widget>[
                      TextButton(
                        key: const Key('revoke_manage_auth_btn'),
                        onPressed: () => setState(() {
                          activeAuthority = false;
                        }),
                        child: const Text('Revoke'),
                      ),
                      Expanded(
                        child: HobbiesClubManagementScreen(
                          club: activeClub,
                          canManageClub: activeAuthority,
                          currentHobbiesUserId: 'hobbies_owner_01',
                          members:
                              HobbiesClubMemberPreview.sampleManageableMembers,
                          joinRequests: HobbiesClubJoinRequestPreview
                              .samplePreviewJoinRequests,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Island Acoustic Guitar Circle'), findsOneWidget);
        expect(find.text('Kavindu Perera'), findsOneWidget);

        await tester.tap(find.byKey(const Key('revoke_manage_auth_btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_manage_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Island Acoustic Guitar Circle'), findsNothing);
        expect(find.text('Kavindu Perera'), findsNothing);
        expect(find.text('Arjun Perera'), findsNothing);
      },
    );

    for (final Size size in const <Size>[
      Size(320, 568),
      Size(390, 844),
      Size(412, 915),
      Size(800, 600),
    ]) {
      testWidgets(
        '9. Responsive layout and sheets render cleanly at ${size.width.toInt()}x${size.height.toInt()} without overflow or unreachable buttons',
        (WidgetTester tester) async {
          tester.view.physicalSize = Size(size.width * 2, size.height * 2);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            buildWrapper(
              viewport: size,
              child: HobbiesClubManagementScreen(
                key: ValueKey('manage_${size.width}_${size.height}'),
                club: HobbiesClub.samplePreviewMyClubs.first,
                canManageClub: true,
                currentHobbiesUserId: 'hobbies_owner_01',
                members: HobbiesClubMemberPreview.sampleManageableMembers,
                joinRequests:
                    HobbiesClubJoinRequestPreview.samplePreviewJoinRequests,
                onChangeMemberRole: (_, __) {},
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('hobbies_club_manage_overview_card')),
            findsOneWidget,
          );

          // Open Roles Matrix sheet and close it directly without overflow
          final matrixBtn = find.byKey(
            const Key('hobbies_club_manage_roles_matrix_button'),
          );
          await tester.ensureVisible(matrixBtn);
          await tester.pumpAndSettle();
          await tester.tap(matrixBtn);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.tap(
            find.byKey(const Key('hobbies_club_roles_matrix_close_button')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('hobbies_club_roles_matrix_sheet')),
            findsNothing,
          );

          // Open Role Change sheet and cancel directly without overflow
          final roleBtn = find.byKey(
            const Key('hobbies_club_manage_member_role_member_03'),
          );
          await tester.ensureVisible(roleBtn);
          await tester.pumpAndSettle();
          await tester.tap(roleBtn);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.tap(
            find.byKey(const Key('hobbies_club_role_cancel_button')),
          );
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('hobbies_club_role_change_sheet')),
            findsNothing,
          );
        },
      );
    }
  });
}

enum _RevokeKind {
  authorityFalse,
  clubSwap,
  identityNull,
  targetRemoved,
}

class _StaleCase {
  final String name;
  final Key triggerKey;
  final Key modalKey;
  final _RevokeKind revokeKind;
  final bool isTwoStepClosure;

  const _StaleCase({
    required this.name,
    required this.triggerKey,
    required this.modalKey,
    required this.revokeKind,
    this.isTwoStepClosure = false,
  });
}
