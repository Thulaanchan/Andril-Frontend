import '../../../core/network/api_client/andril_api_client.dart';
import 'learning_profile_binding.dart';

/// Detached data released by the persisted, owner-scoped Home read. This is not
/// a reusable activation receipt or permission for another Learning operation.
class LearningHomeBinding {
  const LearningHomeBinding._(this.profile, this.revision, this.goals);
  final LearningProfileBinding profile;
  final String revision;
  final List<String> goals;

  factory LearningHomeBinding.fromJson(
      Map<String, Object?> json, LearningProfileBinding profile) {
    const invalid = HandoffFailure(HandoffIssue.invalidResponse);
    final home = json['home'];
    if (json['state'] != 1 || home is! Map<String, Object?>) throw invalid;
    final revision = home['revision'];
    final skills = home['skills'];
    final goals = home['goals'];
    if (revision is! String ||
        revision.trim().isEmpty ||
        skills is! List ||
        goals is! List) throw invalid;
    bool uuid(Object? id) =>
        id is String &&
        RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
                caseSensitive: false)
            .hasMatch(id) &&
        id != '00000000-0000-0000-0000-000000000000';
    final skillIds = <String>{};
    for (final skill in skills) {
      if (skill is! Map<String, Object?> ||
          !uuid(skill['id']) ||
          !uuid(skill['skillId']) ||
          !const [1, 2].contains(skill['kind'])) throw invalid;
      final id = skill['id'];
      if (id is! String || !skillIds.add(id)) throw invalid;
    }
    final goalIds = <String>{};
    final texts = <String>[];
    for (final goal in goals) {
      if (goal is! Map<String, Object?> || !uuid(goal['id'])) throw invalid;
      final id = goal['id'];
      final text = goal['text'];
      if (id is! String ||
          !goalIds.add(id) ||
          text is! String ||
          text.trim().isEmpty) throw invalid;
      texts.add(text);
    }
    // Eligibility/completion is checked by the server, never calculated here.
    return LearningHomeBinding._(profile, revision, List.unmodifiable(texts));
  }

  @override
  String toString() => 'Private Learning Home [content omitted]';
}
