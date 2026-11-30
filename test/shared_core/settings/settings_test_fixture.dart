import 'package:andril_mobile/core/security/session/session_controller.dart';

import '../authentication/foundation_fakes.dart';

class SettingsTestSource extends FakeSessionSource
    implements BackendSessionSource {
  BackendCredential? credential;

  @override
  BackendCredential? get backendCredential => credential;

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}

  void signIn(String subject, {Duration lifetime = const Duration(hours: 1)}) {
    credential = BackendCredential(subject, 'synthetic-token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(lifetime));
    signals.add(SessionEvent(SessionEventKind.signedIn, subject: subject));
  }
}
