import 'package:flutter/material.dart' hide Notification;
import '../../domain/notification.dart';
import '../../domain/notification_request_context.dart';

Color notificationAccent(NotificationModule module) => switch (module) {
      NotificationModule.learning => const Color(0xFF2563EB),
      NotificationModule.hobbies => const Color(0xFF16A34A),
      NotificationModule.social => const Color(0xFF330099),
    };

/// Recipient-authorized server content only. Inbox previews deliberately omit
/// personal message snippets; the existing scoped detail flow loads the item.
class NotificationSummaryTile extends StatelessWidget {
  const NotificationSummaryTile(
      {super.key, required this.item, required this.onTap});
  final Notification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        label: item.isRead ? 'Read notification' : 'Unread notification',
        child: ListTile(
          onTap: onTap,
          isThreeLine: true,
          leading: Icon(item.isRead
              ? Icons.notifications_none
              : Icons.notifications_active),
          title: Text(item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight:
                      item.isRead ? FontWeight.normal : FontWeight.bold)),
          subtitle: Text(
              '${item.createdAtUtc.toLocal()}\nOpen to view notification details',
              maxLines: 3),
          trailing: Icon(item.isRead ? Icons.done : Icons.circle,
              size: item.isRead ? 20 : 9),
        ),
      );
}
