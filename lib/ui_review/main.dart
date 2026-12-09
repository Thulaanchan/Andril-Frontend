import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/router/hobbies_router.dart';
import '../app/router/learning_router.dart';
import '../app/themes/hobbies/hobbies_colors.dart';
import '../app/themes/learning/learning_colors.dart';
import '../features/hobbies/home/screens/hobbies_home_screen.dart';
import '../features/hobbies/onboarding/presentation/screens/hobbies_welcome_screen.dart';
import '../features/hobbies/xp/presentation/screens/hobbies_xp_overview_screen.dart';
import '../features/hobbies/xp/domain/entities/hobbies_xp_models.dart';
import '../features/hobbies/notifications/domain/entities/hobbies_notification.dart';
import '../features/hobbies/notifications/presentation/screens/hobbies_notifications_screen.dart';
import '../features/hobbies/discovery/presentation/screens/hobbies_people_discovery_screen.dart';
import '../features/hobbies/connections/presentation/screens/hobbies_connections_screen.dart';
import '../features/hobbies/flight_points/domain/entities/hobbies_flight_point_transaction.dart';
import '../features/hobbies/flight_points/presentation/screens/hobbies_flight_points_overview_screen.dart';
import '../features/hobbies/flight_points/presentation/screens/hobbies_flight_points_history_screen.dart';
import '../features/hobbies/xp/presentation/screens/hobbies_xp_history_screen.dart';
import '../features/hobbies/activation/presentation/screens/hobbies_module_inactive_screen.dart';
import '../features/learning/home/screens/learning_home_screen.dart';
import '../features/learning/home/widgets/learning_home_action_grid.dart';
import '../features/learning/xp/presentation/screens/learning_xp_screen.dart';

/// Standalone, fixture-only entry point. It is not registered in the app router.
void main() {
  if (kReleaseMode) {
    runApp(const MaterialApp(
      home: Scaffold(body: Center(child: Text('UI review is unavailable.'))),
    ));
    return;
  }
  runApp(
      const MaterialApp(debugShowCheckedModeBanner: false, home: _ReviewApp()));
}

class _ReviewApp extends StatefulWidget {
  const _ReviewApp();

  @override
  State<_ReviewApp> createState() => _ReviewAppState();
}

class _ReviewLearningAccess implements LearningAccessPolicy {
  const _ReviewLearningAccess();
  @override
  bool get isAuthenticated => true;
  @override
  bool get isLearningActivated => true;
}

class _ReviewHobbiesAccess implements HobbiesAccessPolicy {
  const _ReviewHobbiesAccess();
  @override
  bool get isAuthenticated => true;
  @override
  bool get isHobbiesActivated => true;
}

class _ReviewAppState extends State<_ReviewApp> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late final _learningRouter = createLearningRouter(
    accessPolicy: const _ReviewLearningAccess(),
    initialLocation: '/learning/home',
  );
  late final _hobbiesRouter = createHobbiesRouter(
    accessPolicy: const _ReviewHobbiesAccess(),
    initialLocation: HobbiesRoutes.home,
  );
  static const _screens = <(String, String, String)>[
    ('CAN-M1-16', 'Learning', 'Home'),
    ('CAN-M1-26', 'Learning', 'XP & Achievements'),
    ('M3-AUD-001', 'Hobbies', 'Welcome'),
    ('CAN-M3-16', 'Hobbies', 'Home'),
    ('CAN-M3-22', 'Hobbies', 'XP & Levels'),
    ('M3-AUD-024', 'Hobbies', 'Notifications (ready)'),
    ('CAN-M3-12', 'Hobbies', 'People discovery (ready)'),
    ('CAN-M3-11', 'Hobbies', 'Connections (ready)'),
    ('CAN-M3-15', 'Hobbies', 'Flight Points (ready)'),
    ('CAN-M3-14', 'Hobbies', 'Flight Points history (ready)'),
    ('CAN-M3-21', 'Hobbies', 'XP history (unavailable)'),
    ('M3-AUD-002', 'Hobbies', 'Inactive profile'),
  ];
  static const _routes = <(String, String, String, String)>[
    ('M1-AUD-025', 'Learning', 'Welcome', '/learning/welcome'),
    ('CAN-M1-22', 'Learning', 'Onboarding', '/learning/onboarding'),
    ('CAN-M1-16', 'Learning', 'Home route', '/learning/home'),
    ('CAN-M1-03', 'Learning', 'Circles', '/learning/circles'),
    ('CAN-M1-04', 'Learning', 'Classrooms', '/learning/classrooms'),
    ('CAN-M1-08', 'Learning', 'Partner discovery', '/learning/discovery'),
    ('CAN-M1-05', 'Learning', 'Connections', '/learning/connections'),
    ('CAN-M1-25', 'Learning', 'Skill exchange', '/learning/skill-exchange'),
    ('CAN-M1-18', 'Learning', 'Pacts', '/learning/pacts'),
    ('CAN-M1-17', 'Learning', 'Pact progress', '/learning/pacts/progress'),
    ('CAN-M1-19', 'Learning', 'Pact proposal', '/learning/pacts/propose'),
    ('CAN-M1-13', 'Learning', 'Growth', '/learning/growth'),
    ('CAN-M1-15', 'Learning', 'Topic gap', '/learning/growth/topic-gap'),
    ('CAN-M1-11', 'Learning', 'Mentorship', '/learning/growth/mentorship'),
    ('CAN-M1-10', 'Learning', 'CV Maker', '/learning/cv-maker'),
    ('CAN-M1-07', 'Learning', 'CV preview', '/learning/cv-maker/preview'),
    ('CAN-M1-09', 'Learning', 'Portfolio Maker', '/learning/portfolio-maker'),
    (
      'CAN-M1-21',
      'Learning',
      'Portfolio preview',
      '/learning/portfolio-maker/preview'
    ),
    ('CAN-M1-02', 'Learning', 'Diary', '/learning/diary'),
    ('CAN-M1-26', 'Learning', 'XP', '/learning/xp'),
    (
      'ROUTE-M1-NOTIFICATIONS',
      'Learning',
      'Notifications',
      '/learning/notifications'
    ),
    ('M4-AUD-007', 'Learning', 'Chat', '/learning/chat'),
    ('CAN-M1-23', 'Learning', 'Profile', '/learning/profile'),
    ('CAN-M1-24', 'Learning', 'Profile editor', '/learning/profile/editor'),
    ('M3-AUD-001', 'Hobbies', 'Welcome route', HobbiesRoutes.welcome),
    ('CAN-M3-16', 'Hobbies', 'Home route', HobbiesRoutes.home),
    ('CAN-M3-12', 'Hobbies', 'People discovery', HobbiesRoutes.peopleDiscovery),
    ('CAN-M3-11', 'Hobbies', 'Connections', HobbiesRoutes.connections),
    ('CAN-M3-10', 'Hobbies', 'Clubs', HobbiesRoutes.clubs),
    ('CAN-M3-06', 'Hobbies', 'Create club', HobbiesRoutes.clubCreate),
    ('CAN-M3-18', 'Hobbies', 'Gallery', HobbiesRoutes.gallery),
    ('CAN-M3-01', 'Hobbies', 'Map', HobbiesRoutes.map),
    ('CAN-M3-05', 'Hobbies', 'Map submissions', HobbiesRoutes.mapSubmissions),
    ('CAN-M3-15', 'Hobbies', 'Flight Points', HobbiesRoutes.flightPoints),
    (
      'CAN-M3-14',
      'Hobbies',
      'Flight Points history',
      HobbiesRoutes.flightPointsHistory
    ),
    ('CAN-M3-22', 'Hobbies', 'XP', HobbiesRoutes.xp),
    ('CAN-M3-21', 'Hobbies', 'XP history', HobbiesRoutes.xpHistory),
    ('M3-AUD-016', 'Hobbies', 'Diary', HobbiesRoutes.diary),
    ('M3-AUD-024', 'Hobbies', 'Notifications', HobbiesRoutes.notifications),
    ('CAN-M3-20', 'Hobbies', 'Safety', HobbiesRoutes.safety),
    ('CAN-M3-17', 'Hobbies', 'Preferences', HobbiesRoutes.preferences),
    ('M3-AUD-028', 'Hobbies', 'Integrations', HobbiesRoutes.integrations),
    ('M4-AUD-007', 'Hobbies', 'Chat', HobbiesRoutes.chat),
    ('CAN-M3-19', 'Hobbies', 'Profile', HobbiesRoutes.profile),
  ];

  int _index = 0;
  LearningXpState _learningXpState = LearningXpState.unavailable;
  HobbiesXpScreenState _hobbiesXpState = HobbiesXpScreenState.unavailable;
  bool _reviewNotificationRead = false;
  static final _previewFlightPoints = <HobbiesFlightPointTransaction>[
    HobbiesFlightPointTransaction(
      id: 'review-photo',
      type: HobbiesFlightPointTransactionType.approvedContribution,
      pointsDelta: 5,
      title: 'First eligible contribution',
      description: 'Approved preview contribution',
      timestamp: DateTime(2026, 12, 1),
      referenceId: 'preview-photo',
    ),
    HobbiesFlightPointTransaction(
      id: 'review-explorer',
      type: HobbiesFlightPointTransactionType.firstExplorerBonus,
      pointsDelta: 10,
      title: 'First Explorer bonus',
      description: 'Approved preview bonus',
      timestamp: DateTime(2026, 12, 1),
      referenceId: 'preview-explorer',
    ),
  ];

  void _openRoute(String path) {
    final routeIndex = _routes.indexWhere((route) => route.$4 == path);
    if (routeIndex < 0) return;
    _select(_screens.length + routeIndex);
  }

  void _select(int index) {
    if (index >= _screens.length) {
      final route = _routes[index - _screens.length];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _index != index) return;
        if (route.$2 == 'Learning') {
          _learningRouter.go(route.$4);
        } else {
          _hobbiesRouter.go(route.$4);
        }
      });
    }
    setState(() => _index = index);
  }

  @override
  void dispose() {
    _learningRouter.dispose();
    _hobbiesRouter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFixture = _index < _screens.length;
    final current = isFixture
        ? _screens[_index]
        : (
            _routes[_index - _screens.length].$1,
            _routes[_index - _screens.length].$2,
            _routes[_index - _screens.length].$3
          );
    final reviewColor = current.$2 == 'Learning'
        ? LearningColors.primary
        : const Color(0xFF087D3D);
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: reviewColor,
          primary: reviewColor,
        ),
        scaffoldBackgroundColor: current.$2 == 'Learning'
            ? LearningColors.background
            : HobbiesColors.background,
      ),
      child: Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          title: Text('${current.$2} · ${current.$3}'),
          actions: [
            IconButton(
              tooltip: 'Screen list',
              icon: const Icon(Icons.list_alt_rounded),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          ],
        ),
        drawer: Drawer(
          child: SafeArea(
            child: ListView(children: [
              const ListTile(
                title: Text('Local UI review'),
                subtitle:
                    Text('Synthetic presentation only · no account access'),
              ),
              for (var i = 0; i < _screens.length + _routes.length; i++)
                ListTile(
                  selected: i == _index,
                  title: Text(i < _screens.length
                      ? _screens[i].$3
                      : _routes[i - _screens.length].$3),
                  subtitle: Text(i < _screens.length
                      ? '${_screens[i].$1} · ${_screens[i].$2} · fixture'
                      : '${_routes[i - _screens.length].$1} · ${_routes[i - _screens.length].$2} · guarded route'),
                  onTap: () {
                    Navigator.pop(context);
                    _select(i);
                  },
                ),
            ]),
          ),
        ),
        body: Column(children: [
          Container(
            width: double.infinity,
            color: const Color(0xFFFFF1C2),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text('PREVIEW ONLY · ${current.$1} · No live data or access',
                textAlign: TextAlign.center),
          ),
          if (_index == 1)
            DropdownButton<LearningXpState>(
              isExpanded: true,
              value: _learningXpState,
              items: LearningXpState.values
                  .map((state) => DropdownMenuItem(
                        value: state,
                        child: Text('XP state: ${state.name}',
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (state) => setState(() {
                _learningXpState = state ?? LearningXpState.unavailable;
              }),
            ),
          if (_index == 4)
            DropdownButton<HobbiesXpScreenState>(
              isExpanded: true,
              value: _hobbiesXpState,
              items: HobbiesXpScreenState.values
                  .map((state) => DropdownMenuItem(
                        value: state,
                        child: Text('Hobbies XP state: ${state.name}',
                            overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (state) => setState(() {
                _hobbiesXpState = state ?? HobbiesXpScreenState.unavailable;
              }),
            ),
          Expanded(child: _screen()),
        ]),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _index > 0 ? () => _select(_index - 1) : null,
                  child: const Text('Previous'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _index < _screens.length + _routes.length - 1
                      ? () => _select(_index + 1)
                      : null,
                  child: const Text('Next'),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _screen() {
    if (_index >= _screens.length) {
      final route = _routes[_index - _screens.length];
      return MaterialApp.router(
        key: ValueKey(route.$2),
        debugShowCheckedModeBanner: false,
        routerConfig: route.$2 == 'Learning' ? _learningRouter : _hobbiesRouter,
      );
    }
    return switch (_index) {
      0 => LearningHomeScreen(
          displayName: 'Preview Learner',
          goalTitle: 'Build a learning habit',
          actions: [
            LearningHomeActionItem(
              id: 'circles',
              title: 'Learning Circles',
              icon: Icons.groups_outlined,
              onTap: () => _openRoute('/learning/circles'),
            ),
            LearningHomeActionItem(
              id: 'classrooms',
              title: 'Classrooms',
              icon: Icons.school_outlined,
              onTap: () => _openRoute('/learning/classrooms'),
            ),
            LearningHomeActionItem(
              id: 'discovery',
              title: 'Find Partners',
              icon: Icons.person_search_outlined,
              onTap: () => _openRoute('/learning/discovery'),
            ),
            LearningHomeActionItem(
              id: 'pacts',
              title: 'Study Pacts',
              icon: Icons.handshake_outlined,
              onTap: () => _openRoute('/learning/pacts'),
            ),
            LearningHomeActionItem(
              id: 'cv',
              title: 'CV Maker',
              icon: Icons.description_outlined,
              onTap: () => _openRoute('/learning/cv-maker'),
            ),
            LearningHomeActionItem(
              id: 'portfolio',
              title: 'Portfolio',
              icon: Icons.folder_outlined,
              onTap: () => _openRoute('/learning/portfolio-maker'),
            ),
            LearningHomeActionItem(
              id: 'xp',
              title: 'XP & Achievements',
              icon: Icons.auto_awesome_outlined,
              onTap: () => _select(1),
            ),
          ],
          onNotificationTap: () => _openRoute('/learning/notifications'),
        ),
      1 => LearningXpScreen(
          state: _learningXpState,
          snapshot: _learningXpState == LearningXpState.ready
              ? const LearningXpSnapshot(
                  balance: 120,
                  level: 2,
                  progress: 0.5,
                  achievements: ['Preview achievement'],
                  recentActivity: ['Preview activity'],
                )
              : null,
          onBack: () => _select(0),
        ),
      2 => HobbiesWelcomeScreen(
          canEnter: true,
          onContinue: () => _select(3),
        ),
      3 => HobbiesHomeScreen(
          state: HobbiesHomeScreenState.unavailable,
          onXpTap: () => _select(4),
        ),
      4 => HobbiesXpOverviewScreen(
          screenState: _hobbiesXpState,
          profile: _hobbiesXpState == HobbiesXpScreenState.ready
              ? const HobbiesXpProfile(
                  currentXp: 120,
                  currentLevel: 2,
                  levelTitle: 'Preview level',
                  currentLevelBaseXp: 100,
                  nextLevelXp: 150,
                )
              : null,
          onViewHistoryTap: () => _select(10),
        ),
      5 => HobbiesNotificationsScreen(
          screenState: HobbiesNotificationsScreenState.ready,
          notifications: [
            HobbiesNotificationItem(
              id: 'review-club',
              title: 'Club invitation',
              message: 'Explore a club that matches your interests.',
              category: HobbiesNotificationCategory.clubs,
              timestamp: DateTime(2026, 12, 1),
              targetRoute: HobbiesRoutes.clubs,
              isRead: _reviewNotificationRead,
            ),
            HobbiesNotificationItem(
              id: 'review-reward',
              title: 'Flight Points update',
              message: 'Your Flight Points activity is ready to review.',
              category: HobbiesNotificationCategory.rewards,
              timestamp: DateTime(2026, 12, 1),
              targetRoute: HobbiesRoutes.flightPoints,
              isRead: _reviewNotificationRead,
            ),
          ],
          onMarkRead: (_) => setState(() => _reviewNotificationRead = true),
          onMarkAllRead: () => setState(() => _reviewNotificationRead = true),
          onOpenRoute: _openRoute,
        ),
      6 => HobbiesPeopleDiscoveryScreen(
          initialPeople: HobbiesPeopleDiscoveryScreen.samplePreviewPeople,
          onBackTap: () => _select(3),
          onConnectionsTap: () => _select(7),
        ),
      7 => HobbiesConnectionsScreen(
          initialConnections: HobbiesConnectionsScreen.samplePreviewConnections,
          initialRequests: HobbiesConnectionsScreen.samplePreviewRequests,
          onBackTap: () => _select(6),
        ),
      8 => HobbiesFlightPointsOverviewScreen(
          state: HobbiesFlightPointsState.ready,
          summary: const HobbiesFlightPointsSummary(
            currentBalance: 15,
            lifetimeEarned: 15,
            approvedPlacesCount: 1,
          ),
          recentTransactions: _previewFlightPoints,
          onViewHistoryTap: () => _select(9),
          onExploreMapTap: () => _openRoute(HobbiesRoutes.map),
        ),
      9 => HobbiesFlightPointsHistoryScreen(
          state: HobbiesFlightPointsState.ready,
          transactions: _previewFlightPoints,
        ),
      10 => HobbiesXpHistoryScreen(onBackTap: () => _select(4)),
      _ => HobbiesModuleInactiveScreen(onBackToHubTap: () => _select(2)),
    };
  }
}
