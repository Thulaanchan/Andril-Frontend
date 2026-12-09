import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/security/session/session_controller.dart';
import '../../features/common/chat/domain/module_config.dart';
import '../../features/common/chat/presentation/lifecycle/module_chat_lifecycle.dart';
import '../../shared_core/account/account_handoff_controller.dart';
import '../../shared_core/account/data/module_profile_binding.dart';
import '../dependencies/registrations/hobbies/hobbies_dependencies.dart';
import '../router/hobbies_router.dart';
import '../themes/hobbies/hobbies_theme.dart';

/// Composes canonical authorities for Hobbies; profile existence never grants Home access.
class AuthenticatedHobbiesBoundary extends StatelessWidget {
  const AuthenticatedHobbiesBoundary({
    super.key,
    required this.session,
    required this.handoff,
    required this.onboardingHome,
    this.isHomeAuthorized,
  });

  final SessionController session;
  final AccountHandoffController handoff;
  final Widget onboardingHome;
  final bool Function(AccountHandoffController, ModuleProfileBinding)?
      isHomeAuthorized;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([session, handoff]),
        builder: (context, _) {
          if (session.phase != SessionPhase.signedIn) return onboardingHome;
          final status = handoff.status;
          if (status == null || handoff.activeModule != 'hobbies') {
            return onboardingHome;
          }
          final binding = handoff.hobbiesProfile;
          if (binding == null) {
            return onboardingHome;
          }
          if (handoff.account?.accountId != binding.accountId ||
              !binding.isCurrent(session) ||
              binding.module != 'hobbies') {
            return const Scaffold(
              body: SafeArea(
                child: Center(
                  child: Text('Hobbies profile verification unavailable.'),
                ),
              ),
            );
          }
          return _HobbiesRouterHost(
            key: ValueKey((binding.owner, binding.profileId)),
            session: session,
            handoff: handoff,
            binding: binding,
            isHomeAuthorized: isHomeAuthorized,
          );
        },
      );
}

class _HobbiesRouterHost extends StatefulWidget {
  const _HobbiesRouterHost({
    super.key,
    required this.session,
    required this.handoff,
    required this.binding,
    this.isHomeAuthorized,
  });

  final SessionController session;
  final AccountHandoffController handoff;
  final ModuleProfileBinding binding;
  final bool Function(AccountHandoffController, ModuleProfileBinding)?
      isHomeAuthorized;

  @override
  State<_HobbiesRouterHost> createState() => _HobbiesRouterHostState();
}

class _HobbiesRouterHostState extends State<_HobbiesRouterHost> {
  late final HobbiesDependenciesScope _dependencies;
  late final ModuleChatLifecycle _chatLifecycle;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _dependencies = HobbiesDependenciesScope(
      sessionController: widget.session,
      apiClient: widget.handoff.api,
      hobbiesProfileBinding: widget.binding,
    );
    final profileChanges = Listenable.merge([widget.session, widget.handoff]);
    _chatLifecycle = ModuleChatLifecycle.preview(
      session: widget.session,
      moduleType: AndrilModuleType.hobbies,
      moduleProfileId: widget.binding.profileId,
      isModuleActive: () =>
          widget.handoff.activeModule == 'hobbies' &&
          widget.session.isModuleHomeAuthorized('hobbies'),
      changes: widget.handoff,
    );
    _router = createHobbiesRouter(
      accessPolicy: _BoundHobbiesPolicy(
        widget.session,
        widget.handoff,
        widget.binding,
        isHomeAuthorized: widget.isHomeAuthorized,
      ),
      hobbiesProfileResolver: () => _dependencies.hobbiesProfile,
      galleryViewModelBuilder: _dependencies.createGalleryViewModel,
      galleryDataSourceBuilder: _dependencies.createGalleryDataSource,
      communityRepositoryBuilder: _dependencies.createCommunityRepository,
      clubsRepositoryBuilder: _dependencies.createSharedGroupsRepository,
      mapRepositoryBuilder: _dependencies.createMapFlightPointsRepository,
      mapAttractionsLoader: _dependencies.loadAttractions,
      mapAttractionByIdResolver: _dependencies.attractionById,
      currentHobbiesUserIdResolver: () => widget.binding.profileId,
      chatPreview: _chatLifecycle,
      refreshListenable: profileChanges,
      notificationSessionController: widget.session,
      notificationApiClient: widget.handoff.api,
      notificationProfileChanges: profileChanges,
      initialLocation: HobbiesRoutes.home,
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
        data: HobbiesTheme.lightTheme,
        child: Router.withConfig(config: _router),
      );
}

class _BoundHobbiesPolicy implements HobbiesAccessPolicy {
  const _BoundHobbiesPolicy(
    this.session,
    this.handoff,
    this.binding, {
    this.isHomeAuthorized,
  });

  final SessionController session;
  final AccountHandoffController handoff;
  final ModuleProfileBinding binding;
  final bool Function(AccountHandoffController, ModuleProfileBinding)?
      isHomeAuthorized;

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
  bool get isHobbiesActivated {
    if (!isAuthenticated ||
        !identical(handoff.hobbiesProfile, binding) ||
        handoff.account?.accountId != binding.accountId ||
        handoff.activeModule != 'hobbies') {
      return false;
    }
    if (isHomeAuthorized != null) {
      return isHomeAuthorized!(handoff, binding);
    }
    return handoff.isModuleHomeAuthorized('hobbies') &&
        session.isModuleHomeAuthorized('hobbies');
  }
}
