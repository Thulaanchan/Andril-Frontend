import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../../core/security/session/session_controller.dart';
import '../../domain/notification.dart';
import '../../domain/notification_repository.dart';
import '../../domain/notification_request_context.dart';

sealed class NotificationsState {
  const NotificationsState();
}

final class NotificationsLoading extends NotificationsState {
  const NotificationsLoading();
}

final class NotificationsEmpty extends NotificationsState {
  const NotificationsEmpty();
}

final class NotificationsContent extends NotificationsState {
  const NotificationsContent(this.items, {this.selected});

  final List<Notification> items;
  final Notification? selected;
}

final class NotificationsUnavailable extends NotificationsState {
  const NotificationsUnavailable();
}

final class NotificationsDenied extends NotificationsState {
  const NotificationsDenied();
}

final class NotificationsFailure extends NotificationsState {
  const NotificationsFailure(this.kind);
  final NotificationFailureKind kind;
}

class NotificationsViewModel extends ChangeNotifier {
  NotificationsViewModel({
    required SessionController sessionController,
    required NotificationRepository repository,
    required NotificationRequestContext? context,
  })  : _session = sessionController,
        _repository = repository,
        _context = context {
    _session.addListener(_onSessionChanged);
    _unregisterClearer = _session.registerPrivateStateClearer(_clearForSession);
    if (!_hasCurrentSession) _state = const NotificationsUnavailable();
  }

  final SessionController _session;
  final NotificationRepository _repository;
  NotificationRequestContext? _context;
  VoidCallback? _unregisterClearer;
  NotificationsState _state = const NotificationsUnavailable();
  int _scopeEpoch = 0;
  int _listRequest = 0;
  final Map<String, int> _detailRequests = {};
  final Map<String, Future<void>> _readRequests = {};
  bool _disposed = false;

  NotificationsState get state => _state;
  NotificationRequestContext? get context => _context;
  int get scopeRevision => _scopeEpoch;

  bool get _hasCurrentSession {
    final context = _context;
    return context != null &&
        _session.phase == SessionPhase.signedIn &&
        _session.backendSession == context.session;
  }

  void updateContext(NotificationRequestContext? next) {
    if (_context == next) return;
    _context = next;
    _scopeEpoch++;
    _listRequest++;
    _detailRequests.clear();
    _readRequests.clear();
    _state = const NotificationsUnavailable();
    _notify();
  }

  Future<void> load({int maxItems = 20}) async {
    if (maxItems < 1 || maxItems > 100) {
      _state =
          const NotificationsFailure(NotificationFailureKind.invalidRequest);
      _notify();
      return;
    }
    final context = _context;
    if (context == null || !_valid(context)) {
      _clearTo(const NotificationsUnavailable());
      return;
    }
    final epoch = _scopeEpoch;
    final request = ++_listRequest;
    _state = const NotificationsLoading();
    _notify();
    try {
      final items = await _repository.listNotifications(
          context: context, maxItems: maxItems);
      if (!_current(context, epoch) || request != _listRequest) return;
      _state = items.isEmpty
          ? const NotificationsEmpty()
          : NotificationsContent(List.unmodifiable(items));
      _notify();
    } catch (error) {
      if (!_current(context, epoch) || request != _listRequest) return;
      _applyFailure(error);
    }
  }

  Future<void> openNotification(String notificationId) async {
    final context = _context;
    if (context == null || !_valid(context)) {
      _clearTo(const NotificationsUnavailable());
      return;
    }
    final epoch = _scopeEpoch;
    final request = (_detailRequests[notificationId] ?? 0) + 1;
    _detailRequests[notificationId] = request;
    try {
      final selected = await _repository.getNotification(
          context: context, notificationId: notificationId);
      if (!_current(context, epoch) ||
          _detailRequests[notificationId] != request) return;
      final currentItems = _state is NotificationsContent
          ? (_state as NotificationsContent).items
          : const <Notification>[];
      _state = NotificationsContent(
        List.unmodifiable(_replace(currentItems, selected)),
        selected: selected,
      );
      _notify();
    } catch (error) {
      if (!_current(context, epoch) ||
          _detailRequests[notificationId] != request) return;
      _applyFailure(error);
    }
  }

  Future<void> markRead(String notificationId) {
    final existing = _readRequests[notificationId];
    if (existing != null) return existing;
    final context = _context;
    if (!_valid(context)) {
      _clearTo(const NotificationsUnavailable());
      return Future<void>.value();
    }
    final current = _state;
    final known = current is NotificationsContent
        ? current.items.where((item) => item.id == notificationId).firstOrNull
        : null;
    if (known?.isRead == true) return Future<void>.value();

    final epoch = _scopeEpoch;
    final request = _markReadAndReconcile(context!, notificationId, epoch);
    _readRequests[notificationId] = request;
    return request.whenComplete(() {
      if (identical(_readRequests[notificationId], request)) {
        _readRequests.remove(notificationId);
      }
    });
  }

  Future<void> _markReadAndReconcile(
      NotificationRequestContext context, String id, int epoch) async {
    try {
      await _repository.markNotificationRead(
          context: context, notificationId: id);
      if (!_current(context, epoch)) return;
      final selected = await _repository.getNotification(
          context: context, notificationId: id);
      if (!_current(context, epoch)) return;
      final current = _state;
      if (current is NotificationsContent) {
        _state = NotificationsContent(
          List.unmodifiable(_replace(current.items, selected)),
          selected: current.selected?.id == id ? selected : current.selected,
        );
      }
      _notify();
    } catch (error) {
      if (!_current(context, epoch)) return;
      _applyFailure(error);
    }
  }

  List<Notification> _replace(
      List<Notification> items, Notification replacement) {
    final index = items.indexWhere((item) => item.id == replacement.id);
    if (index < 0) return [...items, replacement];
    return [
      for (var i = 0; i < items.length; i++)
        if (i == index) replacement else items[i],
    ];
  }

  bool _valid(NotificationRequestContext? context) =>
      !_disposed && context != null && _hasCurrentSession;

  bool _current(NotificationRequestContext context, int epoch) =>
      !_disposed &&
      epoch == _scopeEpoch &&
      _context == context &&
      _hasCurrentSession;

  void _applyFailure(Object error) {
    if (error is NotificationRepositoryFailure) {
      switch (error.kind) {
        case NotificationFailureKind.denied:
          _clearTo(const NotificationsDenied());
          return;
        case NotificationFailureKind.unavailable:
        case NotificationFailureKind.unauthorized:
          _clearTo(const NotificationsUnavailable());
          return;
        case NotificationFailureKind.network:
        case NotificationFailureKind.malformedResponse:
        case NotificationFailureKind.invalidRequest:
        case NotificationFailureKind.unknown:
          _clearTo(NotificationsFailure(error.kind));
          return;
      }
    }
    _clearTo(const NotificationsFailure(NotificationFailureKind.unknown));
  }

  void _onSessionChanged() {
    if (!_hasCurrentSession) _clearTo(const NotificationsUnavailable());
  }

  void _clearForSession() {
    _scopeEpoch++;
    _listRequest++;
    _detailRequests.clear();
    _readRequests.clear();
    _state = const NotificationsUnavailable();
    _notify();
  }

  void _clearTo(NotificationsState state) {
    _scopeEpoch++;
    _listRequest++;
    _detailRequests.clear();
    _readRequests.clear();
    _state = state;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _scopeEpoch++;
    _state = const NotificationsUnavailable();
    _session.removeListener(_onSessionChanged);
    _unregisterClearer?.call();
    _unregisterClearer = null;
    _detailRequests.clear();
    _readRequests.clear();
    super.dispose();
  }
}

extension on Iterable<Notification> {
  Notification? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}
