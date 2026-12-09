import 'package:flutter/foundation.dart';

/// GroupKind definition matching M5 `Andril.Groups.Policies.GroupKind`.
enum GroupKind {
  classroom,
  club,
  zone,
}

/// Integration contract boundary for M3 Hobbies Clubs interfacing with M5 Shared Groups.
///
/// Authority Status:
/// - Module scope: strictly 'hobbies'.
/// - GroupKind: strictly 'club'.
/// - M5 owns shared Group Management Backend; M3 owns Clubs frontend (BRD v2.4-R1 §16.1).
/// - Endpoint paths are intentionally omitted until explicitly authorized in
///   `Andril-Backend/contracts/openapi/andril-api.v1.yaml` (see `docs/API_INTEGRATION.md`).
/// - Proposed contract documents are NOT production endpoint authorization; no
///   network calls or membership mutations are implemented here.
@immutable
class HobbiesClubGroupContract {
  HobbiesClubGroupContract._();

  /// Canonical module scope matching backend `GroupModuleScope`.
  static const String module = 'hobbies';

  /// Canonical group kind.
  static const GroupKind groupKind = GroupKind.club;

  /// Explicit gate indicating whether backend endpoints are officially authorized.
  static const bool isEndpointIntegrationAuthorized = false;

  /// Truthful integration state pending official OpenAPI contract publication.
  static const String integrationStatus = 'pending_openapi_authorization';

  /// Validates whether a given module scope and group kind are strictly compatible
  /// with Hobbies Clubs.
  static bool isCompatible(String candidateModule, GroupKind candidateKind) {
    return candidateModule.toLowerCase() == module &&
        candidateKind == GroupKind.club;
  }
}
