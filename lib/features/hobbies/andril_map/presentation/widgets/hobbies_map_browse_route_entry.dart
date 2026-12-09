import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:flutter/material.dart';

import '../../data/mapbox/hobbies_mapbox_config.dart';
import '../../data/repositories/http_hobbies_map_flight_points_repository.dart';
import '../../domain/entities/hobbies_map_attraction.dart';
import '../screens/hobbies_map_browse_screen.dart';

/// Route-owned wrapper connecting [HobbiesMapBrowseScreen] to
/// [HttpHobbiesMapFlightPointsRepository.discoverAttractions].
class HobbiesMapBrowseRouteEntry extends StatefulWidget {
  const HobbiesMapBrowseRouteEntry({
    super.key,
    required this.repositoryBuilder,
    this.mapboxConfig = const HobbiesMapboxConfig(),
    required this.onAttractionTap,
    required this.onSubmissionsTap,
    required this.onBackTap,
  });

  final HttpHobbiesMapFlightPointsRepository Function()? repositoryBuilder;
  final HobbiesMapboxConfig mapboxConfig;
  final ValueChanged<HobbiesMapAttraction> onAttractionTap;
  final VoidCallback onSubmissionsTap;
  final VoidCallback onBackTap;

  @override
  State<HobbiesMapBrowseRouteEntry> createState() =>
      _HobbiesMapBrowseRouteEntryState();
}

class _HobbiesMapBrowseRouteEntryState
    extends State<HobbiesMapBrowseRouteEntry> {
  HobbiesMapBrowseState _state = HobbiesMapBrowseState.loading;
  List<HobbiesMapAttraction>? _attractions;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _state = HobbiesMapBrowseState.loading;
      _errorMessage = null;
    });
    final builder = widget.repositoryBuilder;
    if (builder == null) {
      setState(() => _state = HobbiesMapBrowseState.unavailable);
      return;
    }
    try {
      final list = await builder().discoverAttractions();
      if (!mounted) return;
      setState(() {
        _attractions = list;
        _state = list.isEmpty
            ? HobbiesMapBrowseState.empty
            : HobbiesMapBrowseState.ready;
      });
    } on HandoffFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _state = failure.issue == HandoffIssue.forbidden
            ? HobbiesMapBrowseState.accessDenied
            : HobbiesMapBrowseState.error;
        _errorMessage = failure.issue == HandoffIssue.forbidden
            ? 'Access denied for Andril Map.'
            : 'Unable to load map attractions.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _state = HobbiesMapBrowseState.error;
        _errorMessage = 'Unable to load map attractions.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return HobbiesMapBrowseScreen(
      initialAttractions: _attractions,
      state: _state,
      errorMessage: _errorMessage,
      mapboxConfig: widget.mapboxConfig,
      onAttractionTap: widget.onAttractionTap,
      onSubmissionsTap: widget.onSubmissionsTap,
      onRetry: _load,
      onBackTap: widget.onBackTap,
    );
  }
}
