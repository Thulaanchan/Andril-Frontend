import 'package:flutter/foundation.dart';
import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../../../../shared_core/account/data/learning_profile_binding.dart';
import '../../data/repositories/learning_classrooms_repository.dart';

enum ClassroomStatus {
  idle,
  loading,
  content,
  empty,
  denied,
  unavailable,
  error
}

class LearningClassroomsViewModel extends ChangeNotifier {
  LearningClassroomsViewModel(
      {required this.repository,
      required this.session,
      required this.binding}) {
    session.addListener(_authorizationChanged);
    _unregister = session.registerPrivateStateClearer(_clear);
  }
  final ClassroomRepository repository;
  final SessionController session;
  final LearningProfileBinding binding;
  VoidCallback? _unregister;
  int _epoch = 0;
  bool _disposed = false;
  bool busy = false;
  ClassroomStatus status = ClassroomStatus.idle;
  List<ClassroomSummary> items = const [];
  ClassroomDetails? selected;
  ClassroomParticipation? participation;
  List<ClassroomAdmission>? pending;
  String? message;
  String _search = '';

  bool get authorized {
    if (_disposed ||
        !binding.isCurrent(session) ||
        session.activeModule != 'learning' ||
        !session.isModuleHomeAuthorized('learning')) return false;
    final credential = session.credentialFor(binding.owner);
    return credential != null &&
        credential.emailConfirmed &&
        (credential.expiresAtUtc == null ||
            credential.expiresAtUtc!.isAfter(DateTime.now().toUtc()));
  }

  void _authorizationChanged() {
    if (!authorized) {
      _clear();
      _notify();
    } else if (status == ClassroomStatus.denied) {
      // Restored canonical authority permits a new read, never old cached data.
      status = ClassroomStatus.idle;
      _notify();
    }
  }

  void _clear() {
    _epoch++;
    _search = '';
    items = const [];
    selected = null;
    participation = null;
    pending = null;
    message = null;
    busy = false;
    status = ClassroomStatus.denied;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool _current(int epoch) => !_disposed && epoch == _epoch && authorized;

  Future<void> _run(Future<void> Function(int) operation) async {
    if (busy) return;
    if (!authorized) {
      _clear();
      _notify();
      return;
    }
    final epoch = ++_epoch;
    busy = true;
    message = null;
    _notify();
    try {
      await operation(epoch);
    } catch (error) {
      if (!_current(epoch)) return;
      if (error is HandoffFailure &&
          [
            HandoffIssue.forbidden,
            HandoffIssue.reauthenticationRequired,
            HandoffIssue.sessionChanged
          ].contains(error.issue)) {
        _clear();
      } else if (error is HandoffFailure &&
          error.issue == HandoffIssue.conflict) {
        message = 'Classroom state changed. Refresh before trying again.';
        selected = null;
        participation = null;
        pending = null;
      } else {
        status = error is FormatException
            ? ClassroomStatus.error
            : ClassroomStatus.unavailable;
        selected = null;
        participation = null;
        pending = null;
        items = const [];
      }
    } finally {
      if (epoch == _epoch && !_disposed) busy = false;
      _notify();
    }
  }

  Future<void> discover([String search = '']) => _run((epoch) async {
        _search = search;
        selected = null;
        participation = null;
        pending = null;
        items = const [];
        status = ClassroomStatus.loading;
        _notify();
        final result = await repository.discover(binding.owner, search);
        if (!_current(epoch)) return;
        items = result;
        status =
            result.isEmpty ? ClassroomStatus.empty : ClassroomStatus.content;
      });

  Future<void> open(String id) => _run((epoch) async {
        selected = null;
        participation = null;
        pending = null;
        final details = await repository.details(binding.owner, id);
        if (!_current(epoch)) return;
        final own = await repository.participation(binding.owner, id);
        if (!_current(epoch)) return;
        selected = details;
        participation = own;
      });

  Future<void> loadAdmissions() => _run((epoch) async {
        final detail = selected;
        if (detail == null) return;
        final result =
            await repository.admissions(binding.owner, detail.classroom.id);
        if (_current(epoch)) pending = result;
      });

  Future<void> act(ClassroomOperation operation,
          {String? requestId, bool? approve}) =>
      _run((epoch) async {
        final detail = selected;
        if (detail == null) return;
        if (operation == ClassroomOperation.requestJoin &&
            participation != ClassroomParticipation.none) return;
        if (operation == ClassroomOperation.cancelJoin &&
            participation != ClassroomParticipation.pending) return;
        if (operation == ClassroomOperation.decideAdmission &&
            !(pending?.any((item) => item.id == requestId) ?? false)) return;
        await repository.mutate(binding.owner, detail.classroom.id, operation,
            requestId: requestId, approve: approve);
        if (!_current(epoch)) return;
        // Re-read authoritative state; a discovery card never grants membership.
        participation = null;
        pending = null;
        final own =
            await repository.participation(binding.owner, detail.classroom.id);
        if (!_current(epoch)) return;
        participation = own;
        message = 'Server confirmed the operation.';
      });

  Future<void> retry() => discover(_search);
  void closeDetails() {
    if (busy) return;
    selected = null;
    participation = null;
    pending = null;
    message = null;
    _notify();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _clear();
    session.removeListener(_authorizationChanged);
    _unregister?.call();
    super.dispose();
  }
}
