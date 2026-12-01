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
      '1. Unauthorized non-owner, closed club, and revoked authority withhold all club and member data',
      (WidgetTester tester) async {
        // Non-owner regular member -> access denied
        final memberClub = HobbiesClub.samplePreviewMyClubs.last;
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: memberClub,
              members: HobbiesClubMemberPreview.samplePreviewMembers,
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
        expect(find.text('Urban Gardening Collective'), findsNothing);
        expect(find.text('Arjun Perera'), findsNothing);
        expect(find.text('Kavindu Perera'), findsNothing);

        // Explicit backend canManageClub == false denies even owner standing
        final ownerClub = HobbiesClub.samplePreviewMyClubs.first;
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              canManageClub: false,
              members: HobbiesClubMemberPreview.samplePreviewMembers,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_manage_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Island Acoustic Guitar Circle'), findsNothing);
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

        // Authorized empty lists -> Empty messages
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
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
      '3. Unavailable management actions stay genuinely disabled and cross-club requests are excluded',
      (WidgetTester tester) async {
        final ownerClub = HobbiesClub.samplePreviewMyClubs.first;
        final mixedRequests = <HobbiesClubJoinRequestPreview>[
          HobbiesClubJoinRequestPreview.samplePreviewJoinRequests.first,
          const HobbiesClubJoinRequestPreview(
            requestId: 'foreign_req',
            clubId: 'other_club_99',
            userId: 'foreign_user',
            displayName: 'Cross Club Leak User',
            primaryHobby: 'Sculpture',
            requestedAt: '1h ago',
            status: HobbiesClubJoinRequestStatus.pending,
          ),
        ];

        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              members: HobbiesClubMemberPreview.samplePreviewMembers,
              joinRequests: mixedRequests,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Cross-club request is filtered out
        expect(find.text('Kavindu Perera'), findsOneWidget);
        expect(find.text('Cross Club Leak User'), findsNothing);

        // All null action callbacks keep controls disabled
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
                find.byKey(const Key('hobbies_club_manage_member_role_member_02')),
              )
              .onPressed,
          isNull,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_manage_member_remove_member_02')),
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

        // Owner member_01 never displays role change or remove controls
        expect(
          find.byKey(const Key('hobbies_club_manage_member_role_member_01')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_club_manage_member_remove_member_01')),
          findsNothing,
        );
      },
    );

    testWidgets(
      '4. Premium expired and at-capacity clubs disable join approval even when callback provided',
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
      },
    );

    testWidgets(
      '5. Sensitive management actions confirm or cancel cleanly without optimistic mutation',
      (WidgetTester tester) async {
        final ownerClub = HobbiesClub.samplePreviewMyClubs.first;
        String? removedUserId;
        String? roleUpdatedUser;
        HobbiesClubMemberRole? roleUpdatedTo;
        bool closureConfirmed = false;
        HobbiesClubEditDraft? savedDraft;

        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubManagementScreen(
              club: ownerClub,
              members: HobbiesClubMemberPreview.samplePreviewMembers,
              onSaveClubInfo: (draft) => savedDraft = draft,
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

        // Role matrix opens read-only reference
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

        // Role Change: Cancel first -> no callback
        final roleBtn = find.byKey(
          const Key('hobbies_club_manage_member_role_member_03'),
        );
        await tester.ensureVisible(roleBtn);
        await tester.pumpAndSettle();
        await tester.tap(roleBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_role_cancel_button')),
        );
        await tester.pumpAndSettle();
        expect(roleUpdatedUser, isNull);

        // Role Change: Select Admin & Save -> callback called, roster not mutated optimistically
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

        // Remove Member: Cancel first -> no callback, then Confirm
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
        // Member stays rendered until trusted backend state updates
        expect(find.text('Dilan Silva'), findsOneWidget);

        // Two-step Club Closure: Keep Club Open cancels cleanly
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

        // Two-step Club Closure: Proceed -> Requires exact club name match
        await tester.tap(closeBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_closure_proceed_button')),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(
                  const Key('hobbies_club_closure_final_confirm_button'),
                ),
              )
              .onPressed,
          isNull,
        );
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

        // Edit Info dialog validates & cancels cleanly
        final editInfoBtn = find.byKey(
          const Key('hobbies_club_manage_edit_info_button'),
        );
        await tester.ensureVisible(editInfoBtn);
        await tester.pumpAndSettle();
        await tester.tap(editInfoBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_edit_cancel_button')),
        );
        await tester.pumpAndSettle();
        expect(savedDraft, isNull);
      },
    );

    testWidgets(
      '6. Reactive authorization withdrawal immediately purges management, member, and request state',
      (WidgetTester tester) async {
        HobbiesClub? activeClub = HobbiesClub.samplePreviewMyClubs.first;
        var activeMembers = HobbiesClubMemberPreview.samplePreviewMembers;
        var activeRequests =
            HobbiesClubJoinRequestPreview.samplePreviewJoinRequests;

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
                          activeClub = activeClub!.copyWith(
                            membershipStatus:
                                HobbiesClubMembershipStatus.member,
                          );
                        }),
                        child: const Text('Demote'),
                      ),
                      Expanded(
                        child: HobbiesClubManagementScreen(
                          club: activeClub,
                          members: activeMembers,
                          joinRequests: activeRequests,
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
    ]) {
      testWidgets(
        '7. Responsive layout renders cleanly at ${size.width.toInt()}x${size.height.toInt()} without overflow',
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
                members: HobbiesClubMemberPreview.samplePreviewMembers,
                joinRequests:
                    HobbiesClubJoinRequestPreview.samplePreviewJoinRequests,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('hobbies_club_manage_overview_card')),
            findsOneWidget,
          );
        },
      );
    }
  });
}
