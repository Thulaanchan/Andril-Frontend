import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_motion.dart';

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
    final bool isAuthorized =
        widget.screenState != HobbiesNotificationsScreenState.accessDenied;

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
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
      ],
      body: HobbiesAnimatedStateSwitcher(
        isAuthorized: isAuthorized,
        child: switch (widget.screenState) {
          HobbiesNotificationsScreenState.loading => const Center(
              key: ValueKey<String>('notif_loading'),
              child: CircularProgressIndicator(color: HobbiesColors.primary),
            ),
          HobbiesNotificationsScreenState.accessDenied =>
            const HobbiesStatusNoticeCard(
              key: ValueKey<String>('notif_denied'),
              icon: Icons.lock_outline_rounded,
              iconColor: HobbiesTheme.errorColor,
              title: 'Notifications Restricted',
              message:
                  'Sign in with your authorized account to view notifications.',
            ),
          HobbiesNotificationsScreenState.error => HobbiesStatusNoticeCard(
              key: const ValueKey<String>('notif_error'),
              icon: Icons.error_outline_rounded,
              iconColor: HobbiesTheme.errorColor,
              title: 'Unable to Load Notifications',
              message: widget.errorMessage ??
                  'Your notifications could not be loaded. Please try again.',
              actionLabel: widget.onRetry != null ? 'Retry' : null,
              onAction: widget.onRetry,
            ),
          HobbiesNotificationsScreenState.unavailable =>
            const HobbiesStatusNoticeCard(
              key: ValueKey<String>('notif_unavailable'),
              icon: Icons.notifications_off_outlined,
              title: 'Notifications unavailable',
              message:
                  'Your Hobbies notifications are not available right now. Please check back later.',
            ),
          HobbiesNotificationsScreenState.ready => Column(
              key: const ValueKey<String>('notif_ready'),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        for (final category
                            in HobbiesNotificationCategory.values)
                          ChoiceChip(
                            label: Text(category.label),
                            selected: _selectedCategory == category,
                            onSelected: (_) {
                              setState(() => _selectedCategory = category);
                            },
                          ),
                      ],
                    ),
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
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = scoped[index];
                            return HobbiesSurfaceCard(
                              backgroundColor: item.isRead
                                  ? HobbiesTheme.cardSurface
                                  : const Color(0xFFECFDF5),
                              borderColor: item.isRead
                                  ? const Color(0xFFE2E8F0)
                                  : const Color(0xFFA7F3D0),
                              padding: const EdgeInsets.all(14),
                              onTap: (!item.isRead &&
                                          widget.onMarkRead != null) ||
                                      (item.targetRoute != null &&
                                          widget.onOpenRoute != null)
                                  ? () {
                                      if (!item.isRead &&
                                          widget.onMarkRead != null) {
                                        widget.onMarkRead!(item);
                                      }
                                      if (item.targetRoute != null &&
                                          widget.onOpenRoute != null) {
                                        widget.onOpenRoute!(item.targetRoute!);
                                      }
                                    }
                                  : null,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  CircleAvatar(
                                    backgroundColor: const Color(0xFFDCFCE7),
                                    child: Icon(
                                      item.icon,
                                      color: HobbiesColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          item.title,
                                          style: TextStyle(
                                            fontWeight: item.isRead
                                                ? FontWeight.w600
                                                : FontWeight.w800,
                                            color: HobbiesTheme.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.message,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: HobbiesTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!item.isRead) ...<Widget>[
                                    const SizedBox(width: 8),
                                    Container(
                                      key: Key(
                                        'hobbies_notification_unread_dot_${item.id}',
                                      ),
                                      width: 8,
                                      height: 8,
                                      margin: const EdgeInsets.only(top: 6),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF0D9488),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
        },
      ),
    );
  }
}
