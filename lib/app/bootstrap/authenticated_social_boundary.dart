import 'package:flutter/material.dart';

import '../../core/constants/app_config.dart';
import '../../core/security/session/session_controller.dart';
import '../../core/widgets/feedback/andril_access_denied_view.dart';
import '../../features/social/likes_matches/domain/authorization/social_access_boundary.dart';
import '../../shared_core/account/account_handoff_controller.dart';
import '../../shared_core/account/data/module_profile_binding.dart';
import '../dependencies/registrations/social/social_dependencies.dart';
import '../router/routes/social/social_router.dart';
import '../router/routes/social/social_routes.dart';
import '../themes/social/social_prototype_theme.dart';

/// Composes canonical authorities for Social; enforces 18+, explicit opt-in,
/// and backend-authoritative module admission.
class AuthenticatedSocialBoundary extends StatelessWidget {
  const AuthenticatedSocialBoundary({
    super.key,
    required this.session,
    required this.handoff,
    required this.onboardingHome,
    this.appConfig,
    this.isHomeAuthorized,
  });

  final SessionController session;
  final AccountHandoffController handoff;
  final Widget onboardingHome;
  final AppConfig? appConfig;
  final bool Function(AccountHandoffController, ModuleProfileBinding)?
      isHomeAuthorized;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([session, handoff]),
        builder: (context, _) {
          if (session.phase != SessionPhase.signedIn) return onboardingHome;
          final status = handoff.status;
          if (status == null || handoff.activeModule != 'social') {
            return onboardingHome;
          }
          if (!handoff.socialAdultEligible || !handoff.socialOptedIn) {
            return SocialAccessDeniedScreen(
              message:
                  'Social requires confirmed 18+ eligibility and explicit opt-in.',
              state: !handoff.socialAdultEligible
                  ? AndrilAccessState.ageRestricted
                  : AndrilAccessState.consentRequired,
            );
          }
          final binding = handoff.socialProfile;
          if (binding == null) {
            return onboardingHome;
          }
          if (handoff.account?.accountId != binding.accountId ||
              !binding.isCurrent(session) ||
              binding.module != 'social') {
            return const SocialAccessDeniedScreen(
              message: 'Social profile verification unavailable.',
              state: AndrilAccessState.unavailable,
            );
          }
          return _SocialRouterHost(
            key: ValueKey((binding.owner, binding.profileId)),
            session: session,
            handoff: handoff,
            binding: binding,
            appConfig: appConfig,
            isHomeAuthorized: isHomeAuthorized,
          );
        },
      );
}

class _SocialRouterHost extends StatefulWidget {
  const _SocialRouterHost({
    super.key,
    required this.session,
    required this.handoff,
    required this.binding,
    this.appConfig,
    this.isHomeAuthorized,
  });

  final SessionController session;
  final AccountHandoffController handoff;
  final ModuleProfileBinding binding;
  final AppConfig? appConfig;
  final bool Function(AccountHandoffController, ModuleProfileBinding)?
      isHomeAuthorized;

  @override
  State<_SocialRouterHost> createState() => _SocialRouterHostState();
}

class _SocialRouterHostState extends State<_SocialRouterHost> {
  late final SocialDependenciesScope _dependencies;
  late final SocialRouter _router;

  @override
  void initState() {
    super.initState();
    final authorized = widget.isHomeAuthorized != null
        ? widget.isHomeAuthorized!(widget.handoff, widget.binding)
        : (widget.handoff.isModuleHomeAuthorized('social') &&
            widget.session.isModuleHomeAuthorized('social'));

    final SocialAccessEvidence? evidence = authorized
        ? SocialAccessEvidence(
            userId: widget.session.subject ?? '',
            isAdult: widget.handoff.socialAdultEligible,
            isOptedIn: widget.handoff.socialOptedIn,
            isAuthoritative: true,
            isRevoked: false,
            verifiedAt: DateTime.now().toUtc(),
            sessionEpoch: widget.binding.owner.epoch,
          )
        : null;

    _dependencies = SocialDependenciesScope(
      sessionController: widget.session,
      isSocialOptedIn: widget.handoff.socialOptedIn,
      accessEvidence: evidence,
      apiClient: widget.handoff.api,
      appConfig: widget.appConfig,
    );
    _router = SocialRouter(
      scope: _dependencies,
      datingProfileId: () => widget.binding.profileId,
    );
  }

  @override
  void dispose() {
    _dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: SocialPrototypeTheme.lightTheme,
        child: Navigator(
          initialRoute: SocialRoutes.home,
          onGenerateRoute: _router.onGenerateRoute,
        ),
      );
}
