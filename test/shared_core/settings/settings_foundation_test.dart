import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/settings/models/settings_destination.dart';
import 'package:andril_mobile/shared_core/settings/viewmodels/settings_access_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../authentication/foundation_fakes.dart';

class _AccountSource extends FakeSessionSource implements BackendSessionSource {
  BackendCredential? credential;

  @override
  BackendCredential? get backendCredential => credential;

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

void main() {
  test('reserved destinations are unique and unknown identifiers fail closed',
      () {
    expect(SettingsDestination.values.map((e) => e.id).toSet(), hasLength(12));
    const implementedDestinations = {
      SettingsDestination.manageModules,
      SettingsDestination.language,
      SettingsDestination.security,
      SettingsDestination.privacy,
      SettingsDestination.premium,
      SettingsDestination.paymentHistory,
      SettingsDestination.coinWallet,
      SettingsDestination.deleteAccount,
      SettingsDestination.inviteFriends,
      SettingsDestination.about,
      SettingsDestination.logout,
    };

    for (final destination in SettingsDestination.values) {
      expect(SettingsDestination.fromId(destination.id), destination);
      if (implementedDestinations.contains(destination)) {
        expect(
          SettingsDestinationRegistry.availabilityFor(destination,
              hasAccountAccess: true),
          SettingsAvailability.implementedAndAuthorized,
        );
        expect(
          SettingsDestinationRegistry.availabilityFor(destination,
              hasAccountAccess: false),
          SettingsAvailability.implementedButUnauthorized,
        );
      } else {
        for (final access in [false, true]) {
          expect(
            SettingsDestinationRegistry.availabilityFor(destination,
                hasAccountAccess: access),
            SettingsAvailability.unimplemented,
          );
        }
      }
    }
    expect(SettingsDestination.fromId('/unapproved'), isNull);
  });

  late _AccountSource source;
  late SessionController sessions;
  SettingsAccessController? access;

  setUp(() {
    source = _AccountSource();
    sessions = SessionController(source);
  });

  tearDown(() async {
    access?.dispose();
    access = null;
    sessions.dispose();
    await source.signals.close();
  });

  Future<void> signIn(String subject) async {
    source.credential = BackendCredential(subject, 'synthetic-token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)));
    source.signals
        .add(SessionEvent(SessionEventKind.signedIn, subject: subject));
    await flushSessionWork();
  }

  test('restoring and signed-out sessions cannot open settings', () async {
    access = SettingsAccessController(sessions);
    expect(access!.hasAccountAccess, isFalse);
    await sessions.start();
    expect(access!.hasAccountAccess, isFalse);
    await signIn('synthetic-A');
    expect(access!.hasAccountAccess, isFalse);
  });

  test('verified ordinary account access never grants a module', () async {
    await sessions.start();
    await signIn('synthetic-A');
    access = SettingsAccessController(sessions);
    expect(access!.hasAccountAccess, isTrue);
    expect(sessions.moduleHomeAuthorized, isFalse);
    source.credential = null; // Source rejects missing/expired credentials.
    expect(access!.hasAccountAccess, isFalse);
  });

  test('unconfirmed or wrong-account credentials are rejected', () async {
    await sessions.start();
    await signIn('synthetic-A');
    access = SettingsAccessController(sessions);
    source.credential = const BackendCredential(
        'synthetic-A', 'synthetic-token',
        emailConfirmed: false);
    expect(access!.hasAccountAccess, isFalse);
    source.credential = const BackendCredential(
        'synthetic-B', 'synthetic-token',
        emailConfirmed: true);
    expect(access!.hasAccountAccess, isFalse);
  });

  test('account switching permanently invalidates the previous visit',
      () async {
    await sessions.start();
    await signIn('synthetic-A');
    access = SettingsAccessController(sessions);
    await signIn('synthetic-B');
    expect(access!.hasAccountAccess, isFalse);
    await signIn('synthetic-A');
    expect(access!.hasAccountAccess, isFalse);
  });

  test('logout invalidates the visit before asynchronous work resolves',
      () async {
    await sessions.start();
    await signIn('synthetic-A');
    access = SettingsAccessController(sessions);
    source.signals.add(const SessionEvent(SessionEventKind.signedOut));
    expect(access!.hasAccountAccess, isFalse);
    await flushSessionWork();
    await signIn('synthetic-A');
    expect(access!.hasAccountAccess, isFalse);
  });

  test('recovery sessions cannot reuse or create an authorized visit',
      () async {
    await sessions.start();
    await signIn('synthetic-A');
    access = SettingsAccessController(sessions);
    source.signals.add(
        const SessionEvent(SessionEventKind.recovery, subject: 'synthetic-A'));
    await flushSessionWork();
    expect(access!.hasAccountAccess, isFalse);
    access!.dispose();
    access = SettingsAccessController(sessions);
    expect(access!.hasAccountAccess, isFalse);
  });

  test('ordinary token refresh preserves the account visit', () async {
    await sessions.start();
    await signIn('synthetic-A');
    access = SettingsAccessController(sessions);
    source.signals.add(
        const SessionEvent(SessionEventKind.refreshed, subject: 'synthetic-A'));
    await flushSessionWork();
    expect(access!.hasAccountAccess, isTrue);
  });

  test('missing expiry, expired sessions and empty credentials fail closed',
      () async {
    await sessions.start();
    await signIn('synthetic-A');
    access = SettingsAccessController(sessions);
    source.credential = const BackendCredential(
        'synthetic-A', 'synthetic-token',
        emailConfirmed: true);
    expect(access!.hasAccountAccess, isFalse);
    source.credential = BackendCredential('synthetic-A', 'synthetic-token',
        emailConfirmed: true,
        expiresAtUtc:
            DateTime.now().toUtc().subtract(const Duration(seconds: 1)));
    expect(access!.hasAccountAccess, isFalse);
    source.credential = BackendCredential('synthetic-A', '',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)));
    expect(access!.hasAccountAccess, isFalse);
  });

  test('session-source failure revokes an existing visit', () async {
    await sessions.start();
    await signIn('synthetic-A');
    access = SettingsAccessController(sessions);
    source.signals.addError(StateError('synthetic unavailable session'));
    await flushSessionWork();
    expect(access!.hasAccountAccess, isFalse);
    expect(sessions.phase, SessionPhase.unavailable);
  });
}
