import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../chat/domain/module_config.dart';
import '../widgets/audio_call_shared_widgets.dart';
import 'outgoing_audio_call_screen.dart' show AudioCallPresentationScope;

enum VideoLobbyState {
  ringing,
  incoming,
  permissionDenied,
  missed,
  unavailable,
  error
}

class OutgoingVideoCallScreen extends StatelessWidget {
  const OutgoingVideoCallScreen(
      {super.key, required this.moduleType, required this.scope, this.onCancel})
      : previewOnly = false,
        state = VideoLobbyState.unavailable;
  @visibleForTesting
  const OutgoingVideoCallScreen.preview(
      {super.key,
      required this.moduleType,
      required this.scope,
      required this.state,
      this.onCancel})
      : previewOnly = true;
  final AndrilModuleType moduleType;
  final ValueListenable<AudioCallPresentationScope?> scope;
  final VoidCallback? onCancel;
  final bool previewOnly;
  final VideoLobbyState state;
  @override
  Widget build(BuildContext context) => _VideoLobby(
      moduleType: moduleType,
      scope: scope,
      incoming: false,
      previewOnly: previewOnly,
      state: state,
      onPrimary: onCancel);
}

class IncomingVideoCallScreen extends StatelessWidget {
  const IncomingVideoCallScreen(
      {super.key,
      required this.moduleType,
      required this.scope,
      this.onAccept,
      this.onDecline})
      : previewOnly = false,
        state = VideoLobbyState.unavailable;
  @visibleForTesting
  const IncomingVideoCallScreen.preview(
      {super.key,
      required this.moduleType,
      required this.scope,
      required this.state,
      this.onAccept,
      this.onDecline})
      : previewOnly = true;
  final AndrilModuleType moduleType;
  final ValueListenable<AudioCallPresentationScope?> scope;
  final VoidCallback? onAccept, onDecline;
  final bool previewOnly;
  final VideoLobbyState state;
  @override
  Widget build(BuildContext context) => _VideoLobby(
      moduleType: moduleType,
      scope: scope,
      incoming: true,
      previewOnly: previewOnly,
      state: state,
      onPrimary: onAccept,
      onSecondary: onDecline);
}

class _VideoLobby extends StatefulWidget {
  const _VideoLobby(
      {required this.moduleType,
      required this.scope,
      required this.incoming,
      required this.previewOnly,
      required this.state,
      this.onPrimary,
      this.onSecondary});
  final AndrilModuleType moduleType;
  final ValueListenable<AudioCallPresentationScope?> scope;
  final bool incoming, previewOnly;
  final VideoLobbyState state;
  final VoidCallback? onPrimary, onSecondary;
  @override
  State<_VideoLobby> createState() => _VideoLobbyState();
}

class _VideoLobbyState extends State<_VideoLobby>
    with SingleTickerProviderStateMixin {
  late AudioCallPresentationScope? _initial;
  bool _invalid = false;
  late final AnimationController _pulse;
  bool get _scopeUsable =>
      widget.previewOnly &&
      !_invalid &&
      _initial != null &&
      _initial!.moduleType == widget.moduleType &&
      identical(widget.scope.value, _initial);
  bool get _allowed => _scopeUsable && widget.state == VideoLobbyState.incoming;
  @override
  void initState() {
    super.initState();
    _initial = widget.scope.value;
    _invalid = _initial == null || _initial!.moduleType != widget.moduleType;
    widget.scope.addListener(_changed);
    _pulse =
        AnimationController(vsync: this, duration: const Duration(seconds: 2));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_allowed && !MediaQuery.disableAnimationsOf(context))
      _pulse.repeat(reverse: true);
    else
      _pulse.stop();
  }

  void _changed() {
    if (identical(widget.scope.value, _initial)) return;
    if (mounted)
      setState(() => _invalid = true);
    else
      _invalid = true;
    _pulse.stop();
  }

  @override
  void dispose() {
    widget.scope.removeListener(_changed);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AudioCallPalette.forModule(widget.moduleType);
    final incoming = _allowed;
    final hasPeer = _scopeUsable;
    final title = !widget.previewOnly || _invalid
        ? 'Video calling unavailable'
        : switch (widget.state) {
            VideoLobbyState.ringing => 'Calling…',
            VideoLobbyState.incoming => 'Incoming video call',
            VideoLobbyState.permissionDenied => 'Camera permission denied',
            VideoLobbyState.missed => 'Call missed',
            VideoLobbyState.unavailable => 'Video calling unavailable',
            VideoLobbyState.error => 'Call could not connect'
          };
    return Scaffold(
        backgroundColor: p.background,
        body: DecoratedBox(
            decoration: BoxDecoration(
                gradient: RadialGradient(
                    center: const Alignment(.308, -.26),
                    radius: 1.25,
                    colors: [
                  Color.lerp(p.background, p.accent, .12)!,
                  p.background
                ],
                    stops: const [
                  0,
                  .68
                ])),
            child: SafeArea(
                child: Column(children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 16, 8),
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: AudioCallBackButton(
                          color: p.ink,
                          onPressed: () => Navigator.of(context).maybePop()))),
              Expanded(
                  child: SingleChildScrollView(
                      child: Center(
                          child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AudioCallVoicePill(
                                        accent: p.accent,
                                        background: p.background,
                                        label: 'VIDEO CALL'),
                                    if (hasPeer)
                                      AudioCallRecipientAvatar(
                                          asset: _initial!.recipientAvatarAsset,
                                          size: audioCallAvatarSize(
                                              MediaQuery.sizeOf(context).width),
                                          accent: p.accent,
                                          pulse: _pulse,
                                          semanticLabel: incoming
                                              ? 'Caller profile photo'
                                              : 'Recipient profile photo')
                                    else
                                      const Padding(
                                          padding: EdgeInsets.all(36),
                                          child: Icon(Icons.videocam_outlined,
                                              size: 64)),
                                    if (hasPeer)
                                      Text(_initial!.recipientDisplayName,
                                          style: TextStyle(
                                              color: p.ink,
                                              fontSize: audioCallNameSize(
                                                  MediaQuery.sizeOf(context)
                                                      .width),
                                              fontWeight: FontWeight.w800)),
                                    const SizedBox(height: 16),
                                    Text(title,
                                        key: const Key(
                                            'video-call-lobby-status'),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            color: p.ink,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700)),
                                    Text(
                                        incoming
                                            ? '${_initial!.recipientDisplayName} is calling you'
                                            : hasPeer
                                                ? 'Waiting for a response'
                                                : 'Production calling is unavailable',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            color: p.ink.withValues(alpha: .7)))
                                  ]))))),
              Padding(
                  padding: const EdgeInsets.only(bottom: 48),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.incoming) ...[
                          _button(
                              Icons.call,
                              'Accept video call',
                              incoming ? widget.onPrimary : null,
                              const Color(0xFF20B43C)),
                          const SizedBox(width: 28)
                        ],
                        _button(
                            Icons.call_end,
                            widget.incoming
                                ? 'Decline video call'
                                : 'Cancel video call',
                            _scopeUsable
                                ? widget.onSecondary ?? widget.onPrimary
                                : null,
                            const Color(0xFFEF303B))
                      ]))
            ]))));
  }

  Widget _button(
          IconData icon, String label, VoidCallback? action, Color color) =>
      AudioCallIconButton(
          icon: icon,
          label: label,
          onPressed: action,
          foreground: Colors.white,
          size: 58,
          background: color);
}
