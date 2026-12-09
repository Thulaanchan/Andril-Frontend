import 'package:flutter/material.dart';

import '../../domain/notification_request_context.dart';

class NotificationsUnavailableScreen extends StatelessWidget {
  const NotificationsUnavailableScreen({required this.module, super.key});

  final NotificationModule module;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${_label(module)} notifications')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Notifications are unavailable for this session.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
}

String _label(NotificationModule module) => switch (module) {
      NotificationModule.learning => 'Learning',
      NotificationModule.hobbies => 'Hobbies',
      NotificationModule.social => 'Dating',
    };
