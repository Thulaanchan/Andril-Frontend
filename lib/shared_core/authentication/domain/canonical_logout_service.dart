import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import '../../module_switching/domain/module_lifecycle_repository.dart';

class LogoutResult {
  const LogoutResult({
    required this.localSignedOut,
    required this.remoteRevoked,
    required this.providerSignedOut,
    this.busy = false,
    this.message,
  });

  final bool localSignedOut;
  final bool remoteRevoked;
  final bool providerSignedOut;
  final bool busy;
  final String? message;
}

/// Canonical Part 3 logout & session-standing coordinator.
///
/// Sequence:
/// 1. Prevent duplicate logout submissions.
/// 2. Capture active [BackendSession] before clearing local credentials.
/// 3. Execute `POST /api/v1/account/sessions/revoke` with `Idempotency-Key`
///    while bearer credentials remain available.
/// 4. Invoke canonical Supabase sign-out ([onProviderSignOut]).
/// 5. Ensure local session material & all module admissions are terminated
///    even if remote revocation or provider sign-out fails.
class CanonicalLogoutService {
  CanonicalLogoutService({
    required SessionController session,
    AndrilApiClient? api,
    Future<void> Function()? onProviderSignOut,
  }) : _session = session,
       _api = api,
       _onProviderSignOut = onProviderSignOut;

  final SessionController _session;
  final AndrilApiClient? _api;
  final Future<void> Function()? _onProviderSignOut;
  bool _busy = false;

  bool get isBusy => _busy;

  /// Verifies current session standing via `GET /api/v1/account/sessions/current`.
  /// Returns `false` and terminates local session if backend reports 401/403
  /// revocation; returns `true` if standing is valid or endpoint is unavailable (404/503).
  Future<bool> verifyCurrentSessionStanding() async {
    final api = _api;
    final owner = _session.backendSession;
    if (api == null || owner == null) return false;
    try {
      final json = await api.request(AccountEndpoint.sessionCurrentGet, owner);
      if (_session.backendSession != owner) return false;
      final valid = json['valid'];
      if (valid == false) {
        _session.terminateLocalSession();
        return false;
      }
      return true;
    } on HandoffFailure catch (error) {
      if (error.issue == HandoffIssue.reauthenticationRequired ||
          error.issue == HandoffIssue.forbidden) {
        _session.terminateLocalSession();
        return false;
      }
      // Endpoint disabled (404) or transient 503 does not revoke a valid session.
      return true;
    }
  }

  Future<LogoutResult> logout() async {
    if (_busy) {
      return const LogoutResult(
        localSignedOut: false,
        remoteRevoked: false,
        providerSignedOut: false,
        busy: true,
      );
    }
    _busy = true;
    var remoteRevoked = false;
    var providerSignedOut = false;
    try {
      final owner = _session.backendSession;
      final api = _api;
      if (owner != null && api != null) {
        try {
          for (var attempt = 0; attempt < 2; attempt++) {
            final current =
                await api.request(AccountEndpoint.sessionCurrentGet, owner);
            final revision = current['revision'];
            if (current['valid'] != true || revision is! int || revision <= 0) {
              throw const HandoffFailure(HandoffIssue.invalidResponse);
            }
            try {
              await api.request(
                AccountEndpoint.sessionRevokePost,
                owner,
                body: <String, Object?>{
                  'expectedRevision': revision,
                  'operation': 'revoke',
                },
                headers: <String, String>{
                  'Idempotency-Key':
                      ModuleLifecycleRepository.newIdempotencyKey(),
                },
              );
              remoteRevoked = true;
              break;
            } on HandoffFailure catch (error) {
              if (error.issue != HandoffIssue.conflict || attempt == 1) {
                rethrow;
              }
            }
          }
        } catch (_) {
          // Remote revocation failure must never leave the local app unlocked.
          remoteRevoked = false;
        }
      }

      final signOut = _onProviderSignOut;
      if (signOut != null) {
        try {
          await signOut();
          providerSignedOut = true;
        } catch (_) {
          providerSignedOut = false;
        }
      }

      if (_session.phase != SessionPhase.signedOut) {
        _session.terminateLocalSession();
      }

      final message = !remoteRevoked
          ? 'Signed out locally. Remote session revocation could not be confirmed.'
          : null;

      return LogoutResult(
        localSignedOut: _session.phase == SessionPhase.signedOut,
        remoteRevoked: remoteRevoked,
        providerSignedOut: providerSignedOut,
        message: message,
      );
    } finally {
      _busy = false;
    }
  }
}
