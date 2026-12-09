import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../data/social_location_repository.dart';

enum _CaptureIssue { serviceDisabled, permissionDenied, permissionPermanentlyDenied, unavailable }

/// Foreground capture only; no background tracking or shared profile edits.
class SocialLocationScreen extends StatefulWidget {
  const SocialLocationScreen({
    super.key,
    required this.repository,
    required this.authorizationChanges,
    this.capture,
  });

  final SocialLocationRepository repository;
  final Listenable authorizationChanges;
  final SocialLocationCapture? capture;

  @override
  State<SocialLocationScreen> createState() => _SocialLocationScreenState();
}

class _SocialLocationScreenState extends State<SocialLocationScreen> {
  bool _consent = false;
  bool _busy = false;
  bool _invalidated = false;
  String? _message;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.authorizationChanges.addListener(_authorizationChanged);
  }

  void _authorizationChanged() {
    if (!mounted || _invalidated || widget.repository.isCurrent) return;
    setState(() {
      _invalidated = true;
      _generation++;
      _consent = false;
      _busy = false;
      _message = null;
    });
  }

  Future<({double latitude, double longitude})> _capture() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw _CaptureIssue.serviceDisabled;
    }
    if (!mounted || !widget.repository.isCurrent) throw _CaptureIssue.unavailable;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      if (!mounted || !widget.repository.isCurrent) throw _CaptureIssue.unavailable;
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw _CaptureIssue.permissionPermanentlyDenied;
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw _CaptureIssue.permissionDenied;
    }
    if (!mounted || !widget.repository.isCurrent) throw _CaptureIssue.unavailable;
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 20),
      ),
    );
    if (!mounted || !widget.repository.isCurrent) throw _CaptureIssue.unavailable;
    return (latitude: position.latitude, longitude: position.longitude);
  }

  Future<void> _perform({required bool withdraw}) async {
    if (_busy || _invalidated || !widget.repository.isCurrent ||
        (!withdraw && !_consent)) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _message = null;
    });
    String message;
    try {
      if (withdraw) {
        await widget.repository.withdraw();
        message = 'Social location withdrawal confirmed.';
      } else {
        await widget.repository.update(consent: _consent,
            capture: widget.capture ?? _capture);
        message = 'Social location update confirmed.';
      }
    } on _CaptureIssue catch (issue) {
      message = switch (issue) {
        _CaptureIssue.serviceDisabled => 'Turn on device location services to share your location.',
        _CaptureIssue.permissionDenied => 'Location permission was denied. Nothing was submitted.',
        _CaptureIssue.permissionPermanentlyDenied => 'Location permission is blocked. You can enable it in device settings.',
        _CaptureIssue.unavailable => 'Location capture is unavailable.',
      };
    } catch (_) {
      message = 'The operation could not be confirmed. Server location status is unknown.';
    }
    if (!mounted || generation != _generation) return;
    if (!widget.repository.isCurrent) {
      _authorizationChanged();
      return;
    }
    setState(() {
      _busy = false;
      _consent = false;
      _message = message;
    });
  }

  @override
  void dispose() {
    _generation++;
    widget.authorizationChanges.removeListener(_authorizationChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Social location')),
    body: SafeArea(
      child: _invalidated || !widget.repository.isCurrent
          ? const Center(child: Text('Social access is unavailable.'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text('Location is optional. Share a one-time device location for approximate distance matching. The server stores coarse location evidence for Social only.'),
                const SizedBox(height: 12),
                const Text('Current server location status cannot be retrieved here. No background tracking is used.'),
                CheckboxListTile(
                  key: const Key('social_location_consent'),
                  value: _consent,
                  onChanged: _busy ? null : (value) => setState(() => _consent = value == true),
                  title: const Text('I agree to send my current device location for Social matching.'),
                ),
                FilledButton(
                  key: const Key('social_location_update'),
                  onPressed: _busy || !_consent ? null : () => _perform(withdraw: false),
                  child: const Text('Share current location'),
                ),
                OutlinedButton(
                  key: const Key('social_location_withdraw'),
                  onPressed: _busy ? null : () => _perform(withdraw: true),
                  child: const Text('Withdraw Social location'),
                ),
                if (_busy) const LinearProgressIndicator(),
                if (_message != null) Semantics(liveRegion: true, child: Text(_message!)),
              ],
            ),
    ),
  );
}
