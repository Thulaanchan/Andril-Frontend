import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/widgets/andril_hobbies_scaffold.dart';
import '../../domain/entities/hobbies_flight_point_transaction.dart';

/// Presentation states for Flight Points screens (HOB-04).
enum HobbiesFlightPointsState {
  ready,
  loading,
  empty,
  unavailable,
  error,
  accessDenied,
}

/// Flight Points Master Overview Screen (HOB-04 / H96).
///
/// Economy & Security Invariants:
/// - Server-authoritative balances only; renders fail-closed unavailable state
///   when [summary] is null or [state] is [HobbiesFlightPointsState.unavailable].
/// - Flight Points remain strictly segregated from Hobbies XP and purchased Coins.
/// - Displays approved rules: +5 FP first approved photo, +10 FP First Explorer
///   bonus (+15 FP total), 0 FP for pending, rejected, or repeated contributions.
class HobbiesFlightPointsOverviewScreen extends StatelessWidget {
  final HobbiesFlightPointsSummary? summary;
  final List<HobbiesFlightPointTransaction>? recentTransactions;
  final HobbiesFlightPointsState state;
  final String? errorMessage;
  final VoidCallback? onExploreMapTap;
  final VoidCallback? onViewHistoryTap;
  final VoidCallback? onRetry;

  const HobbiesFlightPointsOverviewScreen({
    super.key,
    this.summary,
    this.recentTransactions,
    this.state = HobbiesFlightPointsState.unavailable,
    this.errorMessage,
    this.onExploreMapTap,
    this.onViewHistoryTap,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Flight Points',
      showWave: true,
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (state) {
      case HobbiesFlightPointsState.loading:
        return const Center(
          key: Key('hobbies_fp_loading_state'),
          child: CircularProgressIndicator(color: HobbiesColors.primary),
        );
      case HobbiesFlightPointsState.accessDenied:
        return const Center(
          key: Key('hobbies_fp_access_denied_state'),
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'Access to Flight Points requires an active Hobbies profile.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      case HobbiesFlightPointsState.error:
        return Center(
          key: const Key('hobbies_fp_error_state'),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(errorMessage ?? 'Unable to load Flight Points ledger.'),
                if (onRetry != null) ...<Widget>[
                  const SizedBox(height: 12.0),
                  ElevatedButton(
                    key: const Key('hobbies_fp_retry_btn'),
                    onPressed: onRetry,
                    child: const Text('Retry'),
                  ),
                ],
              ],
            ),
          ),
        );
      case HobbiesFlightPointsState.unavailable:
        return _buildUnavailableState();
      case HobbiesFlightPointsState.empty:
      case HobbiesFlightPointsState.ready:
        if (summary == null) {
          return _buildUnavailableState();
        }
        final HobbiesFlightPointsSummary s = summary!;
        final List<HobbiesFlightPointTransaction> txs =
            recentTransactions ?? const <HobbiesFlightPointTransaction>[];
        final DateFormat fmt = DateFormat('MMM d, yyyy');

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Balance Hero Card
              Container(
                key: const Key('hobbies_fp_balance_hero_card'),
                width: double.infinity,
                padding: const EdgeInsets.all(20.0),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F2530),
                  borderRadius: BorderRadius.circular(20.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Row(
                      children: <Widget>[
                        Icon(
                          Icons.flight_takeoff_rounded,
                          color: Color(0xFFFBBF24),
                          size: 22.0,
                        ),
                        SizedBox(width: 8.0),
                        Expanded(
                          child: Text(
                            'FLIGHT POINTS BALANCE',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8.0),
                    Text(
                      '${s.currentBalance} FP',
                      key: const Key('hobbies_fp_balance_value'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32.0,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10.0),
                    Wrap(
                      spacing: 12.0,
                      runSpacing: 6.0,
                      children: <Widget>[
                        Text(
                          'Lifetime: ${s.lifetimeEarned} FP',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          'Approved Places: ${s.approvedPlacesCount}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                        if (s.pendingContributionsCount > 0)
                          Text(
                            'Pending Review: ${s.pendingContributionsCount} (0 FP until approved)',
                            style: const TextStyle(
                              color: Color(0xFFFDE68A),
                              fontSize: 12.5,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14.0),

              // Approved Rules Card
              _FlightPointsRulesCard(),
              const SizedBox(height: 16.0),

              // Actions Row (responsive stacking on compact / large-text viewports)
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double scale =
                      MediaQuery.textScalerOf(context).scale(1.0);
                  final bool stackVertically = constraints.maxWidth < 340.0 ||
                      (constraints.maxWidth < 400.0 && scale > 1.1);
                  final Widget exploreBtn = OutlinedButton.icon(
                    key: const Key('hobbies_fp_explore_map_btn'),
                    onPressed: onExploreMapTap,
                    icon: const Icon(Icons.map_outlined, size: 18.0),
                    label: const Text('Discover Places'),
                  );
                  final Widget historyBtn = ElevatedButton.icon(
                    key: const Key('hobbies_fp_history_btn'),
                    onPressed: onViewHistoryTap,
                    icon: const Icon(Icons.receipt_long_rounded, size: 18.0),
                    label: const Text('Ledger History'),
                  );
                  if (stackVertically) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        exploreBtn,
                        const SizedBox(height: 10.0),
                        historyBtn,
                      ],
                    );
                  }
                  return Row(
                    children: <Widget>[
                      Expanded(child: exploreBtn),
                      const SizedBox(width: 10.0),
                      Expanded(child: historyBtn),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20.0),

              const Text(
                'Recent Ledger Activity',
                style: TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w800,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 10.0),
              if (txs.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'No Flight Points transactions recorded yet.',
                      style: TextStyle(color: HobbiesTheme.textSecondary),
                    ),
                  ),
                )
              else
                ...txs.map(
                  (HobbiesFlightPointTransaction tx) => Card(
                    margin: const EdgeInsets.only(bottom: 8.0),
                    child: ListTile(
                      title: Text(
                        tx.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${fmt.format(tx.timestamp.toLocal())} • ${tx.description}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        tx.isCredit
                            ? '+${tx.pointsDelta} FP'
                            : '${tx.pointsDelta} FP',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: tx.isReversal
                              ? HobbiesTheme.errorColor
                              : (tx.isCredit
                                  ? const Color(0xFF064E3B)
                                  : HobbiesTheme.textSecondary),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
    }
  }

  Widget _buildUnavailableState() {
    return Center(
      key: const Key('hobbies_fp_unavailable_state'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.flight_takeoff_rounded,
              size: 52.0,
              color: HobbiesTheme.textSecondary,
            ),
            const SizedBox(height: 14.0),
            const Text(
              'Flight Points Ledger Unavailable',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.w800,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 8.0),
            const Text(
              'Server-authoritative Flight Points balance and reward history await backend integration. '
              'Flight Points remain separate from Hobbies XP and purchased Coins.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.0,
                color: HobbiesTheme.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16.0),
            _FlightPointsRulesCard(),
          ],
        ),
      ),
    );
  }
}

class _FlightPointsRulesCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('hobbies_fp_rules_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Flight Points Reward Policy',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF064E3B),
            ),
          ),
          SizedBox(height: 6.0),
          Text(
            '• First eligible approved contribution at a place: +5 Flight Points\n'
            '• First Explorer additional reward: +10 Flight Points (+15 FP combined)\n'
            '• Pending, rejected, or repeated contributions: 0 additional rewards\n'
            '• Balances are server-authoritative and subject to fraud reversal.',
            style: TextStyle(
              fontSize: 12.0,
              color: HobbiesTheme.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
