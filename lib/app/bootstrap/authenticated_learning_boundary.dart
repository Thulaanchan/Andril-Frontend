import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/security/session/session_controller.dart';
import '../../core/network/api_client/andril_api_client.dart';
import '../../features/common/chat/domain/module_config.dart';
import '../../features/common/chat/presentation/lifecycle/module_chat_lifecycle.dart';
import '../../shared_core/account/account_handoff_controller.dart';
import '../../shared_core/account/data/learning_profile_binding.dart';
import '../dependencies/registrations/learning/learning_dependencies.dart';
import '../router/learning_router.dart';
import '../themes/learning/learning_theme.dart';

/// Composes canonical authorities; profile existence never grants Home access.
class AuthenticatedLearningBoundary extends StatelessWidget {
  const AuthenticatedLearningBoundary({
    super.key,
    required this.session,
    required this.handoff,
    required this.onboardingHome,
  });
  final SessionController session;
  final AccountHandoffController handoff;
  final Widget onboardingHome;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([session, handoff]),
    builder: (context, _) {
      if (session.phase != SessionPhase.signedIn) return onboardingHome;
      final status = handoff.status;
      if (status == null ||
          handoff.activeModule != 'learning' ||
          handoff.learningHome == null)
        return onboardingHome;
      final binding = handoff.learningProfile;
      if (binding == null ||
          handoff.account?.accountId != binding.accountId ||
          !binding.isCurrent(session)) {
        return const Scaffold(
          body: SafeArea(
            child: Center(
              child: Text('Learning profile verification unavailable.'),
            ),
          ),
        );
      }
      return _LearningRouterHost(
        key: ValueKey((binding.owner, binding.profileId)),
        session: session,
        handoff: handoff,
        binding: binding,
      );
    },
  );
}

class _LearningRouterHost extends StatefulWidget {
  const _LearningRouterHost({
    super.key,
    required this.session,
    required this.handoff,
    required this.binding,
  });
  final SessionController session;
  final AccountHandoffController handoff;
  final LearningProfileBinding binding;
  @override
  State<_LearningRouterHost> createState() => _LearningRouterHostState();
}

class _LearningRouterHostState extends State<_LearningRouterHost> {
  late final LearningDependenciesScope _dependencies;
  late final ModuleChatLifecycle _chatLifecycle;
  late final GoRouter _router;
  @override
  void initState() {
    super.initState();
    _dependencies = LearningDependenciesScope(
      sessionController: widget.session,
      apiClient: widget.handoff.api,
      learningProfileBinding: widget.binding,
    );
    final refresh = Listenable.merge([widget.session, widget.handoff]);
    _chatLifecycle = ModuleChatLifecycle.preview(
      session: widget.session,
      moduleType: AndrilModuleType.learning,
      moduleProfileId: widget.binding.profileId,
      isModuleActive: () =>
          widget.handoff.activeModule == 'learning' &&
          widget.session.isModuleHomeAuthorized('learning'),
      changes: widget.handoff,
    );
    _router = createLearningRouter(
      dependencies: _dependencies,
      accessPolicy: _BoundLearningPolicy(
        widget.session,
        widget.handoff,
        widget.binding,
      ),
      chatPreview: _chatLifecycle,
      refreshListenable: refresh,
      initialLocation: '/learning/home',
    );
  }

  @override
  void dispose() {
    _router.dispose();
    _chatLifecycle.dispose();
    _dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: LearningTheme.theme,
    child: Router.withConfig(config: _router),
  );
}

class _BoundLearningPolicy implements LearningHomeNavigationPolicy {
  const _BoundLearningPolicy(this.session, this.handoff, this.binding);
  final SessionController session;
  final AccountHandoffController handoff;
  final LearningProfileBinding binding;
  @override
  bool get isAuthenticated {
    if (!binding.isCurrent(session)) return false;
    final credential = session.credentialFor(binding.owner);
    final expiry = credential?.expiresAtUtc;
    return session.phase == SessionPhase.signedIn &&
        credential?.emailConfirmed == true &&
        expiry != null &&
        expiry.isAfter(DateTime.now().toUtc());
  }

  @override
  bool get isLearningActivated {
    if (!isAuthenticated ||
        !identical(handoff.learningProfile, binding) ||
        handoff.account?.accountId != binding.accountId ||
        handoff.activeModule != 'learning') {
      return false;
    }
    if (handoff.loadExtendedModuleBindings) {
      return handoff.isModuleHomeAuthorized('learning') &&
          session.isModuleHomeAuthorized('learning');
    }
    return handoff.status?.onboardingComplete == true &&
        handoff.status?.moduleHomeAuthorized == true &&
        session.isModuleHomeAuthorized('learning');
  }

  @override
  Future<bool> authorizeHomeNavigation() async =>
      isAuthenticated && await handoff.authorizeLearningHome(binding);

  @override
  bool get isHomeReadAuthorized =>
      isAuthenticated && identical(handoff.learningHome?.profile, binding);

  @override
  bool get isHomeUnavailable =>
      isAuthenticated &&
      handoff.learningHomeFailure != null &&
      handoff.learningHomeFailure?.issue != HandoffIssue.forbidden &&
      handoff.learningHomeFailure?.issue !=
          HandoffIssue.reauthenticationRequired;

  @override
  String? get homeGoalTitle =>
      isHomeReadAuthorized && handoff.learningHome!.goals.isNotEmpty
      ? handoff.learningHome!.goals.first
      : null;
}
