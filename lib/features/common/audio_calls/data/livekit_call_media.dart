import 'dart:async';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' as lk;

enum CallMediaPhase {
  idle,
  connecting,
  connected,
  reconnecting,
  disconnected,
  failed,
}

/// Participant-only credential, never persisted, logged or exposed by toString.
class CallMediaCredentials {
  CallMediaCredentials._(
    this.endpoint,
    this.room,
    this.identity,
    this._token,
    this.expiresAtUtc,
  );
  final Uri endpoint;
  final String room, identity, _token;
  final DateTime expiresAtUtc;
  factory CallMediaCredentials.fromResponse(
    Map<String, Object?> raw, {
    required String ownProfileId,
  }) {
    final endpoint = Uri.tryParse(raw['endpoint'] as String? ?? '');
    final expiry = DateTime.tryParse(raw['expiresAtUtc'] as String? ?? '');
    if (endpoint == null ||
        endpoint.scheme != 'wss' ||
        endpoint.host.isEmpty ||
        endpoint.userInfo.isNotEmpty ||
        endpoint.hasFragment ||
        raw['room'] is! String ||
        (raw['room'] as String).isEmpty ||
        raw['identity'] != ownProfileId.replaceAll('-', '').toLowerCase() ||
        raw['token'] is! String ||
        (raw['token'] as String).isEmpty ||
        expiry == null ||
        !expiry.isUtc ||
        !expiry.isAfter(DateTime.now().toUtc())) {
      throw const FormatException('Media credentials unavailable.');
    }
    return CallMediaCredentials._(
      endpoint,
      raw['room'] as String,
      raw['identity'] as String,
      raw['token'] as String,
      expiry,
    );
  }
  @override
  String toString() => 'CallMediaCredentials(redacted)';
}

abstract class CallMediaConnection extends ChangeNotifier {
  CallMediaPhase get phase;
  bool get microphoneEnabled;
  bool get cameraEnabled;
  Widget remoteVideo();
  Widget localVideo();
  Future<void> connect(CallMediaCredentials credentials, {required bool video});
  Future<void> microphone(bool enabled);
  Future<void> camera(bool enabled);
  Future<void> close();
}

/// Official LiveKit SDK; only backend-issued participant credentials are used.
class LiveKitCallMedia extends CallMediaConnection {
  lk.Room? _room;
  CallMediaPhase _phase = CallMediaPhase.idle;
  bool _disposed = false, _video = false;
  int _epoch = 0;
  @override
  CallMediaPhase get phase => _phase;
  @override
  bool get microphoneEnabled =>
      _room?.localParticipant
          ?.getTrackPublicationBySource(lk.TrackSource.microphone)
          ?.muted ==
      false;
  @override
  bool get cameraEnabled =>
      _room?.localParticipant
          ?.getTrackPublicationBySource(lk.TrackSource.camera)
          ?.muted ==
      false;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _changed() {
    if (_disposed || _room == null) return;
    _phase = switch (_room!.connectionState) {
      lk.ConnectionState.connected => CallMediaPhase.connected,
      lk.ConnectionState.connecting => CallMediaPhase.connecting,
      lk.ConnectionState.reconnecting => CallMediaPhase.reconnecting,
      lk.ConnectionState.disconnected => CallMediaPhase.disconnected,
    };
    _notify();
  }

  @override
  Future<void> connect(
    CallMediaCredentials credentials, {
    required bool video,
  }) async {
    await close();
    if (_disposed) return;
    final ticket = ++_epoch;
    _video = video;
    final room = lk.Room(
      roomOptions: const lk.RoomOptions(adaptiveStream: true, dynacast: true),
    );
    _room = room;
    room.addListener(_changed);
    _phase = CallMediaPhase.connecting;
    _notify();
    bool current() =>
        !_disposed &&
        ticket == _epoch &&
        identical(_room, room) &&
        credentials.expiresAtUtc.isAfter(DateTime.now().toUtc());
    try {
      await room.connect(credentials.endpoint.toString(), credentials._token);
      if (!current()) {
        await room.disconnect();
        return;
      }
      if (room.name != credentials.room ||
          room.localParticipant?.identity != credentials.identity)
        throw StateError('Media scope mismatch');
      final audio = await room.localParticipant!.setMicrophoneEnabled(true);
      if (audio == null || audio.muted)
        throw StateError('Microphone publication unavailable');
      if (!current()) {
        await room.disconnect();
        return;
      }
      if (video) {
        final camera = await room.localParticipant!.setCameraEnabled(true);
        if (camera == null || camera.muted)
          throw StateError('Camera publication unavailable');
      }
      if (!current()) {
        await room.disconnect();
        return;
      }
      _changed();
    } catch (_) {
      if (current()) {
        await close();
        if (!_disposed) {
          _phase = CallMediaPhase.failed;
          _notify();
        }
      }
      rethrow;
    }
  }

  @override
  Future<void> microphone(bool enabled) async {
    final room = _room;
    final ticket = _epoch;
    if (room == null || phase != CallMediaPhase.connected)
      throw StateError('Media unavailable');
    await room.localParticipant!.setMicrophoneEnabled(enabled);
    if (!_disposed && ticket == _epoch) {
      _notify();
    }
  }

  @override
  Future<void> camera(bool enabled) async {
    final room = _room;
    final ticket = _epoch;
    if (!_video || room == null || phase != CallMediaPhase.connected)
      throw StateError('Video unavailable');
    await room.localParticipant!.setCameraEnabled(enabled);
    if (!_disposed && ticket == _epoch) {
      _notify();
    }
  }

  @override
  Widget remoteVideo() {
    for (final participant
        in _room?.remoteParticipants.values ?? <lk.RemoteParticipant>[]) {
      for (final publication in participant.videoTrackPublications) {
        final track = publication.track;
        if (track != null && !publication.muted && publication.subscribed)
          return lk.VideoTrackRenderer(track);
      }
    }
    return const Center(child: Text('Waiting for participant video'));
  }

  @override
  Widget localVideo() {
    for (final publication
        in _room?.localParticipant?.videoTrackPublications ??
            <lk.LocalTrackPublication<lk.LocalVideoTrack>>[]) {
      final track = publication.track;
      if (track != null && !publication.muted)
        return lk.VideoTrackRenderer(track);
    }
    return const Center(child: Icon(Icons.videocam_off_outlined));
  }

  @override
  Future<void> close() async {
    _epoch++;
    final room = _room;
    _room = null;
    _phase = CallMediaPhase.disconnected;
    if (room != null) {
      room.removeListener(_changed);
      try {
        await room.disconnect();
      } catch (_) {
        // Local disposal still runs when provider cleanup cannot be confirmed.
      } finally {
        try {
          await room.dispose();
        } catch (_) {}
      }
    }
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(close());
    super.dispose();
  }
}
