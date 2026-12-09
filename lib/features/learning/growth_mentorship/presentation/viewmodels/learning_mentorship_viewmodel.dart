import 'package:flutter/foundation.dart';

import '../../../../../core/security/session/session_controller.dart';
import '../../domain/entities/learning_growth_evidence.dart';
import '../../domain/entities/learning_mentorship.dart';
import '../../domain/repositories/i_learning_growth_repository.dart';
import '../../../profile/domain/entities/learning_profile.dart';
import '../../../profile/domain/repositories/profile_repository.dart';

enum MentorshipViewStatus {
  initial,
  loading,
  ready,
  empty,
  accessDenied,
  unavailableService,
  error,
}

enum MentorshipTab {
  discover,
  requests,
  active,
}

/// Presentation ViewModel governing voluntary Learning Mentorship (LRN-04, GRW-01-05).
///
/// Follows strict ANDRIL M1 governance:
/// - Voluntary mentor participation only.
/// - Learner-initiated mentorship requests.
/// - Activation occurs ONLY upon mutual agreement (mentor acceptance).
/// - No automatic connection, chat, or XP grant.
/// - Purges private mentorship data immediately upon session revocation.
/// - Rejects stale asynchronous responses via epoch generation checks.
class LearningMentorshipViewModel extends ChangeNotifier {
  final ILearningGrowthRepository repository;
  final SessionController? sessionController;
  final bool isLearningActivated;
  String currentProfileId;
  final ProfileRepository? profileRepository;
  String currentAccountId;
  final String currentDisplayName;

  VoidCallback? _unregisterSessionClearer;

  MentorshipViewStatus _status = MentorshipViewStatus.initial;
  MentorshipTab _activeTab = MentorshipTab.discover;

  List<LearningMentorshipOffer> _offers = const [];
  List<LearningMentorship> _mentorships = const [];
  String? _errorMessage;
  final Set<String> _activeOperations = <String>{};

  int _requestEpoch = 0;
  bool _disposed = false;
  bool _revoked = false;

  LearningMentorshipViewModel({
    required this.repository,
    this.sessionController,
    this.isLearningActivated = false,
    this.currentProfileId = 'current_learner_prof',
    this.profileRepository,
    this.currentAccountId = '',
    this.currentDisplayName = 'Current Learner',
    List<LearningMentorshipOffer>? initialOffers,
    List<LearningMentorship>? initialMentorships,
  }) {
    if (initialOffers != null) {
      _offers = List.unmodifiable(initialOffers);
    }
    if (initialMentorships != null) {
      _mentorships = List.unmodifiable(initialMentorships);
    }
    if (initialOffers != null || initialMentorships != null) {
      _status = (_offers.isEmpty && _mentorships.isEmpty)
          ? MentorshipViewStatus.empty
          : MentorshipViewStatus.ready;
    }

    final session = sessionController;
    if (session != null) {
      _unregisterSessionClearer =
          session.registerPrivateStateClearer(_onSessionCleared);
      session.addListener(_onSessionStateChanged);
    }
  }

  MentorshipViewStatus get status => _status;
  MentorshipTab get activeTab => _activeTab;
  String? get errorMessage => _errorMessage;

  List<LearningMentorshipOffer> get offers => _offers;
  List<LearningMentorship> get mentorships => _mentorships;

  List<LearningMentorship> get pendingRequests =>
      _mentorships.where((m) => m.status.isPending).toList();

  List<LearningMentorship> get activeAgreements =>
      _mentorships.where((m) => m.isActive).toList();

  int get pendingRequestsCount => pendingRequests.length;
  int get activeAgreementsCount => activeAgreements.length;
  int get availableOffersCount => _offers.where((o) => o.isAvailable).length;

  bool get isLoading => _status == MentorshipViewStatus.loading;
  bool get isReady => _status == MentorshipViewStatus.ready;
  bool get isEmpty => _status == MentorshipViewStatus.empty;
  bool get isAccessDenied => _status == MentorshipViewStatus.accessDenied;
  bool get isServiceUnavailable =>
      _status == MentorshipViewStatus.unavailableService;

  bool isOperationInProgress(String opId) => _activeOperations.contains(opId);

  void switchTab(MentorshipTab tab) {
    if (_activeTab != tab) {
      _activeTab = tab;
      notifyListeners();
    }
  }

  Future<void> initialize({bool force = false}) async {
    if (_status == MentorshipViewStatus.loading && !force) return;

    if (!_isAuthorized()) {
      _status = MentorshipViewStatus.accessDenied;
      _errorMessage =
          'Authentication and an activated Learning profile are required to view mentorship.';
      notifyListeners();
      return;
    }

    _status = MentorshipViewStatus.loading;
    _errorMessage = null;
    notifyListeners();

    final currentEpoch = ++_requestEpoch;
    try {
      final profiles = profileRepository;
      if (profiles != null) {
        final result = await profiles.getProfile();
        if (!_isAuthorized() || currentEpoch != _requestEpoch) return;
        if (result is! ProfileSuccess<LearningProfile> ||
            !result.data.isActivated) {
          _onSessionCleared();
          return;
        }
        currentProfileId = result.data.profileId;
        currentAccountId = result.data.accountId;
      }

      final offersResult = await repository.getMentorshipOffers();
      if (!_isAuthorized() || currentEpoch != _requestEpoch) return;
      final mentorshipsResult = await repository.getMentorships();

      if (!_isAuthorized() || currentEpoch != _requestEpoch) return;

      if (offersResult.failureType ==
              LearningGrowthFailureType.serviceUnavailable ||
          mentorshipsResult.failureType ==
              LearningGrowthFailureType.serviceUnavailable) {
        _status = MentorshipViewStatus.unavailableService;
        _errorMessage = LearningGrowthEvidence.disconnectedNotice;
        notifyListeners();
        return;
      }

      if (offersResult.failureType == LearningGrowthFailureType.accessDenied ||
          mentorshipsResult.failureType ==
              LearningGrowthFailureType.accessDenied) {
        _onSessionCleared();
        _status = MentorshipViewStatus.accessDenied;
        _errorMessage = offersResult.errorMessage;
        notifyListeners();
        return;
      }

      if (offersResult.isFailure || mentorshipsResult.isFailure) {
        _status = MentorshipViewStatus.error;
        _errorMessage = offersResult.errorMessage ??
            mentorshipsResult.errorMessage ??
            'Failed to load mentorship records.';
        notifyListeners();
        return;
      }

      _offers = List.unmodifiable(offersResult.data ?? const []);
      _mentorships = List.unmodifiable(
          (mentorshipsResult.data ?? const <LearningMentorship>[])
              .where(_participates));

      _status = (_offers.isEmpty && _mentorships.isEmpty)
          ? MentorshipViewStatus.empty
          : MentorshipViewStatus.ready;
      notifyListeners();
    } catch (e) {
      if (!_isAuthorized() || currentEpoch != _requestEpoch) return;
      _status = MentorshipViewStatus.error;
      _errorMessage =
          'An unexpected error occurred while loading mentorship records.';
      notifyListeners();
    }
  }

  /// A request binds to an exact available offer from the authorized listing.
  Future<bool> sendMentorshipRequest({
    required LearningMentorshipOffer offer,
    required String learningGoal,
    required String message,
  }) async {
    final listed = _offers.where((o) => o.id == offer.id).firstOrNull;
    if (listed == null ||
        listed.mentor != offer.mentor ||
        !listed.isAvailable ||
        !offer.isAvailable ||
        learningGoal.trim().isEmpty ||
        message.trim().isEmpty ||
        listed.mentor.learningProfileId == currentProfileId ||
        listed.mentor.accountId == currentAccountId) return false;
    final peer = listed.mentor.learningProfileId;
    if (_mentorships.any((m) =>
        m.status.isPending &&
        (m.mentor.learningProfileId == peer ||
            m.learner.learningProfileId == peer))) return false;
    return _mutate(
        'peer:$peer',
        () => repository.requestMentorship(
            offerId: listed.id,
            learningGoal: learningGoal.trim(),
            message: message.trim()),
        (m) =>
            m.offer.id == listed.id &&
            m.mentor == listed.mentor &&
            m.learner.learningProfileId == currentProfileId &&
            m.status.isPending);
  }

  Future<bool> acceptMentorship(String id) =>
      _transition(id, repository.acceptMentorship,
          mentorAction: true, next: LearningMentorshipStatus.accepted);
  Future<bool> declineMentorship(String id) =>
      _transition(id, repository.declineMentorship,
          mentorAction: true, next: LearningMentorshipStatus.declined);
  Future<bool> cancelMentorship(String id) =>
      _transition(id, repository.cancelMentorship,
          mentorAction: false, next: LearningMentorshipStatus.cancelled);

  Future<bool> _transition(
      String id,
      Future<LearningGrowthResult<LearningMentorship>> Function(String)
          operation,
      {required bool mentorAction,
      required LearningMentorshipStatus next}) async {
    final existing = _mentorships.where((m) => m.id == id.trim()).firstOrNull;
    if (existing == null || !existing.status.isPending) return false;
    final actor = mentorAction ? existing.mentor : existing.learner;
    if (actor.learningProfileId != currentProfileId ||
        (currentAccountId.isNotEmpty && actor.accountId != currentAccountId))
      return false;
    return _mutate(
        existing.id,
        () => operation(existing.id),
        (m) =>
            m.id == existing.id &&
            m.offer.id == existing.offer.id &&
            m.mentor == existing.mentor &&
            m.learner == existing.learner &&
            m.status == next);
  }

  Future<bool> _mutate(
      String key,
      Future<LearningGrowthResult<LearningMentorship>> Function() operation,
      bool Function(LearningMentorship) validate) async {
    if (!_isAuthorized() ||
        currentProfileId.isEmpty ||
        !_activeOperations.add(key)) return false;
    final epoch = _requestEpoch;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await operation();
      if (!_isAuthorized() || epoch != _requestEpoch) return false;
      final record = result.data;
      if (!result.isSuccess || record == null) {
        _errorMessage = result.errorMessage ?? 'The change could not be saved.';
        if (result.failureType == LearningGrowthFailureType.accessDenied)
          _onSessionCleared();
        return false;
      }
      if (record.module != 'learning' ||
          !_participates(record) ||
          !validate(record)) {
        _errorMessage = 'The returned mentorship could not be verified.';
        return false;
      }
      _mentorships = List.unmodifiable(
          [record, ..._mentorships.where((m) => m.id != record.id)]);
      _status = MentorshipViewStatus.ready;
      return true;
    } catch (_) {
      if (_isAuthorized() && epoch == _requestEpoch)
        _errorMessage = 'The change could not be saved.';
      return false;
    } finally {
      if (_isAuthorized() && epoch == _requestEpoch) {
        _activeOperations.remove(key);
        notifyListeners();
      }
    }
  }

  bool _participates(LearningMentorship record) =>
      [record.learner, record.mentor].any((p) =>
          p.learningProfileId == currentProfileId &&
          (currentAccountId.isEmpty || p.accountId == currentAccountId));
  bool _isAuthorized() {
    if (_disposed || _revoked) return false;
    final session = sessionController;
    if (session != null && session.phase != SessionPhase.signedIn) {
      return false;
    }
    return isLearningActivated;
  }

  void _onSessionCleared() {
    if (_disposed) return;
    _revoked = true;
    if (profileRepository != null) {
      currentProfileId = '';
      currentAccountId = '';
    }
    _offers = const [];
    _mentorships = const [];
    _status = MentorshipViewStatus.accessDenied;
    _errorMessage = null;
    _activeOperations.clear();
    _requestEpoch++;
    notifyListeners();
  }

  void _onSessionStateChanged() {
    if (!_isAuthorized()) {
      _onSessionCleared();
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _onSessionCleared();
    _disposed = true;
    _unregisterSessionClearer?.call();
    sessionController?.removeListener(_onSessionStateChanged);
    super.dispose();
  }
}
