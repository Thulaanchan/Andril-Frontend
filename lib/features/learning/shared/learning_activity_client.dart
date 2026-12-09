import 'package:flutter/foundation.dart';

import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import '../../../shared_core/account/data/learning_profile_binding.dart';

/// Parsed server view from `/api/learning/activities/{kind}` (`LearningActivityView`).
@immutable
class LearningActivitySnapshot {
  const LearningActivitySnapshot({
    required this.id,
    required this.revision,
    this.status,
    this.offeredSkillId,
    this.wantedSkillId,
    this.skillIds = const <String>[],
    this.commitments = const <LearningActivityCommitmentView>[],
    this.goals = const <LearningActivityGoalView>[],
  });

  final String id;
  final Map<String, Object?> revision;
  final String? status;
  final String? offeredSkillId;
  final String? wantedSkillId;
  final List<String> skillIds;
  final List<LearningActivityCommitmentView> commitments;
  final List<LearningActivityGoalView> goals;

  static LearningActivitySnapshot? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString().trim() ?? '';
    final revRaw = raw['revision'];
    if (id.isEmpty || revRaw is! Map) return null;
    final gen = revRaw['generation']?.toString().trim() ?? '';
    final ver = revRaw['version'];
    final version = ver is int ? ver : int.tryParse(ver?.toString() ?? '');
    if (gen.isEmpty || version == null) return null;
    final skillIds = <String>[];
    if (raw['skillIds'] is Iterable) {
      for (final item in raw['skillIds'] as Iterable) {
        final s = item?.toString().trim() ?? '';
        if (s.isNotEmpty) skillIds.add(s);
      }
    }
    final commitments = <LearningActivityCommitmentView>[];
    if (raw['commitments'] is Iterable) {
      for (final item in raw['commitments'] as Iterable) {
        if (item is Map) {
          final cid = item['id']?.toString().trim() ?? '';
          final text = item['text']?.toString() ?? '';
          if (cid.isNotEmpty && text.trim().isNotEmpty) {
            commitments.add(LearningActivityCommitmentView(id: cid, text: text));
          }
        }
      }
    }
    final goals = <LearningActivityGoalView>[];
    if (raw['goals'] is Iterable) {
      for (final item in raw['goals'] as Iterable) {
        if (item is Map) {
          final gid = item['id']?.toString().trim() ?? '';
          final text = item['text']?.toString() ?? '';
          final pct = item['progressPercent'] is int
              ? item['progressPercent'] as int
              : int.tryParse(item['progressPercent']?.toString() ?? '0') ?? 0;
          if (gid.isNotEmpty && text.trim().isNotEmpty) {
            goals.add(LearningActivityGoalView(
              id: gid,
              text: text,
              progressPercent: pct.clamp(0, 100),
            ));
          }
        }
      }
    }
    return LearningActivitySnapshot(
      id: id,
      revision: {'generation': gen, 'version': version},
      status: raw['status']?.toString(),
      offeredSkillId: raw['offeredSkillId']?.toString(),
      wantedSkillId: raw['wantedSkillId']?.toString(),
      skillIds: List<String>.unmodifiable(skillIds),
      commitments: List<LearningActivityCommitmentView>.unmodifiable(commitments),
      goals: List<LearningActivityGoalView>.unmodifiable(goals),
    );
  }
}

@immutable
class LearningActivityCommitmentView {
  const LearningActivityCommitmentView({required this.id, required this.text});
  final String id;
  final String text;
}

@immutable
class LearningActivityGoalView {
  const LearningActivityGoalView({
    required this.id,
    required this.text,
    required this.progressPercent,
  });
  final String id;
  final String text;
  final int progressPercent;
}

/// Shared fail-closed HTTP client wrapper for `/api/learning/activities/{kind}`.
class LearningActivityHttpClient {
  const LearningActivityHttpClient({
    required AndrilApiClient api,
    required SessionController session,
    LearningProfileBinding? binding,
  })  : _api = api,
        _session = session,
        _binding = binding;

  final AndrilApiClient _api;
  final SessionController _session;
  final LearningProfileBinding? _binding;

  String get currentProfileId => _binding?.profileId ?? '';

  BackendSession? currentAuthorizedSession() {
    final owner = _session.backendSession;
    if (owner == null ||
        _session.phase != SessionPhase.signedIn ||
        _session.activeModule != 'learning' ||
        !_session.isModuleHomeAuthorized('learning')) {
      return null;
    }
    if (_binding != null && !_binding.isCurrent(_session)) {
      return null;
    }
    return owner;
  }

  void requireSameSession(BackendSession owner) {
    if (_session.backendSession != owner ||
        _session.phase != SessionPhase.signedIn ||
        _session.activeModule != 'learning' ||
        !_session.isModuleHomeAuthorized('learning') ||
        (_binding != null && !_binding.isCurrent(_session))) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
  }

  Future<List<LearningActivitySnapshot>> list(LearningActivityKind kind) async {
    final owner = currentAuthorizedSession();
    if (owner == null) throw const HandoffFailure(HandoffIssue.forbidden);
    final raw = await _api.listLearningActivities(
      owner,
      kind: kind,
      authorizeAccess: () => requireSameSession(owner),
    );
    requireSameSession(owner);
    final outcome = raw['outcome']?.toString();
    if (outcome != 'Available') {
      throw const HandoffFailure(HandoffIssue.unavailable);
    }
    final list = <LearningActivitySnapshot>[];
    if (raw['activities'] is Iterable) {
      for (final item in raw['activities'] as Iterable) {
        final parsed = LearningActivitySnapshot.fromJson(item);
        if (parsed != null) list.add(parsed);
      }
    }
    return List<LearningActivitySnapshot>.unmodifiable(list);
  }

  Future<LearningActivitySnapshot> read(
      LearningActivityKind kind, String id) async {
    final owner = currentAuthorizedSession();
    if (owner == null) throw const HandoffFailure(HandoffIssue.forbidden);
    final raw = await _api.readLearningActivity(
      owner,
      kind: kind,
      id: id,
      authorizeAccess: () => requireSameSession(owner),
    );
    requireSameSession(owner);
    final parsed = LearningActivitySnapshot.fromJson(raw['activity']);
    if (raw['outcome']?.toString() != 'Available' || parsed == null) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return parsed;
  }

  Future<LearningActivitySnapshot> create(
    LearningActivityKind kind,
    Map<String, Object?> body,
  ) async {
    final owner = currentAuthorizedSession();
    if (owner == null) throw const HandoffFailure(HandoffIssue.forbidden);
    final raw = await _api.createLearningActivity(
      owner,
      kind: kind,
      body: body,
      authorizeAccess: () => requireSameSession(owner),
    );
    requireSameSession(owner);
    final parsed = LearningActivitySnapshot.fromJson(raw['activity']);
    if (raw['outcome']?.toString() != 'Saved' || parsed == null) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return parsed;
  }

  Future<LearningActivitySnapshot> command(
    LearningActivityKind kind,
    String id,
    LearningActivityAction action, {
    String? goalId,
    String? text,
    int? progressPercent,
  }) async {
    final owner = currentAuthorizedSession();
    if (owner == null) throw const HandoffFailure(HandoffIssue.forbidden);
    final current = await read(kind, id);
    requireSameSession(owner);
    final raw = await _api.changeLearningActivity(
      owner,
      kind: kind,
      id: id,
      body: {
        'action': action.wireValue,
        'expected': current.revision,
        if (goalId != null) 'goalId': goalId,
        if (text != null) 'text': text,
        if (progressPercent != null) 'progressPercent': progressPercent,
      },
      authorizeAccess: () => requireSameSession(owner),
    );
    requireSameSession(owner);
    final parsed = LearningActivitySnapshot.fromJson(raw['activity']);
    if (raw['outcome']?.toString() != 'Saved' || parsed == null) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return parsed;
  }

  static bool isUuid(String value) => RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(value.trim());
}
