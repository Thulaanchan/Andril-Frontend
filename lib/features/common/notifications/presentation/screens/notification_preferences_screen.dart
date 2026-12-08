import 'package:flutter/material.dart';

import '../../../../../core/security/session/session_controller.dart';
import '../../data/repositories/notifications_http_repository.dart';
import '../../domain/notification_request_context.dart';
import '../../domain/notification_repository.dart';
import 'notification_presentation.dart';

/// Channel preferences remain server-authoritative and bound to one module
/// profile. A changed scope cannot revive this route or replay a pending write.
class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen(
      {super.key,
      required this.session,
      required this.repository,
      required this.requestContext,
      required this.isScopeCurrent,
      this.scopeChanges});
  final SessionController session;
  final NotificationsHttpRepository repository;
  final NotificationRequestContext requestContext;
  final bool Function() isScopeCurrent;
  final Listenable? scopeChanges;
  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  NotificationChannelPreferences? _draft;
  bool _busy = true, _revoked = false;
  String? _message;
  int _request = 0;

  bool get _current =>
      !_revoked &&
      widget.session.backendSession == widget.requestContext.session &&
      widget.session.activeModule == widget.requestContext.module.wireValue &&
      widget.session
          .isModuleHomeAuthorized(widget.requestContext.module.wireValue) &&
      widget.isScopeCurrent();

  void _authorize() {
    if (!_current) throw StateError('Notification scope unavailable');
  }

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_scopeChanged);
    widget.scopeChanges?.addListener(_scopeChanged);
    _load();
  }

  @override
  void didUpdateWidget(covariant NotificationPreferencesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_scopeChanged);
      widget.session.addListener(_scopeChanged);
    }
    if (oldWidget.scopeChanges != widget.scopeChanges) {
      oldWidget.scopeChanges?.removeListener(_scopeChanged);
      widget.scopeChanges?.addListener(_scopeChanged);
    }
    if (oldWidget.session != widget.session ||
        oldWidget.requestContext != widget.requestContext) {
      _revoked = true;
      _draft = null;
      _busy = false;
      _request++;
    }
  }

  bool _denied(Object error) =>
      error is NotificationRepositoryFailure &&
      (error.kind == NotificationFailureKind.denied ||
          error.kind == NotificationFailureKind.unauthorized);

  void _scopeChanged() {
    if (_current || !mounted) return;
    setState(() {
      _revoked = true;
      _draft = null;
      _busy = false;
      _request++;
    });
  }

  Future<void> _load() async {
    if (!_current) {
      _scopeChanged();
      return;
    }
    final ticket = ++_request;
    setState(() {
      _busy = true;
      _draft = null;
      _message = null;
    });
    try {
      final value = await widget.repository.getChannelPreferences(
          context: widget.requestContext, authorizeAccess: _authorize);
      if (!mounted || ticket != _request) return;
      if (!_current) {
        _scopeChanged();
        return;
      }
      setState(() {
        _draft = value;
        _busy = false;
      });
    } catch (error) {
      if (!mounted || ticket != _request) return;
      if (_denied(error)) {
        setState(() {
          _revoked = true;
          _draft = null;
          _busy = false;
          _request++;
        });
        return;
      }
      if (!_current) {
        _scopeChanged();
        return;
      }
      setState(() {
        _busy = false;
        _message = 'Notification preferences could not be loaded.';
      });
    }
  }

  Future<void> _save() async {
    final value = _draft;
    if (_busy || value == null || !_current) return;
    final ticket = ++_request;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.repository.setChannelPreferences(
          context: widget.requestContext,
          preferences: value,
          authorizeAccess: _authorize);
      if (!mounted || ticket != _request) return;
      if (!_current) {
        _scopeChanged();
        return;
      }
      // Reconcile the persisted result; never manufacture saved preferences.
      await _load();
    } catch (error) {
      if (!mounted || ticket != _request) return;
      if (_denied(error)) {
        setState(() {
          _revoked = true;
          _draft = null;
          _busy = false;
          _request++;
        });
        return;
      }
      if (!_current) {
        _scopeChanged();
        return;
      }
      setState(() {
        _busy = false;
        _draft = null;
        _message =
            'Save could not be confirmed. Reload preferences before trying again.';
      });
    }
  }

  @override
  void dispose() {
    _request++;
    widget.session.removeListener(_scopeChanged);
    widget.scopeChanges?.removeListener(_scopeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = _current ? _draft : null;
    return Scaffold(
      appBar: AppBar(
          title: const Text('Notification preferences'),
          foregroundColor: notificationAccent(widget.requestContext.module)),
      body: SafeArea(
          child: !_current
              ? const Center(
                  child: Text(
                      'Notification preferences are unavailable for this session.'))
              : _busy
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(padding: const EdgeInsets.all(16), children: [
                      if (_message != null)
                        Text(_message!, semanticsLabel: _message),
                      if (value == null)
                        OutlinedButton(
                            onPressed: _load,
                            child: const Text('Reload preferences'))
                      else ...[
                        SwitchListTile(
                            title: const Text('In-app notifications'),
                            value: value.inAppEnabled,
                            onChanged: (v) => setState(() => _draft =
                                NotificationChannelPreferences(
                                    inAppEnabled: v,
                                    pushEnabled: value.pushEnabled,
                                    emailEnabled: value.emailEnabled))),
                        SwitchListTile(
                            title: const Text('Push notifications'),
                            value: value.pushEnabled,
                            onChanged: (v) => setState(() => _draft =
                                NotificationChannelPreferences(
                                    inAppEnabled: value.inAppEnabled,
                                    pushEnabled: v,
                                    emailEnabled: value.emailEnabled))),
                        SwitchListTile(
                            title: const Text('Email notifications'),
                            value: value.emailEnabled,
                            onChanged: (v) => setState(() => _draft =
                                NotificationChannelPreferences(
                                    inAppEnabled: value.inAppEnabled,
                                    pushEnabled: value.pushEnabled,
                                    emailEnabled: v))),
                        const SizedBox(height: 16),
                        FilledButton(
                            onPressed: _save,
                            child: const Text('Save preferences')),
                      ],
                    ])),
    );
  }
}
