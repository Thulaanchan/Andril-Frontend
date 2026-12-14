import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/feedback/andril_access_denied_view.dart';
import '../../shared_core/settings/navigation/settings_navigation.dart';
import '../../features/common/diary/presentation/screens/learning_private_diary_route.dart';
import '../../features/learning/profile/domain/repositories/profile_repository.dart';
import '../../features/learning/profile/domain/entities/learning_profile.dart';
import '../../features/common/notifications/domain/notification_request_context.dart';
import '../../features/common/notifications/presentation/screens/notifications_route_factory.dart';
import '../../features/common/notifications/presentation/screens/notifications_unavailable_screen.dart';

import '../../core/security/session/session_controller.dart';
import '../../features/common/chat/domain/contracts/chat_contract.dart';
import '../../features/common/chat/domain/module_config.dart';
import '../../features/common/chat/presentation/lifecycle/module_chat_lifecycle.dart';
import '../../features/common/chat/presentation/navigation/chat_navigation_contract.dart';
import '../../features/common/chat/presentation/navigation/group_chat_route_factory.dart';
import '../../features/common/chat/presentation/screens/andril_chat_screen.dart';
import '../../features/common/chat/presentation/screens/andril_chats_list_screen.dart';
import '../../features/common/chat/preview/main_app_chat_route_preview.dart';
import '../../features/learning/circles/data/repositories/learning_circles_repository.dart';
import '../../features/learning/circles/presentation/screens/learning_circles_hub_screen.dart';
import '../../features/learning/circles/presentation/viewmodels/learning_circles_viewmodel.dart';
import '../../features/learning/classrooms/presentation/screens/learning_classrooms_screen.dart';
import '../../features/learning/xp/presentation/screens/learning_xp_container.dart';
import '../../features/common/ai_chat/presentation/screens/learning_ai_chat_screen.dart';
import '../../features/learning/connections/data/repositories/learning_connections_repository.dart';
import '../../features/learning/connections/presentation/screens/learning_connections_screen.dart';
import '../../features/learning/connections/presentation/viewmodels/learning_connections_viewmodel.dart';
import '../../features/learning/connections/presentation/widgets/send_connection_request_dialog.dart';
import '../../features/learning/documents/learning_document_repository.dart';
import '../../features/learning/documents/learning_documents_screen.dart';
import '../../features/learning/discovery/data/repositories/learning_discovery_repository.dart';
import '../../features/learning/discovery/domain/entities/learning_partner_candidate.dart';
import '../../features/learning/discovery/presentation/screens/learning_partner_explorer_screen.dart';
import '../../features/learning/discovery/presentation/viewmodels/learning_partner_explorer_viewmodel.dart';
import '../../features/learning/discovery/presentation/widgets/learning_partner_profile_dialog.dart';
import '../../features/learning/growth_mentorship/data/repositories/learning_growth_repository.dart';
import '../../features/learning/growth_mentorship/presentation/screens/learning_mentorship_hub_screen.dart';
import '../../features/learning/growth_mentorship/presentation/screens/my_growth_dashboard_screen.dart';
import '../../features/learning/growth_mentorship/presentation/screens/topic_gap_explanation_screen.dart';
import '../../features/learning/growth_mentorship/presentation/viewmodels/learning_growth_viewmodel.dart';
import '../../features/learning/growth_mentorship/presentation/viewmodels/learning_mentorship_viewmodel.dart';
import '../../features/learning/growth_mentorship/presentation/viewmodels/learning_topic_gap_viewmodel.dart';
import '../../features/learning/home/screens/learning_home_container.dart';
import '../../features/learning/pacts/data/repositories/learning_pacts_repository.dart';
import '../../features/learning/pacts/presentation/screens/learning_pacts_hub_screen.dart';
import '../../features/learning/pacts/presentation/screens/learning_pact_progress_screen.dart';
import '../../features/learning/pacts/presentation/screens/propose_pact_flow_screen.dart';
import '../../features/learning/pacts/presentation/viewmodels/learning_pacts_viewmodel.dart';
import '../../features/learning/profile/screens/learning_onboarding_screen.dart';
import '../../features/learning/profile/screens/learning_profile_screen.dart';
import '../../features/learning/profile/screens/learning_profile_route_notice.dart';
import '../../features/learning/profile/screens/learning_profile_owner_screen.dart';
import '../../features/learning/profile/screens/learning_welcome_screen.dart';
import '../../features/learning/skill_exchange/presentation/screens/skill_exchange_hub_screen.dart';
import '../../features/learning/skill_exchange/presentation/widgets/learning_skill_exchange_route_entry.dart';
import '../../features/shared/presentation/scaffolds/learning_scaffold.dart';
import '../dependencies/registrations/learning/learning_dependencies.dart';
import '../themes/learning/learning_colors.dart';

/// Contract for evaluating route access to protected Learning module surfaces.
///
/// Production gates fail closed until M2 publishes official authentication
/// and module-activation contracts.
abstract interface class LearningAccessPolicy {
  /// Whether the user has an active, authenticated identity session.
  bool get isAuthenticated;

  /// Whether the user has completed onboarding and activated the Learning module.
  bool get isLearningActivated;
}

/// The persisted Home operation is not blanket activation for other features.
abstract interface class LearningHomeNavigationPolicy
    implements LearningAccessPolicy {
  Future<bool> authorizeHomeNavigation();
  bool get isHomeReadAuthorized;
  bool get isHomeUnavailable;
  String? get homeGoalTitle;
}

/// Default production access policy failing closed pending M2 integration.
class ProductionLearningAccessPolicy implements LearningAccessPolicy {
  const ProductionLearningAccessPolicy();

  @override
  bool get isAuthenticated => false;

  @override
  bool get isLearningActivated => false;
}

/// Evaluates Learning route access against an active [SessionController] standing.
///
/// Under M2 admission governance:
/// - [isAuthenticated] requires an active, signed-in session with verified backend credential.
/// - [isLearningActivated] requires verified module authorization ([SessionController.moduleHomeAuthorized]).
class SessionLearningAccessPolicy implements LearningAccessPolicy {
  final SessionController? session;
  const SessionLearningAccessPolicy(this.session);

  @override
  bool get isAuthenticated =>
      session != null &&
      session!.phase == SessionPhase.signedIn &&
      session!.backendSession != null;

  @override
  bool get isLearningActivated =>
      session != null && session!.moduleHomeAuthorized;
}

/// Creates and configures the [GoRouter] instance for the Learning module.
GoRouter createLearningRouter({
  Listenable? refreshListenable,
  LearningAccessPolicy accessPolicy = const ProductionLearningAccessPolicy(),
  LearningDependenciesScope? dependencies,
  String initialLocation = '/learning/welcome',
  List<NavigatorObserver>? observers,
  ModuleChatLifecycle? chatPreview,
  NotificationsRouteFactory? notifications,
}) {
  final notificationRoutes = notifications ??
      (() {
        final session = dependencies?.sessionController;
        final api = dependencies?.diaryApiClient;
        if (session == null || api == null) return null;
        return NotificationsRouteFactory(
          sessionController: session,
          apiClient: api,
          moduleProfileId: (module) => module == NotificationModule.learning
              ? dependencies?.currentLearningProfileId
              : null,
        );
      })();
  Widget bindChat(Widget child) => chatPreview == null
      ? child
      : ModuleChatScope(lifecycle: chatPreview, child: child);
  return GoRouter(
    initialLocation: initialLocation,
    observers: observers,
    refreshListenable: refreshListenable,
    redirect: (context, state) => _handleRedirect(context, state, accessPolicy),
    routes: [
      GoRoute(
        path: '/learning/welcome',
        name: 'learning-welcome',
        builder: (context, state) => LearningWelcomeScreen(
          onContinue: () {
            if (accessPolicy.isAuthenticated &&
                accessPolicy.isLearningActivated) {
              context.go('/learning/home');
            } else {
              context.go('/learning/access-denied');
            }
          },
          onBack: () {
            // Root entry - no back navigation available
          },
        ),
      ),
      GoRoute(
        path: '/learning/access-denied',
        name: 'learning-access-denied',
        builder: (context, state) {
          if (accessPolicy is LearningHomeNavigationPolicy &&
              accessPolicy.isHomeUnavailable) {
            return Scaffold(
              backgroundColor: LearningColors.background,
              body: AndrilAccessDeniedView(
                moduleName: 'Learning',
                state: AndrilAccessState.unavailable,
                accentColor: LearningColors.primary,
                onReturn: () => context.go('/learning/welcome'),
                onSwitchModule: accessPolicy.isAuthenticated
                    ? () => SettingsNavigation.open(context)
                    : null,
                onRetry: () => context.go('/learning/home'),
              ),
            );
          }
          return Scaffold(
            backgroundColor: LearningColors.background,
            body: AndrilAccessDeniedView(
              moduleName: 'Learning',
              state: accessPolicy.isAuthenticated &&
                      !accessPolicy.isLearningActivated
                  ? AndrilAccessState.setupRequired
                  : AndrilAccessState.denied,
              accentColor: LearningColors.primary,
              onReturn: () => context.go('/learning/welcome'),
              onSwitchModule: accessPolicy.isAuthenticated
                  ? () => SettingsNavigation.open(context)
                  : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/learning/notifications',
        name: 'learning-notifications',
        builder: (context, state) =>
            notificationRoutes?.build(context, NotificationModule.learning) ??
            const NotificationsUnavailableScreen(
              module: NotificationModule.learning,
            ),
      ),
      GoRoute(
        path: '/learning/xp',
        name: 'learning-xp',
        builder: (context, state) => LearningXpContainer(
          accessPolicy: accessPolicy,
          session: dependencies?.sessionController,
          apiClient: dependencies?.apiClient,
          onBack: () =>
              context.canPop() ? context.pop() : context.go('/learning/home'),
        ),
      ),
      GoRoute(
        path: '/learning/ai/study-planner',
        name: 'learning-ai-study-planner',
        builder: (context, state) {
          final profileId = dependencies?.currentLearningProfileId ?? '';
          if (!accessPolicy.isAuthenticated ||
              !accessPolicy.isLearningActivated ||
              profileId.isEmpty) {
            return const LearningAiChatScreen(
              currentUserId: '',
              ownerLearningProfileId: '',
              isAccessDenied: true,
            );
          }
          return LearningAiChatScreen(
            currentUserId: profileId,
            ownerLearningProfileId: profileId,
          );
        },
      ),
      GoRoute(
        path: '/learning/onboarding',
        name: 'learning-onboarding',
        builder: (context, state) => LearningOnboardingScreen(
          viewModel: dependencies?.onboardingViewModel,
          setupReadController: dependencies?.setupReadController,
          onExit: () => context.go('/learning/welcome'),
        ),
      ),
      GoRoute(
        path: '/learning/circles',
        name: 'learning-circles',
        builder: (context, state) => LearningCirclesHubScreen(
          viewModel: dependencies?.circlesViewModel ??
              LearningCirclesViewModel(
                repository: const LearningCirclesRepository(),
                sessionController: dependencies?.sessionController,
                isLearningActivated: accessPolicy.isLearningActivated,
                currentProfileId: dependencies?.currentLearningProfileId ?? '',
                currentDisplayName: 'Current Learner',
              ),
        ),
      ),
      GoRoute(
        path: '/learning/pacts',
        name: 'learning-pacts',
        builder: (context, state) => LearningPactsHubScreen(
          appBar: AppBar(
            title: const Text('Learning Pacts'),
            actions: [
              IconButton(
                tooltip: 'Skill Exchange',
                icon: const Icon(Icons.swap_horiz),
                onPressed: () => context.go('/learning/skill-exchange'),
              ),
            ],
          ),
          viewModel: dependencies?.pactsViewModel ??
              LearningPactsViewModel(
                repository: const LearningPactsRepository(),
              ),
        ),
        routes: [
          GoRoute(
            path: 'progress',
            name: 'learning-pacts-progress',
            builder: (context, state) {
              final pactId = state.uri.queryParameters['pactId']?.trim() ?? '';
              return LearningPactProgressScreen(
                pactId: pactId,
                viewModel: dependencies?.pactsViewModel ??
                    LearningPactsViewModel(
                      repository: const LearningPactsRepository(),
                    ),
              );
            },
          ),
          GoRoute(
            path: 'propose',
            name: 'learning-pacts-propose',
            builder: (context, state) => ProposePactFlowScreen(
              viewModel: dependencies?.pactsViewModel ??
                  LearningPactsViewModel(
                    repository: const LearningPactsRepository(),
                  ),
              onPactProposed: () => context.go('/learning/pacts'),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/learning/diary',
        name: 'learning-diary',
        builder: (context, state) => LearningPrivateDiaryRoute(
          api: dependencies?.diaryApiClient,
          session: dependencies?.sessionController,
          profiles: dependencies?.profileRepository,
        ),
      ),
      GoRoute(
        path: '/learning/growth',
        name: 'learning-growth',
        builder: (context, state) => MyGrowthDashboardScreen(
          viewModel: dependencies?.growthViewModel ??
              LearningGrowthViewModel(
                repository: const LearningGrowthRepository(),
              ),
        ),
        routes: [
          GoRoute(
            path: 'topic-gap',
            name: 'learning-growth-topic-gap',
            builder: (context, state) {
              final gapId = state.uri.queryParameters['gapId']?.trim() ?? '';
              return TopicGapExplanationScreen(
                viewModel: LearningTopicGapViewModel(
                  repository: const LearningGrowthRepository(),
                  gapId: gapId,
                  sessionController: dependencies?.sessionController,
                  profileRepository: dependencies?.profileRepository,
                  currentProfileId: '',
                  currentAccountId: '',
                  isLearningActivated: accessPolicy.isLearningActivated,
                ),
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go('/learning/growth'),
              );
            },
          ),
          GoRoute(
            path: 'mentorship',
            name: 'learning-growth-mentorship',
            builder: (context, state) => LearningMentorshipHubScreen(
              viewModel: dependencies?.mentorshipViewModel ??
                  LearningMentorshipViewModel(
                    repository: const LearningGrowthRepository(),
                  ),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/learning/cv-maker',
        name: 'learning-cv-maker',
        builder: (context, state) => LearningDocumentsScreen(
          kind: LearningDocumentKind.cv,
          repository: dependencies?.documents,
        ),
        routes: [
          GoRoute(
            path: 'preview',
            name: 'learning-cv-maker-preview',
            builder: (context, state) => LearningDocumentsScreen(
              kind: LearningDocumentKind.cv,
              repository: dependencies?.documents,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/learning/portfolio-maker',
        name: 'learning-portfolio-maker',
        builder: (context, state) => LearningDocumentsScreen(
          kind: LearningDocumentKind.portfolio,
          repository: dependencies?.documents,
        ),
        routes: [
          GoRoute(
            path: 'preview',
            name: 'learning-portfolio-maker-preview',
            builder: (context, state) => LearningDocumentsScreen(
              kind: LearningDocumentKind.portfolio,
              repository: dependencies?.documents,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/learning/explore',
        name: 'learning-explore',
        redirect: (context, state) =>
            state.uri.replace(path: '/learning/discovery').toString(),
      ),
      GoRoute(
        path: '/learning/connections',
        name: 'learning-connections',
        builder: (context, state) {
          final connectionsVm = dependencies?.connectionsViewModel ??
              LearningConnectionsViewModel(
                repository: const LearningConnectionsRepository(),
              );
          return LearningConnectionsScreen(
            viewModel: connectionsVm,
            onExplorePartners: () => context.go('/learning/discovery'),
            onMessage: (connection) => context.go('/learning/chat'),
            onViewProfile: (connection) {
              final candidate = LearningPartnerCandidate(
                id: connection.peerProfileId,
                displayName: connection.peerDisplayName,
                skillsToShare: connection.sharedSkills,
              );
              LearningPartnerProfileDialog.show(
                context,
                candidate: candidate,
                onConnect: (_) {},
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/learning/skill-exchange',
        name: 'learning-skill-exchange',
        builder: (context, state) {
          if (dependencies != null &&
              accessPolicy.isAuthenticated &&
              accessPolicy.isLearningActivated) {
            return LearningSkillExchangeRouteEntry(
              repositoryBuilder: dependencies.createSkillExchangeRepository,
              currentUserId: dependencies.currentLearningProfileId ?? '',
              isLearningActivated: accessPolicy.isLearningActivated,
              onOpenPacts: () => context.go('/learning/pacts'),
              onBack: () => context.go('/learning/home'),
            );
          }
          return SkillExchangeHubScreen(
            currentUserId: '',
            currentAccountId: '',
            currentDisplayName: '',
            userSkillsToShare: const [],
            userSkillsToLearn: const [],
            initialPartners: const [],
            initialExchanges: const [],
            isLearningActivated: accessPolicy.isLearningActivated,
            isUnavailable: true,
            onOpenPacts: () => context.go('/learning/pacts'),
            onBack: () => context.go('/learning/home'),
          );
        },
      ),
      GoRoute(
        path: '/learning/classrooms/hub',
        name: 'learning-classrooms-hub',
        redirect: (context, state) =>
            state.uri.replace(path: '/learning/classrooms').toString(),
      ),
      GoRoute(
        path: '/learning/profile/editor',
        name: 'learning-profile-editor',
        builder: (context, state) {
          final currentUserId = dependencies?.currentLearningProfileId;
          final profileRepository = dependencies?.profileRepository;
          if (!accessPolicy.isAuthenticated ||
              !accessPolicy.isLearningActivated ||
              currentUserId == null ||
              currentUserId.isEmpty ||
              profileRepository == null) {
            return LearningProfileRouteNotice(
              onReturn: () => context.go('/learning/home'),
            );
          }
          return FutureBuilder<ProfileResult<LearningProfile>>(
            future: profileRepository.getProfile(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: SafeArea(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                );
              }
              final result = snapshot.data;
              if (result is ProfileAccessDenied) {
                return const Scaffold(
                  body: AndrilAccessDeniedView(
                    moduleName: 'Learning',
                    state: AndrilAccessState.denied,
                    accentColor: LearningColors.primary,
                  ),
                );
              }
              if (result is ProfileSuccess<LearningProfile> &&
                  result.data.profileId != currentUserId) {
                return const Scaffold(
                  body: AndrilAccessDeniedView(
                    moduleName: 'Learning',
                    state: AndrilAccessState.denied,
                    accentColor: LearningColors.primary,
                  ),
                );
              }
              if (snapshot.hasError ||
                  result is! ProfileSuccess<LearningProfile>) {
                return LearningProfileRouteNotice(
                  onReturn: () => context.go('/learning/home'),
                );
              }
              return LearningProfileScreen(
                initialProfile: result.data,
                isEditMode: true,
                currentUserId: currentUserId,
                onSaveProfile: (profile) async {
                  if (profile.profileId != currentUserId ||
                      !accessPolicy.isAuthenticated ||
                      !accessPolicy.isLearningActivated) return false;
                  final update = await profileRepository.updateProfile(profile);
                  return update is ProfileSuccess<LearningProfile> &&
                      update.data.profileId == currentUserId;
                },
                onBack: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/learning/home');
                  }
                },
              );
            },
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          final chatEntry = state.uri.path == '/learning/chat';
          return LearningScaffold(
              navigationShell: navigationShell,
              roundedNavigation: chatEntry,
              appBar: chatEntry
                  ? const PreferredSize(
                      preferredSize: Size.zero, child: SizedBox.shrink())
                  : null);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/learning/home',
                name: 'learning-home',
                builder: (context, state) => LearningHomeContainer(
                  dependencies: dependencies,
                  accessPolicy: accessPolicy,
                  onNotificationTap: () =>
                      context.push('/learning/notifications'),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/learning/classrooms',
                name: 'learning-classrooms',
                builder: (context, state) => LearningClassroomsScreen(
                  viewModel: dependencies?.classroomsViewModel,
                  embedded: true,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/learning/discovery',
                name: 'learning-discovery',
                builder: (context, state) {
                  final discoveryVm = dependencies?.discoveryViewModel ??
                      LearningPartnerExplorerViewModel(
                        repository: const LearningDiscoveryRepository(),
                      );
                  final connectionsVm = dependencies?.connectionsViewModel;
                  return LearningPartnerExplorerScreen(
                    viewModel: discoveryVm,
                    embedded: true,
                    onConnect: (candidate) async {
                      if (connectionsVm != null) {
                        final sent = await SendConnectionRequestDialog.show(
                          context,
                          candidate: candidate,
                          onSend: (note) async {
                            return await connectionsVm.sendRequest(
                              candidate,
                              note: note,
                            );
                          },
                        );
                        if (sent == true && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Connection request sent to ${candidate.displayName}.',
                              ),
                            ),
                          );
                        }
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Connection request to ${candidate.displayName} registered.',
                            ),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/learning/chat',
                name: 'learning-chat',
                builder: (context, state) {
                  final list = AndrilChatsListScreen(
                    key: const ValueKey('learning_chats_list_screen'),
                    moduleConfig: AndrilModuleConfig.learning,
                    showPreviewBadge: chatPreview != null,
                    onNotificationsTap: () =>
                        context.push('/learning/notifications'),
                    onOpenConversation: (item) {
                      if (!context.mounted ||
                          chatPreview == null ||
                          !chatPreview.canOpen(item.id) ||
                          chatPreview.moduleType != AndrilModuleType.learning) {
                        return;
                      }
                      context.go(
                        '/learning/chat/${item.id}',
                        extra: item.partner,
                      );
                    },
                  );
                  return bindChat(
                    chatPreview == null
                        ? ChatListPreviewScope(
                            moduleType: AndrilModuleType.learning,
                            status: ChatListPreviewStatus.unavailable,
                            child: list,
                          )
                        : list,
                  );
                },
                routes: [
                  GoRoute(
                    path: ':conversationId',
                    name: 'learning-chat-detail',
                    builder: (context, state) {
                      final conversationId =
                          state.pathParameters['conversationId'];
                      final api = dependencies?.apiClient;
                      final session = dependencies?.sessionController;
                      final owner = session?.backendSession;
                      final ownProfileId =
                          dependencies?.currentLearningProfileId;
                      String? canonicalId;
                      if (conversationId != null) {
                        try {
                          canonicalId = canonicalChatId(conversationId);
                        } catch (_) {
                          canonicalId = null;
                        }
                      }
                      if (api != null &&
                          session != null &&
                          owner != null &&
                          ownProfileId != null &&
                          canonicalId != null) {
                        return GroupChatRouteFactory.verifiedConversation(
                          api: api,
                          owner: owner,
                          module: AndrilModuleType.learning,
                          ownProfileId: ownProfileId,
                          conversationId: canonicalId,
                          groupId: canonicalId,
                          title: 'Learning Chat',
                          authorizationChanges: session,
                          isAuthorized: () =>
                              !dependencies!.isDisposed &&
                              accessPolicy.isAuthenticated &&
                              accessPolicy.isLearningActivated &&
                              session.backendSession == owner,
                          realtimeClientBuilder: () =>
                              GroupChatRouteFactory.realtimeClientForVerifiedConversation(
                            apiOrigin: api.apiOrigin,
                            session: session,
                            owner: owner,
                            boundModule: AndrilModuleType.learning.name,
                            trustedSecurityContext:
                                api.trustedSecurityContext as SecurityContext?,
                          ),
                        );
                      }
                      final partnerExtra = state.extra is AndrilModuleProfile
                          ? state.extra as AndrilModuleProfile
                          : null;

                      // Validate conversation against Learning module scope
                      final validation = ChatNavigationParams.validate(
                        rawModule: 'learning',
                        conversationId: conversationId,
                        partner: partnerExtra,
                        allowedConversationsByModule:
                            MockConversationCatalog.previewAllowedConversations,
                      );

                      if (!validation.isValid) {
                        return ChatRouteDeniedScreen(
                          reason: validation.denialReason ??
                              'Invalid Learning chat navigation parameters.',
                          onReturn: () => context.go('/learning/chat'),
                        );
                      }

                      final params = validation.params!;
                      final catalogPartner =
                          MockConversationCatalog.defaultPartnerFor(
                        params.moduleType,
                        params.conversationId,
                      );

                      if (catalogPartner == null) {
                        return ChatRouteDeniedScreen(
                          reason:
                              'Conversation "${params.conversationId}" is not available in Learning.',
                          onReturn: () => context.go('/learning/chat'),
                        );
                      }

                      // Verify partner consistency if extra was provided (reject spoofed partners).
                      if (partnerExtra != null) {
                        if (partnerExtra.moduleType !=
                                AndrilModuleType.learning ||
                            partnerExtra.name != catalogPartner.name ||
                            partnerExtra.avatarAsset !=
                                catalogPartner.avatarAsset) {
                          return ChatRouteDeniedScreen(
                            reason:
                                'Partner profile mismatch for conversation "${params.conversationId}".',
                            onReturn: () => context.go('/learning/chat'),
                          );
                        }
                      }

                      if (chatPreview == null ||
                          chatPreview.moduleType != AndrilModuleType.learning ||
                          !chatPreview.canOpen(params.conversationId)) {
                        return ChatRouteDeniedScreen(
                          reason:
                              'Learning chat is unavailable for this session.',
                          onReturn: () => context.go('/learning/chat'),
                        );
                      }

                      return bindChat(
                        AndrilChatScreen(
                          key: ValueKey(
                            'learning_chat_${params.conversationId}',
                          ),
                          moduleConfig: params.moduleConfig,
                          partner: catalogPartner,
                          conversationId: params.conversationId,
                          onBackPressed: () => context.go('/learning/chat'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/learning/profile',
                name: 'learning-profile',
                builder: (context, state) {
                  final repo = dependencies?.profileRepository;
                  final expectedId = dependencies?.currentLearningProfileId;
                  Widget status(AndrilAccessState accessState) =>
                      AndrilAccessDeniedView(
                        moduleName: 'Learning',
                        eyebrow: 'Learning Profile',
                        state: accessState,
                        accentColor: LearningColors.primary,
                        onReturn: () => context.go('/learning/home'),
                      );
                  if (repo == null ||
                      expectedId == null ||
                      expectedId.isEmpty) {
                    return status(AndrilAccessState.unavailable);
                  }
                  return FutureBuilder<ProfileResult>(
                    future: repo.getProfile(),
                    builder: (context, snapshot) {
                      if (!accessPolicy.isAuthenticated ||
                          !accessPolicy.isLearningActivated) {
                        return status(AndrilAccessState.denied);
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return status(AndrilAccessState.loading);
                      }
                      final result = snapshot.data;
                      if (result is ProfileSuccess &&
                          result.data is LearningProfile) {
                        final profile = result.data as LearningProfile;
                        if (profile.profileId != expectedId) {
                          return status(AndrilAccessState.denied);
                        }
                        return LearningProfileOwnerScreen(
                          profile: profile,
                          onEditProfile: () =>
                              context.push('/learning/profile/editor'),
                        );
                      }
                      if (result is ProfileNotFound) {
                        return status(AndrilAccessState.setupRequired);
                      }
                      if (result is ProfileAccessDenied) {
                        return status(AndrilAccessState.denied);
                      }
                      return status(AndrilAccessState.unavailable);
                    },
                  );
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

Future<String?> _handleRedirect(
  BuildContext context,
  GoRouterState state,
  LearningAccessPolicy policy,
) async {
  final location = state.uri.path;
  final isWelcome = location == '/learning/welcome';
  final isDenied = location == '/learning/access-denied';
  final isOnboarding = location == '/learning/onboarding';

  // Public/unrestricted routes within Learning
  if (isWelcome || isDenied) {
    return null;
  }

  // Onboarding requires authenticated identity session
  if (isOnboarding) {
    if (!policy.isAuthenticated) {
      return '/learning/welcome';
    }
    return null;
  }

  // Handle protected /learning/... tab routes
  if (location.startsWith('/learning')) {
    if (!policy.isAuthenticated) {
      // Unauthenticated access fails closed to Welcome screen
      return '/learning/welcome';
    }
    if (policy is LearningHomeNavigationPolicy &&
        (location == '/learning/home' || location == '/learning/discovery')) {
      return await policy.authorizeHomeNavigation()
          ? null
          : '/learning/access-denied';
    }
    if (!policy.isLearningActivated) {
      // Authenticated but unactivated access is directed to Access Denied
      return '/learning/access-denied';
    }
    return null;
  }

  // Module isolation: non-learning routes fail closed to learning welcome
  return '/learning/welcome';
}
