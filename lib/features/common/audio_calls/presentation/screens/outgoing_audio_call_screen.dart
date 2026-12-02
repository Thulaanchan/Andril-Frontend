import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../chat/domain/module_config.dart';

/// Display-only participant context supplied by an authorized module scope.
/// It contains no account identifier or call credentials.
@immutable
class AudioCallPresentationScope {
  const AudioCallPresentationScope({
    required this.moduleType,
    required this.callerDisplayName,
    required this.recipientDisplayName,
  });

  final AndrilModuleType moduleType;
  final String callerDisplayName;
  final String recipientDisplayName;
}

/// Static presentation states. This screen does not create or signal a call.
enum OutgoingAudioCallState {
  preparing,
  ringing,
  permissionDenied,
  unavailable,
  error,
}

/// Outgoing call UI foundation. Production composition stays unavailable until
/// an authorized signaling and RTC integration supplies a valid scoped state.
class OutgoingAudioCallScreen extends StatefulWidget {
  const OutgoingAudioCallScreen({
    super.key,
    required this.moduleType,
    required this.scope,
    this.state = OutgoingAudioCallState.unavailable,
    this.onCancel,
  });

  final AndrilModuleType moduleType;
  final ValueListenable<AudioCallPresentationScope?> scope;
  final OutgoingAudioCallState state;
  final VoidCallback? onCancel;

  @override
  State<OutgoingAudioCallScreen> createState() =>
      _OutgoingAudioCallScreenState();
}

class _OutgoingAudioCallScreenState extends State<OutgoingAudioCallScreen> {
  AudioCallPresentationScope? _initialScope;
  AudioCallPresentationScope? _visibleScope;
  bool _scopeInvalidated = false;

  @override
  void initState() {
    super.initState();
    _initialScope = widget.scope.value;
    _visibleScope = _initialScope;
    _scopeInvalidated =
        _initialScope == null || _initialScope!.moduleType != widget.moduleType;
    widget.scope.addListener(_handleScopeChange);
  }

  @override
  void didUpdateWidget(covariant OutgoingAudioCallScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope != widget.scope) {
      oldWidget.scope.removeListener(_handleScopeChange);
      widget.scope.addListener(_handleScopeChange);
      _invalidateScope();
    }
  }

  @override
  void dispose() {
    widget.scope.removeListener(_handleScopeChange);
    super.dispose();
  }

  void _handleScopeChange() {
    if (_scopeInvalidated || identical(widget.scope.value, _initialScope)) {
      return;
    }
    _invalidateScope();
  }

  void _invalidateScope() {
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
    final module = AndrilModuleConfig.forType(widget.moduleType);
    final theme = module.theme;
    final scopeIsUsable = !_scopeInvalidated &&
        _visibleScope != null &&
        _visibleScope!.moduleType == widget.moduleType &&
        identical(widget.scope.value, _initialScope);
    final visibleState =
        scopeIsUsable ? widget.state : OutgoingAudioCallState.unavailable;
    final isPreviewState = visibleState == OutgoingAudioCallState.preparing ||
        visibleState == OutgoingAudioCallState.ringing;
    final showParticipants = scopeIsUsable && isPreviewState;
    final moduleName =
        widget.moduleType == AndrilModuleType.social ? 'Dating' : module.name;
    final copy = _stateCopy(visibleState, scopeIsUsable: scopeIsUsable);

    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: theme.background,
        foregroundColor: theme.ink,
        title: Text('$moduleName audio call'),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 48,
                maxWidth: 480,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      key: const Key('audio-call-status'),
                      container: true,
                      liveRegion: true,
                      label: 'Call status: ${copy.title}. ${copy.message}',
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor:
                                theme.primary.withValues(alpha: .12),
                            foregroundColor: theme.primary,
                            child: Icon(copy.icon, size: 44),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            copy.title,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  color: theme.ink,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            copy.message,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(color: theme.ink),
                          ),
                        ],
                      ),
                    ),
                    if (showParticipants) ...[
                      const SizedBox(height: 24),
                      _ParticipantPair(
                        caller: _visibleScope!.callerDisplayName,
                        recipient: _visibleScope!.recipientDisplayName,
                        color: theme.ink,
                      ),
                      const SizedBox(height: 16),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.giftTile,
                          border: Border.all(color: theme.border),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Text(
                            'Preview only · no audio call is being placed',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: Semantics(
                        button: true,
                        label: isPreviewState
                            ? 'Cancel outgoing audio call'
                            : 'Return from audio call',
                        child: FilledButton.icon(
                          key: const Key('audio-call-cancel'),
                          onPressed: _cancel,
                          icon: Icon(isPreviewState
                              ? Icons.call_end
                              : Icons.arrow_back),
                          label: Text(isPreviewState ? 'Cancel' : 'Back'),
                          style: FilledButton.styleFrom(
                            backgroundColor: isPreviewState
                                ? Theme.of(context).colorScheme.error
                                : theme.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ParticipantPair extends StatelessWidget {
  const _ParticipantPair({
    required this.caller,
    required this.recipient,
    required this.color,
  });

  final String caller;
  final String recipient;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Calling from $caller to $recipient',
        child: ExcludeSemantics(
          child: Text(
            '$caller  →  $recipient',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
      );
}

({String title, String message, IconData icon}) _stateCopy(
  OutgoingAudioCallState state, {
  required bool scopeIsUsable,
}) {
  if (!scopeIsUsable) {
    return (
      title: 'Audio calling unavailable',
      message: 'A valid module session is not available for this call.',
      icon: Icons.call_end,
    );
  }

  return switch (state) {
    OutgoingAudioCallState.preparing => (
        title: 'Preparing call',
        message: 'Checking the outgoing audio call preview.',
        icon: Icons.settings_voice,
      ),
    OutgoingAudioCallState.ringing => (
        title: 'Ringing',
        message: 'The outgoing audio call preview is ringing.',
        icon: Icons.call,
      ),
    OutgoingAudioCallState.permissionDenied => (
        title: 'Microphone permission denied',
        message: 'Allow microphone access in device settings before calling.',
        icon: Icons.mic_off,
      ),
    OutgoingAudioCallState.unavailable => (
        title: 'Audio calling unavailable',
        message: 'Calling is unavailable until secure call services are ready.',
        icon: Icons.call_end,
      ),
    OutgoingAudioCallState.error => (
        title: 'Call could not be prepared',
        message: 'Please return to chat and try again later.',
        icon: Icons.error_outline,
      ),
  };
}
