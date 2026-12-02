import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../chat/domain/module_config.dart';
import '../widgets/audio_call_shared_widgets.dart';
import 'outgoing_audio_call_screen.dart' show AudioCallPresentationScope;

enum CallExperienceState {
  active,
  reconnecting,
  ended,
  missed,
  permissionDenied,
  unavailable,
  error
}

/// Shared active and video-call UI. Production construction is fail-closed;
/// preview constructors are intended for controlled tests and visual review.
class CallExperienceScreen extends StatefulWidget {
  const CallExperienceScreen(
      {super.key,
      required this.moduleType,
      required this.scope,
      required this.video,
      this.onReturnToChat})
      : previewOnly = false,
        initialState = CallExperienceState.unavailable;
  @visibleForTesting
  const CallExperienceScreen.preview(
      {super.key,
      required this.moduleType,
      required this.scope,
      required this.video,
      this.onReturnToChat,
      this.initialState = CallExperienceState.active})
      : previewOnly = true;
  final AndrilModuleType moduleType;
  final ValueListenable<AudioCallPresentationScope?> scope;
  final bool video, previewOnly;
  final CallExperienceState initialState;
  final VoidCallback? onReturnToChat;
  @override
  State<CallExperienceScreen> createState() => _CallExperienceScreenState();
}

class _CallExperienceScreenState extends State<CallExperienceScreen> {
  late final AudioCallPresentationScope? _initial;
  AudioCallPresentationScope? _visible;
  bool _invalid = false,
      _muted = false,
      _speaker = true,
      _camera = true,
      _frontCamera = true,
      _chat = false;
  int _seconds = 0;
  Timer? _timer;
  CallExperienceState _state = CallExperienceState.unavailable;
  bool get _valid =>
      !_invalid &&
      _visible != null &&
      _visible!.moduleType == widget.moduleType &&
      identical(widget.scope.value, _initial);
  bool get _active =>
      widget.previewOnly && _valid && _state == CallExperienceState.active;
  @override
  void initState() {
    super.initState();
    _initial = widget.scope.value;
    _visible = _initial;
    _invalid = _initial == null || _initial.moduleType != widget.moduleType;
    _state = widget.previewOnly
        ? widget.initialState
        : CallExperienceState.unavailable;
    widget.scope.addListener(_scopeChanged);
    _startTimer();
  }

  void _startTimer() {
    if (_active)
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && _active) setState(() => _seconds++);
      });
  }

  @override
  void didUpdateWidget(covariant CallExperienceScreen old) {
    super.didUpdateWidget(old);
    if (old.scope != widget.scope) {
      old.scope.removeListener(_scopeChanged);
      widget.scope.addListener(_scopeChanged);
      _invalidate();
    }
  }

  void _scopeChanged() {
    if (!_valid) _invalidate();
  }

  void _invalidate() {
    _timer?.cancel();
    if (!mounted) {
      _invalid = true;
      _visible = null;
      return;
    }
    setState(() {
      _invalid = true;
      _visible = null;
      _chat = false;
      _state = CallExperienceState.unavailable;
    });
  }

  @override
  void dispose() {
    widget.scope.removeListener(_scopeChanged);
    _timer?.cancel();
    super.dispose();
  }

  void _end(CallExperienceState state) {
    if (!_active) return;
    _timer?.cancel();
    setState(() => _state = state);
  }

  String get _duration =>
      '${(_seconds ~/ 60).toString().padLeft(2, '0')}:${(_seconds % 60).toString().padLeft(2, '0')}';
  @override
  Widget build(BuildContext context) {
    final palette = AudioCallPalette.forModule(widget.moduleType);
    final video = widget.video;
    final usable = _valid && widget.previewOnly;
    final name = usable ? _visible!.recipientDisplayName : null;
    if (_chat && _active) {
      return Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          title: Text('${audioCallModuleName(widget.moduleType)} chat'),
          actions: [
            TextButton(
              key: const Key('return-to-call-banner'),
              onPressed: () => setState(() => _chat = false),
              child: Text(
                  'Return to ${video ? 'video' : 'audio'} call · $_duration'),
            ),
          ],
        ),
        body: const Center(child: Text('Preview chat')),
      );
    }
    final status = !usable
        ? 'Calling unavailable'
        : switch (_state) {
            CallExperienceState.active => _duration,
            CallExperienceState.reconnecting => 'Reconnecting…',
            CallExperienceState.ended => 'Call ended',
            CallExperienceState.missed => 'Call missed',
            CallExperienceState.permissionDenied => 'Permission denied',
            CallExperienceState.unavailable => 'Calling unavailable',
            CallExperienceState.error => 'Call could not connect',
          };
    return Scaffold(
      backgroundColor: palette.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(.308, -.26),
            radius: 1.25,
            colors: [
              Color.lerp(palette.background, palette.accent, .12)!,
              palette.background
            ],
            stops: const [0, .68],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              if (video && usable && _active)
                Positioned.fill(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        _visible!.recipientAvatarAsset,
                        fit: BoxFit.cover,
                        semanticLabel: 'Remote caller video preview',
                        errorBuilder: (context, error, stackTrace) =>
                            ColoredBox(color: palette.ink),
                      ),
                      ColoredBox(color: Colors.black.withValues(alpha: .38)),
                      Center(
                        child: Icon(Icons.person,
                            size: 110,
                            color: Colors.white.withValues(alpha: .25)),
                      ),
                    ],
                  ),
                ),
              if (video && usable && _active)
                Positioned(
                  top: 18,
                  right: 18,
                  child: Container(
                    width: 92,
                    height: 138,
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: .45),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Center(
                        child: Icon(
                            _camera ? Icons.person_outline : Icons.videocam_off,
                            color: Colors.white,
                            size: 34)),
                  ),
                ),
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 16, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AudioCallBackButton(
                        color: video && _active ? Colors.white : palette.ink,
                        onPressed: () => widget.onReturnToChat?.call(),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Transform.translate(
                        offset:
                            Offset(MediaQuery.sizeOf(context).width * .154, 0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AudioCallVoicePill(
                                accent: video && _active
                                    ? Colors.white
                                    : palette.accent,
                                background: palette.background,
                                label: video ? 'VIDEO CALL' : 'VOICE CALL'),
                            if (!video || !_active || !usable) ...[
                              if (name != null)
                                AudioCallRecipientAvatar(
                                    asset: _visible!.recipientAvatarAsset,
                                    size: audioCallAvatarSize(
                                        MediaQuery.sizeOf(context).width),
                                    accent: palette.accent,
                                    pulse: const AlwaysStoppedAnimation(0)),
                              if (name != null)
                                Text(name,
                                    style: TextStyle(
                                        color: palette.ink,
                                        fontSize: audioCallNameSize(
                                            MediaQuery.sizeOf(context).width),
                                        fontWeight: FontWeight.w800)),
                              const SizedBox(height: 16),
                            ],
                            Text(status,
                                key: const Key('call-experience-status'),
                                style: TextStyle(
                                    color: video && _active
                                        ? Colors.white
                                        : palette.ink,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700)),
                            if (!widget.previewOnly)
                              Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                      'Production calling is unavailable',
                                      style: TextStyle(color: palette.ink))),
                            if (usable &&
                                _state == CallExperienceState.reconnecting)
                              TextButton(
                                  onPressed: () => setState(() =>
                                      _state = CallExperienceState.active),
                                  child: const Text('Retry connection')),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_active)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 32,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _control(
                          _muted ? Icons.mic_off : Icons.mic,
                          _muted ? 'Unmute microphone' : 'Mute microphone',
                          () => setState(() => _muted = !_muted)),
                      _control(
                          _speaker ? Icons.volume_up : Icons.hearing,
                          _speaker ? 'Use earpiece' : 'Use speaker',
                          () => setState(() => _speaker = !_speaker)),
                      if (video) ...[
                        _control(
                            _camera ? Icons.videocam : Icons.videocam_off,
                            _camera ? 'Turn camera off' : 'Turn camera on',
                            () => setState(() => _camera = !_camera)),
                        _control(
                            Icons.cameraswitch,
                            _frontCamera
                                ? 'Flip to rear camera'
                                : 'Flip to front camera',
                            () => setState(() => _frontCamera = !_frontCamera)),
                      ],
                      _control(Icons.chat_bubble_outline, 'Return to chat',
                          () => setState(() => _chat = true)),
                      _control(Icons.call_end, 'End call',
                          () => _end(CallExperienceState.ended),
                          danger: true),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _control(IconData icon, String label, VoidCallback tap,
          {bool danger = false}) =>
      Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: AudioCallIconButton(
              icon: icon,
              label: label,
              onPressed: tap,
              foreground: Colors.white,
              size: 48,
              background:
                  danger ? const Color(0xFFEF303B) : const Color(0xAA243247)));
}

class ActiveAudioCallScreen extends StatelessWidget {
  const ActiveAudioCallScreen(
      {super.key,
      required this.moduleType,
      required this.scope,
      this.onReturnToChat})
      : previewOnly = false;
  @visibleForTesting
  const ActiveAudioCallScreen.preview(
      {super.key,
      required this.moduleType,
      required this.scope,
      this.onReturnToChat})
      : previewOnly = true;
  final AndrilModuleType moduleType;
  final ValueListenable<AudioCallPresentationScope?> scope;
  final VoidCallback? onReturnToChat;
  final bool previewOnly;
  @override
  Widget build(BuildContext c) => previewOnly
      ? CallExperienceScreen.preview(
          moduleType: moduleType,
          scope: scope,
          video: false,
          onReturnToChat: onReturnToChat)
      : CallExperienceScreen(
          moduleType: moduleType,
          scope: scope,
          video: false,
          onReturnToChat: onReturnToChat);
}

class ActiveVideoCallScreen extends StatelessWidget {
  const ActiveVideoCallScreen(
      {super.key,
      required this.moduleType,
      required this.scope,
      this.onReturnToChat})
      : previewOnly = false;
  @visibleForTesting
  const ActiveVideoCallScreen.preview(
      {super.key,
      required this.moduleType,
      required this.scope,
      this.onReturnToChat})
      : previewOnly = true;
  final AndrilModuleType moduleType;
  final ValueListenable<AudioCallPresentationScope?> scope;
  final VoidCallback? onReturnToChat;
  final bool previewOnly;
  @override
  Widget build(BuildContext c) => previewOnly
      ? CallExperienceScreen.preview(
          moduleType: moduleType,
          scope: scope,
          video: true,
          onReturnToChat: onReturnToChat)
      : CallExperienceScreen(
          moduleType: moduleType,
          scope: scope,
          video: true,
          onReturnToChat: onReturnToChat);
}
