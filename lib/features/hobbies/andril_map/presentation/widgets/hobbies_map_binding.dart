import 'package:flutter/material.dart';

import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../data/mapbox/hobbies_mapbox_config.dart';
import '../../domain/entities/hobbies_map_attraction.dart';
import '../screens/hobbies_map_browse_screen.dart';

/// Route-owned asynchronous read state. Authorization failures clear content;
/// retry never turns a missing service or invalid response into an empty result.
class HobbiesMapBinding extends StatefulWidget {
  const HobbiesMapBinding({
    super.key,
    required this.loadAttractions,
    this.onAttractionTap,
    this.onSubmissionsTap,
    this.onBackTap,
  });
  final Future<List<HobbiesMapAttraction>> Function() loadAttractions;
  final ValueChanged<HobbiesMapAttraction>? onAttractionTap;
  final VoidCallback? onSubmissionsTap;
  final VoidCallback? onBackTap;
  @override
  State<HobbiesMapBinding> createState() => _HobbiesMapBindingState();
}

class _HobbiesMapBindingState extends State<HobbiesMapBinding> {
  HobbiesMapBrowseState _state = HobbiesMapBrowseState.loading;
  List<HobbiesMapAttraction>? _places;
  int _request = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _places = null;
      _state = HobbiesMapBrowseState.loading;
    });
    try {
      final places = await widget.loadAttractions();
      if (!mounted || request != _request) return;
      setState(() {
        _places = List.unmodifiable(places);
        _state = places.isEmpty
            ? HobbiesMapBrowseState.empty
            : HobbiesMapBrowseState.ready;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      final denied =
          error is HandoffFailure &&
          {
            HandoffIssue.forbidden,
            HandoffIssue.reauthenticationRequired,
            HandoffIssue.verificationRequired,
            HandoffIssue.sessionChanged,
          }.contains(error.issue);
      setState(() {
        _places = null;
        _state = denied
            ? HobbiesMapBrowseState.accessDenied
            : HobbiesMapBrowseState.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) => HobbiesMapBrowseScreen(
    state: _state,
    initialAttractions: _places,
    mapboxConfig: HobbiesMapboxConfig.fromEnvironment(),
    onRetry: _load,
    onAttractionTap: widget.onAttractionTap,
    onSubmissionsTap: widget.onSubmissionsTap,
    onBackTap: widget.onBackTap,
  );
}
