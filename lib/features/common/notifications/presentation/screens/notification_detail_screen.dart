import 'package:flutter/material.dart';

import '../../domain/notification_request_context.dart';
import '../viewmodels/notifications_viewmodel.dart';
import 'notification_presentation.dart';

class NotificationDetailScreen extends StatefulWidget {
  const NotificationDetailScreen({
    required this.viewModel,
    required this.notificationId,
    required this.module,
    super.key,
  });

  final NotificationsViewModel viewModel;
  final String notificationId;
  final NotificationModule module;

  @override
  State<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<NotificationDetailScreen> {
  bool _loading = true;
  late final int _scopeRevision;

  @override
  void initState() {
    super.initState();
    _scopeRevision = widget.viewModel.scopeRevision;
    _load();
  }

  bool get _scopeIsCurrent =>
      widget.viewModel.scopeRevision == _scopeRevision &&
      widget.viewModel.context?.module == widget.module;

  Future<void> _load() async {
    if (!_scopeIsCurrent) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    await widget.viewModel.openNotification(widget.notificationId);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            foregroundColor: notificationAccent(widget.module),
            title: const Text('Notification')),
        body: AnimatedBuilder(
          animation: widget.viewModel,
          builder: (context, _) {
            final state = widget.viewModel.state;
            final selected = _scopeIsCurrent &&
                    state is NotificationsContent &&
                    state.selected?.id == widget.notificationId
                ? state.selected
                : null;
            if (_loading || state is NotificationsLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (selected == null) {
              final message = state is NotificationsDenied
                  ? 'You do not have access to this notification.'
                  : state is NotificationsUnavailable
                      ? 'This notification is unavailable.'
                      : state is NotificationsFailure
                          ? 'This notification could not be loaded.'
                          : 'This notification is unavailable.';
              return Center(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(message, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _scopeIsCurrent ? _load : null,
                        child: const Text('Retry'),
                      ),
                    ])),
              );
            }
            return ListView(padding: const EdgeInsets.all(24), children: [
              Text(selected.title,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              Text(selected.preview ?? ''),
              const SizedBox(height: 20),
              Text('Received ${selected.createdAtUtc.toLocal()}'),
              if (!selected.isRead) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _scopeIsCurrent
                      ? () => widget.viewModel.markRead(widget.notificationId)
                      : null,
                  icon: const Icon(Icons.done),
                  label: const Text('Mark as read'),
                ),
              ] else
                const Chip(label: Text('Read')),
            ]);
          },
        ),
      );
}
