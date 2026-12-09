import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';

bool classroomIdValid(Object? value) =>
    value is String &&
    RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
        .hasMatch(value) &&
    value != '00000000-0000-0000-0000-000000000000';

Map<String, dynamic> _map(Object? value) {
  if (value is! Map<String, dynamic>)
    throw const FormatException('Invalid Classroom response');
  return value;
}

Map<String, dynamic> _scoped(Object? value, String idKey, [String? expected]) {
  final json = _map(value);
  if (json['module'] != 'learning' ||
      json['groupKind'] != 1 ||
      !classroomIdValid(json[idKey]) ||
      (expected != null && json[idKey] != expected)) {
    throw const FormatException('Invalid Classroom scope');
  }
  return json;
}

class ClassroomSummary {
  const ClassroomSummary(this.id, this.name);
  final String id;
  final String name;
  factory ClassroomSummary.decode(Object? value) {
    final json = _scoped(value, 'id');
    final name = json['name'];
    if (name is! String || name.trim().isEmpty || name.length > 160) {
      throw const FormatException('Invalid Classroom name');
    }
    return ClassroomSummary(json['id'] as String, name);
  }
}

class ClassroomDetails {
  const ClassroomDetails(this.classroom, this.description, this.visibility,
      this.revision, this.discoverable);
  final ClassroomSummary classroom;
  final String? description;
  final String visibility;
  final int revision;
  final bool discoverable;
  factory ClassroomDetails.decode(Object? value, String id) {
    final json = _scoped(value, 'id', id);
    final description = json['description'];
    final revision = json['revision'];
    if ((description != null &&
            (description is! String || description.length > 2000)) ||
        !json.containsKey('description') ||
        !['private', 'public'].contains(json['visibility']) ||
        revision is! int ||
        revision < 1 ||
        json['isDiscoverable'] is! bool) {
      throw const FormatException('Invalid Classroom details');
    }
    return ClassroomDetails(
        ClassroomSummary.decode(json),
        description as String?,
        json['visibility'] as String,
        revision,
        json['isDiscoverable'] as bool);
  }
}

enum ClassroomParticipation { none, member, pending }

class ClassroomAdmission {
  const ClassroomAdmission(this.id, this.requestedAt);
  final String id;
  final DateTime requestedAt;
  factory ClassroomAdmission.decode(Object? value) {
    final json = _map(value);
    final raw = json['requestedAtUtc'];
    final time = raw is String ? DateTime.tryParse(raw) : null;
    if (!classroomIdValid(json['requestId']) || time == null || !time.isUtc) {
      throw const FormatException('Invalid admission request');
    }
    return ClassroomAdmission(json['requestId'] as String, time);
  }
}

abstract interface class ClassroomRepository {
  Future<List<ClassroomSummary>> discover(BackendSession owner, String search);
  Future<ClassroomDetails> details(BackendSession owner, String id);
  Future<ClassroomParticipation> participation(BackendSession owner, String id);
  Future<List<ClassroomAdmission>> admissions(BackendSession owner, String id);
  Future<void> mutate(
      BackendSession owner, String id, ClassroomOperation operation,
      {String? requestId, bool? approve});
}

class LearningClassroomsRepository implements ClassroomRepository {
  const LearningClassroomsRepository(this.api);
  final AndrilApiClient api;

  @override
  Future<List<ClassroomSummary>> discover(
      BackendSession owner, String search) async {
    final value = await api.requestClassroom(ClassroomOperation.discover, owner,
        search: search);
    if (value is! List) throw const FormatException('Invalid Classroom list');
    final result = value.map(ClassroomSummary.decode).toList(growable: false);
    if (result.length > 25 ||
        result.map((item) => item.id.toLowerCase()).toSet().length !=
            result.length) {
      throw const FormatException('Invalid Classroom list');
    }
    return List.unmodifiable(result);
  }

  @override
  Future<ClassroomDetails> details(BackendSession owner, String id) async =>
      ClassroomDetails.decode(
          await api.requestClassroom(ClassroomOperation.details, owner,
              groupId: id),
          id);

  @override
  Future<ClassroomParticipation> participation(
      BackendSession owner, String id) async {
    final json = _scoped(
        await api.requestClassroom(ClassroomOperation.participation, owner,
            groupId: id),
        'groupId',
        id);
    final state = json['state'];
    if (state is! int || state < 0 || state > 2)
      throw const FormatException('Invalid participation');
    return ClassroomParticipation.values[state];
  }

  @override
  Future<List<ClassroomAdmission>> admissions(
      BackendSession owner, String id) async {
    final value = await api
        .requestClassroom(ClassroomOperation.admissions, owner, groupId: id);
    if (value is! List) throw const FormatException('Invalid admissions');
    final result = value.map(ClassroomAdmission.decode).toList(growable: false);
    if (result.length > 25 ||
        result.map((item) => item.id.toLowerCase()).toSet().length !=
            result.length) {
      throw const FormatException('Invalid admissions');
    }
    return List.unmodifiable(result);
  }

  @override
  Future<void> mutate(
      BackendSession owner, String id, ClassroomOperation operation,
      {String? requestId, bool? approve}) async {
    if (![
      ClassroomOperation.requestJoin,
      ClassroomOperation.cancelJoin,
      ClassroomOperation.decideAdmission
    ].contains(operation)) {
      throw ArgumentError('Unsupported Classroom mutation');
    }
    final json = _map(await api.requestClassroom(operation, owner,
        groupId: id, requestId: requestId, approve: approve));
    if (json['success'] != true ||
        json['membershipCreated'] is! bool ||
        json['entityRemoved'] is! bool) {
      throw const FormatException('Unconfirmed Classroom operation');
    }
  }
}
