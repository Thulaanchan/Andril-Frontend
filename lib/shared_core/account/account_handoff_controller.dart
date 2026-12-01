import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/network/api_client/andril_api_client.dart';
import '../../core/security/session/session_controller.dart';
import '../onboarding/domain/onboarding_status_repository.dart';
import 'data/account_repository.dart';
import 'data/learning_profile_binding.dart';
import 'data/learning_home_binding.dart';
import 'data/module_profile_binding.dart';

/// In-memory handoff for the current ordinary session. The router has its own
/// authorization policy. Account/setup state is not an entry grant; the separate
/// persisted Home endpoint authorizes only its current owner-scoped read.
class AccountHandoffController extends ChangeNotifier {
  AccountHandoffController(
    this._session,
    this._api, {
    this.loadExtendedModuleBindings = false,
  })  : _accounts = AccountRepository(_api),
        _onboarding = OnboardingStatusRepository(_api) {
    _unregister = _session.registerPrivateStateClearer(_clear);
    _session.addListener(_observe);
    _observe();
  }

  final bool loadExtendedModuleBindings;

  final SessionController _session;
  final AndrilApiClient _api;
  AndrilApiClient get api => _api;
  final AccountRepository _accounts;
  final OnboardingStatusRepository _onboarding;
  late final VoidCallback _unregister;
  BackendSession? _owner;
  Account? _account;
  OnboardingStatus? _status;
  HandoffFailure? _failure;
  LearningProfileBinding? _learningProfile;
  HandoffFailure? _learningProfileFailure;
  LearningHomeBinding? _learningHome;
  HandoffFailure? _learningHomeFailure;
  ModuleProfileBinding? _hobbiesProfile;
  HandoffFailure? _hobbiesProfileFailure;
  ModuleProfileBinding? _socialProfile;
  HandoffFailure? _socialProfileFailure;
  bool _socialAdultEligible = false;
  bool _socialOptedIn = false;
  Future<bool>? _homePending;
  LearningProfileBinding? _homePendingProfile;
  int _homeGeneration = 0;
  Future<void>? _pending;
  final Stopwatch _retryClock = Stopwatch();
  bool _disposed = false;

  bool get loading => _pending != null;
  Account? get account => _account;
  OnboardingStatus? get status => _status;
  HandoffFailure? get failure => _failure;
  LearningProfileBinding? get learningProfile =>
      _learningProfile?.isCurrent(_session) == true ? _learningProfile : null;
  HandoffFailure? get learningProfileFailure => _learningProfileFailure;
  LearningHomeBinding? get learningHome =>
      identical(_learningHome?.profile, learningProfile) ? _learningHome : null;
  HandoffFailure? get learningHomeFailure => _learningHomeFailure;
  ModuleProfileBinding? get hobbiesProfile =>
      _hobbiesProfile?.isCurrent(_session) == true ? _hobbiesProfile : null;
  HandoffFailure? get hobbiesProfileFailure => _hobbiesProfileFailure;
  ModuleProfileBinding? get socialProfile =>
      _socialProfile?.isCurrent(_session) == true ? _socialProfile : null;
  HandoffFailure? get socialProfileFailure => _socialProfileFailure;
  bool get socialAdultEligible => _socialAdultEligible;
  bool get socialOptedIn => _socialOptedIn;

  /// A fresh server decision per navigation/read; no positive authorization TTL.
  Future<bool> authorizeLearningHome(LearningProfileBinding profile) {
    if (!_isCurrent(profile.owner) ||
        !identical(learningProfile, profile) ||
        _account?.accountId != profile.accountId ||
        _status?.selectedModule != 'learning') {
      return Future<bool>.value(false);
    }
    final pending = _homePending;
    if (pending != null && identical(_homePendingProfile, profile))
      return pending;
    final ticket = ++_homeGeneration;
    // Keep already released display data mounted while revalidating. Every
    // navigation still awaits this new server read; data is not a cached grant.
    _learningHomeFailure = null;
    _homePendingProfile = profile;
    return _homePending = _readLearningHome(profile, ticket);
  }

  Future<bool> _readLearningHome(
      LearningProfileBinding profile, int ticket) async {
    bool current() =>
        ticket == _homeGeneration &&
        _isCurrent(profile.owner) &&
        identical(learningProfile, profile) &&
        _account?.accountId == profile.accountId;
    try {
      final json =
          await _api.requestLearning(LearningEndpoint.home, profile.owner);
      if (!current()) return false;
      _learningHome = LearningHomeBinding.fromJson(json, profile);
      return true;
    } on HandoffFailure catch (error) {
      if (current()) {
        _learningHome = null;
        _learningHomeFailure = error;
      }
      return false;
    } finally {
      if (ticket == _homeGeneration) {
        _homePending = null;
        _homePendingProfile = null;
      }
    }
  }

  void _clearLearningHome() {
    ++_homeGeneration;
    _learningHome = null;
    _learningHomeFailure = null;
    _homePending = null;
    _homePendingProfile = null;
  }

  void _observe() {
    final owner = _session.backendSession;
    if (owner == null || owner == _owner) return;
    _owner = owner;
    unawaited(retry());
  }

  /// An explicit retry starts with GET, even after an uncertain initialize.
  Future<void> retry() {
    if (_disposed) return Future<void>.value();
    final pending = _pending;
    if (pending != null) return pending;
    final owner = _owner;
    final delay = _failure?.retryAfter;
    if (owner == null ||
        _session.backendSession != owner ||
        (delay != null && _retryClock.elapsed < delay)) {
      return Future<void>.value();
    }
    _failure = null;
    _account = null;
    _status = null;
    _learningProfile = null;
    _learningProfileFailure = null;
    _hobbiesProfile = null;
    _hobbiesProfileFailure = null;
    _socialProfile = null;
    _socialProfileFailure = null;
    _socialAdultEligible = false;
    _socialOptedIn = false;
    _clearLearningHome();
    final work = _load(owner);
    _pending = work;
    notifyListeners();
    return work;
  }

  bool _isCurrent(BackendSession owner) =>
      !_disposed && _owner == owner && _session.backendSession == owner;

  Future<void> _load(BackendSession owner) async {
    try {
      final account = await _accounts.loadOrInitialize(owner);
      if (!_isCurrent(owner)) return;
      final status = await _onboarding.read(owner);
      if (!_isCurrent(owner)) return;
      _account = account;
      _status = status;
      // Starter/profile setup evidence is not activation. Read only the
      // current user's existing Learning identity; never create a profile here.
      if (status.selectedModule == 'learning' &&
          status.nextStep == 'profile_setup') {
        try {
          final json =
              await _api.requestLearning(LearningEndpoint.profileGet, owner);
          if (!_isCurrent(owner)) return;
          _learningProfile = LearningProfileBinding.fromJson(json,
              owner: owner, account: account);
          await authorizeLearningHome(_learningProfile!);
        } on HandoffFailure catch (error) {
          if (!_isCurrent(owner)) return;
          _learningProfileFailure = error;
        }
      } else if (loadExtendedModuleBindings &&
          status.selectedModule == 'hobbies' &&
          status.nextStep == 'profile_setup') {
        try {
          final json =
              await _api.requestModuleProfile('GET', 'hobbies', '', owner);
          if (!_isCurrent(owner)) return;
          _hobbiesProfile = ModuleProfileBinding.fromJson(json,
              expectedModule: 'hobbies', owner: owner, account: account);
        } on HandoffFailure catch (error) {
          if (!_isCurrent(owner)) return;
          _hobbiesProfileFailure = error;
        }
      } else if (loadExtendedModuleBindings &&
          status.selectedModule == 'social' &&
          status.nextStep == 'profile_setup') {
        try {
          final starterJson =
              await _api.request(AccountEndpoint.starterModuleGet, owner);
          if (!_isCurrent(owner)) return;
          final rawModules = starterJson['modules'];
          var adultOk = false;
          if (rawModules is List) {
            for (final m in rawModules) {
              if (m is Map<String, Object?> && m['module'] == 'social') {
                adultOk = m['ageEligible'] == true;
              }
            }
          }
          final membership = starterJson['membership'];
          final optedIn = membership is Map<String, Object?> &&
              membership['module'] == 'social' &&
              membership['socialOptIn'] == true;
          _socialAdultEligible = adultOk;
          _socialOptedIn = optedIn;
          if (adultOk && optedIn) {
            final json =
                await _api.requestModuleProfile('GET', 'social', '', owner);
            if (!_isCurrent(owner)) return;
            _socialProfile = ModuleProfileBinding.fromJson(json,
                expectedModule: 'social', owner: owner, account: account);
          }
        } on HandoffFailure catch (error) {
          if (!_isCurrent(owner)) return;
          _socialProfileFailure = error;
        }
      }
    } on HandoffFailure catch (error) {
      if (!_isCurrent(owner)) return;
      _failure = error;
      _retryClock
        ..reset()
        ..start();
    } finally {
      if (!_disposed && _owner == owner) {
        _pending = null;
        notifyListeners();
      }
    }
  }

  void _clear() {
    _owner = null;
    _account = null;
    _status = null;
    _learningProfile = null;
    _learningProfileFailure = null;
    _hobbiesProfile = null;
    _hobbiesProfileFailure = null;
    _socialProfile = null;
    _socialProfileFailure = null;
    _socialAdultEligible = false;
    _socialOptedIn = false;
    _clearLearningHome();
    _failure = null;
    _pending = null;
    _retryClock
      ..stop()
      ..reset();
    _api.clearSession();
    // SessionController clears private state before it publishes its new phase.
    // Notify our listeners after that transition.
    scheduleMicrotask(() {
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _unregister();
    _session.removeListener(_observe);
    _clear();
    _api.close();
    super.dispose();
  }
}
