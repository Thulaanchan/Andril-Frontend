import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../chat/domain/module_config.dart';
import '../widgets/audio_call_shared_widgets.dart';

/// Display-only identities from the active, trusted private module profile.
/// It carries no account ID, signaling token, or call credential.
@immutable
class AudioCallPresentationScope {
  const AudioCallPresentationScope({
    required this.moduleType,
    required this.callerDisplayName,
    required this.recipientDisplayName,
    required this.recipientAvatarAsset,
  });

  final AndrilModuleType moduleType;
  final String callerDisplayName;
  final String recipientDisplayName;
  final String recipientAvatarAsset;
}

/// UI states only; this feature has no call signaling or RTC transport.
enum OutgoingAudioCallState {
  preparing,
  ringing,
  permissionDenied,
  unavailable,
  error,
}

/// Outgoing audio-call presentation. The production constructor is fail-closed.
/// Controlled preview states are available only through the test-only factory.
class OutgoingAudioCallScreen extends StatefulWidget {
  const OutgoingAudioCallScreen({
    super.key,
    required this.moduleType,
    required this.scope,
    this.onCancel,
  })  : _previewOnly = false,
        _state = OutgoingAudioCallState.unavailable;

  @visibleForTesting
  const OutgoingAudioCallScreen.preview({
    super.key,
    required this.moduleType,
    required this.scope,
    required OutgoingAudioCallState state,
    this.onCancel,
  })  : _previewOnly = true,
        _state = state;

  final AndrilModuleType moduleType;
  final ValueListenable<AudioCallPresentationScope?> scope;
  final VoidCallback? onCancel;
  final bool _previewOnly;
  final OutgoingAudioCallState _state;

  @override
  State<OutgoingAudioCallScreen> createState() =>
      _OutgoingAudioCallScreenState();
}

class _OutgoingAudioCallScreenState extends State<OutgoingAudioCallScreen>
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
  void didUpdateWidget(covariant OutgoingAudioCallScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope != widget.scope) {
      oldWidget.scope.removeListener(_handleScopeChange);
      widget.scope.addListener(_handleScopeChange);
      _invalidateScope();
    }
    _syncPulseAnimation();
  }

  void _syncPulseAnimation() {
    if (_isRinging && !_animationsDisabled) {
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

  bool get _isRinging =>
      !_scopeInvalidated &&
      _visibleScope != null &&
      widget._previewOnly &&
      widget._state == OutgoingAudioCallState.ringing;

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

  void _cancel() {
    final callback = widget.onCancel;
    if (callback != null) {
      callback();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AudioCallPalette.forModule(widget.moduleType);
    final scopeIsUsable = !_scopeInvalidated &&
        _visibleScope != null &&
        _visibleScope!.moduleType == widget.moduleType &&
        identical(widget.scope.value, _initialScope);
    final previewState = scopeIsUsable && widget._previewOnly;
    final state =
        previewState ? widget._state : OutgoingAudioCallState.unavailable;
    final showRecipient = previewState &&
        (state == OutgoingAudioCallState.preparing ||
            state == OutgoingAudioCallState.ringing);
    final moduleName = audioCallModuleName(widget.moduleType);
    final content = _stateCopy(state, scopeIsUsable: scopeIsUsable);

    return Scaffold(
      backgroundColor: colors.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(.308, -.26),
            radius: 1.25,
            colors: [
              Color.lerp(colors.background, colors.accent, .12)!,
              colors.background,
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
                    color: colors.ink,
                    onPressed: _cancel,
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
                                accent: colors.accent,
                                background: colors.background,
                              ),
                              const SizedBox(height: 10),
                              if (showRecipient)
                                AudioCallRecipientAvatar(
                                  asset: _visibleScope!.recipientAvatarAsset,
                                  size: audioCallAvatarSize(
                                      MediaQuery.sizeOf(context).width),
                                  accent: colors.accent,
                                  pulse: _pulseController,
                                )
                              else
                                _StateIcon(
                                  icon: content.icon,
                                  color: colors.accent,
                                ),
                              const SizedBox(height: 15),
                              Semantics(
                                key: const Key('audio-call-status'),
                                container: true,
                                liveRegion: true,
                                label: _statusAnnouncement(
                                  moduleName: moduleName,
                                  caller: showRecipient
                                      ? _visibleScope!.callerDisplayName
                                      : null,
                                  recipient: showRecipient
                                      ? _visibleScope!.recipientDisplayName
                                      : null,
                                  state: content.title,
                                  previewOnly: previewState,
                                ),
                                child: Column(
                                  children: [
                                    if (showRecipient)
                                      Text(
                                        _visibleScope!.recipientDisplayName,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: colors.ink,
                                          fontSize: audioCallNameSize(
                                              MediaQuery.sizeOf(context).width),
                                          height: 1.12,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -.7,
                                        ),
                                      ),
                                    const SizedBox(height: 12),
                                    Text(
                                      content.title,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: colors.ink,
                                        fontSize: 20,
                                        height: 1.2,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      showRecipient
                                          ? 'Outgoing call · waiting for ${_visibleScope!.recipientDisplayName}'
                                          : content.message,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Color.lerp(
                                            colors.ink, Colors.white, .28),
                                        fontSize: 12,
                                        height: 1.45,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!previewState) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'Production calling is unavailable.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Color.lerp(
                                        colors.ink, Colors.white, .28),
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
              _CallControls(
                accent: colors.accent,
                onCancel: _cancel,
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
                    color: colors.ink.withValues(alpha: .78),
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

class _StateIcon extends StatelessWidget {
  const _StateIcon({required this.icon, required this.color});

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

class _CallControls extends StatelessWidget {
  const _CallControls({required this.accent, required this.onCancel});

  final Color accent;
  final VoidCallback onCancel;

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
              key: const Key('audio-call-return'),
              icon: Icons.chat_bubble_outline,
              label: 'Return to chat',
              onPressed: onCancel,
              foreground: const Color(0xFF182B42),
              size: 58,
              background: Colors.white,
              border: const Color(0xFFCDD5E4),
              shadow: const Color(0x1213264B),
            ),
            SizedBox(width: MediaQuery.sizeOf(context).width * .0654),
            Semantics(
              button: true,
              enabled: false,
              label: 'Call action unavailable in preview',
              child: IgnorePointer(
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
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF20B43C),
                          ),
                          child: Center(
                            child:
                                Icon(Icons.call, color: Colors.white, size: 32),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(width: MediaQuery.sizeOf(context).width * .0654),
            AudioCallIconButton(
              key: const Key('audio-call-cancel'),
              icon: Icons.call_end,
              label: 'Cancel outgoing audio call',
              onPressed: onCancel,
              foreground: Colors.white,
              size: 58,
              background: const Color(0xFFEF303B),
            ),
          ],
        ),
      );
}

String _statusAnnouncement({
  required String moduleName,
  required String? caller,
  required String? recipient,
  required String state,
  required bool previewOnly,
}) {
  final participants =
      caller == null || recipient == null ? '' : ' from $caller to $recipient';
  final preview = previewOnly ? ' Preview only; no call is being placed.' : '';
  return '$moduleName audio call$participants. $state.$preview';
}

({String title, String message, IconData icon}) _stateCopy(
  OutgoingAudioCallState state, {
  required bool scopeIsUsable,
}) {
  if (!scopeIsUsable) {
    return (
      title: 'Calling unavailable',
      message: 'A valid module session is not available for this call.',
      icon: Icons.call_end,
    );
  }

  return switch (state) {
    OutgoingAudioCallState.preparing => (
        title: 'Preparing call…',
        message: 'Outgoing audio call preview',
        icon: Icons.call,
      ),
    OutgoingAudioCallState.ringing => (
        title: 'Calling…',
        message: 'Outgoing audio call preview',
        icon: Icons.call,
      ),
    OutgoingAudioCallState.permissionDenied => (
        title: 'Permission denied',
        message: 'Required microphone permission is unavailable.',
        icon: Icons.mic_off,
      ),
    OutgoingAudioCallState.unavailable => (
        title: 'Calling unavailable',
        message: 'Calling is unavailable until secure call services are ready.',
        icon: Icons.call_end,
      ),
    OutgoingAudioCallState.error => (
        title: 'Call could not be prepared',
        message: 'Return to chat and try again later.',
        icon: Icons.error_outline,
      ),
  };
}
