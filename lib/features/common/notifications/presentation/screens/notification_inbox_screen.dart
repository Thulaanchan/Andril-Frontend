import 'package:flutter/material.dart' hide Notification;

import '../../domain/notification.dart';
import '../../domain/notification_request_context.dart';
import '../viewmodels/notifications_viewmodel.dart';
import 'notification_detail_screen.dart';

/// Module-scoped notification inbox. The caller must provide a VM built from
/// the active authenticated session and the matching trusted module profile.
class NotificationInboxScreen extends StatefulWidget {
  const NotificationInboxScreen({
    required this.viewModel,
    required this.module,
    super.key,
  });

  final NotificationsViewModel viewModel;
  final NotificationModule module;

  @override
  State<NotificationInboxScreen> createState() =>
      _NotificationInboxScreenState();
}

class _NotificationInboxScreenState extends State<NotificationInboxScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.viewModel.load();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            AppBar(title: Text('${_moduleLabel(widget.module)} notifications')),
        body: AnimatedBuilder(
          animation: widget.viewModel,
          builder: (context, _) => _buildState(context, widget.viewModel.state),
        ),
      );

  Widget _buildState(BuildContext context, NotificationsState state) {
    if (state is NotificationsLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is NotificationsEmpty) {
      return _message('No notifications');
    }
    if (state is NotificationsUnavailable) {
      return _retryMessage('Notifications are unavailable for this session.');
    }
    if (state is NotificationsDenied) {
      return _retryMessage('You do not have access to these notifications.');
    }
    if (state is NotificationsFailure) {
      return _retryMessage('Notifications could not be loaded.');
    }
    if (state is NotificationsContent) {
      if (state.items.isEmpty) return _message('No notifications');
      return RefreshIndicator(
        onRefresh: widget.viewModel.load,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: state.items.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) => _NotificationTile(
            item: state.items[index],
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => NotificationDetailScreen(
                viewModel: widget.viewModel,
                notificationId: state.items[index].id,
                module: widget.module,
              ),
            )),
          ),
        ),
      );
    }
    return _retryMessage('Notifications could not be loaded.');
  }

  Widget _message(String text) => Center(child: Text(text));

  Widget _retryMessage(String text) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: widget.viewModel.load,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ]),
        ),
      );
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});
  final Notification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        leading: Icon(item.isRead
            ? Icons.notifications_none
            : Icons.notifications_active),
        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: item.preview == null
            ? Text(item.type)
            : Text(item.preview!, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: item.isRead ? null : const Icon(Icons.circle, size: 9),
      );
}

String _moduleLabel(NotificationModule module) => switch (module) {
      NotificationModule.learning => 'Learning',
      NotificationModule.hobbies => 'Hobbies',
      NotificationModule.social => 'Dating',
    };
