import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:flutter/material.dart';

import '../../../andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import '../../domain/entities/hobbies_flight_point_transaction.dart';
import '../screens/hobbies_flight_points_overview_screen.dart';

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
