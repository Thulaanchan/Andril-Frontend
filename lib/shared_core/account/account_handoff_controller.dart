import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/network/api_client/andril_api_client.dart';
import '../../core/security/session/session_controller.dart';
import '../module_switching/domain/module_lifecycle_repository.dart';
import '../onboarding/domain/module_admission_repository.dart';
import '../onboarding/domain/onboarding_status_repository.dart';
import 'data/account_repository.dart';
import 'data/learning_profile_binding.dart';
import 'data/learning_home_binding.dart';
import 'data/module_profile_binding.dart';

enum ModuleSwitchStatus {
  authorized,
  needsProfileSetup,
  needsModuleSetup,
  ineligible,
  denied,
  unavailable,
}

class ModuleSwitchResult {
  const ModuleSwitchResult(this.status, {this.message, this.nextStep});
  final ModuleSwitchStatus status;
  final String? message;
  final String? nextStep;
}

/// In-memory handoff for the current ordinary session. The router has its own
/// authorization policy. Account/setup state is not an entry grant; the separate
/// persisted Home endpoint authorizes only its current owner-scoped read.
class AccountHandoffController extends ChangeNotifier {
  AccountHandoffController(
    this._session,
    this._api, {
    this.loadExtendedModuleBindings = false,
    this.synchronizeTrustedSession = false,
  })  : _accounts = AccountRepository(_api),
        _onboarding = OnboardingStatusRepository(_api),
        _admissions = ModuleAdmissionRepository(_api, _session),
        _lifecycle = ModuleLifecycleRepository(_api, _session) {
    _unregister = _session.registerPrivateStateClearer(_clear);
    _session.addListener(_observe);
    _observe();
  }

  final bool loadExtendedModuleBindings;
  final bool synchronizeTrustedSession;

  final SessionController _session;
  final AndrilApiClient _api;
  AndrilApiClient get api => _api;
  final AccountRepository _accounts;
  final OnboardingStatusRepository _onboarding;
  final ModuleAdmissionRepository _admissions;
  final ModuleLifecycleRepository _lifecycle;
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
  int _switchGeneration = 0;
  bool _switching = false;
  String? _activeModule;
  ModuleLifecycleStatuses? _moduleStatuses;
  HandoffFailure? _moduleStatusesFailure;
  final Map<String, ModuleHomeAdmission> _moduleAdmissions = {};
  final Map<String, HandoffFailure> _moduleAdmissionFailures = {};
  Future<void>? _pending;
  final Stopwatch _retryClock = Stopwatch();
  bool _disposed = false;

  bool get loading => _pending != null;
  bool get switching => _switching;
  String? get activeModule => _activeModule ?? _status?.selectedModule;
  ModuleLifecycleStatuses? get moduleStatuses =>
      _moduleStatuses?.owner == _session.backendSession
          ? _moduleStatuses
          : null;
  HandoffFailure? get moduleStatusesFailure => _moduleStatusesFailure;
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

  String? _profileIdFor(String module) => switch (module) {
        'learning' => learningProfile?.profileId,
        'hobbies' => hobbiesProfile?.profileId,
        'social' => socialProfile?.profileId,
        _ => null,
      };

  ModuleHomeAdmission? admissionFor(String module) {
    final admission = _moduleAdmissions[module];
    final accountId = _account?.accountId;
    final profileId = _profileIdFor(module);
    if (admission == null || accountId == null || profileId == null) {
      return null;
    }
    return admission.isValidFor(
      session: _session,
      expectedModule: module,
      expectedAccountId: accountId,
      expectedProfileId: profileId,
    )
        ? admission
        : null;
  }

  HandoffFailure? admissionFailureFor(String module) =>
      _moduleAdmissionFailures[module];

  bool isModuleHomeAuthorized(String module) {
    final admission = admissionFor(module);
    if (admission == null || !admission.isAuthorized) return false;
    return _session.isModuleHomeAuthorized(module);
  }

  /// A fresh server decision per navigation/read; no positive authorization TTL.
  Future<bool> authorizeLearningHome(LearningProfileBinding profile) {
    final isLearningContext = _status?.selectedModule == 'learning' ||
        activeModule == 'learning' ||
        isModuleHomeAuthorized('learning');
    if (!_isCurrent(profile.owner) ||
        !identical(learningProfile, profile) ||
        _account?.accountId != profile.accountId ||
        !isLearningContext) {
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
    LearningProfileBinding profile,
    int ticket,
  ) async {
    bool current() =>
        ticket == _homeGeneration &&
        _isCurrent(profile.owner) &&
        identical(learningProfile, profile) &&
        _account?.accountId == profile.accountId;
    try {
      final json = await _api.requestLearning(
        LearningEndpoint.home,
        profile.owner,
      );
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
      if (synchronizeTrustedSession) {
        await _accounts.synchronizeSession(owner);
        if (!_isCurrent(owner)) return;
      }
      final account = await _accounts.loadOrInitialize(owner);
      if (!_isCurrent(owner)) return;
      final status = await _onboarding.read(owner);
      if (!_isCurrent(owner)) return;
      _account = account;
      _status = status;

      if (loadExtendedModuleBindings) {
        await _tryReadModuleStatuses(owner);
        if (!_isCurrent(owner)) return;
      }

      final targetModule = _activeModule ?? status.selectedModule;
      final canLoadModule = status.nextStep == 'profile_setup' ||
          status.nextStep == 'onboarding_complete' ||
          _activeModule != null;

      if (!loadExtendedModuleBindings) {
        // Preserve Part 1 unit-test transport expectations.
        if (status.selectedModule == 'learning' &&
            (status.nextStep == 'profile_setup' ||
                status.nextStep == 'onboarding_complete')) {
          await _loadLearningContext(owner, account, checkAdmission: false);
        }
        return;
      }

      if (targetModule != null && canLoadModule) {
        await _loadModuleContext(targetModule, owner, account);
      }
    } on HandoffFailure catch (error) {
      if (!_isCurrent(owner)) return;
      if (error.issue == HandoffIssue.reauthenticationRequired) {
        _api.clearSession();
        _session.terminateLocalSession();
        return;
      }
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

  Future<void> _tryReadModuleStatuses(BackendSession owner) async {
    try {
      final statuses = await _lifecycle.readStatuses(owner);
      if (!_isCurrent(owner)) return;
      _moduleStatuses = statuses;
      _moduleStatusesFailure = null;
    } on HandoffFailure catch (error) {
      if (!_isCurrent(owner)) return;
      _moduleStatusesFailure = error;
    }
  }

  Future<void> refreshModuleStatuses() async {
    final owner = _session.backendSession;
    if (_disposed || owner == null || !_isCurrent(owner)) return;
    await _tryReadModuleStatuses(owner);
    if (!_disposed) notifyListeners();
  }

  Future<void> _loadModuleContext(
    String module,
    BackendSession owner,
    Account account,
  ) async {
    switch (module) {
      case 'learning':
        await _loadLearningContext(owner, account, checkAdmission: true);
      case 'hobbies':
        await _loadHobbiesContext(owner, account);
      case 'social':
        await _loadSocialContext(owner, account);
    }
  }

  Future<void> _loadLearningContext(
    BackendSession owner,
    Account account, {
    required bool checkAdmission,
  }) async {
    try {
      final json = await _api.requestLearning(
        LearningEndpoint.profileGet,
        owner,
      );
      if (!_isCurrent(owner)) return;
      final binding = LearningProfileBinding.fromJson(
        json,
        owner: owner,
        account: account,
      );
      _learningProfile = binding;
      _learningProfileFailure = null;
      await authorizeLearningHome(binding);
      if (!checkAdmission || !_isCurrent(owner)) return;
      await _checkAndRecordAdmission(
        'learning',
        owner,
        account,
        binding.profileId,
      );
    } on HandoffFailure catch (error) {
      if (!_isCurrent(owner)) return;
      _learningProfileFailure = error;
      _session.setModuleAdmission(
        owner: owner,
        module: 'learning',
        authorized: false,
      );
    }
  }

  Future<void> _loadHobbiesContext(
    BackendSession owner,
    Account account,
  ) async {
    try {
      final json = await _api.requestModuleProfile('GET', 'hobbies', '', owner);
      if (!_isCurrent(owner)) return;
      final binding = ModuleProfileBinding.fromJson(
        json,
        expectedModule: 'hobbies',
        owner: owner,
        account: account,
      );
      _hobbiesProfile = binding;
      _hobbiesProfileFailure = null;
      await _checkAndRecordAdmission(
        'hobbies',
        owner,
        account,
        binding.profileId,
      );
    } on HandoffFailure catch (error) {
      if (!_isCurrent(owner)) return;
      _hobbiesProfileFailure = error;
      _session.setModuleAdmission(
        owner: owner,
        module: 'hobbies',
        authorized: false,
      );
    }
  }

  Future<void> _loadSocialContext(BackendSession owner, Account account) async {
    try {
      final starterJson = await _api.request(
        AccountEndpoint.starterModuleGet,
        owner,
      );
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
        final json = await _api.requestModuleProfile(
          'GET',
          'social',
          '',
          owner,
        );
        if (!_isCurrent(owner)) return;
        final binding = ModuleProfileBinding.fromJson(
          json,
          expectedModule: 'social',
          owner: owner,
          account: account,
        );
        _socialProfile = binding;
        _socialProfileFailure = null;
        await _checkAndRecordAdmission(
          'social',
          owner,
          account,
          binding.profileId,
        );
      } else {
        _socialProfile = null;
        _session.setModuleAdmission(
          owner: owner,
          module: 'social',
          authorized: false,
        );
      }
    } on HandoffFailure catch (error) {
      if (!_isCurrent(owner)) return;
      _socialProfileFailure = error;
      _session.setModuleAdmission(
        owner: owner,
        module: 'social',
        authorized: false,
      );
    }
  }

  Future<ModuleHomeAdmission?> _checkAndRecordAdmission(
    String module,
    BackendSession owner,
    Account account,
    String profileId,
  ) async {
    try {
      final admission = await _admissions.checkAdmission(
        module: module,
        owner: owner,
        accountId: account.accountId,
        profileId: profileId,
      );
      if (!_isCurrent(owner)) return null;
      _moduleAdmissions[module] = admission;
      _moduleAdmissionFailures.remove(module);
      _session.setModuleAdmission(
        owner: owner,
        module: module,
        authorized: admission.isAuthorized,
        setActive: (_activeModule ?? _status?.selectedModule) == module,
      );
      return admission;
    } on HandoffFailure catch (error) {
      if (!_isCurrent(owner)) return null;
      _moduleAdmissions.remove(module);
      _moduleAdmissionFailures[module] = error;
      _session.setModuleAdmission(
        owner: owner,
        module: module,
        authorized: false,
      );
      return null;
    }
  }

  /// Switches to [targetModule] (activating or reactivating when authorized),
  /// verifies canonical profile + backend admission, and commits active module
  /// only after validation succeeds. Stale async calls are discarded via [_switchGeneration].
  Future<ModuleSwitchResult> switchModule(
    String targetModule, {
    bool socialOptIn = false,
  }) async {
    final norm = targetModule.trim().toLowerCase();
    if (!const {'learning', 'hobbies', 'social'}.contains(norm)) {
      return const ModuleSwitchResult(
        ModuleSwitchStatus.denied,
        message: 'Unsupported module.',
      );
    }
    final owner = _session.backendSession;
    final account = _account;
    if (_disposed || owner == null || account == null || !_isCurrent(owner)) {
      return const ModuleSwitchResult(
        ModuleSwitchStatus.unavailable,
        message: 'Authenticated session required.',
      );
    }

    final ticket = ++_switchGeneration;
    _switching = true;
    notifyListeners();

    bool stillValid() =>
        !_disposed &&
        ticket == _switchGeneration &&
        _isCurrent(owner) &&
        _account?.accountId == account.accountId;

    try {
      await _tryReadModuleStatuses(owner);
      if (!stillValid()) {
        return const ModuleSwitchResult(ModuleSwitchStatus.unavailable);
      }

      final entry = _moduleStatuses?.entryFor(norm);
      if (entry != null &&
          (entry.state == ModuleLifecycleState.neverActivated ||
              entry.state == ModuleLifecycleState.inactive)) {
        final result = entry.state == ModuleLifecycleState.neverActivated
            ? await _lifecycle.activate(
                norm,
                owner,
                socialOptIn: norm == 'social' ? socialOptIn : false,
                expectedRevision: entry.revision,
              )
            : await _lifecycle.reactivate(
                norm,
                owner,
                socialOptIn: norm == 'social' ? socialOptIn : false,
                expectedRevision: entry.revision,
              );
        if (!stillValid()) {
          return const ModuleSwitchResult(ModuleSwitchStatus.unavailable);
        }
        if (result.state != 'active') {
          return const ModuleSwitchResult(
            ModuleSwitchStatus.denied,
            message: 'Module activation could not be completed.',
          );
        }
        await _tryReadModuleStatuses(owner);
        if (!stillValid()) {
          return const ModuleSwitchResult(ModuleSwitchStatus.unavailable);
        }
      }

      // If Social was activated with explicit opt-in, check starter-module / profile.
      await _loadModuleContext(norm, owner, account);
      if (!stillValid()) {
        return const ModuleSwitchResult(ModuleSwitchStatus.unavailable);
      }

      if (norm == 'social' && (!_socialAdultEligible || !_socialOptedIn)) {
        return const ModuleSwitchResult(
          ModuleSwitchStatus.ineligible,
          message: 'Social requires 18+ eligibility and explicit opt-in.',
        );
      }

      final profileId = _profileIdFor(norm);
      if (profileId == null) {
        _activeModule = norm;
        _session.setActiveModule(norm);
        return const ModuleSwitchResult(
          ModuleSwitchStatus.needsProfileSetup,
          nextStep: 'profile_setup',
        );
      }

      final admission = admissionFor(norm);
      if (admission == null) {
        return const ModuleSwitchResult(
          ModuleSwitchStatus.unavailable,
          message: 'Module admission service unavailable.',
        );
      }

      if (!admission.isAuthorized) {
        _activeModule = norm;
        _session.setModuleAdmission(
          owner: owner,
          module: norm,
          authorized: false,
          setActive: true,
        );
        return ModuleSwitchResult(
          ModuleSwitchStatus.needsModuleSetup,
          nextStep: admission.nextStep,
          message: admission.blockingDependency,
        );
      }

      _activeModule = norm;
      _session.setModuleAdmission(
        owner: owner,
        module: norm,
        authorized: true,
        setActive: true,
      );
      return const ModuleSwitchResult(ModuleSwitchStatus.authorized);
    } on HandoffFailure catch (error) {
      if (!stillValid()) {
        return const ModuleSwitchResult(ModuleSwitchStatus.unavailable);
      }
      final status = switch (error.issue) {
        HandoffIssue.forbidden ||
        HandoffIssue.verificationRequired =>
          ModuleSwitchStatus.ineligible,
        HandoffIssue.conflict => ModuleSwitchStatus.denied,
        _ => ModuleSwitchStatus.unavailable,
      };
      return ModuleSwitchResult(status, message: error.toString());
    } finally {
      if (ticket == _switchGeneration && !_disposed) {
        _switching = false;
        notifyListeners();
      }
    }
  }

  /// Deactivates [module] via backend lifecycle authority and clears its local
  /// admission, profile binding, and active context without disturbing other modules.
  Future<bool> deactivateModule(String module) async {
    final norm = module.trim().toLowerCase();
    final owner = _session.backendSession;
    if (_disposed || owner == null || !_isCurrent(owner)) return false;
    final entry = _moduleStatuses?.entryFor(norm);
    final revision = entry?.revision;
    if (revision == null || revision <= 0) return false;
    try {
      await _lifecycle.deactivate(norm, owner, expectedRevision: revision);
      if (!_isCurrent(owner)) return false;
      _moduleAdmissions.remove(norm);
      _moduleAdmissionFailures.remove(norm);
      _session.clearModuleAdmission(norm);
      if (norm == 'learning') {
        _learningProfile = null;
        _learningProfileFailure = null;
        _clearLearningHome();
      } else if (norm == 'hobbies') {
        _hobbiesProfile = null;
        _hobbiesProfileFailure = null;
      } else if (norm == 'social') {
        _socialProfile = null;
        _socialProfileFailure = null;
      }
      if (_activeModule == norm) {
        _activeModule = null;
      }
      await _tryReadModuleStatuses(owner);
      if (!_disposed) notifyListeners();
      return true;
    } on HandoffFailure {
      return false;
    }
  }

  void _clear() {
    _owner = null;
    _account = null;
    _status = null;
    _activeModule = null;
    ++_switchGeneration;
    _switching = false;
    _moduleStatuses = null;
    _moduleStatusesFailure = null;
    _moduleAdmissions.clear();
    _moduleAdmissionFailures.clear();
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
