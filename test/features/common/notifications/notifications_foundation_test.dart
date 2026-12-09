import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/notifications/data/models/notification_dto.dart';
import 'package:andril_mobile/features/common/notifications/data/repositories/notifications_http_repository.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification_repository.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification_request_context.dart';
import 'package:andril_mobile/features/common/notifications/presentation/viewmodels/notifications_viewmodel.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:andril_mobile/features/common/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notification_detail_screen.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notifications_route_factory.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

const _token = 'fake.a.token';
const _id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
const _created = '2026-12-01T10:00:00Z';

Map<String, Object?> _json(
        {bool isRead = false, String title = 'Private title'}) =>
    {
      'id': _id,
      'type': 'message',
      'title': title,
      'preview': null,
      'createdAtUtc': _created,
      'readAtUtc': isRead ? '2026-12-01T11:00:00+01:00' : null,
      'isRead': isRead,
    };

ResponseBody _response(int status, String? body,
        {String type = 'application/json'}) =>
    ResponseBody.fromString(body ?? '', status, headers: {
      'content-type': [type],
    });

class _HttpAdapter implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  FutureOr<ResponseBody> Function(RequestOptions) reply =
      (_) => _response(200, jsonEncode([_json()]));

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add(options);
    return reply(options);
  }

  @override
  void close({bool force = false}) {}
}

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source()
      : super(
            restored:
                const SessionEvent(SessionEventKind.initial, subject: 'owner'));

  @override
  BackendCredential? backendCredential =
      const BackendCredential('owner', _token, emailConfirmed: true);

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _FakeRepository implements NotificationRepository {
  Completer<List<Notification>>? pendingList;
  Completer<Notification>? pendingDetail;
  final Map<String, Completer<Notification>> pendingDetails = {};
  Object? listError;
  final Map<String, Notification> entries = <String, Notification>{};
  final Map<(String, String), Notification> scopedEntries =
      <(String, String), Notification>{};
  int listCalls = 0;
  int detailCalls = 0;
  int readCalls = 0;
  Completer<void>? pendingRead;

  @override
  Future<List<Notification>> listNotifications(
      {required NotificationRequestContext context,
      required int maxItems}) async {
    listCalls++;
    if (listError != null) throw listError!;
    if (pendingList != null) return pendingList!.future;
    return entries.values.toList();
  }

  @override
  Future<Notification> getNotification(
      {required NotificationRequestContext context,
      required String notificationId}) async {
    detailCalls++;
    if (pendingDetails[notificationId] case final pending?) {
      return pending.future;
    }
    if (pendingDetail != null) return pendingDetail!.future;
    return scopedEntries[(context.moduleProfileId, notificationId)] ??
        entries[notificationId]!;
  }

  @override
  Future<void> markNotificationRead(
      {required NotificationRequestContext context,
      required String notificationId}) async {
    readCalls++;
    await pendingRead?.future;
    entries[notificationId] = _entity(isRead: true);
  }
}

typedef _Harness = ({
  SessionController session,
  _Source source,
  _HttpAdapter http,
  AndrilApiClient api,
  NotificationsHttpRepository repository,
  NotificationRequestContext context,
});

Future<_Harness> _setup(
    {NotificationModule module = NotificationModule.learning}) async {
  final source = _Source();
  final session = SessionController(source);
  await session.start();
  final http = _HttpAdapter();
  final api = AndrilApiClient(
      AppConfig.fromValues(
          environment: 'development',
          supabaseUrl: 'https://synthetic.supabase.co',
          publicKey: 'sb_publishable_synthetic',
          apiBaseUrl: 'https://andril.invalid'),
      session,
      adapter: http);
  final repository =
      NotificationsHttpRepository(sessionController: session, apiClient: api);
  final context = NotificationRequestContext(
    module: module,
    moduleProfileId: 'private-profile-${module.name}',
    session: session.backendSession!,
  );
  return (
    session: session,
    source: source,
    http: http,
    api: api,
    repository: repository,
    context: context
  );
}

void _dispose(_Harness harness) {
  harness.api.close();
  harness.session.dispose();
  unawaited(harness.source.signals.close());
}

Notification _entity({bool isRead = false, String title = 'Private title'}) =>
    NotificationDto.fromJson(_json(isRead: isRead, title: title)).value;

void main() {
  group('Notification DTO', () {
    test('parses and serializes exact backend DTO fields', () {
      final dto = NotificationDto.fromJson(_json());
      expect(dto.value.id, _id);
      expect(dto.value.preview, isNull);
      expect(dto.value.isRead, isFalse);
      expect(dto.toJson(), {
        ..._json(),
        'createdAtUtc': '2026-12-01T10:00:00.000Z',
      });
      expect(dto.value.toString(), isNot(contains('Private title')));
    });

    test('converts offset timestamps to UTC and derives read consistency', () {
      final dto = NotificationDto.fromJson(_json(isRead: true));
      expect(dto.value.readAtUtc, DateTime.utc(2026, 12, 1, 10));
      expect(dto.value.isRead, isTrue);
      expect(
          () => NotificationDto.fromJson({..._json(), 'unexpected': 'value'}),
          throwsFormatException);
      expect(() => NotificationDto.fromJson({..._json(), 'isRead': true}),
          throwsFormatException);
      expect(
          () => NotificationDto.fromJson({..._json(), 'createdAtUtc': 'bad'}),
          throwsFormatException);
    });
  });

  group('Notifications HTTP repository', () {
    test('uses exact list path, maxItems query and authenticated client',
        () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      h.http.reply = (_) => _response(200, jsonEncode([_json()]));
      final values = await h.repository
          .listNotifications(context: h.context, maxItems: 20);
      expect(values.single.id, _id);
      final request = h.http.calls.single;
      expect(request.method, 'GET');
      expect(request.path,
          'https://andril.invalid/api/v1/notifications/learning?maxItems=20');
      expect(request.uri.queryParameters, {'maxItems': '20'});
      expect(request.headers['Authorization'], 'Bearer $_token');
    });

    test('maps only learning, hobbies and social module wire values', () async {
      for (final module in NotificationModule.values) {
        final h = await _setup(module: module);
        addTearDown(() => _dispose(h));
        h.http.reply = (_) => _response(200, jsonEncode([_json()]));
        await h.repository.listNotifications(context: h.context, maxItems: 1);
        expect(
          h.http.calls.single.path,
          'https://andril.invalid/api/v1/notifications/${module.wireValue}?maxItems=1',
        );
      }
      expect(NotificationModule.values.map((value) => value.wireValue),
          ['learning', 'hobbies', 'social']);
    });

    test('rejects invalid maxItems before network dispatch', () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      for (final count in [0, 101]) {
        await expectLater(
            h.repository.listNotifications(context: h.context, maxItems: count),
            throwsA(isA<NotificationRepositoryFailure>().having(
                (error) => error.kind,
                'kind',
                NotificationFailureKind.invalidRequest)));
      }
      expect(h.http.calls, isEmpty);
    });

    test('treats ambiguous empty list as unavailable, never empty inbox',
        () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      h.http.reply = (_) => _response(200, '[]');
      await expectLater(
          h.repository.listNotifications(context: h.context, maxItems: 20),
          throwsA(isA<NotificationRepositoryFailure>().having(
              (error) => error.kind,
              'kind',
              NotificationFailureKind.unavailable)));
    });

    test('reads exact detail path and parses one item', () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      h.http.reply = (_) => _response(200, jsonEncode(_json()));
      final item = await h.repository
          .getNotification(context: h.context, notificationId: _id);
      expect(item.id, _id);
      expect(h.http.calls.single.method, 'GET');
      expect(h.http.calls.single.path,
          'https://andril.invalid/api/v1/notifications/learning/$_id');
    });

    test('PATCH read has no body and accepts only empty 204', () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      h.http.reply = (_) => _response(204, null);
      await h.repository
          .markNotificationRead(context: h.context, notificationId: _id);
      final request = h.http.calls.single;
      expect(request.method, 'PATCH');
      expect(request.path,
          'https://andril.invalid/api/v1/notifications/learning/$_id/read');
      expect(request.data, isNull);
    });

    test('maps 401, 403 and 404 to distinct safe failures', () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      for (final (status, kind) in [
        (401, NotificationFailureKind.unauthorized),
        (403, NotificationFailureKind.denied),
        (404, NotificationFailureKind.unavailable),
      ]) {
        h.http.reply = (_) => _response(status, '{}');
        await expectLater(
            h.repository.listNotifications(context: h.context, maxItems: 20),
            throwsA(isA<NotificationRepositoryFailure>()
                .having((error) => error.kind, 'kind', kind)));
      }
    });

    test('maps network and malformed response failures without body leakage',
        () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      h.http.reply = (_) => throw StateError('private response material');
      await expectLater(
          h.repository.listNotifications(context: h.context, maxItems: 20),
          throwsA(isA<NotificationRepositoryFailure>().having(
              (error) => error.kind, 'kind', NotificationFailureKind.network)));
      h.http.reply = (_) => _response(200, '{bad json');
      await expectLater(
          h.repository.listNotifications(context: h.context, maxItems: 20),
          throwsA(isA<NotificationRepositoryFailure>().having(
              (error) => error.kind,
              'kind',
              NotificationFailureKind.malformedResponse)));
      h.http.reply = (_) => _response(
          200,
          jsonEncode([
            {'id': _id}
          ]));
      await expectLater(
          h.repository.listNotifications(context: h.context, maxItems: 20),
          throwsA(isA<NotificationRepositoryFailure>().having(
              (error) => error.kind,
              'kind',
              NotificationFailureKind.malformedResponse)));
    });

    test('keeps module/profile scopes isolated and never sends profile IDs',
        () async {
      for (final module in [
        NotificationModule.learning,
        NotificationModule.social
      ]) {
        final h = await _setup(module: module);
        addTearDown(() => _dispose(h));
        h.http.reply = (_) => _response(200, jsonEncode([_json()]));
        await h.repository.listNotifications(context: h.context, maxItems: 20);
        final request = h.http.calls.single;
        expect(request.path, contains('/${module.wireValue}'));
        expect(
            request.uri.toString(), isNot(contains(h.context.moduleProfileId)));
        expect(jsonEncode(request.data),
            isNot(contains(h.context.moduleProfileId)));
      }
    });
  });

  group('NotificationsViewModel', () {
    test('a late detail response cannot replace the newest selection', () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      const secondId = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';
      final repository = _FakeRepository()
        ..pendingDetails[_id] = Completer<Notification>()
        ..pendingDetails[secondId] = Completer<Notification>();
      final vm = NotificationsViewModel(
          sessionController: h.session,
          repository: repository,
          context: h.context);
      addTearDown(vm.dispose);
      final first = vm.openNotification(_id);
      final second = vm.openNotification(secondId);
      final secondNotification = NotificationDto.fromJson({
        ..._json(title: 'Second'),
        'id': secondId,
      }).value;
      repository.pendingDetails[secondId]!.complete(secondNotification);
      await second;
      repository.pendingDetails[_id]!.complete(_entity(title: 'First'));
      await first;
      expect((vm.state as NotificationsContent).selected?.id, secondId);
      expect((vm.state as NotificationsContent).selected?.title, 'Second');
    });

    test('rejects stale list response after logout and clears private content',
        () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()..pendingList = Completer();
      final vm = NotificationsViewModel(
          sessionController: h.session,
          repository: repository,
          context: h.context);
      addTearDown(vm.dispose);
      final loading = vm.load();
      h.source.signals.add(const SessionEvent(SessionEventKind.signedOut));
      await flushSessionWork();
      repository.pendingList!.complete([_entity()]);
      await loading;
      expect(vm.state, isA<NotificationsUnavailable>());
      expect(vm.state, isNot(isA<NotificationsContent>()));
    });

    test('logout clears already loaded notification content', () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()..entries[_id] = _entity();
      final vm = NotificationsViewModel(
          sessionController: h.session,
          repository: repository,
          context: h.context);
      addTearDown(vm.dispose);
      await vm.load();
      expect(vm.state, isA<NotificationsContent>());
      h.source.signals.add(const SessionEvent(SessionEventKind.signedOut));
      await flushSessionWork();
      expect(vm.state, isA<NotificationsUnavailable>());
      expect(vm.state, isNot(isA<NotificationsContent>()));
    });

    test('clears data on profile switch and rejects the old response',
        () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()..entries[_id] = _entity();
      final vm = NotificationsViewModel(
          sessionController: h.session,
          repository: repository,
          context: h.context);
      addTearDown(vm.dispose);
      await vm.load();
      expect(vm.state, isA<NotificationsContent>());
      repository.pendingList = Completer();
      final loading = vm.load();
      final next = NotificationRequestContext(
          module: NotificationModule.hobbies,
          moduleProfileId: 'other-private-profile',
          session: h.context.session);
      vm.updateContext(next);
      repository.pendingList!.complete([_entity()]);
      await loading;
      expect(vm.state, isA<NotificationsUnavailable>());
    });

    test('profile switch clears previously loaded module data', () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()..entries[_id] = _entity();
      final vm = NotificationsViewModel(
          sessionController: h.session,
          repository: repository,
          context: h.context);
      addTearDown(vm.dispose);
      await vm.load();
      expect(vm.state, isA<NotificationsContent>());
      vm.updateContext(NotificationRequestContext(
          module: NotificationModule.social,
          moduleProfileId: 'dating-private-profile',
          session: h.context.session));
      expect(vm.state, isA<NotificationsUnavailable>());
      expect(vm.state, isNot(isA<NotificationsContent>()));
    });

    test('does not treat denied access as empty content', () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository();
      final vm = NotificationsViewModel(
          sessionController: h.session,
          repository: repository,
          context: h.context);
      addTearDown(vm.dispose);
      // Assigning a throwing asynchronous operation keeps this test double isolated.
      repository.listError =
          const NotificationRepositoryFailure(NotificationFailureKind.denied);
      await vm.load();
      expect(vm.state, isA<NotificationsDenied>());
      expect(vm.state, isNot(isA<NotificationsEmpty>()));
    });

    test('represents an explicitly authorized empty result with empty state',
        () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final vm = NotificationsViewModel(
          sessionController: h.session,
          repository: _FakeRepository(),
          context: h.context);
      addTearDown(vm.dispose);
      await vm.load();
      expect(vm.state, isA<NotificationsEmpty>());
    });

    test('coalesces duplicate mark-read requests and reconciles server state',
        () async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()
        ..entries[_id] = _entity()
        ..pendingRead = Completer();
      final vm = NotificationsViewModel(
          sessionController: h.session,
          repository: repository,
          context: h.context);
      addTearDown(vm.dispose);
      await vm.load();
      final first = vm.markRead(_id);
      final second = vm.markRead(_id);
      expect(repository.readCalls, 1);
      repository.pendingRead!.complete();
      await Future.wait([first, second]);
      expect(repository.detailCalls, 1);
      expect(vm.state, isA<NotificationsContent>());
      expect((vm.state as NotificationsContent).items.single.isRead, isTrue);
    });
  });

  group('Notification screens', () {
    testWidgets('detail route rejects a different module before fetching',
        (tester) async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()..entries[_id] = _entity();
      final vm = NotificationsViewModel(
        sessionController: h.session,
        repository: repository,
        context: h.context,
      );
      addTearDown(vm.dispose);
      await tester.pumpWidget(MaterialApp(
        home: NotificationDetailScreen(
          viewModel: vm,
          notificationId: _id,
          module: NotificationModule.hobbies,
        ),
      ));
      await tester.pumpAndSettle();
      expect(repository.detailCalls, 0);
      expect(find.text('This notification is unavailable.'), findsOneWidget);
      expect(
          tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
          isNull);
    });
    testWidgets(
        'invalidated same-ID detail route renders neither scope and a new route displays its own scope',
        (tester) async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()
        ..scopedEntries[('private-profile-learning', _id)] =
            _entity(title: 'Scope A private content')
        ..scopedEntries[('replacement-profile', _id)] =
            _entity(title: 'Scope B private content');
      final vm = NotificationsViewModel(
        sessionController: h.session,
        repository: repository,
        context: h.context,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(children: [
              TextButton(
                key: const Key('replace-notification-scope'),
                onPressed: () {
                  vm.updateContext(NotificationRequestContext(
                    module: NotificationModule.learning,
                    moduleProfileId: 'replacement-profile',
                    session: h.context.session,
                  ));
                  unawaited(vm.openNotification(_id));
                },
                child: const Text('Switch scope'),
              ),
              Expanded(
                child: NotificationDetailScreen(
                  viewModel: vm,
                  notificationId: _id,
                  module: NotificationModule.learning,
                ),
              ),
            ]),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Scope A private content'), findsOneWidget);

      await tester.tap(find.byKey(const Key('replace-notification-scope')));
      await tester.pumpAndSettle();
      expect(find.text('Scope A private content'), findsNothing);
      expect(find.text('Scope B private content'), findsNothing);
      expect(find.text('This notification is unavailable.'), findsOneWidget);
      expect(find.text('Mark as read'), findsNothing);
      final retry = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(retry.onPressed, isNull);
      expect(repository.readCalls, 0);
      expect(repository.detailCalls, 2);

      await tester.pumpWidget(MaterialApp(
        home: NotificationDetailScreen(
          key: const ValueKey('new-scope-detail'),
          viewModel: vm,
          notificationId: _id,
          module: NotificationModule.learning,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Scope A private content'), findsNothing);
      expect(find.text('Scope B private content'), findsOneWidget);
      expect(repository.detailCalls, 3);
    });

    testWidgets(
        'an open detail route rejects late content and cannot retry its old ID after scope change',
        (tester) async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()
        ..entries[_id] = _entity()
        ..pendingDetail = Completer<Notification>();
      final vm = NotificationsViewModel(
        sessionController: h.session,
        repository: repository,
        context: h.context,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(MaterialApp(
        home: NotificationDetailScreen(
          viewModel: vm,
          notificationId: _id,
          module: NotificationModule.learning,
        ),
      ));
      await tester.pump();
      expect(repository.detailCalls, 1);

      vm.updateContext(NotificationRequestContext(
        module: NotificationModule.learning,
        moduleProfileId: 'replacement-profile',
        session: h.context.session,
      ));
      repository.pendingDetail!.complete(_entity());
      await tester.pumpAndSettle();

      expect(find.text('Private title'), findsNothing);
      expect(find.text('This notification is unavailable.'), findsOneWidget);
      final retry = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(retry.onPressed, isNull);
      expect(repository.detailCalls, 1);
    });

    testWidgets(
        'an open detail route cannot retry its old ID after session expiry',
        (tester) async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()..entries[_id] = _entity();
      final vm = NotificationsViewModel(
        sessionController: h.session,
        repository: repository,
        context: h.context,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(MaterialApp(
        home: NotificationDetailScreen(
          viewModel: vm,
          notificationId: _id,
          module: NotificationModule.learning,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Private title'), findsOneWidget);

      h.source.signals.add(const SessionEvent(SessionEventKind.signedOut));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Private title'), findsNothing);
      final retry = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      expect(retry.onPressed, isNull);
      expect(repository.detailCalls, 1);
    });

    testWidgets(
        'profile change during notification route rebuild does not notify during build',
        (tester) async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final profileChanges = ChangeNotifier();
      addTearDown(profileChanges.dispose);
      var profileId = 'first-profile';
      final factory = NotificationsRouteFactory(
        sessionController: h.session,
        apiClient: h.api,
        profileChanges: profileChanges,
        moduleProfileId: (_) => profileId,
      );

      await tester.pumpWidget(MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Column(children: [
            TextButton(
              onPressed: () => setState(() => profileId = 'second-profile'),
              child: const Text('Switch profile'),
            ),
            Expanded(child: factory.build(context, NotificationModule.social)),
          ]),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Switch profile'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('opens details and displays server-confirmed read state',
        (tester) async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()..entries[_id] = _entity();
      final vm = NotificationsViewModel(
        sessionController: h.session,
        repository: repository,
        context: h.context,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(MaterialApp(
        home: NotificationInboxScreen(
          viewModel: vm,
          module: NotificationModule.learning,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Private title'), findsOneWidget);
      await tester.tap(find.text('Private title'));
      await tester.pumpAndSettle();
      expect(find.text('Mark as read'), findsOneWidget);
      await tester.tap(find.text('Mark as read'));
      await tester.pumpAndSettle();
      expect(find.text('Read'), findsOneWidget);
    });

    testWidgets('renders unavailable separately from an empty inbox',
        (tester) async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final repository = _FakeRepository()
        ..listError = const NotificationRepositoryFailure(
            NotificationFailureKind.unavailable);
      final vm = NotificationsViewModel(
        sessionController: h.session,
        repository: repository,
        context: h.context,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(MaterialApp(
        home: NotificationInboxScreen(
          viewModel: vm,
          module: NotificationModule.hobbies,
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Notifications are unavailable for this session.'),
          findsOneWidget);
      expect(find.text('No notifications'), findsNothing);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('composes isolated trusted scopes for all three modules',
        (tester) async {
      for (final module in NotificationModule.values) {
        final h = await _setup(module: module);
        final factory = NotificationsRouteFactory(
          sessionController: h.session,
          apiClient: h.api,
          moduleProfileId: (requested) => requested == module
              ? 'trusted-${module.wireValue}-profile'
              : null,
        );
        await tester.pumpWidget(MaterialApp(
          home: Builder(builder: (context) => factory.build(context, module)),
        ));
        await tester.pumpAndSettle();
        expect(h.http.calls.single.uri.path,
            '/api/v1/notifications/${module.wireValue}');
        expect(
            find.text('${switch (module) {
              NotificationModule.learning => 'Learning',
              NotificationModule.hobbies => 'Hobbies',
              NotificationModule.social => 'Dating',
            }} notifications'),
            findsOneWidget);
        expect(h.http.calls.single.uri.toString(),
            isNot(contains('trusted-${module.wireValue}-profile')));
        await tester.pumpWidget(const SizedBox.shrink());
        _dispose(h);
      }
    });

    testWidgets('missing trusted profile stays unavailable without a request',
        (tester) async {
      final h = await _setup(module: NotificationModule.hobbies);
      addTearDown(() => _dispose(h));
      final factory = NotificationsRouteFactory(
        sessionController: h.session,
        apiClient: h.api,
        moduleProfileId: (_) => null,
      );
      await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) =>
                factory.build(context, NotificationModule.hobbies)),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Notifications are unavailable for this session.'),
          findsOneWidget);
      expect(h.http.calls, isEmpty);
    });

    testWidgets('profile revision clears rendered notification content',
        (tester) async {
      final h = await _setup(module: NotificationModule.hobbies);
      addTearDown(() => _dispose(h));
      final profiles = ValueNotifier<String>('hobbies-profile-a');
      addTearDown(profiles.dispose);
      final factory = NotificationsRouteFactory(
        sessionController: h.session,
        apiClient: h.api,
        profileChanges: profiles,
        moduleProfileId: (_) => profiles.value,
      );
      await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) =>
                factory.build(context, NotificationModule.hobbies)),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Private title'), findsOneWidget);
      profiles.value = 'hobbies-profile-b';
      await tester.pumpAndSettle();
      expect(find.text('Private title'), findsNothing);
      expect(find.text('Notifications are unavailable for this session.'),
          findsOneWidget);
    });

    testWidgets('logout clears route content immediately', (tester) async {
      final h = await _setup(module: NotificationModule.social);
      addTearDown(() => _dispose(h));
      final factory = NotificationsRouteFactory(
        sessionController: h.session,
        apiClient: h.api,
        moduleProfileId: (_) => 'verified-social-subject',
      );
      await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) =>
                factory.build(context, NotificationModule.social)),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Private title'), findsOneWidget);
      h.source.signals.add(const SessionEvent(SessionEventKind.signedOut));
      await tester.pumpAndSettle();
      expect(find.text('Private title'), findsNothing);
      expect(find.text('Notifications are unavailable for this session.'),
          findsOneWidget);
    });

    testWidgets('account replacement clears the prior account scope',
        (tester) async {
      final h = await _setup();
      addTearDown(() => _dispose(h));
      final factory = NotificationsRouteFactory(
        sessionController: h.session,
        apiClient: h.api,
        moduleProfileId: (_) => 'trusted-learning-profile',
      );
      await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) =>
                factory.build(context, NotificationModule.learning)),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Private title'), findsOneWidget);
      h.source.signals
          .add(const SessionEvent(SessionEventKind.signedIn, subject: 'next'));
      await tester.pumpAndSettle();
      expect(find.text('Private title'), findsNothing);
      expect(find.text('Notifications are unavailable for this session.'),
          findsOneWidget);
    });

    testWidgets('session expiry clears the active module inbox',
        (tester) async {
      final h = await _setup(module: NotificationModule.social);
      addTearDown(() => _dispose(h));
      final factory = NotificationsRouteFactory(
        sessionController: h.session,
        apiClient: h.api,
        moduleProfileId: (_) => 'adult-opted-in-social-subject',
      );
      await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) =>
                factory.build(context, NotificationModule.social)),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Private title'), findsOneWidget);
      h.source.backendCredential = BackendCredential(
        'owner',
        _token,
        emailConfirmed: true,
        expiresAtUtc:
            DateTime.now().toUtc().subtract(const Duration(seconds: 1)),
      );
      h.source.signals.add(const SessionEvent(
        SessionEventKind.refreshed,
        subject: 'owner',
      ));
      await tester.pumpAndSettle();
      expect(find.text('Private title'), findsNothing);
      expect(find.text('Notifications are unavailable for this session.'),
          findsOneWidget);
    });
  });
}
