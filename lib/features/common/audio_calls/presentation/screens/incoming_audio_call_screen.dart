import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../chat/domain/module_config.dart';
import '../widgets/audio_call_shared_widgets.dart';
import 'outgoing_audio_call_screen.dart' show AudioCallPresentationScope;

enum IncomingAudioCallState {
  incoming,
  permissionRequired,
  permissionDenied,
  unavailable,
  error,
}

/// Incoming-call presentation. Production construction remains unavailable
/// until an authenticated signaling source can establish the call scope.
class IncomingAudioCallScreen extends StatefulWidget {
  const IncomingAudioCallScreen({
    super.key,
    required this.moduleType,
    required this.scope,
    this.onAccept,
    this.onDecline,
    this.onRequestPermission,
    this.onReturnToChat,
  })  : _previewOnly = false,
        _state = IncomingAudioCallState.unavailable;

  @visibleForTesting
  const IncomingAudioCallScreen.preview({
    super.key,
    required this.moduleType,
    required this.scope,
    required IncomingAudioCallState state,
    this.onAccept,
    this.onDecline,
    this.onRequestPermission,
    this.onReturnToChat,
  })  : _previewOnly = true,
        _state = state;

  final AndrilModuleType moduleType;
  final ValueListenable<AudioCallPresentationScope?> scope;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onRequestPermission;
  final VoidCallback? onReturnToChat;
  final bool _previewOnly;
  final IncomingAudioCallState _state;

  @override
  State<IncomingAudioCallScreen> createState() =>
      _IncomingAudioCallScreenState();
}

class _IncomingAudioCallScreenState extends State<IncomingAudioCallScreen>
    with SingleTickerProviderStateMixin {
  AudioCallPresentationScope? _initialScope;
  AudioCallPresentationScope? _visibleScope;
  bool _scopeInvalidated = false;
  bool _animationsDisabled = false;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _initialScope = widget.scope.value;
    _visibleScope = _initialScope;
    _scopeInvalidated =
        _initialScope == null || _initialScope!.moduleType != widget.moduleType;
    widget.scope.addListener(_handleScopeChange);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animationsDisabled = MediaQuery.disableAnimationsOf(context);
    _syncPulseAnimation();
  }

  @override
  void didUpdateWidget(covariant IncomingAudioCallScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope != widget.scope) {
      oldWidget.scope.removeListener(_handleScopeChange);
      widget.scope.addListener(_handleScopeChange);
      _invalidateScope();
    }
    _syncPulseAnimation();
  }

  bool get _isIncoming =>
      !_scopeInvalidated &&
      widget._previewOnly &&
      widget._state == IncomingAudioCallState.incoming &&
      _scopeIsCurrent;

  bool get _scopeIsCurrent =>
      !_scopeInvalidated &&
      _visibleScope != null &&
      _visibleScope!.moduleType == widget.moduleType &&
      identical(widget.scope.value, _initialScope);

  void _syncPulseAnimation() {
    if (_isIncoming && !_animationsDisabled) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    widget.scope.removeListener(_handleScopeChange);
    _pulseController.dispose();
    super.dispose();
  }

  void _handleScopeChange() {
    if (_scopeInvalidated || identical(widget.scope.value, _initialScope)) {
      return;
    }
    _invalidateScope();
  }

  void _invalidateScope() {
    _pulseController.stop();
    if (!mounted) {
      _scopeInvalidated = true;
      _visibleScope = null;
      return;
    }
    setState(() {
      _scopeInvalidated = true;
      _visibleScope = null;
    });
  }

  void _returnToChat() {
    final callback = widget.onReturnToChat;
    if (callback != null) {
      callback();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _decline() {
    if (!_isIncoming) {
      _returnToChat();
      return;
    }
    final callback = widget.onDecline;
    if (callback != null) {
      callback();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _accept() {
    if (!_isIncoming) return;
    widget.onAccept?.call();
  }

  void _requestPermission() {
    if (!_scopeIsCurrent || !widget._previewOnly) return;
    widget.onRequestPermission?.call();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AudioCallPalette.forModule(widget.moduleType);
    final showIncoming = _isIncoming;
    final state = _scopeIsCurrent && widget._previewOnly
        ? widget._state
        : IncomingAudioCallState.unavailable;
    final moduleName = audioCallModuleName(widget.moduleType);
    final copy = _incomingCallCopy(state, scopeIsUsable: _scopeIsCurrent);

    return Scaffold(
      backgroundColor: palette.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(.308, -.26),
            radius: 1.25,
            colors: [
              Color.lerp(palette.background, palette.accent, .12)!,
              palette.background,
            ],
            stops: const [0, .68],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 16, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AudioCallBackButton(
                    color: palette.ink,
                    onPressed: _returnToChat,
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    padding: EdgeInsets.only(
                      top: (MediaQuery.sizeOf(context).height * .05)
                          .clamp(10, 37),
                      left: 16,
                      right: 16,
                      bottom: 16,
                    ),
                    child: Center(
                      child: Transform.translate(
                        offset: Offset(
                          MediaQuery.sizeOf(context).width * .154,
                          0,
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            children: [
                              AudioCallVoicePill(
                                accent: palette.accent,
                                background: palette.background,
                              ),
                              const SizedBox(height: 10),
                              if (showIncoming)
                                AudioCallRecipientAvatar(
                                  asset: _visibleScope!.recipientAvatarAsset,
                                  size: audioCallAvatarSize(
                                    MediaQuery.sizeOf(context).width,
                                  ),
                                  accent: palette.accent,
                                  pulse: _pulseController,
                                  semanticLabel: 'Caller profile photo',
                                )
                              else
                                _IncomingStateIcon(
                                  icon: copy.icon,
                                  color: palette.accent,
                                ),
                              const SizedBox(height: 15),
                              Semantics(
                                key: const Key('incoming-audio-call-status'),
                                container: true,
                                liveRegion: true,
                                label: _incomingAnnouncement(
                                  moduleName: moduleName,
                                  caller: showIncoming
                                      ? _visibleScope!.recipientDisplayName
                                      : null,
                                  state: copy.title,
                                  previewOnly: widget._previewOnly,
                                ),
                                child: Column(
                                  children: [
                                    if (showIncoming)
                                      Text(
                                        _visibleScope!.recipientDisplayName,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: palette.ink,
                                          fontSize: audioCallNameSize(
                                            MediaQuery.sizeOf(context).width,
                                          ),
                                          height: 1.12,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -.7,
                                        ),
                                      ),
                                    const SizedBox(height: 12),
                                    Text(
                                      copy.title,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: palette.ink,
                                        fontSize: 20,
                                        height: 1.2,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 17),
                                    Text(
                                      showIncoming
                                          ? '${_visibleScope!.recipientDisplayName} is calling you'
                                          : copy.message,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Color.lerp(
                                            palette.ink, Colors.white, .28),
                                        fontSize: 12,
                                        height: 1.45,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!widget._previewOnly) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'Production calling is unavailable.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Color.lerp(
                                        palette.ink, Colors.white, .28),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(MediaQuery.sizeOf(context).width * .154, 0),
                child: _IncomingCallControls(
                  onReturnToChat: _returnToChat,
                  onAccept:
                      _isIncoming && widget.onAccept != null ? _accept : null,
                  onDecline: _isIncoming && widget.onDecline != null
                      ? _decline
                      : _returnToChat,
                  onRequestPermission:
                      state == IncomingAudioCallState.permissionRequired &&
                              widget._previewOnly &&
                              widget.onRequestPermission != null
                          ? _requestPermission
                          : null,
                  permissionRequired:
                      state == IncomingAudioCallState.permissionRequired,
                  accent: palette.accent,
                ),
              ),
              Transform.translate(
                offset: Offset(MediaQuery.sizeOf(context).width * .154, 0),
                child: Container(
                  width: (MediaQuery.sizeOf(context).width * .31 * 1.308)
                      .clamp(0, 130)
                      .toDouble(),
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 9),
                  decoration: BoxDecoration(
                    color: palette.ink.withValues(alpha: .78),
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IncomingStateIcon extends StatelessWidget {
  const _IncomingStateIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 42, 0, 37),
        child: CircleAvatar(
          radius: 46,
          backgroundColor: color.withValues(alpha: .1),
          foregroundColor: color,
          child: Icon(icon, size: 42),
        ),
      );
}

class _IncomingCallControls extends StatelessWidget {
  const _IncomingCallControls({
    required this.onReturnToChat,
    required this.onAccept,
    required this.onDecline,
    required this.onRequestPermission,
    required this.permissionRequired,
    required this.accent,
  });

  final VoidCallback onReturnToChat;
  final VoidCallback? onAccept;
  final VoidCallback onDecline;
  final VoidCallback? onRequestPermission;
  final bool permissionRequired;
  final Color accent;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          (MediaQuery.sizeOf(context).height * .08).clamp(35, 70),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AudioCallIconButton(
              key: const Key('incoming-audio-call-return'),
              icon: Icons.chat_bubble_outline,
              label: 'Return to chat',
              onPressed: onReturnToChat,
              foreground: const Color(0xFF182B42),
              size: 58,
              background: Colors.white,
              border: const Color(0xFFCDD5E4),
              shadow: const Color(0x1213264B),
            ),
            SizedBox(width: MediaQuery.sizeOf(context).width * .0654),
            Semantics(
              button: true,
              enabled: onAccept != null || onRequestPermission != null,
              label: permissionRequired
                  ? 'Request microphone permission'
                  : 'Accept incoming audio call',
              child: SizedBox(
                width: 70,
                height: 70,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: -6,
                      top: -6,
                      child: Container(
                        width: 82,
                        height: 82,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.fromBorderSide(
                            BorderSide(color: Color(0xFFF2A900), width: 3),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x3216A34A),
                              blurRadius: 18,
                              offset: Offset(0, 7),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Material(
                        color: const Color(0xFF20B43C),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: onRequestPermission ?? onAccept,
                          child: Center(
                            child: Icon(
                              permissionRequired ? Icons.mic : Icons.call,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: MediaQuery.sizeOf(context).width * .0654),
            AudioCallIconButton(
              key: const Key('incoming-audio-call-decline'),
              icon: Icons.call_end,
              label: 'Decline incoming audio call',
              onPressed: onDecline,
              foreground: Colors.white,
              size: 58,
              background: const Color(0xFFEF303B),
            ),
          ],
        ),
      );
}

String _incomingAnnouncement({
  required String moduleName,
  required String? caller,
  required String state,
  required bool previewOnly,
}) {
  final callerText = caller == null ? '' : ' from $caller';
  final previewText =
      previewOnly ? ' Preview only; no call is being placed.' : '';
  return '$moduleName audio call$callerText. $state.$previewText';
}

({String title, String message, IconData icon}) _incomingCallCopy(
  IncomingAudioCallState state, {
  required bool scopeIsUsable,
}) {
  if (!scopeIsUsable) {
    return (
      title: 'Incoming calls unavailable',
      message: 'A valid module session is not available for this call.',
      icon: Icons.call_end,
    );
  }
  return switch (state) {
    IncomingAudioCallState.incoming => (
        title: 'Incoming call',
        message: '',
        icon: Icons.call,
      ),
    IncomingAudioCallState.permissionRequired => (
        title: 'Permission required',
        message: 'Allow microphone access to answer this call.',
        icon: Icons.mic_none,
      ),
    IncomingAudioCallState.permissionDenied => (
        title: 'Permission denied',
        message: 'Required microphone permission is unavailable.',
        icon: Icons.mic_off,
      ),
    IncomingAudioCallState.unavailable => (
        title: 'Incoming calls unavailable',
        message: 'Calling is unavailable until secure call services are ready.',
        icon: Icons.call_end,
      ),
    IncomingAudioCallState.error => (
        title: 'Call could not be answered',
        message: 'Return to chat and try again later.',
        icon: Icons.error_outline,
      ),
  };
}
