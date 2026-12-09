import 'notification.dart';
import 'notification_request_context.dart';

enum NotificationFailureKind {
  denied,
  unavailable,
  unauthorized,
  network,
  malformedResponse,
  invalidRequest,
  unknown,
}

class NotificationRepositoryFailure implements Exception {
  const NotificationRepositoryFailure(this.kind, {this.statusCode});

  final NotificationFailureKind kind;
  final int? statusCode;

  @override
  String toString() => 'NotificationRepositoryFailure(${kind.name})';
}

abstract interface class NotificationRepository {
  /// An empty list means an authorized, genuinely empty inbox. Implementations
  /// must report unavailable when the contract cannot distinguish that from a
  /// denied or unavailable recipient scope.
  Future<List<Notification>> listNotifications({
    required NotificationRequestContext context,
    required int maxItems,
  });

  Future<Notification> getNotification({
    required NotificationRequestContext context,
    required String notificationId,
  });

  Future<void> markNotificationRead({
    required NotificationRequestContext context,
    required String notificationId,
  });
}
