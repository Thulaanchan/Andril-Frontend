import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:flutter/material.dart';

import '../../../andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import '../../domain/entities/hobbies_flight_point_transaction.dart';
import '../screens/hobbies_flight_points_overview_screen.dart';
import '../screens/hobbies_flight_points_history_screen.dart';

/// Route-owned wrapper connecting [HobbiesFlightPointsOverviewScreen] to
/// [HttpHobbiesMapFlightPointsRepository].
class HobbiesFlightPointsRouteEntry extends StatefulWidget {
  const HobbiesFlightPointsRouteEntry({
    super.key,
    required this.repositoryBuilder,
    required this.onExploreMapTap,
    required this.onViewHistoryTap,
  });

  final HttpHobbiesMapFlightPointsRepository Function()? repositoryBuilder;
  final VoidCallback onExploreMapTap;
  final VoidCallback onViewHistoryTap;

  @override
  State<HobbiesFlightPointsRouteEntry> createState() =>
      _HobbiesFlightPointsRouteEntryState();
}

/// Fetches the owner ledger for the existing history route without local awards.
class HobbiesFlightPointsHistoryRouteEntry extends StatefulWidget {
  const HobbiesFlightPointsHistoryRouteEntry({
    super.key,
    required this.repositoryBuilder,
  });
  final HttpHobbiesMapFlightPointsRepository Function() repositoryBuilder;

  @override
  State<HobbiesFlightPointsHistoryRouteEntry> createState() => _HistoryState();
}

class _HistoryState extends State<HobbiesFlightPointsHistoryRouteEntry> {
  late Future<List<HobbiesFlightPointTransaction>> _request;
  final List<HobbiesFlightPointTransaction> _rows = [];
  int _offset = 0;
  bool _hasMore = true;

  Future<List<HobbiesFlightPointTransaction>> _nextPage() async {
    final page = await widget.repositoryBuilder().getFlightPointsHistory(
      offset: _offset,
      limit: 20,
    );
    _offset += page.length;
    _hasMore = page.length == 20;
    final ids = _rows.map((row) => row.id).toSet();
    _rows.addAll(page.where((row) => ids.add(row.id)));
    return List.unmodifiable(_rows);
  }

  @override
  void initState() {
    super.initState();
    _request = _nextPage();
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<HobbiesFlightPointTransaction>>(
        future: _request,
        builder: (context, snapshot) {
          final failure = snapshot.error;
          final denied =
              failure is HandoffFailure &&
              const {
                HandoffIssue.forbidden,
                HandoffIssue.reauthenticationRequired,
                HandoffIssue.verificationRequired,
                HandoffIssue.sessionChanged,
              }.contains(failure.issue);
          final loading = snapshot.connectionState != ConnectionState.done;
          return HobbiesFlightPointsHistoryScreen(
            transactions: loading || snapshot.hasError ? null : snapshot.data,
            state: loading
                ? HobbiesFlightPointsState.loading
                : denied
                ? HobbiesFlightPointsState.accessDenied
                : snapshot.hasError
                ? HobbiesFlightPointsState.error
                : (snapshot.data?.isEmpty ?? true)
                ? HobbiesFlightPointsState.empty
                : HobbiesFlightPointsState.ready,
            errorMessage: snapshot.hasError
                ? 'Unable to load Flight Points history.'
                : null,
            onLoadMore: loading || denied || snapshot.hasError || !_hasMore
                ? null
                : () => setState(() {
                    _request = _nextPage();
                  }),
            onRetry: loading || denied
                ? null
                : () => setState(() {
                    _rows.clear();
                    _offset = 0;
                    _hasMore = true;
                    _request = _nextPage();
                  }),
          );
        },
      );
}

class _HobbiesFlightPointsRouteEntryState
    extends State<HobbiesFlightPointsRouteEntry> {
  HobbiesFlightPointsState _state = HobbiesFlightPointsState.loading;
  HobbiesFlightPointsSummary? _summary;
  List<HobbiesFlightPointTransaction>? _recent;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _state = HobbiesFlightPointsState.loading;
      _errorMessage = null;
    });
    final builder = widget.repositoryBuilder;
    if (builder == null) {
      setState(() => _state = HobbiesFlightPointsState.unavailable);
      return;
    }
    try {
      final repo = builder();
      final results = await Future.wait<Object>([
        repo.getFlightPointsSummary(),
        repo.getFlightPointsHistory(limit: 5),
      ]);
      if (!mounted) return;
      final summary = results[0] as HobbiesFlightPointsSummary;
      final history = results[1] as List<HobbiesFlightPointTransaction>;
      setState(() {
        _summary = summary;
        _recent = history;
        _state = HobbiesFlightPointsState.ready;
      });
    } on HandoffFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _state = failure.issue == HandoffIssue.forbidden
            ? HobbiesFlightPointsState.accessDenied
            : HobbiesFlightPointsState.error;
        _errorMessage = failure.issue == HandoffIssue.forbidden
            ? 'Access denied for Flight Points.'
            : 'Unable to load Flight Points.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _state = HobbiesFlightPointsState.error;
        _errorMessage = 'Unable to load Flight Points.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return HobbiesFlightPointsOverviewScreen(
      summary: _summary,
      recentTransactions: _recent,
      state: _state,
      errorMessage: _errorMessage,
      onExploreMapTap: widget.onExploreMapTap,
      onViewHistoryTap: widget.onViewHistoryTap,
      onRetry: _load,
    );
  }
}
