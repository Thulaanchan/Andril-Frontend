import 'package:flutter/material.dart';

import '../../data/repositories/notifications_http_repository.dart';
import '../../domain/notification_request_context.dart';
import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../viewmodels/notifications_viewmodel.dart';
import 'notification_inbox_screen.dart';
import 'notification_preferences_screen.dart';

/// Route binding for a module's trusted profile resolver and active session.
/// The profile ID is used only to isolate local screen state; API identity
/// continues to come exclusively from [SessionController].
class NotificationsRouteFactory {
  const NotificationsRouteFactory({
    required this.sessionController,
    required this.apiClient,
    required this.moduleProfileId,
    this.profileChanges,
  });

  final SessionController sessionController;
  final AndrilApiClient apiClient;
  final String? Function(NotificationModule module) moduleProfileId;
  final Listenable? profileChanges;

  Widget build(BuildContext context, NotificationModule module) =>
      _NotificationsInboxRoute(factory: this, module: module);
}

class _NotificationsInboxRoute extends StatefulWidget {
  const _NotificationsInboxRoute({required this.factory, required this.module});
  final NotificationsRouteFactory factory;
  final NotificationModule module;

  @override
  State<_NotificationsInboxRoute> createState() =>
      _NotificationsInboxRouteState();
}

class _NotificationsInboxRouteState extends State<_NotificationsInboxRoute> {
  late final NotificationsViewModel _viewModel;

  NotificationRequestContext? _context() {
    final session = widget.factory.sessionController.backendSession;
    final profileId = widget.factory.moduleProfileId(widget.module)?.trim();
    if (session == null || profileId == null || profileId.isEmpty) return null;
    return NotificationRequestContext(
      module: widget.module,
      moduleProfileId: profileId,
      session: session,
    );
  }

  @override
  void initState() {
    super.initState();
    widget.factory.profileChanges?.addListener(_onProfileChanged);
    _viewModel = NotificationsViewModel(
      sessionController: widget.factory.sessionController,
      repository: NotificationsHttpRepository(
        sessionController: widget.factory.sessionController,
        apiClient: widget.factory.apiClient,
      ),
      context: _context(),
    );
  }

  @override
  void didUpdateWidget(covariant _NotificationsInboxRoute oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.factory.profileChanges != widget.factory.profileChanges) {
      oldWidget.factory.profileChanges?.removeListener(_onProfileChanged);
      widget.factory.profileChanges?.addListener(_onProfileChanged);
    }
    _viewModel.updateContext(_context());
  }

  void _onProfileChanged() => _viewModel.updateContext(_context());

  @override
  Widget build(BuildContext context) {
    // Re-resolve on parent rebuild to promptly clear data after a module-profile
    // switch while this route remains mounted.
    _viewModel.updateContext(_context());
    return NotificationInboxScreen(
      viewModel: _viewModel,
      module: widget.module,
      onOpenPreferences: () {
        final captured = _context();
        if (captured == null) return;
        Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => NotificationPreferencesScreen(
                  session: widget.factory.sessionController,
                  repository: NotificationsHttpRepository(
                      sessionController: widget.factory.sessionController,
                      apiClient: widget.factory.apiClient),
                  requestContext: captured,
                  isScopeCurrent: () => mounted && _context() == captured,
                  scopeChanges: widget.factory.profileChanges,
                )));
      },
    );
  }

  @override
  void dispose() {
    widget.factory.profileChanges?.removeListener(_onProfileChanged);
    _viewModel.dispose();
    super.dispose();
  }
}
