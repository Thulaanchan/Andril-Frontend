import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/account/data/account_repository.dart';
import 'package:andril_mobile/shared_core/account/data/learning_profile_binding.dart';
import 'package:andril_mobile/features/learning/classrooms/data/repositories/learning_classrooms_repository.dart';
import 'package:andril_mobile/features/learning/classrooms/presentation/viewmodels/learning_classrooms_viewmodel.dart';
import 'package:andril_mobile/features/learning/classrooms/presentation/screens/learning_classrooms_screen.dart';
import 'package:andril_mobile/app/router/learning_router.dart';
import 'package:andril_mobile/app/themes/learning/learning_theme.dart';
import 'package:andril_mobile/features/shared/presentation/scaffolds/learning_scaffold.dart';
import 'package:andril_mobile/features/learning/connections/presentation/screens/learning_connections_screen.dart';
import '../../shared_core/authentication/foundation_fakes.dart';

const id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const profile = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
const accountId = 'cccccccc-cccc-4ccc-8ccc-cccccccccccc';
const date = '2026-12-01T10:00:00Z';
Map<String, Object?> card() => {
      'id': id,
      'module': 'learning',
      'groupKind': 1,
      'name': 'Authorized Classroom'
    };
Map<String, Object?> detail() => {
      ...card(),
      'description': null,
      'visibility': 'public',
      'revision': 1,
      'isDiscoverable': true
    };
Map<String, Object?> own(int state) =>
    {'groupId': id, 'module': 'learning', 'groupKind': 1, 'state': state};
ResponseBody response(Object? json, [int status = 200]) =>
    ResponseBody.fromString(jsonEncode(json), status, headers: {
      'content-type': ['application/json']
    });

class Source extends FakeSessionSource implements BackendSessionSource {
  Source()
      : super(
            restored:
                const SessionEvent(SessionEventKind.initial, subject: 'owner'));
  @override
  BackendCredential? backendCredential = const BackendCredential(
      'owner', 'offline.test.token',
      emailConfirmed: true);
  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class Adapter implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  FutureOr<ResponseBody> Function(RequestOptions) reply =
      (_) => response([card()]);
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream,
      Future<void>? cancel) async {
    calls.add(options);
    return reply(options);
  }

  @override
  void close({bool force = false}) {}
}

class Harness {
  final source = Source();
  late final SessionController session = SessionController(source);
  final adapter = Adapter();
  late final AndrilApiClient api;
  late final LearningClassroomsRepository repository;
  late final LearningClassroomsViewModel vm;
  Future<void> start() async {
    await session.start();
    final owner = session.backendSession!;
    session.setModuleAdmission(
        owner: owner, module: 'learning', authorized: true, setActive: true);
    final account = Account.fromJson(
        {'accountId': accountId, 'createdAtUtc': date, 'updatedAtUtc': date});
    final binding = LearningProfileBinding.fromJson(
        {'module': 'learning', 'profileId': profile, 'createdAtUtc': date},
        owner: owner, account: account);
    api = AndrilApiClient(
        AppConfig.fromValues(
            environment: 'development',
            supabaseUrl: 'https://synthetic.supabase.co',
            publicKey: 'sb_publishable_synthetic',
            apiBaseUrl: 'https://andril.invalid'),
        session,
        adapter: adapter);
    repository = LearningClassroomsRepository(api);
    vm = LearningClassroomsViewModel(
        repository: repository, session: session, binding: binding);
  }

  void close() {
    vm.dispose();
    api.close();
    session.dispose();
    unawaited(source.signals.close());
  }
}

class Access implements LearningAccessPolicy {
  const Access(this.allowed);
  final bool allowed;
  @override
  bool get isAuthenticated => allowed;
  @override
  bool get isLearningActivated => allowed;
}

Future<void> _loadReviewFonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    final sdkFonts = '${Platform.environment['FLUTTER_ROOT']}'
        '/bin/cache/artifacts/material_fonts';
    for (final (family, filenames) in [
      (
        'Roboto',
        ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf']
      ),
      ('Inter', ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf']),
      ('MaterialIcons', ['materialicons-regular.otf']),
    ]) {
      final loader = FontLoader(family);
      for (final filename in filenames) {
        final bytes = await File('$sdkFonts/$filename').readAsBytes();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
      await loader.load();
    }
  });
}

void main() {
  late Harness h;
  setUp(() async {
    h = Harness();
    await h.start();
  });
  tearDown(() => h.close());

  test('discovery sends exact fixed scope and no actor/profile fields',
      () async {
    final result =
        await h.repository.discover(h.session.backendSession!, 'Dart');
    expect(result.single.name, 'Authorized Classroom');
    final request = h.adapter.calls.single;
    expect(request.uri.path, '/api/v1/groups/discover');
    expect(request.method, 'GET');
    expect(request.uri.queryParameters, {
      'module': 'learning',
      'groupKind': '1',
      'search': 'Dart',
      'maximum': '25'
    });
    expect(request.headers['Authorization'], 'Bearer offline.test.token');
    expect(request.followRedirects, false);
    expect(request.data, isNull);
  });
  for (final changes in [
    <String, Object?>{'module': 'hobbies'},
    {'module': 'social'},
    {'groupKind': 2},
    {'id': '../foreign'},
    {'name': ''}
  ]) {
    test('rejects foreign or malformed discovery $changes', () async {
      h.adapter.reply = (_) => response([
            {...card(), ...changes}
          ]);
      await expectLater(h.vm.discover(), completes);
      expect(h.vm.status, ClassroomStatus.error);
      expect(h.vm.items, isEmpty);
    });
  }
  test('rejects duplicate identities and unexpected list shapes', () async {
    h.adapter.reply = (_) => response([card(), card()]);
    await expectLater(h.repository.discover(h.session.backendSession!, ''),
        throwsFormatException);
    h.adapter.reply = (_) => response({
          'items': [card()]
        });
    await expectLater(h.repository.discover(h.session.backendSession!, ''),
        throwsA(isA<HandoffFailure>()));
  });
  test('details and own participation are independent authorized reads',
      () async {
    h.adapter.reply =
        (r) => response(r.uri.path.endsWith('/me') ? own(2) : detail());
    await h.vm.open(id);
    expect(h.vm.selected!.description, isNull);
    expect(h.vm.participation, ClassroomParticipation.pending);
    expect(h.adapter.calls.map((e) => e.uri.path),
        ['/api/v1/groups/$id', '/api/v1/groups/$id/participation/me']);
    for (final request in h.adapter.calls) {
      expect(request.uri.queryParameters,
          {'module': 'learning', 'groupKind': '1'});
    }
  });
  test('rejects detail or participation for a different group', () async {
    h.adapter.reply = (_) => response({...detail(), 'id': profile});
    await expectLater(h.repository.details(h.session.backendSession!, id),
        throwsFormatException);
    h.adapter.reply = (_) => response({...own(1), 'groupId': profile});
    await expectLater(h.repository.participation(h.session.backendSession!, id),
        throwsFormatException);
  });
  test('join cancel and decision require exact confirmed server responses',
      () async {
    h.adapter.reply = (_) => response(
        {'success': true, 'membershipCreated': false, 'entityRemoved': false});
    for (final operation in [
      ClassroomOperation.requestJoin,
      ClassroomOperation.cancelJoin,
      ClassroomOperation.decideAdmission
    ]) {
      await h.repository.mutate(h.session.backendSession!, id, operation,
          requestId: profile, approve: false);
    }
    expect(h.adapter.calls.map((r) => r.uri.path), [
      '/api/v1/groups/$id/join-requests',
      '/api/v1/groups/$id/join-requests/cancel',
      '/api/v1/groups/$id/admissions'
    ]);
    for (final request in h.adapter.calls) {
      expect(request.method, 'POST');
      final json = jsonDecode(request.data as String) as Map;
      expect(json['module'], 'learning');
      expect(json['groupKind'], 1);
      expect(json.containsKey('applicantProfileId'), false);
    }
    expect(jsonDecode(h.adapter.calls.last.data as String), {
      'module': 'learning',
      'groupKind': 1,
      'requestId': profile,
      'approve': false
    });
    h.adapter.reply = (_) => response(
        {'success': false, 'membershipCreated': false, 'entityRemoved': false});
    await expectLater(
        h.repository.mutate(
            h.session.backendSession!, id, ClassroomOperation.requestJoin),
        throwsFormatException);
  });
  test('unsafe dynamic paths fail before dispatch', () async {
    for (final bad in [
      '../escape',
      '$id?module=hobbies',
      '00000000-0000-0000-0000-000000000000'
    ]) {
      await expectLater(
          h.api.requestClassroom(
              ClassroomOperation.details, h.session.backendSession!,
              groupId: bad),
          throwsArgumentError);
    }
    expect(h.adapter.calls, isEmpty);
  });
  for (final status in [401, 403, 404, 503]) {
    test('HTTP$status fails closed without a fabricated empty result',
        () async {
      h.adapter.reply = (_) => response({}, status);
      await h.vm.discover();
      expect(
          h.vm.status,
          status == 401 || status == 403
              ? ClassroomStatus.denied
              : ClassroomStatus.unavailable);
      expect(h.vm.items, isEmpty);
      expect(h.vm.selected, isNull);
    });
  }
  test('authorized empty list remains distinguishable from unavailable',
      () async {
    h.adapter.reply = (_) => response([]);
    await h.vm.discover();
    expect(h.vm.status, ClassroomStatus.empty);
  });
  for (final transition in ['logout', 'module', 'revocation', 'account']) {
    test('clears private state and rejects late discovery after $transition',
        () async {
      final pending = Completer<ResponseBody>();
      h.adapter.reply = (_) => pending.future;
      final work = h.vm.discover();
      await Future<void>.delayed(Duration.zero);
      if (transition == 'module') {
        h.session.setActiveModule('hobbies');
      } else if (transition == 'revocation') {
        h.session.clearModuleAdmission('learning');
      } else if (transition == 'account') {
        h.source.signals.add(
            const SessionEvent(SessionEventKind.signedIn, subject: 'foreign'));
        await flushSessionWork();
      } else {
        h.session.terminateLocalSession();
      }
      pending.complete(response([card()]));
      await work;
      expect(h.vm.items, isEmpty);
      expect(h.vm.status, ClassroomStatus.denied);
      expect(h.vm.selected, isNull);
      expect(h.vm.pending, isNull);
    });
  }
  test('foreign owner binding never dispatches after account change', () async {
    h.session.terminateLocalSession();
    await h.vm.discover();
    expect(h.adapter.calls, isEmpty);
    expect(h.vm.authorized, false);
  });
  test('join double tap sends once and never synthesizes membership', () async {
    h.adapter.reply =
        (r) => response(r.uri.path.endsWith('/me') ? own(0) : detail());
    await h.vm.open(id);
    final pending = Completer<ResponseBody>();
    final dispatched = Completer<void>();
    h.adapter.reply = (r) {
      if (r.method == 'POST') {
        dispatched.complete();
        return pending.future;
      }
      return response(own(2));
    };
    final first = h.vm.act(ClassroomOperation.requestJoin);
    await dispatched.future.timeout(const Duration(seconds: 2));
    await h.vm.act(ClassroomOperation.requestJoin);
    expect(h.vm.participation, ClassroomParticipation.none);
    expect(h.adapter.calls.where((r) => r.method == 'POST').length, 1);
    pending.complete(response(
        {'success': true, 'membershipCreated': false, 'entityRemoved': false}));
    await first;
    expect(h.vm.participation, ClassroomParticipation.pending);
    expect(h.vm.message, 'Server confirmed the operation.');
  });
  test('admission decisions require an authorized fetched request handle',
      () async {
    h.adapter.reply =
        (r) => response(r.uri.path.endsWith('/me') ? own(1) : detail());
    await h.vm.open(id);
    await h.vm.act(ClassroomOperation.decideAdmission,
        requestId: profile, approve: true);
    expect(h.adapter.calls.where((r) => r.method == 'POST'), isEmpty);
    h.adapter.reply = (_) => response([
          {'requestId': profile, 'requestedAtUtc': date}
        ]);
    await h.vm.loadAdmissions();
    expect(h.vm.pending!.single.id, profile);
    h.adapter.reply = (r) => response(r.method == 'POST'
        ? {'success': true, 'membershipCreated': true, 'entityRemoved': true}
        : own(1));
    await h.vm.act(ClassroomOperation.decideAdmission,
        requestId: profile, approve: true);
    expect(h.adapter.calls.where((r) => r.method == 'POST').length, 1);
    expect(h.vm.pending, isNull);
  });
  test(
      'module withdrawal blocks an already queued write before transport dispatch',
      () async {
    final work = h.repository
        .mutate(h.session.backendSession!, id, ClassroomOperation.requestJoin);
    h.session.setActiveModule('hobbies');
    await expectLater(work, throwsA(isA<HandoffFailure>()));
    expect(h.adapter.calls, isEmpty);
  });
  test(
      'module switch clears the private retry query and permits a fresh authorized search',
      () async {
    await h.vm.discover('Private query');
    h.session.setActiveModule('hobbies');
    expect(h.vm.status, ClassroomStatus.denied);
    h.session.setActiveModule('learning');
    expect(h.vm.status, ClassroomStatus.idle);
    expect(h.vm.items, isEmpty);
    await h.vm.retry();
    expect(h.adapter.calls.last.uri.queryParameters['search'], '');
  });
  test('expired credential clears loaded data and blocks further dispatch',
      () async {
    await h.vm.discover();
    expect(h.vm.items, isNotEmpty);
    h.source.backendCredential = BackendCredential(
        'owner', 'offline.test.token',
        emailConfirmed: true,
        expiresAtUtc:
            DateTime.now().toUtc().subtract(const Duration(seconds: 1)));
    h.session.setModuleAdmission(
        owner: h.session.backendSession!, module: 'learning', authorized: true);
    await h.vm.discover();
    expect(h.vm.items, isEmpty);
    expect(h.vm.status, ClassroomStatus.denied);
    expect(h.adapter.calls.length, 1);
  });
  test(
      'admission denial clears all private state without inferring host authority',
      () async {
    h.adapter.reply =
        (r) => response(r.uri.path.endsWith('/me') ? own(1) : detail());
    await h.vm.open(id);
    h.adapter.reply = (_) => response({}, 403);
    await h.vm.loadAdmissions();
    expect(h.vm.status, ClassroomStatus.denied);
    expect(h.vm.selected, isNull);
    expect(h.vm.pending, isNull);
  });
  test(
      'unavailable writes are never automatically retried or presented as success',
      () async {
    h.adapter.reply =
        (r) => response(r.uri.path.endsWith('/me') ? own(0) : detail());
    await h.vm.open(id);
    h.adapter.reply = (_) => response({}, 503);
    await h.vm.act(ClassroomOperation.requestJoin);
    expect(h.adapter.calls.where((r) => r.method == 'POST').length, 1);
    expect(h.vm.status, ClassroomStatus.unavailable);
    expect(h.vm.message, isNull);
    expect(h.vm.participation, isNull);
  });
  test('late mutation cannot restore membership after logout', () async {
    h.adapter.reply =
        (r) => response(r.uri.path.endsWith('/me') ? own(0) : detail());
    await h.vm.open(id);
    final dispatched = Completer<void>();
    final pending = Completer<ResponseBody>();
    h.adapter.reply = (_) {
      dispatched.complete();
      return pending.future;
    };
    final work = h.vm.act(ClassroomOperation.requestJoin);
    await dispatched.future.timeout(const Duration(seconds: 2));
    h.session.terminateLocalSession();
    pending.complete(response(
        {'success': true, 'membershipCreated': true, 'entityRemoved': false}));
    await work;
    expect(h.vm.participation, isNull);
    expect(h.vm.selected, isNull);
    expect(h.vm.status, ClassroomStatus.denied);
  });
  testWidgets('renders minimal projection without fabricated host or counts',
      (tester) async {
    if (Platform.environment['ANDRIL_CAPTURE_REVIEW'] == '1') {
      await _loadReviewFonts(tester);
    }
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(h.vm.discover);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: LearningTheme.theme,
        home: LearningClassroomsScreen(viewModel: h.vm)));
    await tester.pumpAndSettle();
    expect(find.text('Authorized Classroom'), findsOneWidget);
    expect(find.textContaining('Mentor'), findsNothing);
    expect(find.textContaining('members'), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    if (Platform.environment['ANDRIL_CAPTURE_REVIEW'] == '1') {
      await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
              '../../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Learning/classrooms_ready_preview.png'));
    }
  });
  testWidgets('canonical and legacy Classrooms preserve one shell and query',
      (tester) async {
    for (final entry in [
      '/learning/classrooms',
      '/learning/classrooms/hub?search=Dart'
    ]) {
      final router = createLearningRouter(
          accessPolicy: const Access(true), initialLocation: entry);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path,
          '/learning/classrooms');
      if (entry.contains('?'))
        expect(
            router.routeInformationProvider.value.uri.queryParameters['search'],
            'Dart');
      expect(find.byType(LearningClassroomsScreen), findsOneWidget);
      expect(find.byType(LearningScaffold), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
      expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          1);
      expect(find.text('Classrooms are unavailable right now'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      router.dispose();
    }
  });
  testWidgets(
      'Classrooms push and pop preserve canonical branch and one footer',
      (tester) async {
    final router = createLearningRouter(
        accessPolicy: const Access(true),
        initialLocation: '/learning/classrooms/hub?search=Dart');
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    final pushed = router.push<void>('/learning/connections');
    await tester.pumpAndSettle();
    expect(find.byType(LearningConnectionsScreen), findsOneWidget);
    expect(router.canPop(), true);
    router.pop();
    await tester.pumpAndSettle();
    await pushed;
    expect(find.byType(LearningClassroomsScreen), findsOneWidget);
    expect(
        router.routeInformationProvider.value.uri.path, '/learning/classrooms');
    expect(router.routeInformationProvider.value.uri.queryParameters['search'],
        'Dart');
    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1);
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });
  testWidgets('minimal Classroom view supports narrow width and enlarged text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(h.vm.discover);
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!),
        home: LearningClassroomsScreen(viewModel: h.vm)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Authorized Classroom'), 180,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Authorized Classroom'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('unauthorized legacy entry remains guarded', (tester) async {
    final router = createLearningRouter(
        accessPolicy: const Access(false),
        initialLocation: '/learning/classrooms/hub');
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.byType(LearningClassroomsScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });
}
