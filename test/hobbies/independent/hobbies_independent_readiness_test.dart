import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/connections/data/repositories/http_hobbies_community_repository.dart';
import 'package:andril_mobile/features/hobbies/interests_goals/domain/entities/hobbies_preferences.dart';
import 'package:andril_mobile/features/hobbies/interests_goals/presentation/widgets/hobbies_preferences_route_entry.dart';
import 'package:andril_mobile/features/hobbies/interests_goals/presentation/screens/hobbies_preferences_screen.dart';
import 'package:andril_mobile/features/hobbies/gallery/data/datasources/http_hobbies_gallery_data_source.dart';
import 'package:andril_mobile/features/hobbies/gallery/presentation/widgets/hobbies_private_thumbnail.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/widgets/hobbies_approved_photos.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_place_details_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_people_discovery_screen.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_recommendation_preferences_screen.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/widgets/hobbies_discovery_filter_sheet.dart';
import 'package:andril_mobile/features/hobbies/discovery/domain/entities/hobbies_discovery_filter.dart';
import 'package:andril_mobile/features/hobbies/presentation/screens/hobbies_gallery_screen.dart';
import 'package:andril_mobile/features/hobbies/home/screens/hobbies_home_screen.dart';
import 'package:andril_mobile/features/hobbies/safety/presentation/screens/hobbies_safety_screen.dart';
import 'package:andril_mobile/features/hobbies/shared_integrations/presentation/screens/hobbies_shared_integrations_screen.dart';
import '../../shared_core/authentication/foundation_fakes.dart';

// Isolated transport only. No real environment, account or credential is used.
class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source()
    : super(
        restored: const SessionEvent(
          SessionEventKind.initial,
          subject: 'isolated',
        ),
      );
  @override
  BackendCredential? get backendCredential => BackendCredential(
    'isolated',
    'controlled.jwt.token',
    emailConfirmed: true,
    expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
  );
  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handle);
  final Future<ResponseBody> Function(RequestOptions) handle;
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) => handle(options);
}

ResponseBody _json(int status, Object data) => ResponseBody.fromString(
  jsonEncode(data),
  status,
  headers: {
    'content-type': ['application/json'],
  },
);

Map<String, Object?> _preferences({int revision = 1}) => {
  'interests': ['pottery'],
  'activityStyle': 'solo',
  'isDiscoverableForConnections': false,
  'revision': revision,
  'updatedAtUtc': '2026-12-01T12:00:00Z',
};

const _catalogue = HobbiesPreferencesCatalogue(
  version: 'isolated-fixture',
  isAcceptedForProduction: true,
  categories: [
    HobbiesInterestCategory(
      id: 'art',
      title: 'Art',
      interests: [
        HobbiesInterestItem(id: 'pottery', label: 'Pottery', categoryId: 'art'),
        HobbiesInterestItem(
          id: 'painting',
          label: 'Painting',
          categoryId: 'art',
        ),
      ],
    ),
  ],
  goals: [],
);

Future<_RepositoryFixture> _repository(
  WidgetTester tester,
  Future<ResponseBody> Function(RequestOptions) handle,
) async {
  final session = SessionController(_Source());
  await session.start();
  session.setModuleAdmission(
    owner: session.backendSession!,
    module: 'hobbies',
    authorized: true,
    setActive: true,
  );
  final api = AndrilApiClient(
    AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://api.example.invalid',
    ),
    session,
    adapter: _Adapter(handle),
  );
  final fixture = _RepositoryFixture(session, api);
  addTearDown(fixture.dispose);
  return fixture;
}

class _RepositoryFixture extends HttpHobbiesCommunityRepository {
  _RepositoryFixture(this.session, this.api)
    : super(sessionController: session, apiClient: api);
  final SessionController session;
  final AndrilApiClient api;
  bool _disposed = false;
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    api.close();
    session.dispose();
  }
}

Widget _host(Widget child, {double scale = 1}) => MaterialApp(
  theme: HobbiesTheme.lightTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: child,
);

Future<void> _visible(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 6000));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  final button = find.byKey(const Key('hobbies_preferences_save_button'));
  await _visible(tester, button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
}

class _Policy implements HobbiesAccessPolicy {
  const _Policy(this.isAuthenticated, this.isHobbiesActivated);
  @override
  final bool isAuthenticated;
  @override
  final bool isHobbiesActivated;
}

void main() {
  testWidgets(
    'interest save preserves hidden discoverability, revision and duplicate-write guard',
    (tester) async {
      final writes = <Map<String, dynamic>>[];
      final pending = Completer<ResponseBody>();
      final repo = await _repository(tester, (request) async {
        if (request.method == 'GET') return _json(200, _preferences());
        writes.add(jsonDecode(request.data as String) as Map<String, dynamic>);
        return pending.future;
      });
      await tester.pumpWidget(
        _host(
          HobbiesPreferencesRouteEntry(
            repositoryBuilder: () => repo,
            catalogue: _catalogue,
            onBack: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _visible(tester, find.text('Painting'));
      await tester.tap(find.text('Painting'));
      final button = find.byKey(const Key('hobbies_preferences_save_button'));
      await _visible(tester, button);
      await tester.pumpAndSettle();
      final staleTap = tester.widget<FilledButton>(button).onPressed!;
      staleTap();
      staleTap();
      await tester.pump();
      for (var i = 0; i < 20 && writes.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(
        writes,
        hasLength(1),
        reason:
            'save state: ${tester.widget<HobbiesPreferencesScreen>(find.byType(HobbiesPreferencesScreen)).saveMessage}; saving=${tester.widget<HobbiesPreferencesScreen>(find.byType(HobbiesPreferencesScreen)).isSaving}',
      );
      expect(writes.single['isDiscoverableForConnections'], isFalse);
      expect(writes.single['expectedRevision'], 1);
      expect(writes.single['interests'], containsAll(['pottery', 'painting']));
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      expect(find.text('Preferences saved.'), findsNothing);
      pending.complete(
        _json(200, {
          ..._preferences(revision: 2),
          'interests': ['pottery', 'painting'],
        }),
      );
      await tester.pumpAndSettle();
      await _visible(tester, find.text('Preferences saved.'));
      expect(find.text('Preferences saved.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      repo.dispose();
    },
  );

  testWidgets('failed save retains draft and retries only on explicit action', (
    tester,
  ) async {
    var writes = 0;
    final repo = await _repository(tester, (request) async {
      if (request.method == 'GET') return _json(200, _preferences());
      writes++;
      return writes == 1
          ? _json(503, {'title': 'Unavailable'})
          : _json(200, {
              ..._preferences(revision: 2),
              'interests': ['pottery', 'painting'],
            });
    });
    await tester.pumpWidget(
      _host(
        HobbiesPreferencesRouteEntry(
          repositoryBuilder: () => repo,
          catalogue: _catalogue,
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _visible(tester, find.text('Painting'));
    await tester.tap(find.text('Painting'));
    await _save(tester);
    await tester.pumpAndSettle();
    expect(writes, 1);
    await _visible(
      tester,
      find.textContaining('Saving could not be confirmed'),
    );
    expect(
      find.textContaining('Saving could not be confirmed'),
      findsOneWidget,
    );
    await _visible(tester, find.text('Painting'));
    final painting = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Painting'),
    );
    expect(painting.selected, isTrue);
    await _save(tester);
    await tester.pumpAndSettle();
    expect(writes, 2);
    await _visible(tester, find.text('Preferences saved.'));
    expect(find.text('Preferences saved.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    repo.dispose();
  });

  testWidgets(
    'revision conflict blocks writes until confirmed reload and keeps cancelled draft',
    (tester) async {
      var reads = 0;
      var writes = 0;
      final repo = await _repository(tester, (request) async {
        if (request.method == 'GET')
          return _json(200, _preferences(revision: ++reads));
        writes++;
        return _json(409, {'title': 'Conflict'});
      });
      await tester.pumpWidget(
        _host(
          HobbiesPreferencesRouteEntry(
            repositoryBuilder: () => repo,
            catalogue: _catalogue,
            onBack: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _visible(tester, find.text('Painting'));
      await tester.tap(find.text('Painting'));
      await _save(tester);
      await tester.pumpAndSettle();
      expect(writes, 1);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('hobbies_preferences_save_button')),
            )
            .onPressed,
        isNull,
      );
      final reload = find.text('Reload saved preferences');
      await _visible(tester, reload);
      await tester.pumpAndSettle();
      await tester.tap(reload);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(reads, 1);
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'Painting'))
            .selected,
        isTrue,
      );
      await tester.tap(reload);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reload').last);
      await tester.pumpAndSettle();
      expect(reads, 2);
      expect(writes, 1);
      await tester.pumpWidget(const SizedBox());
      repo.dispose();
    },
  );

  testWidgets(
    'production provisional catalogue stays gated; unsupported controls are absent',
    (tester) async {
      var writes = 0;
      final repo = await _repository(tester, (request) async {
        if (request.method != 'GET') writes++;
        return _json(200, _preferences());
      });
      await tester.pumpWidget(
        _host(
          HobbiesPreferencesRouteEntry(
            repositoryBuilder: () => repo,
            onBack: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _visible(
        tester,
        find.byKey(const Key('hobbies_preferences_save_button')),
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('hobbies_preferences_save_button')),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('Optional Goals'), findsNothing);
      expect(find.text('Weekends'), findsNothing);
      expect(writes, 0);
      await tester.pumpWidget(const SizedBox());
      repo.dispose();
    },
  );

  testWidgets(
    'private thumbnail clears immediately on revocation without metadata caching',
    (tester) async {
      final authorized = ValueNotifier(true);
      addTearDown(authorized.dispose);
      var reads = 0;
      const item = HobbiesGalleryItem(
        id: 'owner-photo',
        title: 'Private fixture',
      );
      await tester.pumpWidget(
        _host(
          HobbiesPrivateThumbnail(
            mediaId: item.id,
            changes: authorized,
            isAuthorized: () => authorized.value,
            readGrant: (_) async {
              reads++;
              return HobbiesGalleryAccessGrant(
                'https://media.example.invalid/private',
                DateTime.now().toUtc().add(const Duration(minutes: 1)),
              );
            },
            imageBuilder: (_, __) => const Text('PRIVATE_IMAGE'),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('PRIVATE_IMAGE'), findsOneWidget);
      expect(item.mediaUrl, isNull);
      authorized.value = false;
      await tester.pump();
      expect(find.text('PRIVATE_IMAGE'), findsNothing);
      expect(reads, 1);
    },
  );

  testWidgets('private thumbnail expires and requires explicit grant reload', (
    tester,
  ) async {
    final changes = ValueNotifier(0);
    addTearDown(changes.dispose);
    var reads = 0;
    await tester.pumpWidget(
      _host(
        HobbiesPrivateThumbnail(
          mediaId: 'owner-photo',
          changes: changes,
          isAuthorized: () => true,
          readGrant: (_) async {
            reads++;
            return HobbiesGalleryAccessGrant(
              'https://media.example.invalid/private',
              DateTime.now().toUtc().add(const Duration(seconds: 2)),
            );
          },
          imageBuilder: (_, __) => const Text('PRIVATE_IMAGE'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('PRIVATE_IMAGE'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('PRIVATE_IMAGE'), findsNothing);
    expect(find.byTooltip('Reload private photo preview'), findsOneWidget);
    expect(reads, 1);
  });

  testWidgets('late private grant cannot reappear after authority is revoked', (
    tester,
  ) async {
    final authorized = ValueNotifier(true);
    addTearDown(authorized.dispose);
    final pending = Completer<HobbiesGalleryAccessGrant>();
    await tester.pumpWidget(
      _host(
        HobbiesPrivateThumbnail(
          mediaId: 'owner-photo',
          changes: authorized,
          isAuthorized: () => authorized.value,
          readGrant: (_) => pending.future,
          imageBuilder: (_, __) => const Text('PRIVATE_IMAGE'),
        ),
      ),
    );
    authorized.value = false;
    await tester.pump();
    pending.complete(
      HobbiesGalleryAccessGrant(
        'https://media.example.invalid/private',
        DateTime.now().toUtc().add(const Duration(minutes: 1)),
      ),
    );
    await tester.pump();
    expect(find.text('PRIVATE_IMAGE'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'approved photo paging rejects unsafe URLs and preserves position on rebuild',
    (tester) async {
      Widget photos() => HobbiesApprovedPhotos(
        urls: const [
          'http://unsafe.invalid/x',
          'https://name@unsafe.invalid/x',
          'https://approved.example.invalid/one',
          'https://approved.example.invalid/two',
        ],
        imageBuilder: (_, url) =>
            Text(url.endsWith('one') ? 'APPROVED_ONE' : 'APPROVED_TWO'),
      );
      await tester.pumpWidget(_host(photos()));
      expect(find.text('Approved photo 1 of 2'), findsOneWidget);
      await tester.tap(find.byTooltip('Next approved photo'));
      await tester.pumpAndSettle();
      expect(find.text('Approved photo 2 of 2'), findsOneWidget);
      await tester.pumpWidget(_host(photos()));
      await tester.pump();
      expect(find.text('Approved photo 2 of 2'), findsOneWidget);
      expect(find.textContaining('unsafe.invalid'), findsNothing);
    },
  );

  testWidgets(
    'context review is informational and has real privacy/back callbacks',
    (tester) async {
      var privacy = 0;
      var back = 0;
      await tester.pumpWidget(
        _host(
          HobbiesRecommendationPreferencesScreen(
            onReviewPrivacy: () => privacy++,
            onBack: () => back++,
          ),
        ),
      );
      expect(find.byType(Switch), findsNothing);
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('Review privacy'));
      await tester.tap(find.text('Back to Hobbies'));
      expect(privacy, 1);
      expect(back, 1);
    },
  );

  testWidgets(
    'Clubs segment invokes its destination instead of relabeling people',
    (tester) async {
      var clubs = 0;
      await tester.pumpWidget(
        _host(HobbiesPeopleDiscoveryScreen(onClubsTap: () => clubs++)),
      );
      await tester.tap(find.byKey(const Key('hobbies_discovery_segment_2')));
      await tester.pump();
      expect(clubs, 1);
      expect(find.text('Clubs & Circles'), findsNothing);
    },
  );

  testWidgets('unsupported discovery dimensions cannot be applied', (
    tester,
  ) async {
    HobbiesDiscoveryFilter? applied;
    await tester.pumpWidget(
      _host(
        Scaffold(
          body: SingleChildScrollView(
            child: HobbiesDiscoveryFilterSheet(
              supportsLocation: false,
              supportsVerification: false,
              availableTags: const ['Pottery'],
              initialFilter: const HobbiesDiscoveryFilter(
                selectedCity: 'Colombo',
                onlyVerified: true,
              ),
              onApply: (value) => applied = value,
            ),
          ),
        ),
      ),
    );
    expect(
      find.byKey(const Key('hobbies_filter_verified_switch')),
      findsNothing,
    );
    expect(find.byKey(const Key('hobbies_city_chip_Colombo')), findsNothing);
    await tester.tap(find.byKey(const Key('hobbies_filter_apply_button')));
    expect(applied!.selectedCity, isNull);
    expect(applied!.onlyVerified, isFalse);
  });

  testWidgets('guarded context route rejects unauthorized entry', (
    tester,
  ) async {
    final router = createHobbiesRouter(
      accessPolicy: const _Policy(false, false),
      initialLocation: HobbiesRoutes.recommendationPreferences,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.byType(HobbiesRecommendationPreferencesScreen), findsNothing);
    expect(
      router.routeInformationProvider.value.uri.path,
      isNot(HobbiesRoutes.recommendationPreferences),
    );
  });

  testWidgets(
    'authorized direct Map entry has a safe contextual Home fallback',
    (tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _Policy(true, true),
        initialLocation: HobbiesRoutes.map,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        HobbiesRoutes.home,
      );
    },
  );

  testWidgets(
    'Home exposes Safety and AI tools through normal guarded routes',
    (tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _Policy(true, true),
        initialLocation: HobbiesRoutes.home,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Safety & privacy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Safety & privacy'));
      await tester.pumpAndSettle();
      expect(find.byType(HobbiesSafetyScreen), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('AI & Hobbies tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AI & Hobbies tools'));
      await tester.pumpAndSettle();
      expect(find.byType(HobbiesSharedIntegrationsScreen), findsOneWidget);
    },
  );

  final responsive = <String, Widget>{
    'Gallery': const HobbiesGalleryScreen(
      status: HobbiesGalleryStatus.populated,
      items: [
        HobbiesGalleryItem(
          id: 'fixture',
          title: 'A long private hobby photo title',
          caption: 'Isolated metadata',
        ),
      ],
    ),
    'Context review': HobbiesRecommendationPreferencesScreen(
      onReviewPrivacy: () {},
      onBack: () {},
    ),
    'Place details': HobbiesMapPlaceDetailsScreen(
      attraction: const HobbiesMapAttraction(
        id: 'fixture',
        name: 'An approved attraction with a long name',
        category: 'Nature',
        description: 'Isolated fixture',
        latitude: 0,
        longitude: 0,
        approvedPhotoUrls: ['https://approved.example.invalid/photo'],
      ),
      approvedPhotoBuilder: (_, __) => const ColoredBox(color: Colors.green),
    ),
    'Home': const HobbiesHomeScreen(useReferenceArtwork: true),
  };
  for (final entry in responsive.entries) {
    testWidgets('${entry.key} remains usable at 320x568 with doubled text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_host(entry.value, scale: 2));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: entry.key);
    });
  }
}
