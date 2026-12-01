import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_creation_policy.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_create_screen.dart';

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

  group('HobbiesClubCreateScreen Presentation & Acceptance Tests', () {
    testWidgets('1. Renders trusted Free and Premium quota presentations', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubCreateScreen(
            creationQuota: HobbiesClubCreationQuota.sampleAvailableFreeQuota,
            onSubmit: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_club_create_quota_banner')),
        findsOneWidget,
      );
      expect(find.text('Free Plan: 2 of 5 Clubs Created'), findsOneWidget);

      await tester.pumpWidget(
        buildWrapper(
          child: HobbiesClubCreateScreen(
            creationQuota: HobbiesClubCreationQuota.sampleUnlimitedPremiumQuota,
            onSubmit: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Premium Plan: Unlimited Club Creations'),
        findsOneWidget,
      );
    });

    testWidgets(
      '2. Missing creation capability and unavailable quota keep Submit disabled and never fabricate 0/5',
      (WidgetTester tester) async {
        // Null quota -> unavailable banner & disabled submit
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubCreateScreen(
              creationQuota: null,
              onSubmit: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const Key('hobbies_club_create_quota_unavailable_banner'),
          ),
          findsOneWidget,
        );
        expect(find.text('Creation Quota Unavailable'), findsOneWidget);
        expect(find.textContaining('0 of 5'), findsNothing);
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_create_submit_button')),
              )
              .onPressed,
          isNull,
        );

        // Present quota counts but missing backend creation capability (canCreate: false)
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubCreateScreen(
              creationQuota: const HobbiesClubCreationQuota(
                isPremium: false,
                createdClubsCount: 1,
                maxCreationLimit: 5,
                isUnlimited: false,
                canCreate: false,
              ),
              onSubmit: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const Key('hobbies_club_create_capability_missing_banner'),
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_create_submit_button')),
              )
              .onPressed,
          isNull,
        );

        // Authorized quota but null onSubmit -> disabled submit (no no-op callback)
        await tester.pumpWidget(
          buildWrapper(
            child: const HobbiesClubCreateScreen(
              creationQuota: HobbiesClubCreationQuota.sampleAvailableFreeQuota,
              onSubmit: null,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<ButtonStyleButton>(
                find.byKey(const Key('hobbies_club_create_submit_button')),
              )
              .onPressed,
          isNull,
        );
      },
    );

    testWidgets(
      '3. Form validation enforces Club name and description rules and emits draft without optimistic success',
      (WidgetTester tester) async {
        HobbiesClubCreationDraft? capturedDraft;

        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubCreateScreen(
              creationQuota: HobbiesClubCreationQuota.sampleAvailableFreeQuota,
              onSubmit: (draft) => capturedDraft = draft,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap Submit with empty fields -> validation errors shown, onSubmit not called
        await tester.tap(
          find.byKey(const Key('hobbies_club_create_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Club name is required'), findsOneWidget);
        expect(find.text('Description is required'), findsOneWidget);
        expect(capturedDraft, isNull);

        // Enter too-short values -> length validation errors
        final nameInput = find.byKey(
          const Key('hobbies_club_create_name_input'),
        );
        await tester.ensureVisible(nameInput);
        await tester.enterText(nameInput, 'AB');
        final descInput = find.byKey(
          const Key('hobbies_club_create_desc_input'),
        );
        await tester.ensureVisible(descInput);
        await tester.enterText(descInput, 'Short');
        await tester.tap(
          find.byKey(const Key('hobbies_club_create_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Name must be at least 3 characters'),
          findsOneWidget,
        );
        expect(
          find.text('Please provide at least 10 characters'),
          findsOneWidget,
        );
        expect(capturedDraft, isNull);

        // Enter valid fields, select Private Club, submit
        await tester.ensureVisible(nameInput);
        await tester.enterText(nameInput, 'Kandy Botanical Sketchers');
        await tester.ensureVisible(descInput);
        await tester.enterText(
          descInput,
          'Weekly botanical illustration sessions and plein air sketching.',
        );
        final privateRadio = find.byKey(
          const Key('hobbies_club_create_privacy_private'),
        );
        await tester.ensureVisible(privateRadio);
        await tester.pumpAndSettle();
        await tester.tap(privateRadio);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('hobbies_club_create_submit_button')),
        );
        await tester.pumpAndSettle();

        expect(capturedDraft, isNotNull);
        expect(capturedDraft!.name, equals('Kandy Botanical Sketchers'));
        expect(capturedDraft!.isPrivate, isTrue);
        // Must NOT fabricate a live success screen internally after onSubmit
        expect(
          find.byKey(const Key('hobbies_club_create_success_state')),
          findsNothing,
        );
      },
    );

    testWidgets(
      '4. Safe cancellation and return navigation prompt before discarding dirty draft',
      (WidgetTester tester) async {
        bool cancelCalled = false;

        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubCreateScreen(
              creationQuota: HobbiesClubCreationQuota.sampleAvailableFreeQuota,
              onCancelTap: () => cancelCalled = true,
              onSubmit: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Untouched draft -> cancels immediately
        await tester.tap(
          find.byKey(const Key('hobbies_club_create_cancel_button')),
        );
        await tester.pumpAndSettle();
        expect(cancelCalled, isTrue);

        // Reset with edited text -> shows Discard Unsaved Changes dialog
        cancelCalled = false;
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubCreateScreen(
              key: const ValueKey('dirty_create_form'),
              creationQuota: HobbiesClubCreationQuota.sampleAvailableFreeQuota,
              onCancelTap: () => cancelCalled = true,
              onSubmit: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('hobbies_club_create_name_input')),
          'Unsaved Draft Club',
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('hobbies_club_create_cancel_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_discard_draft_dialog')),
          findsOneWidget,
        );
        expect(cancelCalled, isFalse);

        // Keep editing cancels dialog without leaving
        await tester.tap(
          find.byKey(const Key('hobbies_club_discard_keep_button')),
        );
        await tester.pumpAndSettle();
        expect(cancelCalled, isFalse);

        // Discard confirms exit
        await tester.tap(
          find.byKey(const Key('hobbies_club_create_cancel_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('hobbies_club_discard_confirm_button')),
        );
        await tester.pumpAndSettle();
        expect(cancelCalled, isTrue);
      },
    );

    testWidgets(
      '5. Truthful loading, unavailable, quotaReached, error, accessDenied, and fixture-only success states',
      (WidgetTester tester) async {
        // Loading
        await tester.pumpWidget(
          buildWrapper(
            child: const HobbiesClubCreateScreen(
              state: HobbiesClubCreateState.loading,
            ),
          ),
        );
        expect(
          find.byKey(const Key('hobbies_club_create_loading_skeleton')),
          findsOneWidget,
        );

        // Unavailable / integration pending
        await tester.pumpWidget(
          buildWrapper(
            child: const HobbiesClubCreateScreen(
              state: HobbiesClubCreateState.unavailable,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_create_unavailable_state')),
          findsOneWidget,
        );

        // Quota reached (5 / 5 Free limit)
        await tester.pumpWidget(
          buildWrapper(
            child: const HobbiesClubCreateScreen(
              creationQuota: HobbiesClubCreationQuota.sampleFreeLimitReachedQuota,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_create_quota_reached_state')),
          findsOneWidget,
        );
        expect(
          find.text('Creation Quota: 5 of 5 Clubs Active'),
          findsOneWidget,
        );

        // Error with sanitized details (strips raw Exception/URL/Bearer tokens) + retry
        bool retried = false;
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubCreateScreen(
              state: HobbiesClubCreateState.error,
              errorMessage: 'Exception: Bearer secret_token https://internal',
              onRetry: () => retried = true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_create_error_banner')),
          findsOneWidget,
        );
        expect(find.textContaining('secret_token'), findsNothing);
        await tester.tap(
          find.byKey(const Key('hobbies_club_create_retry_button')),
        );
        await tester.pumpAndSettle();
        expect(retried, isTrue);

        // Success fixture without createdClub fails closed to unavailable
        await tester.pumpWidget(
          buildWrapper(
            child: const HobbiesClubCreateScreen(
              state: HobbiesClubCreateState.success,
              createdClub: null,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_create_unavailable_state')),
          findsOneWidget,
        );

        // Explicit success fixture with createdClub renders outcome
        await tester.pumpWidget(
          buildWrapper(
            child: HobbiesClubCreateScreen(
              state: HobbiesClubCreateState.success,
              createdClub: HobbiesClub.samplePreviewMyClubs.first,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_create_success_state')),
          findsOneWidget,
        );
        expect(find.text('Island Acoustic Guitar Circle'), findsOneWidget);
      },
    );

    testWidgets(
      '6. Reactive authorization withdrawal immediately purges creation state',
      (WidgetTester tester) async {
        bool blocked = false;
        HobbiesClub? createdClubFixture = HobbiesClub.samplePreviewMyClubs.first;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return MaterialApp(
                theme: HobbiesTheme.lightTheme,
                home: Scaffold(
                  body: Column(
                    children: <Widget>[
                      TextButton(
                        key: const Key('revoke_create_auth_btn'),
                        onPressed: () => setState(() {
                          blocked = true;
                          createdClubFixture = null;
                        }),
                        child: const Text('Revoke'),
                      ),
                      Expanded(
                        child: HobbiesClubCreateScreen(
                          state: HobbiesClubCreateState.success,
                          createdClub: createdClubFixture,
                          isAccessBlocked: blocked,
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

        await tester.tap(find.byKey(const Key('revoke_create_auth_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Island Acoustic Guitar Circle'), findsNothing);
        expect(
          find.byKey(const Key('hobbies_club_create_access_denied')),
          findsOneWidget,
        );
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
              child: HobbiesClubCreateScreen(
                key: ValueKey('create_${size.width}_${size.height}'),
                creationQuota:
                    HobbiesClubCreationQuota.sampleAvailableFreeQuota,
                onSubmit: (_) {},
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('hobbies_club_create_action_bar')),
            findsOneWidget,
          );
        },
      );
    }
  });
}
