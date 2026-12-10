import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/activation/presentation/screens/hobbies_module_inactive_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_discussion_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_reports_screen.dart';
import 'package:andril_mobile/features/hobbies/diary/domain/entities/hobbies_diary_entry.dart';
import 'package:andril_mobile/features/hobbies/diary/presentation/screens/hobbies_diary_screen.dart';
import 'package:andril_mobile/features/hobbies/notifications/domain/entities/hobbies_notification.dart';
import 'package:andril_mobile/features/hobbies/notifications/presentation/screens/hobbies_notifications_screen.dart';
import 'package:andril_mobile/features/hobbies/safety/presentation/screens/hobbies_safety_screen.dart';
import 'package:andril_mobile/features/hobbies/shared_integrations/presentation/screens/hobbies_shared_integrations_screen.dart';
import 'package:andril_mobile/features/hobbies/shared_integrations/presentation/widgets/hobbies_ai_assistant_sheet.dart';
import 'package:andril_mobile/features/hobbies/xp/presentation/screens/hobbies_xp_history_screen.dart';
import 'package:andril_mobile/features/hobbies/xp/presentation/screens/hobbies_xp_overview_screen.dart';
import 'package:andril_mobile/features/hobbies/xp/domain/entities/hobbies_xp_models.dart';

void main() {
  group('Hobbies XP & Diary', () {
    testWidgets('XP overview and history fail closed when unavailable', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesXpOverviewScreen(
            screenState: HobbiesXpScreenState.unavailable,
          ),
        ),
      );
      expect(find.text('Hobbies XP Unavailable'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(home: HobbiesXpHistoryScreen(isAvailable: false)),
      );
      expect(find.text('Progress rules pending'), findsOneWidget);
    });

    testWidgets('XP overview rejects missing and foreign-module profiles', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesXpOverviewScreen(
            screenState: HobbiesXpScreenState.ready,
          ),
        ),
      );
      expect(find.text('Hobbies XP Unavailable'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesXpOverviewScreen(
            screenState: HobbiesXpScreenState.ready,
            profile: HobbiesXpProfile(
              currentXp: 80,
              currentLevel: 2,
              levelTitle: 'Other module',
              currentLevelBaseXp: 50,
              nextLevelXp: 100,
              moduleScope: 'learning',
            ),
          ),
        ),
      );
      expect(find.text('Hobbies XP Unavailable'), findsOneWidget);
      expect(find.text('80 XP'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('XP history displays deductions without a leading plus', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesXpHistoryScreen(
            isAvailable: true,
            transactions: [
              HobbiesXpTransaction(
                id: 'review-deduction',
                xpDelta: -5,
                description: 'Adjustment',
                recordedAt: DateTime(2026, 12, 1),
              ),
            ],
          ),
        ),
      );
      expect(find.text('-5 XP'), findsOneWidget);
      expect(find.text('+-5 XP'), findsNothing);
    });

    test('Diary policy enforces 1 entry per dateKey and hobbies scope', () {
      expect(
        () => HobbiesDiaryPolicy.indexByDate(<HobbiesDiaryEntry>[
          HobbiesDiaryEntry(
            id: '1',
            dateKey: '2026-12-01',
            title: 'A',
            content: 'First',
            updatedAt: DateTime(2026, 12, 1),
          ),
          HobbiesDiaryEntry(
            id: '2',
            dateKey: '2026-12-01',
            title: 'B',
            content: 'Duplicate',
            updatedAt: DateTime(2026, 12, 1),
          ),
        ]),
        throwsStateError,
      );
    });

    testWidgets('Diary renders private unavailable state cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesDiaryScreen(
            screenState: HobbiesDiaryScreenState.unavailable,
          ),
        ),
      );
      expect(
        find.byKey(const Key('hobbies_diary_unavailable_banner')),
        findsOneWidget,
      );
    });
  });

  group('Notifications, Safety, AI Box & Club Moderation Fail-Closed', () {
    testWidgets('Notifications filters categories cleanly', (tester) async {
      final items = <HobbiesNotificationItem>[
        HobbiesNotificationItem(
          id: 'n1',
          title: 'Club Invite',
          message: 'Join Ceramics Circle',
          category: HobbiesNotificationCategory.clubs,
          timestamp: DateTime(2026, 12, 1),
        ),
        HobbiesNotificationItem(
          id: 'n2',
          title: 'First Explorer',
          message: '+15 FP awarded by moderation',
          category: HobbiesNotificationCategory.rewards,
          timestamp: DateTime(2026, 12, 1),
        ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesNotificationsScreen(
            screenState: HobbiesNotificationsScreenState.ready,
            notifications: items,
          ),
        ),
      );
      expect(find.text('Club Invite'), findsOneWidget);
      await tester.tap(find.text('Rewards'));
      await tester.pumpAndSettle();
      expect(find.text('Club Invite'), findsNothing);
      expect(find.text('First Explorer'), findsOneWidget);
    });

    testWidgets(
      'Safety screen & AI Assistant (500 char limit, zero MoodTone)',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: HobbiesSafetyScreen()));
        expect(
          find.byKey(const Key('hobbies_safety_unavailable_banner')),
          findsOneWidget,
        );

        expect(HobbiesAiAssistantSheet.maxPromptCharacters, 500);
        await tester.pumpWidget(
          const MaterialApp(home: HobbiesSharedIntegrationsScreen()),
        );
        await tester.tap(find.byKey(const Key('hobbies_integrations_open_ai')));
        await tester.pumpAndSettle();
        expect(find.text('Hobbies AI Assistant'), findsOneWidget);
        expect(find.textContaining('500 char max'), findsOneWidget);
        expect(find.textContaining('MoodTone'), findsNothing);
      },
    );

    testWidgets('failed safety report retains the draft', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesSafetyScreen(
            screenState: HobbiesSafetyScreenState.ready,
            onSubmitReport: (_) async => false,
          ),
        ),
      );
      await tester.enterText(
        find.byKey(const Key('hobbies_safety_target_field')),
        'member_1',
      );
      await tester.enterText(
        find.byKey(const Key('hobbies_safety_details_field')),
        'Incident',
      );
      await tester.ensureVisible(
        find.byKey(const Key('hobbies_safety_submit_report')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hobbies_safety_submit_report')));
      await tester.pumpAndSettle();
      expect(
        find.text('Report could not be submitted. Please try again later.'),
        findsOneWidget,
      );
      expect(find.text('member_1'), findsOneWidget);
      expect(find.text('Incident'), findsOneWidget);
      expect(
        find.textContaining('Report submitted to moderation queue'),
        findsNothing,
      );
    });

    testWidgets(
      'Inactive module and unauthorized Club Discussion/Reports fail closed',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: HobbiesModuleInactiveScreen()),
        );
        expect(find.text('Reactivation Unavailable'), findsOneWidget);

        await tester.pumpWidget(
          const MaterialApp(
            home: HobbiesClubDiscussionScreen(
              clubId: 'club_1',
              isMemberAuthorized: false,
            ),
          ),
        );
        expect(find.text('Members-Only Discussions'), findsOneWidget);

        await tester.pumpWidget(
          const MaterialApp(
            home: HobbiesClubReportsScreen(
              clubId: 'club_1',
              isModeratorAuthorized: false,
            ),
          ),
        );
        expect(find.text('Moderator Authority Required'), findsOneWidget);
      },
    );
  });
}
