import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/security/session/session_controller.dart';

/// Account-level access for one settings visit; never grants module access.
/// A visit belongs to its original account/session and cannot migrate to a new
/// account on logout, recovery, account switching or renewed sign-in.
///
/// Expiry comes from the existing authenticated provider; no token or identity
/// is inferred from UI input. Missing validity evidence fails closed.
class SettingsAccessController extends ChangeNotifier {
  SettingsAccessController(SessionController sessions)
      : _sessions = sessions,
        _owner = sessions.backendSession {
    _unregister = sessions.registerPrivateStateClearer(_revoke);
    sessions.addListener(_sessionChanged);
    _scheduleExpiry();
  }

  final SessionController _sessions;
  final BackendSession? _owner;
  late final VoidCallback _unregister;
  bool _revoked = false;
  bool _disposed = false;
  bool _expired = false;
  Timer? _expiry;

  bool get hasAccountAccess {
    final owner = _owner;
    if (_disposed || _revoked || _expired || owner == null) return false;
    final credential = _sessions.credentialFor(owner);
    return _sessions.backendSession == owner &&
        credential != null &&
        credential.emailConfirmed &&
        credential.accessToken.isNotEmpty &&
        (credential.expiresAtUtc?.isAfter(DateTime.now().toUtc()) ?? false);
  }

  void _revoke() {
    _revoked = true;
    _expiry?.cancel();
  }

  void _sessionChanged() {
    if (_disposed) return;
    _scheduleExpiry();
    notifyListeners();
  }

  void _scheduleExpiry() {
    _expiry?.cancel();
    _expired = false;
    final owner = _owner;
    if (_revoked || owner == null) return;
    final expiry = _sessions.credentialFor(owner)?.expiresAtUtc;
    if (expiry == null) return;
    final remaining = expiry.difference(DateTime.now().toUtc());
    if (remaining <= Duration.zero) return;
    _expiry = Timer(remaining, () {
      _expired = true;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _expiry?.cancel();
    _sessions.removeListener(_sessionChanged);
    _unregister();
    super.dispose();
  }
}
