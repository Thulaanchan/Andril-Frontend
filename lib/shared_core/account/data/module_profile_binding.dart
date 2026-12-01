import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import 'account_repository.dart';

/// Canonical backend-issued module profile identity bound to an active [BackendSession].
/// Profile existence never grants module Home authorization on its own.
class ModuleProfileBinding {
  const ModuleProfileBinding._({
    required this.owner,
    required this.accountId,
    required this.profileId,
    required this.module,
    required this.displayName,
    required this.visibility,
  });

  final BackendSession owner;
  final String accountId;
  final String profileId;
  final String module;
  final String displayName;
  final String visibility;

  static final _uuidRegex = RegExp(
    r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  factory ModuleProfileBinding.fromJson(
    Map<String, Object?> json, {
    required String expectedModule,
    required BackendSession owner,
    required Account account,
  }) {
    final id = json['profileId'];
    final mod = json['module'];
    final created = json['createdAtUtc'];
    final displayName = json['displayName'] as String? ?? '';
    final visibility = json['visibility'] as String? ?? 'private';
    if (mod != expectedModule ||
        id is! String ||
        !_uuidRegex.hasMatch(id) ||
        id == '00000000-0000-0000-0000-000000000000' ||
        created is! String ||
        !(created.endsWith('Z') || created.endsWith('+00:00')) ||
        DateTime.tryParse(created) == null) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return ModuleProfileBinding._(
      owner: owner,
      accountId: account.accountId,
      profileId: id,
      module: mod as String,
      displayName: displayName,
      visibility: visibility,
    );
  }

  bool isCurrent(SessionController session) => session.backendSession == owner;
}
