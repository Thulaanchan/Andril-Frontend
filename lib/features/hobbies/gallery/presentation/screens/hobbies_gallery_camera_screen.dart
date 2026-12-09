import 'dart:typed_data';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

/// Gallery camera capture only: no Map proximity, capture-session or reward
/// rules apply. A local JPEG is returned to the existing confirmed upload flow.
class HobbiesGalleryCameraScreen extends StatefulWidget {
  const HobbiesGalleryCameraScreen({super.key});

  @override
  State<HobbiesGalleryCameraScreen> createState() => _CameraState();
}

class _CameraState extends State<HobbiesGalleryCameraScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  bool _loading = true;
  bool _capturing = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  Future<void> _initialize() async {
    final generation = ++_generation;
    final previous = _camera;
    _camera = null;
    if (mounted)
      setState(() {
        _loading = true;
        _error = null;
      });
    await previous?.dispose();
    CameraController? camera;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('Camera unavailable');
      final back = cameras.where(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      camera = CameraController(
        back.isEmpty ? cameras.first : back.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await camera.initialize();
      if (!mounted || generation != _generation) {
        await camera.dispose();
        return;
      }
      setState(() {
        _camera = camera;
        _loading = false;
      });
    } catch (_) {
      await camera?.dispose();
      if (mounted && generation == _generation)
        setState(() {
          _loading = false;
          _error =
              'Camera access is unavailable. Allow camera permission in Android settings, then retry, or choose a photo instead.';
        });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _generation++;
      final camera = _camera;
      _camera = null;
      camera?.dispose();
      if (mounted) setState(() => _loading = true);
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      _initialize();
    }
  }

  Future<void> _capture() async {
    final camera = _camera;
    if (_capturing || camera == null || !camera.value.isInitialized) return;
    final generation = _generation;
    setState(() => _capturing = true);
    try {
      final picture = await camera.takePicture();
      final Uint8List bytes;
      try {
        bytes = await picture.readAsBytes();
      } finally {
        try {
          await File(picture.path).delete();
        } catch (_) {
          /* App cache cleanup is best effort. */
        }
      }
      if (!mounted ||
          generation != _generation ||
          !(ModalRoute.of(context)?.isCurrent ?? false))
        return;
      if (bytes.length < 2 || bytes[0] != 0xff || bytes[1] != 0xd8) {
        throw StateError('JPEG unavailable');
      }
      Navigator.of(context).pop(bytes);
    } catch (_) {
      if (mounted && generation == _generation)
        setState(() {
          _error =
              'Photo could not be captured. Please retry or choose a photo.';
        });
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Take a hobby photo')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.no_photography_outlined, size: 40),
                            const SizedBox(height: 12),
                            Text(_error!, textAlign: TextAlign.center),
                            TextButton(
                              onPressed: _initialize,
                              child: const Text('Retry camera'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : Center(
                    child: AspectRatio(
                      aspectRatio: _camera!.value.aspectRatio,
                      child: CameraPreview(_camera!),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  key: const Key('hobbies_gallery_camera_capture'),
                  onPressed: _loading || _capturing || _camera == null
                      ? null
                      : _capture,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(_capturing ? 'Capturing…' : 'Take photo'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
