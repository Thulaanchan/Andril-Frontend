import 'package:flutter/material.dart';

enum LiveStreamRole { host, viewer }

enum LiveStreamStatus { loading, preview, live, denied, unavailable, failed }

/// Host/viewer presentation only. A real media surface and session authority
/// must be supplied by the streaming integration; no local state starts a stream.
class LiveStreamingScreen extends StatefulWidget {
  final LiveStreamRole role;
  final LiveStreamStatus status;
  final String title;
  final bool hasSessionAuthority;
  final bool hasMediaPermission;
  final Widget? mediaSurface;
  final VoidCallback? onRequestPermission;
  final VoidCallback? onRetry;
  final Future<bool> Function()? onStart;
  final Future<bool> Function()? onEnd;

  const LiveStreamingScreen({
    super.key,
    required this.role,
    required this.status,
    required this.title,
    this.hasSessionAuthority = false,
    this.hasMediaPermission = false,
    this.mediaSurface,
    this.onRequestPermission,
    this.onRetry,
    this.onStart,
    this.onEnd,
  });

  @override
  State<LiveStreamingScreen> createState() => _LiveStreamingScreenState();
}

class _LiveStreamingScreenState extends State<LiveStreamingScreen> {
  bool _busy = false;
  String? _error;

  bool get _authorized => widget.hasSessionAuthority;
  bool get _mediaReady => _authorized && widget.mediaSurface != null;

  Future<void> _start() async {
    if (_busy ||
        !_mediaReady ||
        widget.onStart == null ||
        !widget.hasMediaPermission) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    bool started = false;
    try {
      started = await widget.onStart!();
    } catch (_) {
      started = false;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!started) _error = 'Stream could not be started. Please retry.';
    });
  }

  Future<void> _end() async {
    if (_busy) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.role == LiveStreamRole.host
            ? 'End live stream?'
            : 'Leave live stream?'),
        content: const Text('You can return to the previous screen.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child:
                  Text(widget.role == LiveStreamRole.host ? 'End' : 'Leave')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    if (widget.role == LiveStreamRole.host) {
      if (!_authorized || widget.onEnd == null) {
        setState(() => _error = 'Stream service is unavailable.');
        return;
      }
      setState(() {
        _busy = true;
        _error = null;
      });
      bool ended = false;
      try {
        ended = await widget.onEnd!();
      } catch (_) {
        ended = false;
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (!ended) _error = 'Stream could not be ended. Please retry.';
      });
      if (!ended) return;
    }
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final status = !_authorized
        ? LiveStreamStatus.denied
        : !_mediaReady &&
                (widget.status == LiveStreamStatus.live ||
                    widget.status == LiveStreamStatus.preview)
            ? LiveStreamStatus.unavailable
            : widget.status;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Expanded(
              child: status == LiveStreamStatus.live
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox.expand(child: widget.mediaSurface!),
                    )
                  : Center(
                      child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.live_tv_outlined,
                            size: 54, color: Color(0xFF330099)),
                        const SizedBox(height: 14),
                        Text(
                            switch (status) {
                              LiveStreamStatus.loading =>
                                'Connecting to live stream…',
                              LiveStreamStatus.preview => 'Stream preview',
                              LiveStreamStatus.denied =>
                                'Live stream access is restricted.',
                              LiveStreamStatus.failed => 'Connection failed.',
                              _ => 'Live streaming is currently unavailable.',
                            },
                            key: const Key('live_stream_state')),
                        if (status == LiveStreamStatus.loading)
                          const Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator()),
                        if (status == LiveStreamStatus.failed &&
                            widget.onRetry != null)
                          TextButton(
                              onPressed: widget.onRetry,
                              child: const Text('Retry')),
                      ],
                    )),
            ),
            if (_error != null)
              Text(_error!,
                  key: const Key('live_stream_error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            if (widget.role == LiveStreamRole.host &&
                _authorized &&
                !widget.hasMediaPermission &&
                widget.onRequestPermission != null)
              FilledButton.tonal(
                onPressed: widget.onRequestPermission,
                child: const Text('Allow camera and microphone'),
              ),
            if (widget.role == LiveStreamRole.host &&
                status == LiveStreamStatus.preview)
              FilledButton(
                key: const Key('live_stream_start'),
                onPressed: _mediaReady &&
                        widget.hasMediaPermission &&
                        widget.onStart != null &&
                        !_busy
                    ? _start
                    : null,
                child: const Text('Go Live'),
              ),
            if (status == LiveStreamStatus.live)
              FilledButton(
                key: const Key('live_stream_leave'),
                onPressed: _busy ? null : _end,
                child: Text(widget.role == LiveStreamRole.host
                    ? 'End Stream'
                    : 'Leave Live'),
              ),
          ]),
        ),
      ),
    );
  }
}
