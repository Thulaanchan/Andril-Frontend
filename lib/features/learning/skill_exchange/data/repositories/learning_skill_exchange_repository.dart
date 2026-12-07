import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/shared/learning_activity_client.dart';
import 'package:andril_mobile/shared_core/account/data/learning_profile_binding.dart';

import '../../domain/entities/skill_exchange.dart';
import '../../domain/entities/skill_exchange_participant.dart';

/// Repository backing Learning Skill Exchange (`/api/learning/activities/SkillExchange`).
class LearningSkillExchangeRepository {
  const LearningSkillExchangeRepository({
    this.isBackendActivated = false,
    AndrilApiClient? api,
    SessionController? sessionController,
    LearningProfileBinding? profileBinding,
  })  : _api = api,
        _sessionController = sessionController,
        _profileBinding = profileBinding;

  final bool isBackendActivated;
  final AndrilApiClient? _api;
  final SessionController? _sessionController;
  final LearningProfileBinding? _profileBinding;

  LearningActivityHttpClient? get _client {
    if (!isBackendActivated || _api == null || _sessionController == null) {
      return null;
    }
    return LearningActivityHttpClient(
      api: _api,
      session: _sessionController,
      binding: _profileBinding,
    );
  }

  Future<List<SkillExchange>> loadExchanges() async {
    final client = _client;
    if (client == null) {
      throw const HandoffFailure(HandoffIssue.unavailable);
    }
    final snapshots = await client.list(LearningActivityKind.skillExchange);
    final selfProfileId = client.currentProfileId.isNotEmpty
        ? client.currentProfileId
        : 'learning_self';
    return snapshots
        .map((snap) => _toSkillExchange(snap, selfProfileId))
        .toList(growable: false);
  }

  Future<SkillExchange> proposeExchange({
    required String offeredSkillId,
    required String wantedSkillId,
  }) async {
    final client = _client;
    if (client == null) {
      throw const HandoffFailure(HandoffIssue.unavailable);
    }
    final snap = await client.create(
      LearningActivityKind.skillExchange,
      <String, Object?>{
        'offeredSkillId': offeredSkillId,
        'wantedSkillId': wantedSkillId,
      },
    );
    final selfProfileId = client.currentProfileId.isNotEmpty
        ? client.currentProfileId
        : 'learning_self';
    return _toSkillExchange(snap, selfProfileId);
  }

  SkillExchange _toSkillExchange(
    LearningActivitySnapshot snap,
    String selfProfileId,
  ) {
    final offered = snap.offeredSkillId?.trim().isNotEmpty == true
        ? snap.offeredSkillId!.trim()
        : 'Offered skill';
    var wanted = snap.wantedSkillId?.trim().isNotEmpty == true
        ? snap.wantedSkillId!.trim()
        : 'Wanted skill';
    if (wanted == offered) {
      wanted = '$wanted (Requested)';
    }
    return SkillExchange.propose(
      id: snap.id,
      sender: SkillExchangeParticipant(
        accountId: 'account_self',
        learningProfileId: selfProfileId,
      ),
      recipient: SkillExchangeParticipant(
        accountId: 'account_peer_${snap.id}',
        learningProfileId: 'peer_${snap.id}',
      ),
      offeredSkill: offered,
      wantedSkill: wanted,
    );
  }
}
