import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/data/repositories/development_contract_chat_repository.dart';
import 'package:andril_mobile/features/common/chat/data/repositories/http_development_chat_transport.dart';
import 'package:andril_mobile/features/common/chat/domain/contracts/chat_contract.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/notifications/data/repositories/notifications_http_repository.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification_repository.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification_request_context.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/authentication/foundation_fakes.dart';

const _conv = '11111111-1111-4111-8111-111111111111';
const _group = '22222222-2222-4222-8222-222222222222';
const _msg = '33333333-3333-4333-8333-333333333333';
const _reg = '44444444-4444-4444-8444-444444444444';

class _CommSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _CommSessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'comm-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'comm-subject',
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

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: const {
        'content-type': ['application/json']
      },
    );

ResponseBody _noContent() => ResponseBody.fromString('', 204);

void main() {
  late SessionController session;
  late AndrilApiClient api;
  late Future<ResponseBody> Function(RequestOptions) handler;
  late bool allowed;

  setUp(() async {
    allowed = true;
    session = SessionController(_CommSessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'hobbies',
      authorized: true,
      setActive: true,
    );
    api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _TestAdapter((options) => handler(options)),
    );
  });

  tearDown(() {
    api.close();
    session.dispose();
  });

  test('discovers valid ringing calls for the active module', () async {
    var requestedUri = Uri();
    handler = (options) async {
      requestedUri = options.uri;
      return _json(200, {
        'items': [
          {
            'callId': _msg,
            'conversationId': _conv,
            'module': 'hobbies',
            'callType': 'video',
            'status': 'ringing',
            'version': 2,
            'updatedAtUtc': '2026-12-10T00:00:00Z',
          }
        ],
        'nextCursor': 'next',
      });
    };
    final calls = await api.listIncomingCalls(session.backendSession!,
        module: NotificationModuleWireValue.hobbies,
        limit: 10,
        cursor: 'cursor',
        authorizeAccess: () {});
    expect(requestedUri.path, '/api/v1/communication/calls/incoming');
    expect(requestedUri.queryParameters, {
      'module': 'hobbies',
      'limit': '10',
      'cursor': 'cursor',
    });
    expect(calls.single['callId'], _msg);
  });

  test('accepts stream credentials issued by the backend', () async {
    handler = (options) async {
      expect(options.uri.path,
          '/api/v1/communication/streams/$_msg/join');
      return _json(200, {
        'rtcEndpoint': 'wss://rtc.example.invalid',
        'roomName': 'room-1',
        'identity': 'participant-1',
        'token': 'backend-issued-token',
        'expiresAtUtc': DateTime.now()
            .toUtc()
            .add(const Duration(minutes: 10))
            .toIso8601String(),
        'role': 'viewer',
      });
    };
    final credential = await api.joinLiveStream(session.backendSession!,
        module: NotificationModuleWireValue.hobbies,
        conversationId: _conv,
        streamId: _msg,
        authorizeAccess: () {});
    expect(credential['role'], 'viewer');
  });

  group('NotificationsHttpRepository devices & preferences', () {
    test('registers/revokes device token and gets/sets channel preferences',
        () async {
      handler = (options) async {
        if (options.method == 'POST' &&
            options.uri.path == '/api/v1/notifications/hobbies/devices') {
          return _json(200, {
            'deviceRegistrationId': _reg,
            'active': true,
          });
        }
        if (options.method == 'DELETE' &&
            options.uri.path == '/api/v1/notifications/hobbies/devices/$_reg') {
          return _noContent();
        }
        if (options.method == 'GET' &&
            options.uri.path == '/api/v1/notifications/hobbies/preferences') {
          return _json(200, {
            'inAppEnabled': true,
            'pushEnabled': false,
            'emailEnabled': true,
          });
        }
        if (options.method == 'PUT' &&
            options.uri.path == '/api/v1/notifications/hobbies/preferences') {
          return _noContent();
        }
        return _json(500, {'error': 'unexpected'});
      };

      final repo = NotificationsHttpRepository(
        sessionController: session,
        apiClient: api,
      );
      final ctx = NotificationRequestContext(
        session: session.backendSession!,
        module: NotificationModule.hobbies,
        moduleProfileId: _group,
      );

      final regId = await repo.registerDeviceToken(
        context: ctx,
        deviceRegistrationId: _reg,
        providerToken: 'fcm-token-123',
        authorizeAccess: () {},
      );
      expect(regId, _reg);

      final prefs = await repo.getChannelPreferences(
        context: ctx,
        authorizeAccess: () {},
      );
      expect(prefs.inAppEnabled, isTrue);
      expect(prefs.pushEnabled, isFalse);
      expect(prefs.emailEnabled, isTrue);

      await repo.setChannelPreferences(
        context: ctx,
        preferences: const NotificationChannelPreferences(
          inAppEnabled: true,
          pushEnabled: true,
          emailEnabled: false,
        ),
        authorizeAccess: () {},
      );

      await repo.revokeDeviceToken(
        context: ctx,
        registrationId: _reg,
        authorizeAccess: () {},
      );
    });

    test('denies cross-module notification device registration', () async {
      handler = (_) async => _json(200, {});
      final repo = NotificationsHttpRepository(
        sessionController: session,
        apiClient: api,
      );
      final wrongModule = NotificationRequestContext(
        session: session.backendSession!,
        module: NotificationModule.social,
        moduleProfileId: _group,
      );

      expect(
        () => repo.registerDeviceToken(
          context: wrongModule,
          deviceRegistrationId: _reg,
          providerToken: 'token',
          authorizeAccess: () {},
        ),
        throwsA(isA<NotificationRepositoryFailure>().having(
          (f) => f.kind,
          'kind',
          NotificationFailureKind.denied,
        )),
      );
    });
  });

  group('HttpDevelopmentChatTransport & DevelopmentContractChatRepository', () {
    test('opens group chat, reads history, sends text with null moodTone, and records receipt',
        () async {
      final seenPayloads = <Object?>[];
      handler = (options) async {
        if (options.method == 'POST' &&
            options.uri.path == '/api/v1/communication/chat/conversations/group') {
          return _json(200, {
            'conversationId': _conv,
            'groupId': _group,
            'module': 'hobbies',
          });
        }
        if (options.method == 'GET' &&
            options.uri.path ==
                '/api/v1/communication/chat/conversations/$_conv/messages') {
          return _json(200, [
            {
              'messageId': _msg,
              'conversationId': _conv,
              'senderProfileId': _group,
              'text': 'Hello group',
              'createdAtUtc': '2026-12-06T12:00:00Z',
            }
          ]);
        }
        if (options.method == 'POST' &&
            options.uri.path ==
                '/api/v1/communication/chat/conversations/$_conv/messages') {
          final body = jsonDecode(options.data as String);
          seenPayloads.add(body);
          return _json(201, {
            'messageId': _msg,
            'conversationId': _conv,
            'module': 'hobbies',
            'text': 'Hello group',
            'createdAtUtc': '2026-12-06T12:01:00Z',
          });
        }
        if (options.method == 'POST' &&
            options.uri.path ==
                '/api/v1/communication/chat/conversations/$_conv/messages/$_msg/receipts') {
          return _noContent();
        }
        return _json(500, {'error': 'unexpected'});
      };

      final transport = HttpDevelopmentChatTransport(
        api: api,
        session: session,
        groupId: _group,
        authorizeAccess: () {
          if (!allowed) throw const HandoffFailure(HandoffIssue.forbidden);
        },
      );
      final repo = DevelopmentContractChatRepository(
        scope: ChatRequestScope(
          conversationId: _conv,
          module: AndrilModuleType.hobbies,
          profileId: _group,
          subject: 'comm-subject',
        ),
        transport: transport,
        isCurrent: () => allowed,
      );

      final opened = await repo.open();
      expect(opened.isSuccess, isTrue);

      final history = await repo.history(pageSize: 20);
      expect(history.isSuccess, isTrue);
      expect(history.value!.items.single.text, 'Hello group');

      final sent = await repo.submit(
        ChatSubmission(requestId: _msg, text: 'Hello group'),
      );
      expect(sent.isSuccess, isTrue);
      expect((seenPayloads.single as Map)['moodTone'], isNull);

      final ack = await repo.acknowledgeReconciled(_msg);
      expect(ack.isSuccess, isTrue);
      expect(ack.value, _msg);

      repo.dispose();
    });

    test('suppresses in-flight chat read when scope is lost', () async {
      final pending = Completer<ResponseBody>();
      handler = (_) => pending.future;
      final transport = HttpDevelopmentChatTransport(
        api: api,
        session: session,
        authorizeAccess: () {
          if (!allowed) throw const HandoffFailure(HandoffIssue.forbidden);
        },
      );
      final inFlightRepo = DevelopmentContractChatRepository(
        scope: ChatRequestScope(
          conversationId: _conv,
          module: AndrilModuleType.hobbies,
          profileId: _group,
          subject: 'comm-subject',
        ),
        transport: transport,
        isCurrent: () => allowed,
      );

      final inFlight = inFlightRepo.history(pageSize: 10);
      allowed = false;
      pending.complete(_json(200, []));
      final result = await inFlight;
      expect(result.isSuccess, isFalse);
      expect(result.issue, ChatIssue.stale);
      inFlightRepo.dispose();
    });
  });
}
