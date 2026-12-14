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
  final VoidCallback? onRefresh;

  const HobbiesFlightPointsOverviewScreen({
    super.key,
    this.summary,
    this.recentTransactions,
    this.state = HobbiesFlightPointsState.unavailable,
    this.errorMessage,
    this.onExploreMapTap,
    this.onViewHistoryTap,
    this.onRetry,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Flight Points',
      actions: onRefresh == null
          ? null
          : [
              IconButton(
                tooltip: 'Refresh Flight Points',
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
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
        if (summary == null || !summary!.isAuthoritative) {
          return _buildUnavailableState();
        }
        final HobbiesFlightPointsSummary s = summary!;
        final List<HobbiesFlightPointTransaction> txs =
            recentTransactions ?? const <HobbiesFlightPointTransaction>[];
        final DateFormat fmt = DateFormat('MMM d, yyyy');

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Your Flight Points',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: HobbiesColors.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                key: const Key('hobbies_fp_balance_hero_card'),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 27,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF075D43), Color(0xFF087F4B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    const Icon(
                      Icons.workspace_premium_outlined,
                      color: Colors.white,
                      size: 30,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Flight Points balance',
                      style: TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${s.currentBalance} FP',
                      key: const Key('hobbies_fp_balance_value'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 48.0,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Separate from XP and Coins',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                    const SizedBox(height: 20.0),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12.0,
                      runSpacing: 6.0,
                      children: <Widget>[
                        if (s.lifetimeEarned != null)
                          Text(
                            'Lifetime: ${s.lifetimeEarned} FP',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                            ),
                          ),
                        if (s.approvedPlacesCount != null)
                          Text(
                            'Approved Places: ${s.approvedPlacesCount}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                            ),
                          ),
                        if ((s.pendingContributionsCount ?? 0) > 0)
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
              const SizedBox(height: 22.0),
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Reward history',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('hobbies_fp_history_btn'),
                    onPressed: onViewHistoryTap,
                    child: const Text('View all'),
                  ),
                ],
              ),
              const SizedBox(height: 10.0),
              if (recentTransactions == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text(
                      'Recent Flight Points activity is unavailable right now.',
                    ),
                  ),
                )
              else if (txs.isEmpty)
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
                ...txs
                    .take(3)
                    .map(
                      (HobbiesFlightPointTransaction tx) => Card(
                        margin: const EdgeInsets.only(bottom: 8.0),
                        child: ListTile(
                          leading: Icon(
                            tx.isReversal
                                ? Icons.undo_rounded
                                : Icons.verified_outlined,
                            color: tx.isReversal
                                ? HobbiesTheme.errorColor
                                : HobbiesColors.primary,
                          ),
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
                          onTap: onViewHistoryTap,
                        ),
                      ),
                    ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('hobbies_fp_explore_map_btn'),
                  onPressed: onExploreMapTap,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Discover places to contribute'),
                ),
              ),
              const SizedBox(height: 18),
              _FlightPointsRulesCard(),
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
              'Your Flight Points balance and reward history are unavailable right now. '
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
            '• Your balance may change if a contribution is later reviewed.',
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
