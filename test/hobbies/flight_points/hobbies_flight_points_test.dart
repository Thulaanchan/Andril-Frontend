import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/flight_points/domain/entities/hobbies_flight_point_transaction.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_history_screen.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_overview_screen.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/widgets/hobbies_flight_points_reward_modal.dart';

void main() {
  group('Flight Points screens (HOB-04)', () {
    testWidgets('Overview fails closed when summary unavailable', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesFlightPointsOverviewScreen(
            state: HobbiesFlightPointsState.unavailable,
          ),
        ),
      );
      expect(find.byType(HobbiesFlightPointsOverviewScreen), findsOneWidget);
      expect(find.text('Flight Points Ledger Unavailable'), findsOneWidget);
      expect(
          find.byKey(const Key('hobbies_fp_balance_hero_card')), findsNothing);
    });

    testWidgets(
      'Overview and History render server-authoritative ledger and +5/+10 rules',
      (tester) async {
        const summary = HobbiesFlightPointsSummary(
          currentBalance: 15,
          lifetimeEarned: 15,
          approvedPlacesCount: 1,
          pendingContributionsCount: 1,
        );
        final txs = <HobbiesFlightPointTransaction>[
          HobbiesFlightPointTransaction(
            id: 'tx_1',
            type: HobbiesFlightPointTransactionType.firstExplorerBonus,
            pointsDelta: 15,
            title: 'First Explorer Bonus + Approved Photo',
            description:
                'Server-verified approval for Emerald Lookout (+5 + +10).',
            timestamp: DateTime(2026, 12, 1),
            referenceId: 'sub_1',
            attractionName: 'Emerald Lookout',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesFlightPointsOverviewScreen(
              state: HobbiesFlightPointsState.ready,
              summary: summary,
              recentTransactions: txs,
            ),
          ),
        );
        expect(find.textContaining('15'), findsWidgets);
        expect(find.textContaining('+5'), findsWidgets);
        expect(find.textContaining('+10'), findsWidgets);

        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesFlightPointsHistoryScreen(
              state: HobbiesFlightPointsState.ready,
              transactions: txs,
            ),
          ),
        );
        expect(
          find.text('First Explorer Bonus + Approved Photo'),
          findsOneWidget,
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: HobbiesFlightPointsRewardModal(
                attractionName: 'Emerald Lookout',
                pointsAwarded: 15,
                isFirstExplorer: true,
              ),
            ),
          ),
        );
        expect(find.textContaining('15'), findsWidgets);
      },
    );
  });
}
