import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';

/// Owner-only evidence, not a candidate compatibility result.
class SocialPersonalityEvidence {
  SocialPersonalityEvidence({
    required this.hasCompletedQuestionnaire,
    required this.hasConfirmation,
    required Iterable<String> unresolvedAxes,
    required Map<String, int?>? partnerPreferences,
  })  : unresolvedAxes = List.unmodifiable(unresolvedAxes),
        partnerPreferences = partnerPreferences == null
            ? null
            : Map.unmodifiable(partnerPreferences);

  final bool hasCompletedQuestionnaire;
  final bool hasConfirmation;
  final List<String> unresolvedAxes;
  final Map<String, int?>? partnerPreferences;
}

class SocialPersonalityEvidenceRepository {
  SocialPersonalityEvidenceRepository({
    required AndrilApiClient api,
    required SessionController session,
    required bool Function() isAuthorized,
  })  : _api = api,
        _session = session,
        _owner = session.backendSession,
        _isAuthorized = isAuthorized;

  final AndrilApiClient _api;
  final SessionController _session;
  final BackendSession? _owner;
  final bool Function() _isAuthorized;

  bool get isCurrent =>
      _owner != null &&
      _session.backendSession == _owner &&
      _session.activeModule == 'social' &&
      _session.isModuleHomeAuthorized('social') &&
      _isAuthorized();

  void _authorize() {
    if (!isCurrent) throw const HandoffFailure(HandoffIssue.forbidden);
  }

  static Never _invalid() =>
      throw const HandoffFailure(HandoffIssue.invalidResponse);

  Future<SocialPersonalityEvidence> read() async {
    _authorize();
    final body = await _api.readOwnSocialPersonality(
      _owner!,
      authorizeAccess: _authorize,
    );
    _authorize();
    if (body.length != 5 || !body.keys.toSet().containsAll(const {
      'questionnaireResponseId', 'questionnaireVersion', 'unresolvedAxes',
      'hasConfirmation', 'partnerPreferences',
    })) _invalid();
    final id = body['questionnaireResponseId'];
    final version = body['questionnaireVersion'];
    final axes = body['unresolvedAxes'];
    final confirmed = body['hasConfirmation'];
    final rawPreferences = body['partnerPreferences'];
    final uuid = RegExp(
      r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
    );
    if ((id == null) != (version == null) ||
        (id != null && (id is! String || !uuid.hasMatch(id) ||
            id == '00000000-0000-0000-0000-000000000000')) ||
        (version != null && (version is! String || version.trim().isEmpty)) ||
        axes is! List ||
        confirmed is! bool) _invalid();
    const allowed = {'SocialEngagement', 'Communication', 'Planning'};
    final distinct = <String>{};
    for (final axis in axes) {
      if (axis is! String || !allowed.contains(axis) ||
          !distinct.add(axis)) _invalid();
    }
    if (id == null && (confirmed || distinct.isNotEmpty)) _invalid();
    Map<String, int?>? preferences;
    if (rawPreferences != null) {
      if (rawPreferences is! Map<String, dynamic> ||
          rawPreferences.length != 3) _invalid();
      preferences = <String, int?>{};
      for (final key in const ['social', 'communication', 'planning']) {
        if (!rawPreferences.containsKey(key)) _invalid();
        final value = rawPreferences[key];
        if (value != null && (value is! int || value < 0 || value > 2)) {
          _invalid();
        }
        preferences[key] = value as int?;
      }
    }
    return SocialPersonalityEvidence(
      hasCompletedQuestionnaire: id != null,
      hasConfirmation: confirmed,
      unresolvedAxes: distinct,
      partnerPreferences: preferences,
    );
  }
}
