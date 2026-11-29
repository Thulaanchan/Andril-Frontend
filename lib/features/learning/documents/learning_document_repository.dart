import 'dart:typed_data';
import 'dart:convert';
import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import '../portfolio_maker/data/services/learning_cv_import_api_adapter.dart';

enum LearningDocumentKind { cv, portfolio }

const cvSectionFields = <String, List<String>>{
  'PersonalInformation': [
    'ProfessionalDisplayName',
    'ProfessionalTitle',
    'Email',
    'Phone',
    'CityCountry',
    'ProfessionalProfileLinks'
  ],
  'ProfessionalSummary': [
    'ProfessionalObjective',
    'CareerSummary',
    'ProfessionalStrengths'
  ],
  'Education': [
    'Institution',
    'Qualification',
    'FieldOfStudy',
    'StartDate',
    'EndDate',
    'GradeOrAcademicResult'
  ],
  'WorkExperience': [
    'Organization',
    'JobTitle',
    'StartDate',
    'EndDate',
    'Responsibilities',
    'ProfessionalAchievements'
  ],
  'Skills': ['SkillName', 'Proficiency', 'SkillCategory'],
  'Projects': [
    'ProjectTitle',
    'Description',
    'Technologies',
    'Contribution',
    'Outcomes'
  ],
  'CertificationsAndAchievements': [
    'CertificationOrAchievementTitle',
    'IssuingOrganization',
    'AwardDate',
    'ExpiryDate',
    'Description'
  ],
};
final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
String documentId(Object? value) {
  if (value is! String ||
      !_uuid.hasMatch(value) ||
      value == '00000000-0000-0000-0000-000000000000')
    throw const FormatException('Invalid private document response.');
  return value;
}

Map<String, dynamic> documentObject(Object? value) {
  if (value is! Map<String, dynamic>)
    throw const FormatException('Invalid private document response.');
  return value;
}

List<dynamic> documentList(Object? value) {
  if (value is! List)
    throw const FormatException('Incomplete private document response.');
  return value;
}

List<String> documentStrings(Object? value) =>
    List.unmodifiable(documentList(value).map((x) {
      if (x is! String)
        throw const FormatException('Invalid private document response.');
      return x;
    }));

class PrivateCvEntry {
  PrivateCvEntry(this.id, this.legacyText, Map<String, String> fields)
      : fields = Map.unmodifiable(fields);
  final String id;
  final String? legacyText;
  final Map<String, String> fields;
}

class PrivateCvSection {
  PrivateCvSection(this.id, this.category, List<PrivateCvEntry> entries)
      : entries = List.unmodifiable(entries);
  final String id, category;
  final List<PrivateCvEntry> entries;
}

class PrivateLearningDocument {
  PrivateLearningDocument(this.id, this.kind, this.template,
      {this.contact = false,
      List<PrivateCvSection> sections = const [],
      List<PrivatePortfolioProject> projects = const []})
      : sections = List.unmodifiable(sections),
        projects = List.unmodifiable(projects);
  final String id;
  final LearningDocumentKind kind;
  final int template;
  final bool contact;
  final List<PrivateCvSection> sections;
  final List<PrivatePortfolioProject> projects;
  static PrivateLearningDocument parse(
      LearningDocumentKind kind, Map<String, Object?> json) {
    final id = documentId(json['id']);
    final template = json['template'];
    if (template is! int || template < 1 || template > 3)
      throw const FormatException('Invalid template.');
    if (kind == LearningDocumentKind.portfolio) {
      final projects = documentList(json['projects'])
          .map((x) => PrivatePortfolioProject.parse(documentObject(x)))
          .toList();
      if (projects.map((x) => x.id).toSet().length != projects.length)
        throw const FormatException('Duplicate project.');
      return PrivateLearningDocument(id, kind, template, projects: projects);
    }
    if (json['includeContactInformation'] is! bool)
      throw const FormatException('Missing contact consent.');
    final allIds = <String>{};
    final sections = documentList(json['sections']).map((x) {
      final s = documentObject(x);
      final category = s['category'];
      if (category is! int || category < 1 || category > 7)
        throw const FormatException('Invalid section.');
      final name = cvSectionFields.keys.elementAt(category - 1);
      final entries = documentList(s['entries']).map((x) {
        final e = documentObject(x);
        final eid = documentId(e['id']);
        if (!allIds.add(eid)) throw const FormatException('Duplicate entry.');
        final legacy = e['legacyText'];
        if (legacy != null && legacy is! String)
          throw const FormatException('Invalid legacy text.');
        final fields = documentObject(e['fields']);
        if (fields.keys.any((k) => !cvSectionFields[name]!.contains(k)) ||
            fields.values.any((v) => v is! String))
          throw const FormatException('Unclassified field.');
        return PrivateCvEntry(
            eid, legacy as String?, fields.cast<String, String>());
      }).toList();
      return PrivateCvSection(documentId(s['id']), name, entries);
    }).toList();
    if (sections.length != 7 ||
        sections.map((x) => x.category).toSet().length != 7 ||
        sections.map((x) => x.id).toSet().length != 7)
      throw const FormatException('Incomplete CV.');
    return PrivateLearningDocument(id, kind, template,
        contact: json['includeContactInformation'] as bool, sections: sections);
  }
}

class PrivatePortfolioProject {
  PrivatePortfolioProject(this.id, this.title, this.description,
      List<String> media, List<String> links)
      : media = List.unmodifiable(media),
        links = List.unmodifiable(links);
  final String id;
  final String? title, description;
  final List<String> media, links;
  static PrivatePortfolioProject parse(Map<String, dynamic> json) {
    if (json['title'] != null && json['title'] is! String ||
        json['description'] != null && json['description'] is! String)
      throw const FormatException('Invalid project.');
    return PrivatePortfolioProject(
        documentId(json['id']),
        json['title'] as String?,
        json['description'] as String?,
        documentStrings(json['mediaReferences']),
        documentStrings(json['externalLinks']));
  }
}

/// No client ownership fields, local success fallback or automatic mutation retry.
/// Session is revalidated after each asynchronous response before private release.
class LearningDocumentRepository {
  LearningDocumentRepository(this.api, this.session, this.imports);
  final AndrilApiClient api;
  final SessionController session;
  final ILearningCvImportRemoteDataSource imports;
  bool _disposed = false;
  final Map<String, BackendSession> _reviewSessions = {};
  BackendSession _current() {
    final current = session.backendSession;
    if (_disposed || current == null || !session.supportsBackend)
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    return current;
  }

  Future<T> _with<T>(Future<T> Function(BackendSession) work) async {
    final actor = _current();
    final value = await work(actor);
    if (_current() != actor)
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    return value;
  }

  String root(LearningDocumentKind kind) =>
      '/api/learning/${kind == LearningDocumentKind.cv ? 'cvs' : 'portfolios'}';
  Future<List<String>> list(LearningDocumentKind kind) => _with((s) async {
        final result = await api.requestLearningDocument('GET', root(kind), s);
        final ids = documentStrings(result['ids']);
        ids.forEach(documentId);
        if (ids.toSet().length != ids.length)
          throw const FormatException('Duplicate document.');
        return ids;
      });
  Future<PrivateLearningDocument> open(LearningDocumentKind kind, String id) =>
      _with((s) async {
        documentId(id);
        final value = PrivateLearningDocument.parse(kind,
            await api.requestLearningDocument('GET', '${root(kind)}/$id', s));
        if (value.id != id)
          throw const FormatException('Mismatched private document.');
        return value;
      });
  Future<String> create(LearningDocumentKind kind, int template) =>
      _with((s) async {
        if (template < 1 || template > 3)
          throw ArgumentError('Invalid template.');
        return documentId((await api.requestLearningDocument(
            'POST', root(kind), s,
            body: {'template': template}))['id']);
      });
  Future<void> template(PrivateLearningDocument d, int template) =>
      _with((s) async {
        if (template < 1 || template > 3)
          throw ArgumentError('Invalid template.');
        await api.requestLearningDocument(
            'PUT', '${root(d.kind)}/${d.id}/template', s,
            body: {'template': template});
      });
  Future<void> consent(String id, bool include) => _with((s) async {
        documentId(id);
        await api.requestLearningDocument(
            'PUT', '/api/learning/cvs/$id/contact-consent', s,
            body: {'includeContactInformation': include});
      });
  Future<void> fields(String id, String category, String entry,
          Map<String, String> fields) =>
      _with((s) async {
        documentId(id);
        documentId(entry);
        if (!cvSectionFields.containsKey(category) ||
            fields.keys.any((k) => !cvSectionFields[category]!.contains(k)))
          throw ArgumentError('Unapproved field.');
        await api.requestLearningDocument(
            'POST', '/api/learning/cvs/$id/sections/$category/structured', s,
            body: {
              'entries': [
                {'id': entry, 'fields': fields}
              ]
            });
      });
  Future<void> project(String portfolio, PrivatePortfolioProject project,
          {required bool create}) =>
      _with((s) async {
        documentId(portfolio);
        if (!create) documentId(project.id);
        await api.requestLearningDocument(
            create ? 'POST' : 'PUT',
            '/api/learning/portfolios/$portfolio/projects${create ? '' : '/${project.id}'}',
            s,
            body: {
              'title': project.title,
              'description': project.description,
              'mediaReferences': project.media,
              'externalLinks': project.links
            });
      });
  Future<void> order(PrivateLearningDocument d, List<String> ids) =>
      _with((s) async {
        if (d.kind != LearningDocumentKind.portfolio ||
            ids.toSet().length != ids.length ||
            !ids.toSet().containsAll(d.projects.map((p) => p.id)) ||
            ids.length != d.projects.length)
          throw ArgumentError('Exact order required.');
        await api.requestLearningDocument(
            'PUT', '/api/learning/portfolios/${d.id}/project-order', s,
            body: {'order': ids});
      });
  Future<void> deletePortfolio(String id) => _with((s) async {
        documentId(id);
        await api.requestLearningDocument(
            'DELETE', '/api/learning/portfolios/$id', s);
      });
  Future<Uint8List> pdf(String id) => _with((s) {
        documentId(id);
        return api.readLearningDocumentOutput('/api/learning/cvs/$id/pdf', s,
            pdf: true);
      });
  Future<String> preview(PrivateLearningDocument d) =>
      _with((s) async => utf8.decode(await api.readLearningDocumentOutput(
          '${root(d.kind)}/${d.id}/preview', s,
          pdf: false)));
  Future<ProjectImportReviewResult> review(
          String portfolio, String cv, List<String> projects) =>
      _with((s) async {
        documentId(portfolio);
        documentId(cv);
        projects.forEach(documentId);
        if (projects.isEmpty || projects.toSet().length != projects.length)
          throw ArgumentError('Select distinct projects.');
        final result = await imports.requestImportReview(
            session: s, portfolioId: portfolio, cvId: cv, projectIds: projects);
        documentId(result.reviewId);
        if (result.portfolioId != portfolio ||
            result.cvId != cv ||
            result.projects.length != projects.length ||
            result.projects.map((p) => p.projectId).toSet().length !=
                projects.length ||
            !result.projects.every((p) => projects.contains(p.projectId)))
          throw const FormatException('Mismatched import review.');
        _reviewSessions[result.reviewId] = s;
        return result;
      });
  Future<void> confirm(ProjectImportReviewResult review) => _with((s) async {
        if (_reviewSessions.remove(review.reviewId) != s) {
          throw const HandoffFailure(HandoffIssue.sessionChanged);
        }
        // Consume local review intent before dispatch: ambiguous writes are not replayed.
        await imports.confirmImportReview(
            session: s, reviewId: review.reviewId, confirmed: true);
      });
  void dispose() {
    _disposed = true;
    _reviewSessions.clear();
  }
}
