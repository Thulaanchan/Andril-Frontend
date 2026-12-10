import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/widgets/andril_hobbies_scaffold.dart';
import '../../domain/entities/hobbies_flight_point_transaction.dart';
import 'hobbies_flight_points_overview_screen.dart';

/// Flight Points Transaction History Ledger Screen (HOB-04 / H36).
class HobbiesFlightPointsHistoryScreen extends StatefulWidget {
  final List<HobbiesFlightPointTransaction>? transactions;
  final HobbiesFlightPointsState state;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final VoidCallback? onLoadMore;
  final bool isLoadingMore;
  final VoidCallback? onRefresh;

  const HobbiesFlightPointsHistoryScreen({
    super.key,
    this.transactions,
    this.state = HobbiesFlightPointsState.unavailable,
    this.errorMessage,
    this.onRetry,
    this.onLoadMore,
    this.isLoadingMore = false,
    this.onRefresh,
  });

  @override
  State<HobbiesFlightPointsHistoryScreen> createState() =>
      _HobbiesFlightPointsHistoryScreenState();
}

class _HobbiesFlightPointsHistoryScreenState
    extends State<HobbiesFlightPointsHistoryScreen> {
  HobbiesFlightPointTransactionType? _filterType;

  List<HobbiesFlightPointTransaction> get _filteredTransactions {
    final List<HobbiesFlightPointTransaction> all =
        widget.transactions ?? const <HobbiesFlightPointTransaction>[];
    if (_filterType == null) return all;
    return all.where((tx) => tx.type == _filterType).toList(growable: false);
  }

  void _showTransactionDialog(HobbiesFlightPointTransaction tx) {
    final DateFormat fmt = DateFormat('MMM d, yyyy • h:mm a');
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18.0),
        ),
        title: const Text(
          'Ledger Entry Details',
          style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Reference: ${tx.referenceId}'),
            const SizedBox(height: 6.0),
            Text('Title: ${tx.title}'),
            const SizedBox(height: 6.0),
            Text(
              'Impact: ${tx.isCredit ? '+${tx.pointsDelta}' : '${tx.pointsDelta}'} FP',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6.0),
            Text('Recorded: ${fmt.format(tx.timestamp.toLocal())}'),
            const SizedBox(height: 8.0),
            Text(
              tx.description,
              style: const TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Points Ledger',
      actions: widget.onRefresh == null
          ? null
          : [
              IconButton(
                tooltip: 'Refresh Flight Points history',
                onPressed: widget.onRefresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
      showWave: true,
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (widget.state) {
      case HobbiesFlightPointsState.loading:
        return const Center(
          child: CircularProgressIndicator(color: HobbiesColors.primary),
        );
      case HobbiesFlightPointsState.accessDenied:
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'Access to Flight Points ledger requires an active Hobbies profile.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      case HobbiesFlightPointsState.error:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(widget.errorMessage ?? 'Unable to load ledger history.'),
              if (widget.onRetry != null) ...<Widget>[
                const SizedBox(height: 12.0),
                ElevatedButton(
                  onPressed: widget.onRetry,
                  child: const Text('Retry'),
                ),
              ],
            ],
          ),
        );
      case HobbiesFlightPointsState.unavailable:
        return const Center(
          key: Key('hobbies_fp_history_unavailable'),
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'Flight Points history is unavailable right now.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      case HobbiesFlightPointsState.empty:
      case HobbiesFlightPointsState.ready:
        if (widget.state == HobbiesFlightPointsState.ready &&
            widget.transactions == null) {
          return const Center(
            key: Key('hobbies_fp_history_unavailable'),
            child: Text('Flight Points history is unavailable right now.'),
          );
        }

        final List<HobbiesFlightPointTransaction> list = _filteredTransactions;
        final DateFormat fmt = DateFormat('MMM d, yyyy');

        return Column(
          children: <Widget>[
            SizedBox(
              height: 52.0,
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 6.0,
                ),
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  _filterChip('All', null),
                  const SizedBox(width: 8.0),
                  _filterChip(
                    'Contributions',
                    HobbiesFlightPointTransactionType.approvedContribution,
                  ),
                  const SizedBox(width: 8.0),
                  _filterChip(
                    'First Explorer',
                    HobbiesFlightPointTransactionType.firstExplorerBonus,
                  ),
                  const SizedBox(width: 8.0),
                  _filterChip(
                    'Reversals',
                    HobbiesFlightPointTransactionType.fraudReversal,
                  ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? const Center(
                      key: Key('hobbies_fp_history_empty'),
                      child: Text(
                        'No transactions match the selected filter.',
                        style: TextStyle(color: HobbiesTheme.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16.0),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8.0),
                      itemBuilder: (BuildContext context, int index) {
                        final HobbiesFlightPointTransaction tx = list[index];
                        return Card(
                          child: ListTile(
                            key: Key('hobbies_fp_tx_${tx.id}'),
                            title: Text(
                              tx.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${fmt.format(tx.timestamp.toLocal())} • ${tx.referenceId}',
                            ),
                            trailing: Text(
                              tx.isCredit
                                  ? '+${tx.pointsDelta} FP'
                                  : '${tx.pointsDelta} FP',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: tx.isReversal
                                    ? HobbiesTheme.errorColor
                                    : const Color(0xFF064E3B),
                              ),
                            ),
                            onTap: () => _showTransactionDialog(tx),
                          ),
                        );
                      },
                    ),
            ),
            if (widget.errorMessage != null && widget.onRetry != null)
              SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.errorMessage!, textAlign: TextAlign.center),
                    TextButton(
                      onPressed: widget.onRetry,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            if (widget.isLoadingMore)
              const SafeArea(
                top: false,
                child: LinearProgressIndicator(
                  semanticsLabel: 'Loading more Flight Points',
                ),
              )
            else if (widget.onLoadMore != null)
              SafeArea(
                top: false,
                child: TextButton(
                  onPressed: widget.onLoadMore,
                  child: const Text('Load more'),
                ),
              ),
          ],
        );
    }
  }

  Widget _filterChip(String label, HobbiesFlightPointTransactionType? type) {
    final bool selected = _filterType == type;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filterType = type),
      selectedColor: const Color(0xFF064E3B),
      labelStyle: TextStyle(
        fontSize: 12.0,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? Colors.white : HobbiesTheme.textDark,
      ),
    );
  }
}
