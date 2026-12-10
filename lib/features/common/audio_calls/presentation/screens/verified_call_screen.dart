import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../../chat/domain/module_config.dart';
import '../widgets/audio_call_shared_widgets.dart';
import '../../data/livekit_call_media.dart';

/// Server-authorized signaling and actual LiveKit media. Connected UI requires
/// an SDK connection; credentials and private participant state are never logged.
class VerifiedCallScreen extends StatefulWidget {
  const VerifiedCallScreen({
    super.key,
    required this.api,
    required this.owner,
    required this.module,
    required this.conversationId,
    required this.peerProfileId,
    required this.ownProfileId,
    required this.video,
    required this.changes,
    required this.isAuthorized,
    this.callId,
    this.requestPermissions,
    this.mediaBuilder,
  });
  final AndrilApiClient api;
  final BackendSession owner;
  final AndrilModuleType module;
  final String conversationId, peerProfileId, ownProfileId;
  final CallMediaConnection Function()? mediaBuilder;
  final bool video;
  final String? callId;
  final Listenable changes;
  final bool Function() isAuthorized;

  /// Injection for native permission tests; production uses permission_handler.
  final Future<bool> Function(bool video)? requestPermissions;
  @override
  State<VerifiedCallScreen> createState() => _VerifiedCallScreenState();
}

class _VerifiedCallScreenState extends State<VerifiedCallScreen> {
  late final String _id;
  late final Object _binding;
  Object _bindingFor(VerifiedCallScreen w) => (
    w.api,
    w.owner,
    w.module,
    w.ownProfileId,
    w.peerProfileId,
    w.conversationId,
    w.video,
    w.callId,
  );
  late final CallMediaConnection _media;
  bool _connectingMedia = false, _mediaControlBusy = false;
  Map<String, Object?>? _snapshot;
  bool _busy = true,
      _denied = false,
      _stopping = false,
      _stoppedLocally = false;
  String? _error, _permissionMessage;
  int _epoch = 0;
  Timer? _poll;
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
  bool get _terminal => const {
    'ended',
    'rejected',
    'cancelled',
    'missed',
    'failed',
  }.contains(_snapshot?['status']);
  void _authorize() {
    if (!_current) throw const HandoffFailure(HandoffIssue.forbidden);
  }

  @override
  void initState() {
    super.initState();
    _binding = _bindingFor(widget);
    _media = widget.mediaBuilder?.call() ?? LiveKitCallMedia();
    _media.addListener(_mediaChanged);
    _id = widget.callId ?? const Uuid().v4();
    widget.changes.addListener(_changed);
    _start();
  }

  @override
  void didUpdateWidget(covariant VerifiedCallScreen old) {
    super.didUpdateWidget(old);
    if (old.changes != widget.changes) {
      old.changes.removeListener(_changed);
      widget.changes.addListener(_changed);
    }
    _changed();
  }

  void _mediaChanged() {
    if (!mounted) return;
    if (!_current) {
      _changed();
      return;
    }
    if (_media.phase == CallMediaPhase.reconnecting &&
        !_connectingMedia &&
        _current &&
        !_terminal) {
      unawaited(_reauthorizeReconnect());
    }
    setState(() {});
  }

  Future<void> _reauthorizeReconnect() async {
    await _media.close();
    if (mounted && _current && !_terminal) await _connectMedia();
  }

  void _changed() {
    if (!mounted || _denied || _current) return;
    _poll?.cancel();
    setState(() {
      _epoch++;
      _snapshot = null;
      _error = null;
      _busy = false;
      _denied = true;
    });
    unawaited(_media.close());
  }

  bool _accept(int e) => mounted && e == _epoch && _current;
  Future<bool> _permissions({bool requestBluetooth = false}) async {
    if (widget.requestPermissions != null)
      return widget.requestPermissions!(widget.video);
    if (!await Permission.microphone.request().isGranted) return false;
    // Nearby-device denial does not grant or block microphone/camera authority.
    if (requestBluetooth && defaultTargetPlatform == TargetPlatform.android)
      await Permission.bluetoothConnect.request();
    return !widget.video || await Permission.camera.request().isGranted;
  }

  Future<void> _start() async {
    final e = _epoch;
    try {
      _authorize();
      if (widget.callId == null &&
          !await _permissions(requestBluetooth: true)) {
        if (_accept(e))
          setState(() {
            _busy = false;
            _permissionMessage = widget.video
                ? 'Microphone and camera permissions are required.'
                : 'Microphone permission is required.';
          });
        return;
      }
      if (!_accept(e)) return;
      if (_permissionMessage != null) setState(() => _permissionMessage = null);
      if (widget.callId == null) {
        final result = await widget.api.initiateCall(
          widget.owner,
          module: _wire,
          conversationId: widget.conversationId,
          callId: _id,
          calleeProfileId: widget.peerProfileId,
          video: widget.video,
          authorizeAccess: _authorize,
        );
        if (!_accept(e)) return;
        setState(() => _snapshot = result);
      }
      if (!_accept(e)) return;
      setState(() => _busy = false);
      await _refresh();
      if (_accept(e) && !_terminal)
        _poll = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
    } catch (error) {
      _fail(e, error);
    }
  }

  Future<void> _refresh() async {
    if (!_current) {
      _changed();
      return;
    }
    if (_busy) return;
    final e = _epoch;
    setState(() => _busy = true);
    try {
      final result = await widget.api.getCallSession(
        widget.owner,
        module: _wire,
        callId: _id,
        conversationId: widget.conversationId,
        authorizeAccess: _authorize,
      );
      if (!_accept(e)) return;
      if (result['callType'] != (widget.video ? 'video' : 'audio'))
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      final old = _snapshot?['version'] as int?;
      if (old != null && (result['version'] as int) < old)
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      setState(() {
        _snapshot = result;
        _busy = false;
        _error = null;
      });
      if (_terminal) {
        _poll?.cancel();
        await _media.close();
      } else if (const {
            'accepted',
            'connecting',
            'active',
          }.contains(result['status']) &&
          _media.phase == CallMediaPhase.idle) {
        unawaited(_connectMedia());
      }
    } catch (error) {
      _fail(e, error);
    }
  }

  void _fail(int e, Object error) {
    if (!_accept(e)) return;
    final denied =
        error is HandoffFailure &&
        (error.issue == HandoffIssue.forbidden ||
            error.issue == HandoffIssue.reauthenticationRequired ||
            error.issue == HandoffIssue.sessionChanged);
    _poll?.cancel();
    unawaited(_media.close());
    setState(() {
      _busy = false;
      _denied = denied;
      _snapshot = denied ? null : _snapshot;
      _error = denied
          ? null
          : 'Call status is unavailable. Refresh to check before another action.';
    });
  }

  Future<void> _stop(CallAction action) async {
    if (_stopping || !_current || _snapshot == null || _terminal) return;
    _epoch++;
    _poll?.cancel();
    setState(() {
      _stopping = true;
      _stoppedLocally = true;
      _permissionMessage = null;
    });
    await _media.close();
    if (!mounted || !_current) return;
    setState(() {
      _busy = false;
      _error = null;
    });
    try {
      await _action(action);
    } finally {
      if (mounted) setState(() => _stopping = false);
    }
  }

  Future<void> _action(CallAction action) async {
    if (_busy || _error != null || !_current || _snapshot == null || _terminal)
      return;
    final e = _epoch;
    setState(() => _busy = true);
    try {
      if (action == CallAction.accept &&
          !await _permissions(requestBluetooth: true)) {
        if (_accept(e))
          setState(() {
            _busy = false;
            _permissionMessage = widget.video
                ? 'Microphone and camera permissions are required.'
                : 'Microphone permission is required.';
          });
        return;
      }
      if (!_accept(e)) return;
      if (action == CallAction.accept)
        setState(() => _permissionMessage = null);
      if (action != CallAction.accept) await _media.close();
      final result = await widget.api.transitionCall(
        widget.owner,
        module: _wire,
        callId: _id,
        action: action,
        expectedVersion: _snapshot!['version'] as int,
        authorizeAccess: _authorize,
      );
      if (!_accept(e)) return;
      setState(() {
        _snapshot = {..._snapshot!, ...result};
        _busy = false;
        _error = null;
      });
      if (_terminal) {
        _epoch++;
        _poll?.cancel();
        await _media.close();
      } else {
        await _refresh();
      }
    } catch (error) {
      _fail(e, error);
    }
  }

  Future<void> _connectMedia() async {
    if (_connectingMedia || !_current || _terminal) return;
    _connectingMedia = true;
    final e = _epoch;
    try {
      if (!await _permissions()) {
        if (_accept(e))
          setState(
            () => _permissionMessage = widget.video
                ? 'Microphone and camera permissions are required.'
                : 'Microphone permission is required.',
          );
        return;
      }
      if (!_accept(e)) return;
      if (_permissionMessage != null) setState(() => _permissionMessage = null);
      final raw = await widget.api.getCallParticipantToken(
        widget.owner,
        module: _wire,
        callId: _id,
        authorizeAccess: _authorize,
      );
      if (!_accept(e) || _terminal) return;
      final credentials = CallMediaCredentials.fromResponse(
        raw,
        ownProfileId: widget.ownProfileId,
      );
      // Token issuance can advance the server version to connecting.
      final snapshot = await widget.api.getCallSession(
        widget.owner,
        module: _wire,
        callId: _id,
        conversationId: widget.conversationId,
        authorizeAccess: _authorize,
      );
      if (!_accept(e) || _terminal) return;
      if (!const {
            'accepted',
            'connecting',
            'active',
          }.contains(snapshot['status']) ||
          snapshot['callType'] != (widget.video ? 'video' : 'audio') ||
          (snapshot['version'] as int) < (_snapshot!['version'] as int))
        return;
      setState(() => _snapshot = snapshot);
      await _media.connect(credentials, video: widget.video);
      if (!_accept(e) || _terminal) {
        await _media.close();
        return;
      }
      setState(() => _error = null);
    } catch (error) {
      if (_accept(e)) {
        if (error is HandoffFailure &&
            (error.issue == HandoffIssue.forbidden ||
                error.issue == HandoffIssue.reauthenticationRequired)) {
          _fail(e, error);
        } else {
          await _media.close();
          if (_accept(e))
            setState(
              () => _error =
                  'Media could not be connected. Refresh authorization to reconnect or end the call.',
            );
        }
      }
    } finally {
      _connectingMedia = false;
    }
  }

  Future<void> _mediaControl(bool camera) async {
    if (_mediaControlBusy ||
        !_current ||
        _terminal ||
        _media.phase != CallMediaPhase.connected)
      return;
    setState(() => _mediaControlBusy = true);
    try {
      if (camera) {
        if (!widget.video) return;
        await _media.camera(!_media.cameraEnabled);
      } else {
        await _media.microphone(!_media.microphoneEnabled);
      }
    } catch (_) {
      if (mounted && _current)
        setState(() => _error = 'Media control is unavailable.');
    } finally {
      if (mounted) setState(() => _mediaControlBusy = false);
    }
  }

  @override
  void dispose() {
    _epoch++;
    _poll?.cancel();
    widget.changes.removeListener(_changed);
    _snapshot = null;
    _media.removeListener(_mediaChanged);
    _media.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AudioCallPalette.forModule(widget.module);
    final status = _snapshot?['status'] as String?;
    final ringing = status == 'ringing' || status == 'initiated';
    final joined = const {
      'accepted',
      'connecting',
      'active',
      'disconnected',
    }.contains(status);
    final connected = _media.phase == CallMediaPhase.connected;
    final actions = <Widget>[
      if (joined && connected) ...[
        IconButton(
          tooltip: _media.microphoneEnabled
              ? 'Mute microphone'
              : 'Unmute microphone',
          onPressed: _mediaControlBusy || _stopping
              ? null
              : () => _mediaControl(false),
          icon: Icon(_media.microphoneEnabled ? Icons.mic : Icons.mic_off),
        ),
        if (widget.video)
          IconButton(
            tooltip: _media.cameraEnabled
                ? 'Turn camera off'
                : 'Turn camera on',
            onPressed: _mediaControlBusy || _stopping
                ? null
                : () => _mediaControl(true),
            icon: Icon(
              _media.cameraEnabled ? Icons.videocam : Icons.videocam_off,
            ),
          ),
      ],
      if (ringing && widget.callId != null) ...[
        FilledButton(
          onPressed: _busy || _stopping || _error != null
              ? null
              : () => _action(CallAction.accept),
          child: const Text('Accept'),
        ),
        OutlinedButton(
          onPressed: _stopping ? null : () => _stop(CallAction.reject),
          child: const Text('Decline'),
        ),
      ],
      if (ringing && widget.callId == null)
        FilledButton(
          onPressed: _stopping ? null : () => _stop(CallAction.cancel),
          child: const Text('Cancel call'),
        ),
      if (joined)
        FilledButton(
          onPressed: _stopping ? null : () => _stop(CallAction.end),
          child: const Text('End call'),
        ),
    ];
    return PopScope(
      canPop: _terminal || _snapshot == null || !_current || _stoppedLocally,
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          title: Text(widget.video ? 'Video call' : 'Audio call'),
          backgroundColor: palette.background,
          foregroundColor: palette.ink,
        ),
        bottomNavigationBar: !_current || actions.isEmpty
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: actions,
                  ),
                ),
              ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AudioCallVoicePill(
                    accent: palette.accent,
                    background: palette.background,
                    label: widget.video ? 'VIDEO CALL' : 'VOICE CALL',
                  ),
                  const SizedBox(height: 32),
                  Icon(
                    widget.video
                        ? Icons.videocam_outlined
                        : Icons.call_outlined,
                    size: 80,
                    color: palette.accent,
                  ),
                  const SizedBox(height: 24),
                  if (!_current)
                    const Text('Call access unavailable.')
                  else ...[
                    if (_busy) const LinearProgressIndicator(),
                    if (_stoppedLocally && !_terminal)
                      const Padding(
                        padding: EdgeInsets.all(8),
                        child: Text(
                          'Media stopped locally. Refresh to confirm the server call status.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    if (status != null)
                      Text(
                        connected
                            ? 'Connected'
                            : switch (status) {
                                'ringing' => 'Ringing',
                                'initiated' => 'Preparing call',
                                'accepted' => 'Call accepted',
                                'connecting' => 'Connecting',
                                'active' => 'Call session active',
                                'disconnected' => 'Connection interrupted',
                                'ended' => 'Call ended',
                                'rejected' => 'Call declined',
                                'cancelled' => 'Call cancelled',
                                'missed' => 'Missed call',
                                _ => 'Call failed',
                              },
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                    if (joined) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(switch (_media.phase) {
                          CallMediaPhase.connected => 'Media connected',
                          CallMediaPhase.connecting => 'Connecting media…',
                          CallMediaPhase.reconnecting => 'Reconnecting media…',
                          _ => 'Media is disconnected.',
                        }),
                      ),
                      if (widget.video && connected) ...[
                        SizedBox(height: 220, child: _media.remoteVideo()),
                        SizedBox(height: 120, child: _media.localVideo()),
                      ],
                      if (!connected && !_connectingMedia)
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () async {
                                  await _refresh();
                                  await _connectMedia();
                                },
                          child: const Text('Reconnect media'),
                        ),
                    ],
                    if (_permissionMessage != null)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          _permissionMessage!,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    if (_permissionMessage != null && _snapshot == null)
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () {
                                setState(() => _busy = true);
                                _start();
                              },
                        child: const Text('Retry permissions'),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(_error!, textAlign: TextAlign.center),
                      ),
                    if (_error != null || status == null)
                      OutlinedButton(
                        onPressed: _busy ? null : _refresh,
                        child: const Text('Refresh call status'),
                      ),
                  ],
                  if (_terminal ||
                      _snapshot == null ||
                      !_current ||
                      _stoppedLocally)
                    TextButton(
                      onPressed: () => Navigator.maybePop(context),
                      child: const Text('Return to chat'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
