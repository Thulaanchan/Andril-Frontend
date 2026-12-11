import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:flutter/material.dart';

import '../../../andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import '../../domain/entities/hobbies_flight_point_transaction.dart';
import '../screens/hobbies_flight_points_overview_screen.dart';
import '../screens/hobbies_flight_points_history_screen.dart';

bool _isFlightPointsAccessDenied(Object? failure) =>
    failure is HandoffFailure &&
    const {
      HandoffIssue.forbidden,
      HandoffIssue.reauthenticationRequired,
      HandoffIssue.verificationRequired,
      HandoffIssue.sessionChanged,
    }.contains(failure.issue);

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
  final List<HobbiesFlightPointTransaction> _rows = [];
  static const _pageSize = 20;
  int _offset = 0;
  bool _hasMore = true;
  bool _loading = false;
  Object? _failure;
  bool _retryRefresh = false;

  @override
  void initState() {
    super.initState();
    _loadPage();
  }

  Future<void> _loadPage({bool refresh = false}) async {
    if (_loading) return;
    final pageOffset = refresh ? 0 : _offset;
    setState(() {
      _loading = true;
      _failure = null;
    });
    try {
      final page = await widget.repositoryBuilder().getFlightPointsHistory(
        offset: pageOffset,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        if (refresh) _rows.clear();
        _offset = pageOffset + page.length;
        _hasMore = page.length == _pageSize;
        final ids = _rows.map((row) => row.id).toSet();
        _rows.addAll(page.where((row) => ids.add(row.id)));
        _loading = false;
      });
    } catch (failure) {
      if (!mounted) return;
      setState(() {
        _failure = failure;
        _retryRefresh = refresh;
        _loading = false;
        if (_isFlightPointsAccessDenied(failure)) _rows.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final denied = _isFlightPointsAccessDenied(_failure);
    final failed = _failure != null;
    return HobbiesFlightPointsHistoryScreen(
      transactions: denied ? null : List.unmodifiable(_rows),
      state: _loading && _rows.isEmpty
          ? HobbiesFlightPointsState.loading
          : denied
          ? HobbiesFlightPointsState.accessDenied
          : failed && _rows.isEmpty
          ? HobbiesFlightPointsState.error
          : _rows.isEmpty
          ? HobbiesFlightPointsState.empty
          : HobbiesFlightPointsState.ready,
      errorMessage: !failed || denied
          ? null
          : _rows.isEmpty
          ? 'Unable to load Flight Points history.'
          : 'Unable to load more Flight Points history.',
      onLoadMore: _loading || failed || !_hasMore ? null : _loadPage,
      isLoadingMore: _loading && _rows.isNotEmpty,
      onRetry: failed && !denied
          ? () => _loadPage(refresh: _retryRefresh)
          : null,
      onRefresh: _loading || denied ? null : () => _loadPage(refresh: true),
    );
  }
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
      _summary = null;
      _recent = null;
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
    } catch (failure) {
      if (!mounted) return;
      final denied = _isFlightPointsAccessDenied(failure);
      setState(() {
        _state = denied
            ? HobbiesFlightPointsState.accessDenied
            : HobbiesFlightPointsState.error;
        _errorMessage = denied ? null : 'Unable to load Flight Points.';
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
      onRefresh: _state == HobbiesFlightPointsState.ready ? _load : null,
    );
  }
}
