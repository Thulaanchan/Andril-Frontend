import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import 'account_repository.dart';

/// Identity returned by the current-user profile endpoint, not a Home grant.
/// Account and profile reads must belong to the same backend session boundary.
class LearningProfileBinding {
  const LearningProfileBinding._(this.owner, this.accountId, this.profileId);

  final BackendSession owner;
  final String accountId;
  final String profileId;

  factory LearningProfileBinding.fromJson(Map<String, Object?> json,
      {required BackendSession owner, required Account account}) {
    final id = json['profileId'];
    final created = json['createdAtUtc'];
    if (json['module'] != 'learning' ||
        id is! String ||
        !RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
                caseSensitive: false)
            .hasMatch(id) ||
        id == '00000000-0000-0000-0000-000000000000' ||
        created is! String ||
        !(created.endsWith('Z') || created.endsWith('+00:00')) ||
        DateTime.tryParse(created) == null) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return LearningProfileBinding._(owner, account.accountId, id);
  }

  bool isCurrent(SessionController session) => session.backendSession == owner;
}
