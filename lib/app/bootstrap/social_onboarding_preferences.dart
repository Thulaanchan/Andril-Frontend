import 'package:flutter/material.dart';

import '../../core/constants/app_config.dart';
import '../../core/security/session/session_controller.dart';
import '../../features/social/interests_preferences/presentation/social_preferences_screen.dart';
import '../../features/social/interests_preferences/presentation/social_preferences_viewmodel.dart';
import '../../features/social/likes_matches/domain/authorization/social_access_boundary.dart';
import '../../shared_core/account/account_handoff_controller.dart';
import '../dependencies/registrations/social/social_dependencies.dart';

/// Preferences handoff from profile setup, using the same owner-bound Social
/// dependencies as the authenticated module router.
class SocialOnboardingPreferences extends StatefulWidget {
  const SocialOnboardingPreferences({
    super.key,
    required this.session,
    required this.handoff,
    this.appConfig,
  });

  final SessionController session;
  final AccountHandoffController handoff;
  final AppConfig? appConfig;

  @override
  State<SocialOnboardingPreferences> createState() =>
      _SocialOnboardingPreferencesState();
}

class _SocialOnboardingPreferencesState
    extends State<SocialOnboardingPreferences> {
  late final SocialDependenciesScope _scope;
  late final SocialPreferencesViewModel _viewModel;
  late final Future<void> _load;
  late final BackendSession? _owner;
  late final String? _accountId;

  @override
  void initState() {
    super.initState();
    _owner = widget.session.backendSession;
    _accountId = widget.handoff.account?.accountId;
    final evidence = _owner == null
        ? null
        : SocialAccessEvidence(
            userId: widget.session.subject ?? '',
            isAdult: widget.handoff.socialAdultEligible,
            isOptedIn: widget.handoff.socialOptedIn,
            isAuthoritative: true,
            isRevoked: false,
            verifiedAt: DateTime.now().toUtc(),
            sessionEpoch: _owner.epoch,
          );
    _scope = SocialDependenciesScope(
      sessionController: widget.session,
      isSocialOptedIn: widget.handoff.socialOptedIn,
      accessEvidence: evidence,
      apiClient: widget.handoff.api,
      appConfig: widget.appConfig,
    );
    _viewModel = _scope.preferencesViewModel;
    _load = _viewModel.loadPreferences();
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  bool get _isCurrent =>
      _owner != null &&
      widget.session.backendSession == _owner &&
      widget.handoff.account?.accountId == _accountId &&
      widget.handoff.socialAdultEligible &&
      widget.handoff.socialOptedIn &&
      _scope.isSocialAuthorized;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([widget.session, widget.handoff]),
    builder: (context, _) {
      if (!_isCurrent) {
        return Scaffold(
          appBar: AppBar(title: const Text('Social preferences')),
          body: const Center(
            child: Text('Social preferences are unavailable for this session.'),
          ),
        );
      }
      return FutureBuilder<void>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          final loaded =
              _viewModel.status == SocialPreferencesStatus.ready ||
              _viewModel.status == SocialPreferencesStatus.success;
          return SocialPreferencesScreen(
            initialPreferences: loaded ? _viewModel.preferences : null,
            initialErrorMessage: loaded
                ? null
                : 'Preferences could not be loaded. Saving is unavailable right now.',
            onBack: () => Navigator.of(context).pop(false),
            onSave: (updated) => _isCurrent
                ? _viewModel.savePreferences(updated)
                : Future<bool>.value(false),
            onContinue: (_) {
              if (_isCurrent) Navigator.of(context).pop(true);
            },
          );
        },
      );
    },
  );
}
