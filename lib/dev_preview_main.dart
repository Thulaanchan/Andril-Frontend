import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/themes/learning/learning_colors.dart';
import 'core/widgets/feedback/andril_access_denied_view.dart';
import 'features/common/chat/domain/module_config.dart';
import 'features/common/chat/preview/main_app_chat_route_preview.dart';
import 'features/common/chat/presentation/screens/andril_chats_list_screen.dart';
import 'features/hobbies/clubs/presentation/screens/hobbies_club_discussion_screen.dart';
import 'features/hobbies/clubs/presentation/screens/hobbies_club_reports_screen.dart';
import 'features/hobbies/presentation/screens/hobbies_gallery_screen.dart';
import 'features/learning/home/screens/learning_home_screen.dart';
import 'features/learning/home/widgets/learning_home_action_grid.dart';
import 'features/learning/profile/domain/entities/learning_profile.dart';
import 'features/learning/profile/screens/learning_profile_owner_screen.dart';
import 'features/social/home/screens/social_home_screen.dart';
import 'shared_core/onboarding/presentation/screens/welcome_screen.dart';

/// Isolated development-only visual screen gallery.
/// Never imported by lib/main.dart or included in production entry points.
void main() {
  assert(kDebugMode, 'Dev screen gallery must only run in debug mode.');
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DevScreenGalleryApp());
}

enum PreviewModule { all, sharedCore, learning, hobbies, social, communication }

enum PreviewState { loaded, loading, empty, error, denied }

class _GalleryEntry {
  const _GalleryEntry({
    required this.id,
    required this.module,
    required this.title,
    required this.builder,
  });

  final String id;
  final PreviewModule module;
  final String title;
  final Widget Function(BuildContext context, PreviewState state) builder;
}

class DevScreenGalleryApp extends StatelessWidget {
  const DevScreenGalleryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ANDRIL Dev Screen Gallery',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const _DevScreenGalleryHome(),
    );
  }
}

class _DevScreenGalleryHome extends StatefulWidget {
  const _DevScreenGalleryHome();

  @override
  State<_DevScreenGalleryHome> createState() => _DevScreenGalleryHomeState();
}

class _DevScreenGalleryHomeState extends State<_DevScreenGalleryHome> {
  PreviewModule _module = PreviewModule.all;
  PreviewState _state = PreviewState.loaded;
  int _index = 0;

  static final _sampleProfile = LearningProfile(
    profileId: 'preview-learning-1',
    accountId: 'preview-account-1',
    displayName: 'Ariun M.',
    bio: 'Learning Python & Flutter architecture.',
    skillsToLearn: const ['Python', 'Flutter'],
    skillsToShare: const ['English'],
    learningGoals: const ['Ship Andril mobile integration'],
  );

  late final List<_GalleryEntry> _entries = [
    _GalleryEntry(
      id: 'SC-03',
      module: PreviewModule.sharedCore,
      title: 'Welcome to Andril',
      builder: (_, state) => state == PreviewState.denied
          ? const AndrilAccessDeniedView(
              moduleName: 'Andril',
              state: AndrilAccessState.denied,
              accentColor: Colors.indigo,
            )
          : const WelcomeScreen(),
    ),
    _GalleryEntry(
      id: 'SC-ERR',
      module: PreviewModule.sharedCore,
      title: 'Shared Core Access Denied',
      builder: (_, __) => const AndrilAccessDeniedView(
        moduleName: 'Shared Core',
        state: AndrilAccessState.setupRequired,
        accentColor: Colors.indigo,
      ),
    ),
    _GalleryEntry(
      id: 'L-01',
      module: PreviewModule.learning,
      title: 'Learning Home',
      builder: (_, state) => LearningHomeScreen(
        displayName: 'Ariun M.',
        statusText: state == PreviewState.empty ? null : 'Active Learner',
        goalTitle: state == PreviewState.empty
            ? null
            : 'Complete Python & Architecture',
        completionPercent: state == PreviewState.empty ? null : 65,
        weeklyCommitmentText: state == PreviewState.empty ? null : '4 hrs/week',
        isLoading: state == PreviewState.loading,
        isAccessDenied: state == PreviewState.denied,
        errorMessage: state == PreviewState.error
            ? 'Preview error: Learning service unavailable.'
            : null,
        actions: state == PreviewState.empty
            ? const []
            : const [
                LearningHomeActionItem(
                  id: 'discover',
                  title: 'Discover Peers',
                  icon: Icons.explore_outlined,
                ),
                LearningHomeActionItem(
                  id: 'circles',
                  title: 'Learning Circles',
                  icon: Icons.groups_outlined,
                ),
              ],
      ),
    ),
    _GalleryEntry(
      id: 'L-02',
      module: PreviewModule.learning,
      title: 'Learning Profile Owner',
      builder: (_, state) => state == PreviewState.denied
          ? const AndrilAccessDeniedView(
              moduleName: 'Learning',
              state: AndrilAccessState.denied,
              accentColor: LearningColors.primary,
            )
          : LearningProfileOwnerScreen(
              profile: _sampleProfile,
              onEditProfile: () {},
            ),
    ),
    _GalleryEntry(
      id: 'H-01',
      module: PreviewModule.hobbies,
      title: 'Hobbies Media Gallery',
      builder: (_, state) => HobbiesGalleryScreen(
        status: switch (state) {
          PreviewState.loading => HobbiesGalleryStatus.loading,
          PreviewState.empty => HobbiesGalleryStatus.empty,
          PreviewState.error => HobbiesGalleryStatus.error,
          PreviewState.denied => HobbiesGalleryStatus.denied,
          PreviewState.loaded => HobbiesGalleryStatus.populated,
        },
        items: state == PreviewState.loaded
            ? const [
                HobbiesGalleryItem(
                  id: 'hob-1',
                  title: 'Morning Trail Sketch',
                  mediaType: HobbiesGalleryMediaType.photo,
                  visibility: HobbiesGalleryMediaVisibility.visible,
                ),
              ]
            : const [],
      ),
    ),
    _GalleryEntry(
      id: 'H-13',
      module: PreviewModule.hobbies,
      title: 'Club Discussions (Fail-Closed)',
      builder: (_, state) => HobbiesClubDiscussionScreen(
        clubId: 'preview-club-1',
        clubName: 'Photography Club',
        isMemberAuthorized: state != PreviewState.denied,
        isBackendAvailable: false,
      ),
    ),
    _GalleryEntry(
      id: 'H-85',
      module: PreviewModule.hobbies,
      title: 'Club Reports (Fail-Closed)',
      builder: (_, state) => HobbiesClubReportsScreen(
        clubId: 'preview-club-1',
        isModeratorAuthorized: state != PreviewState.denied,
        isBackendAvailable: false,
      ),
    ),
    _GalleryEntry(
      id: 'S-21',
      module: PreviewModule.social,
      title: 'Social Home Dashboard',
      builder: (_, state) => state == PreviewState.denied
          ? const AndrilAccessDeniedView(
              moduleName: 'Social',
              state: AndrilAccessState.ageRestricted,
              accentColor: Color(0xFFE11D48),
            )
          : const SocialHomeScreen(showBottomNav: true),
    ),
    _GalleryEntry(
      id: 'C-01',
      module: PreviewModule.communication,
      title: 'Chats List (Learning Isolated)',
      builder: (_, state) => state == PreviewState.denied
          ? const ChatRouteDeniedScreen(
              reason: 'Cross-module chat navigation blocked.',
            )
          : const AndrilChatsListScreen(
              moduleConfig: AndrilModuleConfig.learning,
            ),
    ),
    _GalleryEntry(
      id: 'C-02',
      module: PreviewModule.communication,
      title: 'Chat Route Denied',
      builder: (_, __) => const ChatRouteDeniedScreen(
        reason: 'Access restricted for preview verification.',
      ),
    ),
  ];

  List<_GalleryEntry> get _filtered => _module == PreviewModule.all
      ? _entries
      : _entries.where((e) => e.module == _module).toList();

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final safeIdx = _index.clamp(0, list.length - 1);
    final current = list[safeIdx];

    return Scaffold(
      appBar: AppBar(
        title: Text('${current.id}: ${current.title}',
            style: const TextStyle(fontSize: 15)),
        actions: [
          IconButton(
            tooltip: 'Previous',
            onPressed:
                safeIdx > 0 ? () => setState(() => _index = safeIdx - 1) : null,
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            tooltip: 'Next',
            onPressed: safeIdx < list.length - 1
                ? () => setState(() => _index = safeIdx + 1)
                : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                DropdownButton<PreviewModule>(
                  value: _module,
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _module = v;
                        _index = 0;
                      });
                    }
                  },
                  items: PreviewModule.values
                      .map((m) => DropdownMenuItem(value: m, child: Text(m.name)))
                      .toList(),
                ),
                const SizedBox(width: 8),
                DropdownButton<PreviewState>(
                  value: _state,
                  onChanged: (v) {
                    if (v != null) setState(() => _state = v);
                  },
                  items: PreviewState.values
                      .map((s) => DropdownMenuItem(value: s, child: Text(s.name)))
                      .toList(),
                ),
                const SizedBox(width: 8),
                DropdownButton<int>(
                  value: safeIdx,
                  onChanged: (v) {
                    if (v != null) setState(() => _index = v);
                  },
                  items: List.generate(
                    list.length,
                    (i) => DropdownMenuItem(
                      value: i,
                      child: Text('${list[i].id} ${list[i].title}'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: current.builder(context, _state)),
        ],
      ),
    );
  }
}
