import 'dart:math';

import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';

enum ModuleLifecycleState { neverActivated, active, inactive, unknown }

class ModuleLifecycleEntry {
  const ModuleLifecycleEntry({
    required this.module,
    required this.state,
    this.revision,
  });

  final String module;
  final ModuleLifecycleState state;
  final int? revision;

  factory ModuleLifecycleEntry.fromJson(
    String module,
    Map<String, Object?> json,
  ) {
    final rawState = json['state'];
    final rawRevision = json['revision'];
    if (rawState is! String) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    if (rawRevision != null && rawRevision is! int) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final state = switch (rawState) {
      'active' => ModuleLifecycleState.active,
      'inactive' => ModuleLifecycleState.inactive,
      'neverActivated' => ModuleLifecycleState.neverActivated,
      _ => ModuleLifecycleState.unknown,
    };
    return ModuleLifecycleEntry(
      module: module,
      state: state,
      revision: rawRevision as int?,
    );
  }
}

class ModuleLifecycleStatuses {
  const ModuleLifecycleStatuses({
    required this.learning,
    required this.hobbies,
    required this.social,
    required this.owner,
  });

  final ModuleLifecycleEntry learning;
  final ModuleLifecycleEntry hobbies;
  final ModuleLifecycleEntry social;
  final BackendSession owner;

  ModuleLifecycleEntry entryFor(String module) => switch (module) {
    'learning' => learning,
    'hobbies' => hobbies,
    'social' => social,
    _ => throw ArgumentError('Unsupported module: $module'),
  };

  factory ModuleLifecycleStatuses.fromJson(
    Map<String, Object?> json, {
    required BackendSession owner,
  }) {
    final l = json['learning'];
    final h = json['hobbies'];
    final s = json['social'];
    if (l is! Map<String, Object?> ||
        h is! Map<String, Object?> ||
        s is! Map<String, Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return ModuleLifecycleStatuses(
      learning: ModuleLifecycleEntry.fromJson('learning', l),
      hobbies: ModuleLifecycleEntry.fromJson('hobbies', h),
      social: ModuleLifecycleEntry.fromJson('social', s),
      owner: owner,
    );
  }
}

class ModuleLifecycleTransitionResult {
  const ModuleLifecycleTransitionResult({
    required this.module,
    required this.state,
    required this.revision,
    required this.stateChangedAtUtc,
    required this.outcome,
  });

  final String module;
  final String state;
  final int? revision;
  final String? stateChangedAtUtc;
  final String outcome;

  factory ModuleLifecycleTransitionResult.fromJson(
    Map<String, Object?> json, {
    required String expectedModule,
  }) {
    final mod = json['module'];
    final state = json['state'];
    final rev = json['revision'];
    final changed = json['stateChangedAtUtc'];
    final outcome = json['outcome'];
    if (mod is! String ||
        mod != expectedModule ||
        state is! String ||
        outcome is! String ||
        (rev != null && rev is! int) ||
        (changed != null && changed is! String)) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return ModuleLifecycleTransitionResult(
      module: mod,
      state: state,
      revision: rev as int?,
      stateChangedAtUtc: changed as String?,
      outcome: outcome,
    );
  }
}

/// Canonical repository for `/api/v1/account/modules/{status,activate,reactivate,deactivate}`.
class ModuleLifecycleRepository {
  ModuleLifecycleRepository(this._api, this._session);

  final AndrilApiClient _api;
  final SessionController _session;
  static final Random _random = Random.secure();

  static String newIdempotencyKey() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<ModuleLifecycleStatuses> readStatuses(BackendSession owner) async {
    if (_session.backendSession != owner) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
    final json = await _api.request(AccountEndpoint.moduleStatusGet, owner);
    if (_session.backendSession != owner) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
    return ModuleLifecycleStatuses.fromJson(json, owner: owner);
  }

  Future<ModuleLifecycleTransitionResult> activate(
    String module,
    BackendSession owner, {
    bool socialOptIn = false,
    int? expectedRevision,
    String? idempotencyKey,
  }) => _transition(
    module,
    'activate',
    owner,
    body: <String, Object?>{
      'socialOptIn': socialOptIn,
      if (expectedRevision != null) 'expectedRevision': expectedRevision,
    },
    idempotencyKey: idempotencyKey,
  );

  Future<ModuleLifecycleTransitionResult> reactivate(
    String module,
    BackendSession owner, {
    bool socialOptIn = false,
    int? expectedRevision,
    String? idempotencyKey,
  }) => _transition(
    module,
    'reactivate',
    owner,
    body: <String, Object?>{
      'socialOptIn': socialOptIn,
      if (expectedRevision != null) 'expectedRevision': expectedRevision,
    },
    idempotencyKey: idempotencyKey,
  );

  Future<ModuleLifecycleTransitionResult> deactivate(
    String module,
    BackendSession owner, {
    required int expectedRevision,
    String? idempotencyKey,
  }) => _transition(
    module,
    'deactivate',
    owner,
    body: <String, Object?>{'expectedRevision': expectedRevision},
    idempotencyKey: idempotencyKey,
  );

  Future<ModuleLifecycleTransitionResult> _transition(
    String module,
    String operation,
    BackendSession owner, {
    required Map<String, Object?> body,
    String? idempotencyKey,
  }) async {
    final normModule = module.trim().toLowerCase();
    if (_session.backendSession != owner) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
    final key = idempotencyKey ?? newIdempotencyKey();
    final json = await _api.requestModuleLifecycle(
      normModule,
      operation,
      owner,
      body: body,
      idempotencyKey: key,
    );
    if (_session.backendSession != owner) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
    return ModuleLifecycleTransitionResult.fromJson(
      json,
      expectedModule: normModule,
    );
  }
}
