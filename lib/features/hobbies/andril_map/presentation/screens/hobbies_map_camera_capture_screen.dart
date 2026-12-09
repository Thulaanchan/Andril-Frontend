import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../domain/entities/hobbies_map_attraction.dart';
import '../../domain/policies/hobbies_map_contribution_policy.dart';
import '../widgets/hobbies_map_dialogs.dart';

/// Callback signature invoked when a fresh live photo is captured within the 120s window.
typedef LivePhotoCapturedCallback = void Function({
  required String capturedTokenOrPath,
  required int elapsedSeconds,
});

/// Andril Map Live In-App Camera Capture Screen (HOB-03 / H30 / LOC-03).
///
/// Security & Policy Invariants:
/// - Enforces strictly 120-second (2-minute) capture countdown timer.
/// - Disables device gallery / media-library pickers completely (MAP-01).
/// - Requires valid camera permission, <= 100m proximity, and <= 30m GPS accuracy.
class HobbiesMapCameraCaptureScreen extends StatefulWidget {
  final HobbiesMapAttraction attraction;
  final double? distanceMeters;
  final double? gpsAccuracyMeters;
  final bool isCameraPermissionGranted;
  final LivePhotoCapturedCallback? onPhotoCaptured;
  final FutureOr<String> Function()? liveCaptureProvider;

  const HobbiesMapCameraCaptureScreen({
    super.key,
    required this.attraction,
    this.distanceMeters,
    this.gpsAccuracyMeters,
    this.isCameraPermissionGranted = false,
    this.onPhotoCaptured,
    this.liveCaptureProvider,
  });

  @override
  State<HobbiesMapCameraCaptureScreen> createState() =>
      _HobbiesMapCameraCaptureScreenState();
}

class _HobbiesMapCameraCaptureScreenState
    extends State<HobbiesMapCameraCaptureScreen> {
  int _remainingSeconds = HobbiesMapContributionPolicy.maxCaptureWindowSeconds;
  Timer? _timer;
  bool _expiredDialogShown = false;
  final Stopwatch _sessionClock = Stopwatch();
  bool _capturing = false;
  bool _hasCaptured = false;
  int _sessionGeneration = 0;
  String? _captureError;

  @override
  void initState() {
    super.initState();
    _startSession();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sessionClock.stop();
    super.dispose();
  }

  void _startSession() {
    _timer?.cancel();
    _expiredDialogShown = false;
    _sessionGeneration++;
    _sessionClock.reset();
    _sessionClock.start();
    setState(() {
      _remainingSeconds = HobbiesMapContributionPolicy.maxCaptureWindowSeconds;
      _capturing = false;
      _hasCaptured = false;
      _captureError = null;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remainingSeconds > 0) {
        setState(() {
          final wallRemaining =
              HobbiesMapContributionPolicy.maxCaptureWindowSeconds -
                  _sessionClock.elapsed.inSeconds;
          _remainingSeconds =
              (_remainingSeconds - 1).clamp(0, wallRemaining.clamp(0, 120));
        });
        if (_isSessionExpired) {
          t.cancel();
          _showExpiredDialog();
        }
      } else {
        t.cancel();
        _showExpiredDialog();
      }
    });
  }

  void _showExpiredDialog() {
    if (_expiredDialogShown || !mounted) return;
    _expiredDialogShown = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => HobbiesMapSessionExpiredDialog(
        onRestart: () {
          Navigator.of(context).pop();
          _startSession();
        },
      ),
    );
  }

  bool get _isSessionExpired =>
      _remainingSeconds <= 0 ||
      _sessionClock.elapsed.inSeconds >=
          HobbiesMapContributionPolicy.maxCaptureWindowSeconds;

  String get _formattedTimer {
    final int mins = _remainingSeconds ~/ 60;
    final int secs = _remainingSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _handleShutterTap() async {
    if (_capturing || _hasCaptured) return;
    if (_isSessionExpired) {
      _showExpiredDialog();
      return;
    }

    final HobbiesMapEligibilityResult eligibility =
        HobbiesMapContributionPolicy.evaluateEligibility(
      distanceMeters: widget.distanceMeters ?? widget.attraction.distanceMeters,
      accuracyMeters: widget.gpsAccuracyMeters,
      isCameraPermissionGranted: widget.isCameraPermissionGranted,
    );

    if (!eligibility.isEligible) {
      if (!eligibility.isCameraPermissionGranted) {
        showDialog<void>(
          context: context,
          builder: (_) => const HobbiesMapCameraPermissionDialog(),
        );
      } else if (!eligibility.isGpsAccuracyValid) {
        showDialog<void>(
          context: context,
          builder: (_) => HobbiesMapGpsAccuracyDialog(
            currentAccuracyMeters: widget.gpsAccuracyMeters ?? 50.0,
          ),
        );
      } else if (!eligibility.isProximityValid) {
        showDialog<void>(
          context: context,
          builder: (_) => HobbiesMapOutsideProximityDialog(
            distanceMeters: widget.distanceMeters ??
                widget.attraction.distanceMeters ??
                250,
            attractionName: widget.attraction.name,
          ),
        );
      }
      return;
    }

    final provider = widget.liveCaptureProvider;
    if (provider == null || widget.onPhotoCaptured == null) {
      setState(() => _captureError =
          'Camera capture is currently unavailable. Please try again later.');
      return;
    }
    final generation = _sessionGeneration;
    setState(() {
      _capturing = true;
      _captureError = null;
    });
    try {
      final captured = await provider();
      if (!mounted || generation != _sessionGeneration) return;
      if (_isSessionExpired) {
        _showExpiredDialog();
        return;
      }
      if (captured.trim().isEmpty) {
        throw StateError('Missing camera evidence');
      }
      final timerElapsed =
          HobbiesMapContributionPolicy.maxCaptureWindowSeconds -
              _remainingSeconds;
      final elapsed = _sessionClock.elapsed.inSeconds > timerElapsed
          ? _sessionClock.elapsed.inSeconds
          : timerElapsed;
      _hasCaptured = true;
      _timer?.cancel();
      widget.onPhotoCaptured!(
          capturedTokenOrPath: captured, elapsedSeconds: elapsed);
    } catch (_) {
      if (!mounted || generation != _sessionGeneration) return;
      setState(() => _captureError =
          'Unable to capture a photo. Please retry within this session.');
    } finally {
      if (mounted && generation == _sessionGeneration) {
        setState(() => _capturing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            // Viewfinder surface placeholder
            Positioned.fill(
              child: Container(
                color: const Color(0xFF0F172A),
                child: const Center(
                  child: Icon(
                    Icons.camera_alt_outlined,
                    size: 72.0,
                    color: Colors.white24,
                  ),
                ),
              ),
            ),

            // Top bar: close, 120s timer pill, rules button
            Positioned(
              top: 12.0,
              left: 16.0,
              right: 16.0,
              child: Row(
                children: <Widget>[
                  IconButton(
                    key: const Key('hobbies_map_camera_close_btn'),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const Spacer(),
                  Container(
                    key: const Key('hobbies_map_camera_timer_pill'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14.0,
                      vertical: 6.0,
                    ),
                    decoration: BoxDecoration(
                      color: _remainingSeconds <= 30
                          ? const Color(0xFFDC2626)
                          : const Color(0xFF064E3B),
                      borderRadius: BorderRadius.circular(20.0),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.timer_outlined,
                          size: 16.0,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6.0),
                        Text(
                          _formattedTimer,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    key: const Key('hobbies_map_camera_guide_btn'),
                    icon: const Icon(
                      Icons.info_outline_rounded,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (_) =>
                            const HobbiesMapContributionGuideDialog(),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Anti-fraud policy disclaimer & shutter button
            Positioned(
              bottom: 24.0,
              left: 16.0,
              right: 16.0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    key: const Key('hobbies_map_live_camera_only_banner'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 8.0,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Text(
                      '${widget.attraction.name} • Live Camera Only (Gallery Disabled) • 120s Window',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (_captureError != null)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        _captureError!,
                        key: const Key('hobbies_map_camera_error'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  const SizedBox(height: 18.0),
                  GestureDetector(
                    key: const Key('hobbies_map_camera_shutter_btn'),
                    onTap: (_isSessionExpired || _capturing || _hasCaptured)
                        ? null
                        : _handleShutterTap,
                    child: Container(
                      width: 72.0,
                      height: 72.0,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isSessionExpired
                            ? Colors.grey.shade700
                            : HobbiesColors.primary,
                        border: Border.all(color: Colors.white, width: 4.0),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 32.0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
