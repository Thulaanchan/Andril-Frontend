import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import '../domain/diary_models.dart';

/// Published inventory: Learning-only private CRUD. No retry, owner payload,
/// completion field, retention rule or local-success fallback.
class LearningDiaryRepository {
  LearningDiaryRepository(this.api, this.session, this.profileId);
  final AndrilApiClient api;
  final SessionController session;
  final String profileId;
  bool _disposed = false;
  void dispose() {
    _disposed = true;
  }

  String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  BackendSession _actor() {
    final actor = session.backendSession;
    if (_disposed ||
        actor == null ||
        !session.supportsBackend ||
        profileId.isEmpty) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
    return actor;
  }

  Future<Map<String, Object?>?> _request(String method, DateTime date,
      {DateTime? through, Object? body}) async {
    final actor = _actor();
    final result = await api.requestLearningDiary(method, actor,
        date: dateKey(date),
        through: through == null ? null : dateKey(through),
        body: body);
    if (_actor() != actor)
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    return result;
  }

  Future<List<DateTime>> calendar(DateTime from, DateTime through) async {
    final json = await _request('GET', from, through: through);
    final dates = json?['dates'];
    if (dates is! List) throw const FormatException('Invalid Diary calendar.');
    final output = <DateTime>[];
    for (final raw in dates) {
      if (raw is! String) throw const FormatException('Invalid Diary date.');
      final date = DateTime.tryParse(raw);
      if (date == null ||
          dateKey(date) != raw ||
          raw.compareTo(dateKey(from)) < 0 ||
          raw.compareTo(dateKey(through)) > 0 ||
          output.any((d) => dateKey(d) == raw)) {
        throw const FormatException('Invalid Diary date.');
      }
      output.add(DateTime.utc(date.year, date.month, date.day));
    }
    return List.unmodifiable(output);
  }

  Future<ModuleDiaryEntry?> read(DateTime date) async {
    final json = await _request('GET', date);
    if (json == null) return null;
    if (json['date'] != dateKey(date) || json['plans'] is! List)
      throw const FormatException('Invalid Diary entry.');
    DiaryReflection? reflection;
    final rawReflection = json['reflection'];
    if (rawReflection != null) {
      if (rawReflection is! Map ||
          rawReflection['body'] is! String ||
          (rawReflection['title'] != null && rawReflection['title'] is! String))
        throw const FormatException('Invalid reflection.');
      reflection = DiaryReflection.validated(
          title: rawReflection['title'] as String?,
          body: rawReflection['body'] as String);
    }
    final plans = <DiaryPlan>[];
    for (final raw in json['plans'] as List) {
      if (raw is! Map ||
          raw['id'] is! String ||
          raw['title'] is! String ||
          (raw['description'] != null && raw['description'] is! String))
        throw const FormatException('Invalid plan.');
      final id = raw['id'] as String;
      if (!RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
              .hasMatch(id) ||
          id == '00000000-0000-0000-0000-000000000000')
        throw const FormatException('Invalid plan identity.');
      plans.add(DiaryPlan.validated(
          id: id,
          title: raw['title'] as String,
          description: raw['description'] as String?));
    }
    return ModuleDiaryEntry.create(
        ownerModuleProfileId: profileId,
        module: 'learning',
        date: date,
        reflection: reflection,
        plans: List.unmodifiable(plans));
  }

  Future<void> save(ModuleDiaryEntry entry, {required bool exists}) async {
    if (entry.module != 'learning' ||
        entry.ownerModuleProfileId != profileId ||
        entry.plans.any((p) => p.isCompleted))
      throw ArgumentError('Unsupported Diary content.');
    final validated = ModuleDiaryEntry.create(
        ownerModuleProfileId: profileId,
        module: 'learning',
        date: entry.date,
        reflection: entry.reflection == null
            ? null
            : DiaryReflection.validated(
                title: entry.reflection!.title, body: entry.reflection!.body),
        plans: entry.plans
            .map((p) => DiaryPlan.validated(
                id: p.id, title: p.title, description: p.description))
            .toList());
    await _request(exists ? 'PUT' : 'POST', entry.date, body: {
      'reflection': validated.reflection?.toJson(),
      'plans': validated.plans
          .map((p) =>
              {'id': p.id, 'title': p.title, 'description': p.description})
          .toList(),
    });
  }

  Future<void> delete(DateTime date) async {
    await _request('DELETE', date);
  }
}
