import 'dart:async';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notifications_route_factory.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

import 'package:andril_mobile/features/common/notifications/presentation/screens/notification_preferences_screen.dart';
import 'package:andril_mobile/features/common/notifications/data/repositories/notifications_http_repository.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification_request_context.dart';

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'chat-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'chat-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _TestAdapter implements HttpClientAdapter {
  _TestAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(jsonEncode(body))),
      statusCode,
      headers: const <String, List<String>>{
        'content-type': ['application/json; charset=utf-8'],
      },
    );

void main() {
  testWidgets(
      'module inbox opens preferences through its production route binding',
      (tester) async {
    final session = SessionController(_SessionSource());
    await session.start();
    session.setModuleAdmission(
        owner: session.backendSession!,
        module: 'social',
        authorized: true,
        setActive: true);
    final api = _api(
        session,
        (o) async => _jsonResponse(
            200,
            o.uri.path.endsWith('/preferences')
                ? {
                    'inAppEnabled': true,
                    'pushEnabled': false,
                    'emailEnabled': true
                  }
                : []));
    final factory = NotificationsRouteFactory(
        sessionController: session,
        apiClient: api,
        moduleProfileId: (_) => '11111111-1111-4111-8111-111111111111');
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) =>
                factory.build(context, NotificationModule.social))));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notification preferences'));
    await tester.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNWidgets(3));
    await tester.pumpWidget(const SizedBox.shrink());
    api.close();
    session.dispose();
  });

  testWidgets('denied preferences fail closed without controls or writes',
      (tester) async {
    final source = SessionController(_SessionSource());
    await source.start();
    source.setModuleAdmission(
        owner: source.backendSession!,
        module: 'social',
        authorized: true,
        setActive: true);
    var writes = 0;
    final api = _api(source, (o) async {
      if (o.method != 'GET') writes++;
      return _jsonResponse(403, {});
    });
    await tester.pumpWidget(_screen(source, api));
    await tester.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.text('Save preferences'), findsNothing);
    expect(
        find.text('Notification preferences are unavailable for this session.'),
        findsOneWidget);
    expect(writes, 0);
    await tester.pumpWidget(const SizedBox.shrink());
    api.close();
    source.dispose();
  });
  for (final size in [
    const Size(320, 600),
    const Size(390, 844),
    const Size(430, 932)
  ]) {
    testWidgets('preferences load, save once and reconcile at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final source = SessionController(_SessionSource());
      await source.start();
      source.setModuleAdmission(
          owner: source.backendSession!,
          module: 'social',
          authorized: true,
          setActive: true);
      final pending = Completer<ResponseBody>();
      var gets = 0, puts = 0;
      final api = _api(source, (o) async {
        expect(o.uri.path, '/api/v1/notifications/social/preferences');
        if (o.method == 'PUT') {
          puts++;
          expect(jsonDecode(o.data as String), {
            'inAppEnabled': false,
            'pushEnabled': false,
            'emailEnabled': true
          });
          return pending.future;
        }
        gets++;
        return _jsonResponse(200,
            {'inAppEnabled': true, 'pushEnabled': false, 'emailEnabled': true});
      });
      await tester.pumpWidget(_screen(source, api));
      await tester.pumpAndSettle();
      expect(gets, 1);
      await tester.tap(find.text('In-app notifications'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save preferences'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(puts, 1);
      expect(find.text('Save preferences'), findsNothing);
      pending.complete(ResponseBody.fromString('', 204));
      await tester.pumpAndSettle();
      expect(gets, 2);
      expect(
          tester
              .widget<SwitchListTile>(find.byType(SwitchListTile).first)
              .value,
          isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      api.close();
      source.dispose();
    });
  }
  testWidgets('revoked scope hides preferences and suppresses late response',
      (tester) async {
    final source = SessionController(_SessionSource());
    await source.start();
    source.setModuleAdmission(
        owner: source.backendSession!,
        module: 'social',
        authorized: true,
        setActive: true);
    final pending = Completer<ResponseBody>();
    final signal = ValueNotifier(true);
    final api = _api(source, (_) => pending.future);
    await tester.pumpWidget(_screen(source, api, signal: signal));
    await tester.pump();
    signal.value = false;
    await tester.pump();
    pending.complete(_jsonResponse(200,
        {'inAppEnabled': true, 'pushEnabled': true, 'emailEnabled': true}));
    await tester.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNothing);
    expect(
        find.text('Notification preferences are unavailable for this session.'),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    api.close();
    source.dispose();
    signal.dispose();
  });
  testWidgets('failed write offers reload and never claims local success',
      (tester) async {
    final source = SessionController(_SessionSource());
    await source.start();
    source.setModuleAdmission(
        owner: source.backendSession!,
        module: 'social',
        authorized: true,
        setActive: true);
    var puts = 0;
    final api = _api(source, (o) async {
      if (o.method == 'PUT') {
        puts++;
        return _jsonResponse(503, {});
      }
      return _jsonResponse(200,
          {'inAppEnabled': true, 'pushEnabled': false, 'emailEnabled': true});
    });
    await tester.pumpWidget(_screen(source, api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save preferences'));
    await tester.pumpAndSettle();
    expect(puts, 1);
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.text('Reload preferences'), findsOneWidget);
    await tester.tap(find.text('Reload preferences'));
    await tester.pumpAndSettle();
    expect(puts, 1);
    expect(find.byType(SwitchListTile), findsNWidgets(3));
    await tester.pumpWidget(const SizedBox.shrink());
    api.close();
    source.dispose();
  });
}

AndrilApiClient _api(SessionController session,
        Future<ResponseBody> Function(RequestOptions) handler) =>
    AndrilApiClient(
        AppConfig.fromValues(
            environment: 'testing',
            supabaseUrl: 'https://synthetic.supabase.co',
            publicKey: 'sb_publishable_synthetic',
            apiBaseUrl: 'https://api.example.invalid'),
        session,
        adapter: _TestAdapter(handler));
Widget _screen(SessionController session, AndrilApiClient api,
        {ValueNotifier<bool>? signal}) =>
    MaterialApp(
        home: NotificationPreferencesScreen(
            session: session,
            repository: NotificationsHttpRepository(
                sessionController: session, apiClient: api),
            requestContext: NotificationRequestContext(
                session: session.backendSession!,
                module: NotificationModule.social,
                moduleProfileId: '11111111-1111-4111-8111-111111111111'),
            isScopeCurrent: () => signal?.value ?? true,
            scopeChanges: signal));
