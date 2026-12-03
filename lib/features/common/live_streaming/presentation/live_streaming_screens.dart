import 'dart:async';

import 'package:flutter/material.dart';
import '../../audio_calls/presentation/widgets/audio_call_shared_widgets.dart';
import '../../chat/domain/module_config.dart';
import '../../virtual_gifts/presentation/widgets/gift_picker_sheet.dart';
import '../domain/live_stream_models.dart';

/// New proposed design. No live-stream prototype was supplied.
class LiveStreamDiscoveryScreen extends StatelessWidget {
  const LiveStreamDiscoveryScreen({
    super.key,
    required this.module,
    this.previewStreams = const [],
    this.previewMode = false,
    this.eligible = false,
    this.onRetry,
  });

  final AndrilModuleType module;
  final List<LiveStreamPreview> previewStreams;
  final bool previewMode;
  final bool eligible;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final valid = previewMode && eligible;
    final streams = valid
        ? previewStreams.where((s) => s.module == module).toList()
        : const <LiveStreamPreview>[];
    return _Scaffold(
      module: module,
      title: 'Live streams',
      child: !valid
          ? const _UnavailablePanel(message: 'Live streaming is unavailable.')
          : streams.isEmpty
              ? const _UnavailablePanel(message: 'No preview streams.')
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const _ProposedBadge(),
                    for (final stream in streams)
                      Card(
                        child: ListTile(
                          leading:
                              const CircleAvatar(child: Icon(Icons.live_tv)),
                          title: Text(stream.title),
                          subtitle: Text(
                              '${stream.hostName} · ${stream.viewerCount} viewers · Preview only'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push<void>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ActiveViewerStreamScreen.preview(
                                        stream: stream, eligible: true),
                              )),
                        ),
                      ),
                    TextButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry')),
                  ],
                ),
    );
  }
}

class LiveStreamHostSetupScreen extends StatefulWidget {
  const LiveStreamHostSetupScreen(
      {super.key,
      required this.module,
      this.previewMode = false,
      this.eligible = false});
  final AndrilModuleType module;
  final bool previewMode;
  final bool eligible;
  @override
  State<LiveStreamHostSetupScreen> createState() =>
      _LiveStreamHostSetupScreenState();
}

class _LiveStreamHostSetupScreenState extends State<LiveStreamHostSetupScreen> {
  final _title = TextEditingController();
  bool _mic = false;
  bool _camera = false;
  bool get _previewAllowed => widget.previewMode && widget.eligible;

  @override
  void didUpdateWidget(covariant LiveStreamHostSetupScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.module != widget.module ||
        oldWidget.eligible != widget.eligible ||
        oldWidget.previewMode != widget.previewMode) {
      _mic = false;
      _camera = false;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Scaffold(
        module: widget.module,
        title: 'Host setup',
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const _ProposedBadge(),
          const _UnavailablePanel(
              message:
                  'Camera and microphone are not activated. Production streaming is unavailable.'),
          TextField(
              controller: _title,
              maxLength: 80,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                  labelText: 'Stream title', border: OutlineInputBorder())),
          SwitchListTile(
              title: const Text('Microphone'),
              value: _mic,
              onChanged:
                  _previewAllowed ? (v) => setState(() => _mic = v) : null),
          SwitchListTile(
              title: const Text('Camera'),
              value: _camera,
              onChanged:
                  _previewAllowed ? (v) => setState(() => _camera = v) : null),
          FilledButton.icon(
            key: const Key('start_stream'),
            onPressed: _previewAllowed && _title.text.trim().isNotEmpty
                ? () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ActiveHostStreamScreen.preview(
                            stream: LiveStreamPreview(
                                id: 'local-preview',
                                module: widget.module,
                                title: _title.text.trim(),
                                hostName: 'Preview host'),
                            eligible: true)))
                : null,
            icon: const Icon(Icons.circle),
            label: const Text('Start stream preview'),
          ),
        ]),
      );
}

class ActiveHostStreamScreen extends StatelessWidget {
  const ActiveHostStreamScreen(
      {super.key, required this.module, this.eligible = false, this.stream});
  ActiveHostStreamScreen.preview(
      {super.key, required LiveStreamPreview stream, required this.eligible})
      : stream = stream,
        module = stream.module;
  final AndrilModuleType module;
  final bool eligible;
  final LiveStreamPreview? stream;
  @override
  Widget build(BuildContext context) => _ActiveStreamScreen(
      module: module,
      role: LiveStreamRole.host,
      stream: stream,
      preview: stream != null && eligible);
}

class ActiveViewerStreamScreen extends StatelessWidget {
  const ActiveViewerStreamScreen(
      {super.key, required this.module, this.eligible = false, this.stream});
  ActiveViewerStreamScreen.preview(
      {super.key, required LiveStreamPreview stream, required this.eligible})
      : stream = stream,
        module = stream.module;
  final AndrilModuleType module;
  final bool eligible;
  final LiveStreamPreview? stream;
  @override
  Widget build(BuildContext context) => _ActiveStreamScreen(
      module: module,
      role: LiveStreamRole.viewer,
      stream: stream,
      preview: stream != null && eligible);
}

class _ActiveStreamScreen extends StatefulWidget {
  const _ActiveStreamScreen(
      {required this.module,
      required this.role,
      required this.stream,
      required this.preview});
  final AndrilModuleType module;
  final LiveStreamRole role;
  final LiveStreamPreview? stream;
  final bool preview;
  @override
  State<_ActiveStreamScreen> createState() => _ActiveStreamScreenState();
}

class _ActiveStreamScreenState extends State<_ActiveStreamScreen> {
  final _message = TextEditingController();
  final List<String> _localMessages = [];
  Timer? _timer;
  int _seconds = 0;
  bool _joined = false,
      _mic = false,
      _camera = false,
      _speaker = false,
      _ended = false;
  bool get _valid => widget.preview && widget.stream?.module == widget.module;

  @override
  void initState() {
    super.initState();
    if (_valid)
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _seconds++);
      });
  }

  @override
  void didUpdateWidget(covariant _ActiveStreamScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.module != widget.module ||
        oldWidget.stream?.id != widget.stream?.id ||
        oldWidget.preview != widget.preview) _clearScope();
  }

  void _clearScope() {
    _timer?.cancel();
    _localMessages.clear();
    _joined = _mic = _camera = _speaker = false;
    _seconds = 0;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_valid || _ended)
      return _Scaffold(
          module: widget.module,
          title: 'Stream unavailable',
          child: const _UnavailablePanel(
              message: 'This stream is unavailable or access was denied.'));
    final stream = widget.stream!;
    final palette = AudioCallPalette.forModule(widget.module);
    final host = widget.role == LiveStreamRole.host;
    return _Scaffold(
        module: widget.module,
        title: host ? 'Your live stream' : stream.title,
        child: Column(children: [
          const _ProposedBadge(),
          ListTile(
            title: Text(stream.title,
                style: Theme.of(context).textTheme.titleMedium),
            subtitle: Text(
                'Hosted by ${stream.hostName} · ${audioCallModuleName(widget.module)} preview'),
            leading: const Icon(Icons.live_tv),
          ),
          Expanded(
              child: Container(
            margin: const EdgeInsets.all(14),
            width: double.infinity,
            decoration: BoxDecoration(
                color: palette.ink, borderRadius: BorderRadius.circular(24)),
            child: Stack(alignment: Alignment.center, children: [
              const Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.videocam_off, color: Colors.white70, size: 52),
                SizedBox(height: 12),
                Text('Preview only · no broadcast or camera feed',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white))
              ]),
              Positioned(
                  top: 12,
                  left: 12,
                  child: Chip(
                      avatar:
                          const Icon(Icons.circle, color: Colors.red, size: 12),
                      label: Text(host ? 'HOST PREVIEW' : 'VIEWER PREVIEW'))),
              Positioned(
                  top: 12,
                  right: 12,
                  child: Chip(
                      avatar: const Icon(Icons.people),
                      label: Text('${stream.viewerCount} viewers'))),
            ]),
          )),
          if (!host && !_joined)
            FilledButton(
                onPressed: () => setState(() => _joined = true),
                child: const Text('Join preview')),
          if (_joined || host) ...[
            SizedBox(
                height: 110,
                child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    children: [
                      for (final line in [
                        ...stream.messages,
                        ..._localMessages
                      ])
                        ListTile(
                            dense: true,
                            leading: const Icon(Icons.chat_bubble_outline),
                            title: Text(line)),
                    ])),
            Row(children: [
              Expanded(
                  child: TextField(
                      controller: _message,
                      enabled: _valid,
                      onSubmitted: (_) => _sendPreviewMessage(),
                      decoration: InputDecoration(
                          hintText:
                              _valid ? 'Preview chat only' : 'Chat unavailable',
                          prefixIcon: const Icon(Icons.chat)))),
              IconButton(
                  tooltip: 'Send preview message',
                  onPressed: _valid ? _sendPreviewMessage : null,
                  icon: const Icon(Icons.send)),
              const IconButton(
                  tooltip: 'Moderation controls unavailable',
                  onPressed: null,
                  icon: const Icon(Icons.shield_outlined))
            ]),
            Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
              if (host)
                IconButton(
                    tooltip: _mic
                        ? 'Mute microphone preview'
                        : 'Unmute microphone preview',
                    onPressed: () => setState(() => _mic = !_mic),
                    icon: Icon(_mic ? Icons.mic : Icons.mic_off)),
              if (host)
                IconButton(
                    tooltip: _camera
                        ? 'Turn camera preview off'
                        : 'Turn camera preview on',
                    onPressed: () => setState(() => _camera = !_camera),
                    icon: Icon(_camera ? Icons.videocam : Icons.videocam_off)),
              IconButton(
                  tooltip:
                      _speaker ? 'Use earpiece preview' : 'Use speaker preview',
                  onPressed: () => setState(() => _speaker = !_speaker),
                  icon: Icon(_speaker ? Icons.volume_up : Icons.hearing)),
              if (widget.stream!.previewGiftsEligible)
                TextButton.icon(
                    onPressed: _showPreviewGifts,
                    icon: const Icon(Icons.card_giftcard),
                    label: const Text('Gift preview')),
              if (!host)
                TextButton(
                    onPressed: () => setState(() => _joined = false),
                    child: const Text('Leave preview')),
              if (host)
                TextButton(
                    onPressed: _confirmEnd, child: const Text('End stream')),
            ]),
          ],
          Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                  'Preview duration ${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}')),
        ]));
  }

  void _sendPreviewMessage() {
    final text = _message.text.trim();
    if (!_valid || text.isEmpty) return;
    setState(() {
      _localMessages.add('Preview viewer: $text');
      _message.clear();
    });
  }

  Future<void> _showPreviewGifts() async {
    if (!_valid || !widget.stream!.previewGiftsEligible) return;
    await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) => GiftPickerSheet(
              balance: 0,
              giftCatalog:
                  AndrilModuleConfig.forType(widget.module).giftCatalog,
              theme: AndrilModuleConfig.forType(widget.module).theme,
              onGiftTap: (_) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(
                    content:
                        Text('Preview only · no gift sent or coins charged.')));
              },
              onBuyCoins: () => Navigator.of(context).pop(),
            ));
  }

  Future<void> _confirmEnd() async {
    final end = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('End stream preview?'),
                content: const Text(
                    'This ends only the local preview. No broadcast is active.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('End preview'))
                ]));
    if (end == true && mounted) {
      _timer?.cancel();
      await Navigator.push<void>(
          context,
          MaterialPageRoute(
              builder: (_) => StreamEndSummaryScreen.preview(
                  stream: widget.stream!, duration: _seconds)));
      if (mounted) setState(() => _ended = true);
    }
  }
}

class StreamEndSummaryScreen extends StatelessWidget {
  const StreamEndSummaryScreen(
      {super.key, required this.module, this.stream, this.duration});
  StreamEndSummaryScreen.preview(
      {super.key, required LiveStreamPreview stream, required this.duration})
      : stream = stream,
        module = stream.module;
  final AndrilModuleType module;
  final LiveStreamPreview? stream;
  final int? duration;
  @override
  Widget build(BuildContext context) => _Scaffold(
      module: module,
      title: 'Stream summary',
      child: Center(
          child: stream == null
              ? const _UnavailablePanel(message: 'Stream summary unavailable.')
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  const _ProposedBadge(),
                  const Icon(Icons.check_circle_outline, size: 56),
                  Text(stream!.title,
                      style: Theme.of(context).textTheme.titleLarge),
                  Text(
                      'Preview ended · ${duration ?? 0} seconds · no broadcast'),
                  FilledButton(
                      onPressed: () =>
                          Navigator.popUntil(context, (route) => route.isFirst),
                      child: const Text('Done'))
                ])));
}

class StreamUnavailableScreen extends StatelessWidget {
  const StreamUnavailableScreen(
      {super.key,
      required this.module,
      this.state = LiveStreamUiState.unavailable,
      this.onRetry});
  final AndrilModuleType module;
  final LiveStreamUiState state;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => _Scaffold(
      module: module,
      title: 'Live streaming',
      child: _UnavailablePanel(
          message: switch (state) {
            LiveStreamUiState.accessDenied =>
              'Access denied. Stream eligibility was not confirmed.',
            LiveStreamUiState.permissionDenied =>
              'Permission denied. No media is active.',
            LiveStreamUiState.reconnecting =>
              'Connection unavailable. No stream is active.',
            LiveStreamUiState.error => 'Something went wrong.',
            LiveStreamUiState.loading => 'Checking availability…',
            LiveStreamUiState.empty => 'No streams available.',
            LiveStreamUiState.unavailable => 'Live streaming is unavailable.'
          },
          onRetry: onRetry));
}

class _Scaffold extends StatelessWidget {
  const _Scaffold(
      {required this.module, required this.title, required this.child});
  final AndrilModuleType module;
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final palette = AudioCallPalette.forModule(module);
    return Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
            title: Text('${audioCallModuleName(module)} · $title'),
            backgroundColor: palette.background,
            foregroundColor: palette.ink),
        body: SafeArea(child: child));
  }
}

class _ProposedBadge extends StatelessWidget {
  const _ProposedBadge();
  @override
  Widget build(BuildContext context) => const Padding(
      padding: EdgeInsets.all(8),
      child: Text('PROPOSED UI · PREVIEW ONLY',
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.1)));
}

class _UnavailablePanel extends StatelessWidget {
  const _UnavailablePanel({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.live_tv_outlined, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null)
              TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'))
          ])));
}
