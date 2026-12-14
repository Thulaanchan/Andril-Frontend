import 'dart:io';

import 'package:andril_mobile/app/router/routes/social/social_router.dart';
import 'package:andril_mobile/app/themes/social/social_prototype_theme.dart';
import 'package:andril_mobile/features/social/discovery/presentation/social_discovery_empty_state.dart';
import 'package:andril_mobile/features/social/discovery/presentation/social_discovery_status_view.dart';
import 'package:andril_mobile/features/social/home/screens/social_home_screen.dart';
import 'package:andril_mobile/features/social/home/viewmodels/social_home_viewmodel.dart';
import 'package:andril_mobile/features/social/likes_matches/domain/authorization/social_access_boundary.dart';
import 'package:andril_mobile/features/social/likes_matches/domain/social_relationship.dart';
import 'package:andril_mobile/features/social/likes_matches/presentation/social_mutual_match_screen.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification_request_context.dart';
import 'package:andril_mobile/features/social/personality/presentation/screens/personality_intro_screen.dart';
import 'package:andril_mobile/features/social/profile/widgets/social_profile_photo_section.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notifications_unavailable_screen.dart';
import 'package:andril_mobile/features/social/discovery/domain/social_candidate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/onboarding/visual_test_font.dart';
import 'preview_capture.dart';

const _banner = 'TEST FIXTURE — synthetic Social preview data';

final _fixtureCandidate = SocialCandidate(
  id: 'soc_preview_01',
  displayName: 'Preview Member',
  age: 28,
  photoUrls: <String>[],
  biography: 'Synthetic discovery fixture',
);

void main() {
  setUpAll(loadVisualTestFont);

  Future<void> cap(
    WidgetTester tester,
    String file,
    Widget child, {
    ThemeData? theme,
  }) async {
    await captureMilestone07Preview(
      tester: tester,
      fileName: file,
      child: child,
      theme: theme ?? SocialPrototypeTheme.lightTheme,
      banner: _banner,
    );
    expect(
      File('${milestone07PreviewDirectory().path}${Platform.pathSeparator}$file')
          .existsSync(),
      isTrue,
    );
  }

  testWidgets('social home and access denied', (tester) async {
    final vm = SocialHomeViewModel(
      accessEvidence: SocialAccessEvidence.authorized(userId: 'fixture_user'),
      initialDisplayName: 'Preview User',
      initialRecommendations: const [
        SocialRecommendedPerson(
          id: 'rec_1',
          displayName: 'Sam P.',
          location: 'Colombo',
        ),
      ],
    );
    await vm.initialize();
    await cap(
      tester,
      'social_home_ready_fixture.png',
      SocialHomeScreen(viewModel: vm, showBottomNav: false),
    );
    await cap(
      tester,
      'social_access_denied.png',
      const SocialAccessDeniedScreen(
        message: 'Social requires confirmed 18+ eligibility.',
      ),
    );
  });

  testWidgets('discovery questionnaire photo', (tester) async {
    await cap(
      tester,
      'social_discovery_empty_fixture.png',
      SocialDiscoveryEmptyState(
        type: SocialDiscoveryEmptyType.noCandidates,
        onOpenFilters: () {},
        onRefresh: () {},
      ),
    );
    await cap(
      tester,
      'social_discovery_status_service_preparing_fixture.png',
      const SocialDiscoveryStatusView(
        type: SocialDiscoveryStatusType.servicePreparing,
      ),
    );
    await cap(
      tester,
      'social_personality_intro_fixture.png',
      PersonalityIntroScreen(onStart: () {}, onSkip: () {}),
    );
    await cap(
      tester,
      'social_profile_photo_unavailable_fixture.png',
      const SocialProfilePhotoSection(isLoading: false),
    );
  });

  testWidgets('matches connections notifications', (tester) async {
    final relationship = SocialRelationship(
      id: 'rel_preview_01',
      targetProfileId: _fixtureCandidate.id,
      candidate: _fixtureCandidate,
      state: SocialRelationshipState.matched,
      callerInterest: DirectionalInterest.positive,
      matchEvidence: SocialMatchEvidence(
        matchId: 'match_preview_guid',
        matchedAtUtc: DateTime.utc(2026, 11, 1),
      ),
      createdAtUtc: DateTime.utc(2026, 11, 1),
    );
    await cap(
      tester,
      'social_mutual_match_fixture.png',
      SocialMutualMatchScreen(relationship: relationship),
    );
    await cap(
      tester,
      'social_notifications_unavailable.png',
      const NotificationsUnavailableScreen(module: NotificationModule.social),
    );
  });
}