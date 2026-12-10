import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' as lk;

enum LiveStreamMediaState { idle, connecting, connected, reconnecting, failed }

/// A room connection built only from a fresh credential issued by the API.
/// Viewers never publish local tracks; host/viewer permissions are enforced
/// again by the short-lived token issued by Backend.
class LiveKitStreamMedia extends ChangeNotifier {
  lk.Room? _room;
  LiveStreamMediaState _state = LiveStreamMediaState.idle;
  bool _disposed = false;
  int _epoch = 0;

  LiveStreamMediaState get state => _state;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _roomChanged() {
    final room = _room;
    if (room == null || _disposed) return;
    _state = switch (room.connectionState) {
      lk.ConnectionState.connected => LiveStreamMediaState.connected,
      lk.ConnectionState.connecting => LiveStreamMediaState.connecting,
      lk.ConnectionState.reconnecting => LiveStreamMediaState.reconnecting,
      lk.ConnectionState.disconnected => LiveStreamMediaState.failed,
    };
    _notify();
  }

  Future<void> connect({
    required Uri endpoint,
    required String token,
    required String roomName,
    required String identity,
    required bool host,
  }) async {
    await close();
    if (_disposed) return;
    final epoch = ++_epoch;
    final room = lk.Room(
      roomOptions: const lk.RoomOptions(adaptiveStream: true, dynacast: true),
    );
    _room = room;
    room.addListener(_roomChanged);
    _state = LiveStreamMediaState.connecting;
    _notify();
    bool current() => !_disposed && epoch == _epoch && identical(_room, room);
    try {
      await room.connect(endpoint.toString(), token);
      if (!current()) {
        await room.disconnect();
        return;
      }
      if (room.name != roomName ||
          room.localParticipant?.identity != identity) {
        throw StateError('Stream media scope mismatch');
      }
      if (host) {
        final participant = room.localParticipant;
        if (participant == null) throw StateError('Host media unavailable');
        final audio = await participant.setMicrophoneEnabled(true);
        if (!current()) {
          await room.disconnect();
          return;
        }
        final camera = await participant.setCameraEnabled(true);
        if (!current()) {
          await room.disconnect();
          return;
        }
        if (audio == null || audio.muted || camera == null || camera.muted) {
          throw StateError('Host media publication unavailable');
        }
      }
      _roomChanged();
    } catch (_) {
      if (current()) {
        await close();
        if (!_disposed) {
          _state = LiveStreamMediaState.failed;
          _notify();
        }
      }
      rethrow;
    }
  }

  Future<void> setMicrophone(bool enabled) async {
    final room = _room;
    if (room == null || _state != LiveStreamMediaState.connected) {
      throw StateError('Stream media unavailable');
    }
    await room.localParticipant?.setMicrophoneEnabled(enabled);
    _notify();
  }

  Future<void> setCamera(bool enabled) async {
    final room = _room;
    if (room == null || _state != LiveStreamMediaState.connected) {
      throw StateError('Stream media unavailable');
    }
    await room.localParticipant?.setCameraEnabled(enabled);
    _notify();
  }

  bool get microphoneEnabled =>
      _room?.localParticipant
          ?.getTrackPublicationBySource(lk.TrackSource.microphone)
          ?.muted ==
      false;
  bool get cameraEnabled =>
      _room?.localParticipant
          ?.getTrackPublicationBySource(lk.TrackSource.camera)
          ?.muted ==
      false;

  Widget videoSurface({required bool local}) {
    final room = _room;
    if (room == null) return const SizedBox.shrink();
    if (local) {
      final track = room.localParticipant
          ?.getTrackPublicationBySource(lk.TrackSource.camera)
          ?.track;
      if (track is lk.LocalVideoTrack) return lk.VideoTrackRenderer(track);
      return const Center(child: Text('Camera is not publishing'));
    }
    for (final participant in room.remoteParticipants.values) {
      for (final publication in participant.videoTrackPublications) {
        final track = publication.track;
        if (track != null && publication.subscribed && !publication.muted) {
          return lk.VideoTrackRenderer(track);
        }
      }
    }
    return const Center(child: Text('Waiting for the host video'));
  }

  Future<void> close() async {
    ++_epoch;
    final room = _room;
    _room = null;
    if (room != null) {
      room.removeListener(_roomChanged);
      await room.disconnect();
    }
    _state = LiveStreamMediaState.idle;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_epoch;
    final room = _room;
    _room = null;
    if (room != null) {
      room.removeListener(_roomChanged);
      room.disconnect();
    }
    super.dispose();
  }
}
