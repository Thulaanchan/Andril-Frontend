import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;

import '../../data/mapbox/hobbies_mapbox_config.dart';
import '../../domain/entities/hobbies_map_attraction.dart';

/// Real Android Mapbox renderer. Map creation alone never verifies live tiles.
/// The caller supplies only attractions returned by an authorized discovery read.
class HobbiesLiveMapSurface extends StatefulWidget {
  const HobbiesLiveMapSurface({
    super.key,
    required this.config,
    required this.attractions,
    required this.onSelectAttraction,
    this.onMapReady,
    this.onTilesLoaded,
  });

  final HobbiesMapboxConfig config;
  final List<HobbiesMapAttraction> attractions;
  final ValueChanged<HobbiesMapAttraction> onSelectAttraction;

  /// Allows the host to coordinate native camera controls after creation.
  final ValueChanged<mapbox.MapboxMap>? onMapReady;

  /// Emitted only by the native renderer after style and visible tiles load.
  final VoidCallback? onTilesLoaded;

  @override
  State<HobbiesLiveMapSurface> createState() => _HobbiesLiveMapSurfaceState();
}

class _HobbiesLiveMapSurfaceState extends State<HobbiesLiveMapSurface> {
  mapbox.MapboxMap? _map;
  late final mapbox.CameraViewportState? _initialViewport;
  mapbox.Cancelable? _tapEvents;
  final Map<String, HobbiesMapAttraction> _markers = {};
  bool _tilesLoaded = false;
  String? _error;
  String? _tileError;

  bool get _canRender =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      widget.config.isSdkLinked &&
      widget.config.hasValidPublicToken;

  @override
  void initState() {
    super.initState();
    final first = widget.attractions
        .where(
          (p) =>
              p.latitude.isFinite &&
              p.longitude.isFinite &&
              p.latitude.abs() <= 90 &&
              p.longitude.abs() <= 180,
        )
        .firstOrNull;
    _initialViewport = first == null
        ? null
        : mapbox.CameraViewportState(
            center: mapbox.Point(
              coordinates: mapbox.Position(first.longitude, first.latitude),
            ),
            zoom: 12,
          );

    if (_canRender)
      mapbox.MapboxOptions.setAccessToken(widget.config.accessToken.trim());
  }

  @override
  void dispose() {
    _tapEvents?.cancel();
    _markers.clear();
    _map = null;
    super.dispose();
  }

  Future<void> _addMarkers() async {
    final map = _map;
    if (map == null) return;
    try {
      final manager = await map.annotations.createCircleAnnotationManager();
      if (!mounted || !identical(map, _map)) return;
      _tapEvents?.cancel();
      _tapEvents = manager.tapEvents(
        onTap: (annotation) {
          if (!mounted) return;
          final place = _markers[annotation.id];
          if (place != null) widget.onSelectAttraction(place);
        },
      );
      for (final place in widget.attractions) {
        if (!place.latitude.isFinite ||
            !place.longitude.isFinite ||
            place.latitude.abs() > 90 ||
            place.longitude.abs() > 180)
          continue;
        final annotation = await manager.create(
          mapbox.CircleAnnotationOptions(
            geometry: mapbox.Point(
              coordinates: mapbox.Position(place.longitude, place.latitude),
            ),
            circleRadius: 10,
            circleColor: 0xFF16A34A,
            circleStrokeColor: 0xFFFFFFFF,
            circleStrokeWidth: 3,
          ),
        );
        if (!mounted || !identical(map, _map)) return;
        _markers[annotation.id] = place;
      }
    } catch (_) {
      if (mounted)
        setState(
          () => _error =
              'Unable to load place markers. Switch to the list to browse places.',
        );
    }
  }

  Future<void> _recenter() async {
    final map = _map;
    final viewport = _initialViewport;
    if (map == null || viewport == null) return;
    try {
      await map.setCamera(
        mapbox.CameraOptions(center: viewport.center, zoom: viewport.zoom),
      );
    } catch (_) {
      if (!mounted || !identical(map, _map)) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Unable to recenter the map.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_canRender) {
      return const Center(
        key: Key('hobbies_live_map_unconfigured'),
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'The map is currently unavailable. Switch to the list to browse places.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return Stack(
      children: [
        mapbox.MapWidget(
          key: const Key('hobbies_live_map_widget'),
          styleUri: widget.config.styleUri,
          viewport: _initialViewport,
          gestureRecognizers: {
            Factory<OneSequenceGestureRecognizer>(
              () => EagerGestureRecognizer(),
            ),
          },
          onMapCreated: (map) async {
            _map = map;
            try {
              await map.gestures.updateSettings(
                mapbox.GesturesSettings(
                  scrollEnabled: true,
                  pinchToZoomEnabled: true,
                  doubleTapToZoomInEnabled: true,
                ),
              );
              if (mounted && identical(_map, map)) widget.onMapReady?.call(map);
            } catch (_) {
              if (mounted)
                setState(
                  () => _error =
                      'Map controls are unavailable. Switch to the list to browse places.',
                );
            }
          },
          onStyleLoadedListener: (_) => unawaited(_addMarkers()),
          onMapLoadedListener: (_) {
            if (mounted)
              setState(() {
                _tilesLoaded = true;
                _tileError = null;
              });
            if (mounted) widget.onTilesLoaded?.call();
          },
          onMapLoadErrorListener: (_) {
            if (mounted)
              setState(() {
                _tilesLoaded = false;
                _tileError =
                    'Unable to load map tiles. Check your connection or switch to the list.';
              });
          },
        ),
        if (_tilesLoaded && _initialViewport != null)
          Positioned(
            right: 12,
            bottom: 12,
            child: IconButton.filledTonal(
              tooltip: 'Recenter on places',
              onPressed: _recenter,
              icon: const Icon(Icons.center_focus_strong),
            ),
          ),
        if (!_tilesLoaded && _error == null && _tileError == null)
          const Center(child: CircularProgressIndicator()),
        if (_tileError != null || _error != null)
          Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_tileError ?? _error!, textAlign: TextAlign.center),
              ),
            ),
          ),
      ],
    );
  }
}
