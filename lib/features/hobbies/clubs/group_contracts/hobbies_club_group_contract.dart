import 'package:flutter/foundation.dart';

/// GroupKind definition matching M5 `Andril.Groups.Policies.GroupKind`.
enum GroupKind {
  classroom,
  club,
  zone,
}

/// Integration contract boundary for M3 Hobbies Clubs interfacing with M5 Shared Groups.
///
/// Complies with:
/// - M5 CF-07 Proposed Shared Groups Contract.
/// - BRD v2.4-R1 §07.1 / §16.1, CF-06, CF-07.
/// - Module scope: strictly 'hobbies'.
/// - GroupKind: strictly 'club'.
/// - M5 owns shared Group Management Backend; M3 owns Clubs frontend.
@immutable
class HobbiesClubGroupContract {
  /// Canonical module scope matching backend `GroupModuleScope`.
  static const String module = 'hobbies';

  /// Canonical group kind.
  static const GroupKind groupKind = GroupKind.club;

  /// Proposed path for Hobbies clubs group creation.
  static const String creationEndpoint = '/api/v1/hobbies/clubs';

  /// Proposed path for Hobbies clubs discovery.
  static const String discoveryEndpoint = '/api/v1/hobbies/clubs';

  /// Proposed path for join request creation.
  static String joinRequestEndpoint(String groupId) =>
      '/api/v1/hobbies/clubs/$groupId/join-requests';

  /// Proposed path for club membership management.
  static String membersEndpoint(String groupId) =>
      '/api/v1/hobbies/clubs/$groupId/members';

  /// Validates whether a given module scope is strictly compatible with Hobbies Clubs.
  static bool isCompatible(String candidateModule, GroupKind candidateKind) {
    return candidateModule.toLowerCase() == module &&
        candidateKind == GroupKind.club;
  }
}
