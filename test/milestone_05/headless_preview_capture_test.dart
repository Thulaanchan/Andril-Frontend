import 'dart:io';

import 'package:andril_mobile/app/themes/learning/learning_theme.dart';
import 'package:andril_mobile/features/common/ai_chat/presentation/screens/learning_ai_chat_screen.dart';
import 'package:andril_mobile/features/learning/classrooms/presentation/screens/learning_classrooms_screen.dart';
import 'package:andril_mobile/features/learning/circles/presentation/screens/learning_circles_hub_screen.dart';
import 'package:andril_mobile/features/learning/connections/presentation/screens/learning_connections_screen.dart';
import 'package:andril_mobile/features/learning/circles/data/repositories/learning_circles_repository.dart';
import 'package:andril_mobile/features/learning/circles/presentation/viewmodels/learning_circles_viewmodel.dart';
import 'package:andril_mobile/features/learning/connections/data/repositories/learning_connections_repository.dart';
import 'package:andril_mobile/features/learning/connections/presentation/viewmodels/learning_connections_viewmodel.dart';
import 'package:andril_mobile/features/learning/discovery/data/repositories/learning_discovery_repository.dart';
import 'package:andril_mobile/features/learning/discovery/presentation/screens/learning_partner_explorer_screen.dart';
import 'package:andril_mobile/features/learning/discovery/presentation/viewmodels/learning_partner_explorer_viewmodel.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/data/repositories/learning_growth_repository.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/presentation/viewmodels/learning_growth_viewmodel.dart';
import 'package:andril_mobile/features/learning/pacts/data/repositories/learning_pacts_repository.dart';
import 'package:andril_mobile/features/learning/pacts/presentation/viewmodels/learning_pacts_viewmodel.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/presentation/screens/my_growth_dashboard_screen.dart';
import 'package:andril_mobile/features/learning/home/screens/learning_home_screen.dart';
import 'package:andril_mobile/features/learning/home/widgets/learning_home_action_grid.dart';
import 'package:andril_mobile/features/learning/pacts/presentation/screens/learning_pacts_hub_screen.dart';
import 'package:andril_mobile/features/learning/profile/domain/entities/learning_preferences.dart';
import 'package:andril_mobile/features/learning/profile/domain/entities/learning_profile.dart';
import 'package:andril_mobile/features/learning/profile/screens/learning_onboarding_screen.dart';
import 'package:andril_mobile/features/learning/profile/screens/learning_profile_screen.dart';
import 'package:andril_mobile/features/learning/skill_exchange/presentation/screens/skill_exchange_hub_screen.dart';
import 'package:andril_mobile/features/learning/xp/presentation/screens/learning_xp_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/onboarding/visual_test_font.dart';
import 'preview_capture.dart';

const _fixtureBanner = 'TEST FIXTURE — synthetic Learning preview data';

void main() {
  setUpAll(loadVisualTestFont);

  Future<void> cap(WidgetTester tester, String file, Widget child) async {
    await captureMilestone05Preview(
      tester: tester,
      fileName: file,
      child: child,
      theme: LearningTheme.theme,
      banner: _fixtureBanner,
    );
    expect(
      File('${milestone05PreviewDirectory().path}${Platform.pathSeparator}$file')
          .existsSync(),
      isTrue,
    );
  }

  testWidgets('learning home', (tester) async {
    await cap(
      tester,
      'learning_home.png',
      const LearningHomeScreen(
        displayName: 'Preview Learner',
        goalTitle: 'Complete Flutter integration',
        weeklyCommitmentText: '5 hrs/week',
        actions: [
          LearningHomeActionItem(
            id: 'circles',
            title: 'Learning Circles',
            icon: Icons.groups_rounded,
          ),
        ],
      ),
    );
  });

  testWidgets('learning profile editor', (tester) async {
    await cap(
      tester,
      'learning_profile.png',
      LearningProfileScreen(
        currentUserId: '11111111-1111-4111-8111-111111111111',
        isEditMode: true,
        initialProfile: LearningProfile(
          profileId: '11111111-1111-4111-8111-111111111111',
          accountId: '22222222-2222-4222-8222-222222222222',
          displayName: 'Preview Learner',
          learningGoals: ['Ship Milestone 5'],
          skillsToLearn: ['Architecture'],
          skillsToShare: ['Testing'],
          preferences: const LearningPreferences(availability: 'Evenings'),
          isActivated: true,
        ),
        onSaveProfile: (_) async => false,
        onBack: () {},
      ),
    );
  });

  testWidgets('onboarding and hubs', (tester) async {
    await cap(
      tester,
      'learning_onboarding.png',
      const LearningOnboardingScreen(),
    );
    await cap(
      tester,
      'learning_circles.png',
      LearningCirclesHubScreen(
        viewModel: LearningCirclesViewModel(
          repository: const LearningCirclesRepository(),
          currentProfileId: 'fixture-profile',
          currentDisplayName: 'Fixture',
        ),
      ),
    );
    await cap(
      tester,
      'learning_classrooms.png',
      const LearningClassroomsScreen(viewModel: null, embedded: false),
    );
    await cap(
      tester,
      'learning_pacts.png',
      LearningPactsHubScreen(
        viewModel: LearningPactsViewModel(
          repository: const LearningPactsRepository(),
        ),
      ),
    );
  });

  testWidgets('growth discovery connections skill exchange', (tester) async {
    await cap(
      tester,
      'learning_growth.png',
      MyGrowthDashboardScreen(
        viewModel: LearningGrowthViewModel(
          repository: const LearningGrowthRepository(),
        ),
      ),
    );
    await cap(
      tester,
      'learning_discovery.png',
      LearningPartnerExplorerScreen(
        viewModel: LearningPartnerExplorerViewModel(
          repository: const LearningDiscoveryRepository(),
        ),
      ),
    );
    await cap(
      tester,
      'learning_connections.png',
      LearningConnectionsScreen(
        viewModel: LearningConnectionsViewModel(
          repository: const LearningConnectionsRepository(),
        ),
      ),
    );
    await cap(
      tester,
      'learning_skill_exchange.png',
      SkillExchangeHubScreen(
        currentUserId: 'fixture',
        currentAccountId: 'fixture',
        currentDisplayName: 'Fixture',
        userSkillsToShare: const [],
        userSkillsToLearn: const [],
        initialPartners: const [],
        initialExchanges: const [],
        isLearningActivated: true,
        onOpenPacts: () {},
        onBack: () {},
      ),
    );
  });

  testWidgets('xp and ai disabled states', (tester) async {
    await cap(
      tester,
      'learning_xp_unavailable.png',
      const LearningXpScreen(state: LearningXpState.unavailable),
    );
    await cap(
      tester,
      'learning_xp_ready_fixture.png',
      const LearningXpScreen(
        state: LearningXpState.ready,
        snapshot: LearningXpSnapshot(
          balance: 120,
          levelLabel: 'Explorer',
          progress: 0.4,
        ),
      ),
    );
    await cap(
      tester,
      'learning_ai_disconnected.png',
      const LearningAiChatScreen(
        currentUserId: '11111111-1111-4111-8111-111111111111',
        ownerLearningProfileId: '11111111-1111-4111-8111-111111111111',
      ),
    );
  });
}