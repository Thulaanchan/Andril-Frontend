import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';

class Account {
  const Account._(this.accountId, this.createdAtUtc, this.updatedAtUtc);

  final String accountId;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  factory Account.fromJson(Map<String, Object?> json) {
    final id = json['accountId'];
    final created = _utc(json['createdAtUtc']);
    final updated = _utc(json['updatedAtUtc']);
    if (id is! String ||
        !RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
                caseSensitive: false)
            .hasMatch(id) ||
        id == '00000000-0000-0000-0000-000000000000' ||
        created == null ||
        updated == null ||
        updated.isBefore(created)) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return Account._(id, created, updated);
  }

  static DateTime? _utc(Object? value) {
    if (value is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?(Z|\+00:00)$')
            .hasMatch(value)) {
      return null;
    }
    final date = DateTime.tryParse(value);
    if (date == null ||
        date.year != int.parse(value.substring(0, 4)) ||
        date.month != int.parse(value.substring(5, 7)) ||
        date.day != int.parse(value.substring(8, 10)) ||
        date.hour != int.parse(value.substring(11, 13)) ||
        date.minute != int.parse(value.substring(14, 16)) ||
        date.second != int.parse(value.substring(17, 19))) {
      return null;
    }
    return date;
  }
}

class AccountPrivacySettings {
  const AccountPrivacySettings({
    required this.profileDiscoverability,
    required this.ghostModeEnabled,
    required this.directMessagingPolicy,
    required this.allowFriendRequests,
    required this.showActiveModule,
  });

  final String profileDiscoverability;
  final bool ghostModeEnabled;
  final String directMessagingPolicy;
  final bool allowFriendRequests;
  final bool showActiveModule;

  factory AccountPrivacySettings.fromJson(Map<String, Object?> json) {
    final discoverability = json['profileDiscoverability'];
    final ghost = json['ghostModeEnabled'];
    final dmPolicy = json['directMessagingPolicy'];
    final friendReq = json['allowFriendRequests'];
    final showModule = json['showActiveModule'];
    if (discoverability is! String ||
        ghost is! bool ||
        dmPolicy is! String ||
        friendReq is! bool ||
        showModule is! bool) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return AccountPrivacySettings(
      profileDiscoverability: discoverability,
      ghostModeEnabled: ghost,
      directMessagingPolicy: dmPolicy,
      allowFriendRequests: friendReq,
      showActiveModule: showModule,
    );
  }
}

class AccountLifecycleSnapshot {
  const AccountLifecycleSnapshot({
    required this.state,
    required this.revision,
    required this.changedAtUtc,
  });

  final String state;
  final int revision;
  final DateTime? changedAtUtc;

  factory AccountLifecycleSnapshot.fromJson(Map<String, Object?> json) {
    final state = json['state'];
    final revRaw = json['revision'];
    final revision =
        revRaw is int ? revRaw : int.tryParse(revRaw?.toString() ?? '');
    if (state is! String || revision == null) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final changedRaw = json['changedAtUtc']?.toString();
    return AccountLifecycleSnapshot(
      state: state,
      revision: revision,
      changedAtUtc: changedRaw == null ? null : DateTime.tryParse(changedRaw),
    );
  }
}

class AccountRepository {
  const AccountRepository(this._api);
  final AndrilApiClient _api;

  Future<Account> loadOrInitialize(BackendSession session) async {
    try {
      return Account.fromJson(await _api.request(AccountEndpoint.me, session));
    } on HandoffFailure catch (failure) {
      if (failure.issue != HandoffIssue.accountNotInitialized) rethrow;
      return Account.fromJson(
          await _api.request(AccountEndpoint.initialize, session));
    }
  }

  Future<int> synchronizeSession(BackendSession session) async {
    final json = await _api.request(
      AccountEndpoint.sessionSynchronizePost,
      session,
    );
    final revision = json['revision'];
    if (revision is int && revision > 0) return revision;
    throw const HandoffFailure(HandoffIssue.invalidResponse);
  }

  Future<AccountPrivacySettings> getPrivacySettings(
      BackendSession session) async {
    return AccountPrivacySettings.fromJson(
      await _api.getAccountPrivacySettings(session),
    );
  }

  Future<AccountPrivacySettings> updatePrivacySettings(
    BackendSession session,
    AccountPrivacySettings settings,
  ) async {
    return AccountPrivacySettings.fromJson(
      await _api.updateAccountPrivacySettings(
        session,
        profileDiscoverability: settings.profileDiscoverability,
        ghostModeEnabled: settings.ghostModeEnabled,
        directMessagingPolicy: settings.directMessagingPolicy,
        allowFriendRequests: settings.allowFriendRequests,
        showActiveModule: settings.showActiveModule,
      ),
    );
  }

  Future<AccountLifecycleSnapshot> getLifecycle(BackendSession session) async {
    return AccountLifecycleSnapshot.fromJson(
      await _api.getAccountLifecycle(session),
    );
  }

  Future<AccountLifecycleSnapshot> deactivateAccount(
    BackendSession session, {
    required String requestKey,
    required int expectedRevision,
  }) async {
    return AccountLifecycleSnapshot.fromJson(
      await _api.transitionAccountLifecycle(
        session,
        operation: 'deactivate',
        requestKey: requestKey,
        expectedRevision: expectedRevision,
      ),
    );
  }

  Future<AccountLifecycleSnapshot> deleteAccount(
    BackendSession session, {
    required String requestKey,
    required int expectedRevision,
    required bool confirmDeletion,
  }) async {
    return AccountLifecycleSnapshot.fromJson(
      await _api.transitionAccountLifecycle(
        session,
        operation: 'delete',
        requestKey: requestKey,
        expectedRevision: expectedRevision,
        confirmDeletion: confirmDeletion,
      ),
    );
  }

  Future<AccountLifecycleSnapshot> reactivateAccount(
    BackendSession session, {
    required String requestKey,
    required int expectedRevision,
  }) async {
    return AccountLifecycleSnapshot.fromJson(
      await _api.transitionAccountLifecycle(
        session,
        operation: 'reactivate',
        requestKey: requestKey,
        expectedRevision: expectedRevision,
      ),
    );
  }
}
