import 'package:flutter/foundation.dart';

/// GroupKind definition matching M5 `Andril.Groups.Policies.GroupKind`.
enum GroupKind {
  classroom,
  club,
  zone,
}

/// Integration contract boundary for M1 Learning Classrooms interfacing with M5 Shared Groups.
///
/// Complies with:
/// - Published shared-groups.v1.yaml v1.1.0.
/// - BRD v2.4-R1 §07.1 / §06.1, CF-06, CF-07.
/// - Module scope: strictly 'learning'.
/// - GroupKind: strictly 'Classroom'.
@immutable
class LearningGroupContract {
  /// Canonical module scope matching backend `GroupModuleScope`.
  static const String module = 'learning';

  /// Canonical group kind.
  static const GroupKind groupKind = GroupKind.classroom;

  /// Canonical Shared Groups paths; backend independently verifies scope.
  static const String creationEndpoint = '/api/v1/groups';

  static const String discoveryEndpoint = '/api/v1/groups/discover';

  /// Template only. The authenticated API validates resource UUIDs at dispatch.
  static String joinRequestEndpoint(String groupId) =>
      '/api/v1/groups/$groupId/join-requests';

  /// Validates whether a given module scope is strictly compatible with Learning Classrooms.
  static bool isCompatible(String candidateModule, GroupKind candidateKind) {
    return candidateModule.toLowerCase() == module &&
        candidateKind == GroupKind.classroom;
  }
}
