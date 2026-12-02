import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';

import '../../domain/entities/hobbies_notification.dart';

enum HobbiesNotificationsScreenState {
  unavailable,
  loading,
  ready,
  error,
  accessDenied,
}

/// Hobbies Notifications Center Screen (`CF-10` / H49).
class HobbiesNotificationsScreen extends StatefulWidget {
  const HobbiesNotificationsScreen({
    super.key,
    this.screenState = HobbiesNotificationsScreenState.unavailable,
    this.notifications = const <HobbiesNotificationItem>[],
    this.onMarkRead,
    this.onMarkAllRead,
    this.onOpenRoute,
    this.onRetry,
    this.errorMessage,
  });

  final HobbiesNotificationsScreenState screenState;
  final List<HobbiesNotificationItem> notifications;
  final ValueChanged<HobbiesNotificationItem>? onMarkRead;
  final VoidCallback? onMarkAllRead;
  final ValueChanged<String>? onOpenRoute;
  final VoidCallback? onRetry;
  final String? errorMessage;

  @override
  State<HobbiesNotificationsScreen> createState() =>
      _HobbiesNotificationsScreenState();
}

class _HobbiesNotificationsScreenState
    extends State<HobbiesNotificationsScreen> {
  HobbiesNotificationCategory _selectedCategory =
      HobbiesNotificationCategory.all;

  @override
  Widget build(BuildContext context) {
    final scoped = widget.notifications
        .where((item) => item.moduleScope == 'hobbies')
        .where(
          (item) =>
              _selectedCategory == HobbiesNotificationCategory.all ||
              item.category == _selectedCategory,
        )
        .toList(growable: false);
    final hasUnread = scoped.any((item) => !item.isRead);

    return AndrilHobbiesScaffold(
      title: 'Notifications',
      actions: <Widget>[
        if (widget.screenState == HobbiesNotificationsScreenState.ready &&
            hasUnread &&
            widget.onMarkAllRead != null)
          TextButton(
            key: const Key('hobbies_notifications_mark_all_read'),
            onPressed: widget.onMarkAllRead,
            child: const Text(
              'Mark All Read',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
      body: switch (widget.screenState) {
        HobbiesNotificationsScreenState.loading => const Center(
            child: CircularProgressIndicator(),
          ),
        HobbiesNotificationsScreenState.accessDenied => _statusCard(
            icon: Icons.lock_outline_rounded,
            title: 'Notifications Restricted',
            message:
                'Sign in with your authorized account to view notifications.',
          ),
        HobbiesNotificationsScreenState.error => _statusCard(
            icon: Icons.error_outline_rounded,
            title: 'Unable to Load Notifications',
            message: widget.errorMessage ??
                'Failed to load /api/v1/notifications/hobbies.',
            actionLabel: widget.onRetry != null ? 'Retry' : null,
            onAction: widget.onRetry,
          ),
        HobbiesNotificationsScreenState.unavailable => _statusCard(
            icon: Icons.notifications_off_outlined,
            title: 'Notifications Feed Disconnected',
            message:
                'Connect the authenticated /api/v1/notifications/hobbies client to receive and mark Hobbies notifications.',
          ),
        HobbiesNotificationsScreenState.ready => Column(
            children: <Widget>[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: <Widget>[
                    for (final category in HobbiesNotificationCategory.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category.label),
                          selected: _selectedCategory == category,
                          onSelected: (_) {
                            setState(() => _selectedCategory = category);
                          },
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: scoped.isEmpty
                    ? const Center(
                        child: Text(
                          'No Hobbies notifications in this category.',
                          style: TextStyle(color: HobbiesTheme.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: scoped.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = scoped[index];
                          return Card(
                            color: item.isRead
                                ? HobbiesTheme.cardSurface
                                : const Color(0xFFF0FDF4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFFDCFCE7),
                                child: Icon(
                                  item.icon,
                                  color: HobbiesColors.primary,
                                ),
                              ),
                              title: Text(
                                item.title,
                                style: TextStyle(
                                  fontWeight: item.isRead
                                      ? FontWeight.w600
                                      : FontWeight.w800,
                                ),
                              ),
                              subtitle: Text(item.message),
                              trailing: !item.isRead &&
                                      widget.onMarkRead != null
                                  ? TextButton(
                                      onPressed: () => widget.onMarkRead!(item),
                                      child: const Text('Mark read'),
                                    )
                                  : null,
                              onTap: () {
                                if (!item.isRead && widget.onMarkRead != null) {
                                  widget.onMarkRead!(item);
                                }
                                if (item.targetRoute != null &&
                                    widget.onOpenRoute != null) {
                                  widget.onOpenRoute!(item.targetRoute!);
                                }
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
      },
    );
  }

  Widget _statusCard({
    required IconData icon,
    required String title,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 40, color: HobbiesColors.primary),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13,
                    color: HobbiesTheme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (actionLabel != null && onAction != null) ...<Widget>[
                  const SizedBox(height: 16),
                  FilledButton(onPressed: onAction, child: Text(actionLabel)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
