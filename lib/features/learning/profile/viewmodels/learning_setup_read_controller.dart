import 'package:flutter/foundation.dart';
import '../../../../core/security/session/session_controller.dart';
import '../data/models/learning_setup_snapshot_dto.dart';
import '../data/repositories/learning_setup_api_repository.dart';

enum LearningSetupReadState { idle, loading, available, denied, unavailable }

/// Read-only current-session projection. A saved snapshot never grants Home access
/// or classifies opaque skill IDs as catalogue labels. No retry or draft mutation.
class LearningSetupReadController extends ChangeNotifier {
  LearningSetupReadController(
      {required ILearningSetupRepository repository,
      required SessionController sessionController})
      : _repository = repository,
        _session = sessionController {
    _unregister = _session.registerPrivateStateClearer(dispose);
  }

  final ILearningSetupRepository _repository;
  final SessionController _session;
  LearningSetupReadState _state = LearningSetupReadState.idle;
  LearningSetupSnapshotDto? _snapshot;
  int _request = 0;
  bool _disposed = false;
  VoidCallback? _unregister;
  LearningSetupReadState get state => _state;
  LearningSetupSnapshotDto? get snapshot => _snapshot;

  Future<void> refresh() async {
    if (_disposed || _state == LearningSetupReadState.loading) return;
    final session = _session.backendSession;
    final request = ++_request;
    _snapshot = null;
    if (session == null || !_session.supportsBackend) {
      _state = LearningSetupReadState.denied;
      notifyListeners();
      return;
    }
    _state = LearningSetupReadState.loading;
    notifyListeners();
    try {
      final result = await _repository.readSetup();
      if (_disposed || request != _request) return;
      if (_session.backendSession != session) {
        _state = LearningSetupReadState.denied;
      } else if (result is SetupSuccess<LearningSetupSnapshotDto>) {
        // Detach all lists from injected adapters; do not expose mutable private state.
        _snapshot = LearningSetupSnapshotDto(
            revision: result.data.revision,
            teachingSkills: List.unmodifiable(result.data.teachingSkills),
            learningSkills: List.unmodifiable(result.data.learningSkills),
            goals: List.unmodifiable(result.data.goals));
        _state = LearningSetupReadState.available;
      } else {
        _state = result is SetupUnauthorized
            ? LearningSetupReadState.denied
            : LearningSetupReadState.unavailable;
      }
    } catch (_) {
      if (_disposed || request != _request) return;
      _state = _session.backendSession == session
          ? LearningSetupReadState.unavailable
          : LearningSetupReadState.denied;
    }
    if (!_disposed && request == _request) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _unregister?.call();
    _unregister = null;
    ++_request;
    _snapshot = null;
    _state = LearningSetupReadState.denied;
    notifyListeners();
    super.dispose();
  }
}
