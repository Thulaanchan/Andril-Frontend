import 'package:flutter/material.dart';

/// Category filter tabs for Hobbies notifications (`CF-10` / H49).
enum HobbiesNotificationCategory {
  all('All'),
  connections('Connections'),
  clubs('Clubs'),
  rewards('Rewards');

  const HobbiesNotificationCategory(this.label);

  final String label;
}

/// Immutable notification item scoped to the Hobbies module.
@immutable
class HobbiesNotificationItem {
  const HobbiesNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.timestamp,
    this.isRead = false,
    this.icon = Icons.notifications_rounded,
    this.targetRoute,
    this.moduleScope = 'hobbies',
  });

  final String id;
  final String title;
  final String message;
  final HobbiesNotificationCategory category;
  final DateTime timestamp;
  final bool isRead;
  final IconData icon;
  final String? targetRoute;
  final String moduleScope;

  HobbiesNotificationItem copyWith({bool? isRead}) {
    return HobbiesNotificationItem(
      id: id,
      title: title,
      message: message,
      category: category,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
      icon: icon,
      targetRoute: targetRoute,
      moduleScope: moduleScope,
    );
  }
}
