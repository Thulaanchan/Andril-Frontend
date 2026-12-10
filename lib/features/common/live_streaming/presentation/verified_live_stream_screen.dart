import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import '../../audio_calls/data/livekit_call_media.dart'
    show CallMediaCredentials;
import '../../chat/domain/module_config.dart';
import '../data/livekit_stream_media.dart';

/// Backend-authorized host/viewer session. This screen never fabricates a
/// stream state or uses a client-generated LiveKit credential.
class VerifiedLiveStreamScreen extends StatefulWidget {
  const VerifiedLiveStreamScreen({
    super.key,
    required this.api,
    required this.owner,
    required this.module,
    required this.conversationId,
    required this.ownProfileId,
    required this.authorizationChanges,
    required this.isAuthorized,
    required this.host,
    this.streamId,
  });

  final AndrilApiClient api;
  final BackendSession owner;
  final AndrilModuleType module;
  final String conversationId, ownProfileId;
  final Listenable authorizationChanges;
  final bool Function() isAuthorized;
  final bool host;
  final String? streamId;

  @override
  State<VerifiedLiveStreamScreen> createState() =>
      _VerifiedLiveStreamScreenState();
}

class _VerifiedLiveStreamScreenState extends State<VerifiedLiveStreamScreen> {
  final _media = LiveKitStreamMedia();
  late final Object _binding;
  Timer? _poll;
  Map<String, Object?>? _snapshot;
  String? _streamId, _error;
  bool _busy = true,
      _denied = false,
      _leaving = false,
      _mic = true,
      _camera = true;
  int _epoch = 0;

  Object _bindingFor(VerifiedLiveStreamScreen w) => (
    w.api,
    w.owner,
    w.module,
    w.conversationId,
    w.ownProfileId,
    w.host,
    w.streamId,
  );
  bool get _current {
    try {
      return !_denied &&
          _binding == _bindingFor(widget) &&
          widget.isAuthorized();
    } catch (_) {
      return false;
    }
  }

  NotificationModuleWireValue get _wire =>
      NotificationModuleWireValue.values.byName(widget.module.name);

  void _authorize() {
    if (!_current) throw const HandoffFailure(HandoffIssue.forbidden);
  }

  bool _accept(int epoch) => mounted && epoch == _epoch && _current;

  @override
  void initState() {
    super.initState();
    _binding = _bindingFor(widget);
    _streamId = widget.streamId;
    widget.authorizationChanges.addListener(_authorizationChanged);
    _media.addListener(_mediaChanged);
    unawaited(_begin());
  }

  void _authorizationChanged() {
    if (!_current && mounted && !_denied) {
      _denied = true;
      ++_epoch;
      _poll?.cancel();
      unawaited(_media.close());
      setState(() {
        _busy = false;
        _error = 'Stream authorization is no longer available.';
      });
    }
  }

  void _mediaChanged() {
    if (mounted) setState(() {});
  }

  Future<bool> _requestHostPermissions() async {
    if (!await Permission.microphone.request().isGranted) return false;
    return Permission.camera.request().isGranted;
  }

  Future<void> _begin() async {
    final epoch = _epoch;
    try {
      _authorize();
      if (widget.host) {
        if (!await _requestHostPermissions()) {
          if (_accept(epoch)) {
            setState(() {
              _busy = false;
              _error =
                  'Camera and microphone permissions are required to host.';
            });
          }
          return;
        }
        if (!_accept(epoch)) return;
        final created = await widget.api.createLiveStream(
          widget.owner,
          module: _wire,
          conversationId: widget.conversationId,
          idempotencyKey: const Uuid().v4(),
          authorizeAccess: _authorize,
        );
        if (!_accept(epoch)) return;
        _streamId = created['streamId'] as String;
        _snapshot = created;
        final started = await widget.api.transitionLiveStream(
          widget.owner,
          module: _wire,
          conversationId: widget.conversationId,
          streamId: _streamId!,
          expectedVersion: created['version'] as int,
          start: true,
          authorizeAccess: _authorize,
        );
        if (!_accept(epoch)) return;
        _snapshot = {...created, ...started};
        await _connectMedia(epoch, host: true);
      } else {
        await _refresh(epoch);
      }
      if (_accept(epoch)) {
        setState(() {
          _busy = false;
          _error = null;
        });
        _poll = Timer.periodic(const Duration(seconds: 5), (_) {
          unawaited(_refresh(_epoch));
        });
      }
    } catch (error) {
      _fail(epoch, error);
    }
  }

  Future<void> _refresh(int epoch) async {
    if (!_current || _streamId == null) return;
    try {
      final snapshot = await widget.api.getLiveStream(
        widget.owner,
        module: _wire,
        conversationId: widget.conversationId,
        streamId: _streamId!,
        authorizeAccess: _authorize,
      );
      if (!_accept(epoch)) return;
      final current = snapshot['status'];
      if (const {'ended', 'revoked', 'expired', 'failed'}.contains(current)) {
        _poll?.cancel();
        await _media.close();
        if (_accept(epoch)) {
          setState(() {
            _snapshot = snapshot;
            _busy = false;
            _error = current == 'revoked'
                ? 'Stream access was revoked.'
                : 'This stream has ended.';
          });
        }
        return;
      }
      _snapshot = snapshot;
      if (current == 'live' && _media.state == LiveStreamMediaState.idle) {
        await _connectMedia(epoch, host: widget.host);
      }
      if (_accept(epoch)) {
        setState(() {
          _busy = false;
          _error = null;
        });
      }
    } catch (error) {
      _fail(epoch, error);
    }
  }

  Future<void> _connectMedia(int epoch, {required bool host}) async {
    if (!_accept(epoch) || _streamId == null) return;
    final credential = await widget.api.joinLiveStream(
      widget.owner,
      module: _wire,
      conversationId: widget.conversationId,
      streamId: _streamId!,
      authorizeAccess: _authorize,
    );
    if (!_accept(epoch) || credential['role'] != (host ? 'host' : 'viewer')) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final credentials = CallMediaCredentials.fromResponse({
      'endpoint': credential['rtcEndpoint'],
      'room': credential['roomName'],
      'identity': credential['identity'],
      'token': credential['token'],
      'expiresAtUtc': credential['expiresAtUtc'],
    }, ownProfileId: widget.ownProfileId);
    await _media.connect(
      endpoint: credentials.endpoint,
      token: credential['token'] as String,
      roomName: credentials.room,
      identity: credentials.identity,
      host: host,
    );
    if (!_accept(epoch)) await _media.close();
  }

  void _fail(int epoch, Object error) {
    if (!_accept(epoch)) return;
    if (error is HandoffFailure &&
        (error.issue == HandoffIssue.forbidden ||
            error.issue == HandoffIssue.reauthenticationRequired)) {
      _authorizationChanged();
      return;
    }
    setState(() {
      _busy = false;
      _error =
          error is HandoffFailure && error.issue == HandoffIssue.invalidResponse
          ? 'The stream response could not be verified.'
          : 'Live streaming is unavailable right now.';
    });
  }

  Future<void> _toggle(bool microphone) async {
    if (!_current || _media.state != LiveStreamMediaState.connected) return;
    try {
      if (microphone) {
        await _media.setMicrophone(!_mic);
        _mic = !_mic;
      } else {
        await _media.setCamera(!_camera);
        _camera = !_camera;
      }
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _error = 'Media control is unavailable.');
    }
  }

  Future<void> _leave() async {
    if (!_current || _leaving) return;
    final id = _streamId;
    final snapshot = _snapshot;
    _leaving = true;
    _poll?.cancel();
    ++_epoch;
    await _media.close();
    if (id == null) return;
    try {
      if (widget.host) {
        final version = snapshot?['version'];
        if (version is! int)
          throw const HandoffFailure(HandoffIssue.invalidResponse);
        await widget.api.transitionLiveStream(
          widget.owner,
          module: _wire,
          conversationId: widget.conversationId,
          streamId: id,
          expectedVersion: version,
          start: false,
          authorizeAccess: _authorize,
        );
      } else {
        await widget.api.leaveLiveStream(
          widget.owner,
          module: _wire,
          conversationId: widget.conversationId,
          streamId: id,
          authorizeAccess: _authorize,
        );
      }
    } catch (_) {
      if (mounted)
        setState(
          () => _error =
              'Media stopped locally; the server could not confirm stream cleanup.',
        );
      _leaving = false;
      return;
    }
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    ++_epoch;
    _poll?.cancel();
    widget.authorizationChanges.removeListener(_authorizationChanged);
    _media.removeListener(_mediaChanged);
    _media.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_current) {
      return const Scaffold(
        body: Center(child: Text('Stream access unavailable.')),
      );
    }
    final status = _snapshot?['status']?.toString() ?? 'connecting';
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.host ? 'Live stream' : 'Watch live stream'),
        actions: [
          IconButton(
            tooltip: 'Copy stream ID',
            onPressed: _streamId == null
                ? null
                : () => Clipboard.setData(ClipboardData(text: _streamId!)),
            icon: const Icon(Icons.copy_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            if (_busy) const LinearProgressIndicator(),
            Expanded(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.all(12),
                color: Colors.black,
                child: _media.state == LiveStreamMediaState.connected
                    ? _media.videoSurface(local: widget.host)
                    : Center(
                        child: Text(
                          status == 'pending'
                              ? 'Waiting for the host to start…'
                              : 'Connecting to the authorized stream…',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
              ),
            ),
            if (_streamId != null) SelectableText('Stream ID: $_streamId'),
            if (widget.host)
              Wrap(
                spacing: 12,
                children: [
                  IconButton(
                    tooltip: _mic ? 'Mute microphone' : 'Unmute microphone',
                    onPressed: () => _toggle(true),
                    icon: Icon(_mic ? Icons.mic : Icons.mic_off),
                  ),
                  IconButton(
                    tooltip: _camera ? 'Turn camera off' : 'Turn camera on',
                    onPressed: () => _toggle(false),
                    icon: Icon(_camera ? Icons.videocam : Icons.videocam_off),
                  ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton.icon(
                onPressed: _leaving ? null : _leave,
                icon: const Icon(Icons.stop_circle_outlined),
                label: Text(widget.host ? 'End stream' : 'Leave stream'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
