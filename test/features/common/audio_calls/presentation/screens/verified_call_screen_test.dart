import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/audio_calls/data/livekit_call_media.dart';
import 'package:andril_mobile/features/common/audio_calls/presentation/screens/verified_call_screen.dart';
import '../../../../../shared_core/authentication/foundation_fakes.dart';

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
  ) => handler(options);
}

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(jsonEncode(body))),
      statusCode,
      headers: const <String, List<String>>{
        'content-type': ['application/json; charset=utf-8'],
      },
    );

const own = '11111111-1111-4111-8111-111111111111',
    peer = '22222222-2222-4222-8222-222222222222',
    conversation = '33333333-3333-4333-8333-333333333333',
    call = '44444444-4444-4444-8444-444444444444';
Map<String, Object> snapshot(
  String status, {
  int version = 2,
  bool video = false,
}) => {
  'callId': call,
  'conversationId': conversation,
  'callType': video ? 'video' : 'audio',
  'status': status,
  'version': version,
  'updatedAtUtc': '2026-12-09T08:00:00Z',
};
Map<String, Object> credential() => {
  'endpoint': 'wss://media.example.invalid',
  'room': 'controlled-test-room',
  'identity': own.replaceAll('-', ''),
  'token': 'synthetic-participant-token',
  'expiresAtUtc': DateTime.now()
      .toUtc()
      .add(const Duration(minutes: 5))
      .toIso8601String(),
};

class FakeMedia extends CallMediaConnection {
  CallMediaPhase _phase = CallMediaPhase.idle;
  int connects = 0, closes = 0;
  bool mic = true, cam = false;
  @override
  CallMediaPhase get phase => _phase;
  @override
  bool get microphoneEnabled => mic;
  @override
  bool get cameraEnabled => cam;
  @override
  Widget localVideo() => const Text('Controlled local track');
  @override
  Widget remoteVideo() => const Text('Controlled remote track');
  @override
  Future<void> connect(
    CallMediaCredentials credentials, {
    required bool video,
  }) async {
    connects++;
    cam = video;
    _phase = CallMediaPhase.connected;
    notifyListeners();
  }

  @override
  Future<void> microphone(bool enabled) async {
    mic = enabled;
    notifyListeners();
  }

  @override
  Future<void> camera(bool enabled) async {
    cam = enabled;
    notifyListeners();
  }

  @override
  Future<void> close() async {
    closes++;
    _phase = CallMediaPhase.disconnected;
    notifyListeners();
  }

  void reconnecting() {
    _phase = CallMediaPhase.reconnecting;
    notifyListeners();
  }
}

class Harness {
  Harness(this.session, this.api);
  final SessionController session;
  final AndrilApiClient api;
  final signal = ValueNotifier(true);
  final media = FakeMedia();
  static Future<Harness> create(
    Future<ResponseBody> Function(RequestOptions) handler,
  ) async {
    final session = SessionController(_SessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'social',
      authorized: true,
      setActive: true,
    );
    return Harness(
      session,
      AndrilApiClient(
        AppConfig.fromValues(
          environment: 'testing',
          supabaseUrl: 'https://synthetic.supabase.co',
          publicKey: 'sb_publishable_synthetic',
          apiBaseUrl: 'https://api.example.invalid',
        ),
        session,
        adapter: _TestAdapter(handler),
      ),
    );
  }

  Widget screen({
    bool video = false,
    bool incoming = true,
    bool permissions = true,
    bool Function()? authorized,
  }) => MaterialApp(
    home: VerifiedCallScreen(
      api: api,
      owner: session.backendSession!,
      module: AndrilModuleType.social,
      ownProfileId: own,
      peerProfileId: peer,
      conversationId: conversation,
      video: video,
      changes: signal,
      isAuthorized: authorized ?? () => signal.value,
      callId: incoming ? call : null,
      requestPermissions: (_) async => permissions,
      mediaBuilder: () => media,
    ),
  );
  void dispose() {
    api.close();
    session.dispose();
    signal.dispose();
  }
}

void main() {
  testWidgets(
    'poll disconnects when authorization expires without a notifier event',
    (t) async {
      var allowed = true;
      final h = await Harness.create(
        (o) async => o.uri.path.endsWith('/token')
            ? _jsonResponse(200, credential())
            : _jsonResponse(200, snapshot('accepted', version: 3)),
      );
      await t.pumpWidget(h.screen(authorized: () => allowed));
      await t.pumpAndSettle();
      expect(h.media.connects, 1);
      allowed = false;
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.text('Call access unavailable.'), findsOneWidget);
      expect(h.media.closes, greaterThan(0));
      await t.pumpWidget(const SizedBox.shrink());
      h.dispose();
    },
  );
  testWidgets(
    'End stays visible and stops media during a pending status refresh',
    (t) async {
      t.view.physicalSize = const Size(320, 600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final pending = Completer<ResponseBody>();
      var reads = 0;
      var endPosts = 0;
      final h = await Harness.create((o) async {
        if (o.uri.path.endsWith('/token'))
          return _jsonResponse(200, credential());
        if (o.uri.path.endsWith('/end')) {
          endPosts++;
          return _jsonResponse(200, {
            'callId': call,
            'status': 'ended',
            'version': 4,
          });
        }
        reads++;
        if (reads >= 3) return pending.future;
        return _jsonResponse(
          200,
          snapshot('accepted', version: 3, video: true),
        );
      });
      await t.pumpWidget(h.screen(video: true));
      await t.pumpAndSettle();
      expect(h.media.connects, 1);
      expect(t.getRect(find.text('End call')).bottom, lessThanOrEqualTo(600));
      await t.pump(const Duration(seconds: 3));
      await t.pump();
      expect(reads, 3);
      await t.tap(find.text('End call'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(h.media.closes, greaterThan(0));
      expect(endPosts, 1);
      pending.complete(
        _jsonResponse(200, snapshot('accepted', version: 3, video: true)),
      );
      await t.pumpAndSettle();
      expect(find.text('Call ended'), findsOneWidget);
      expect(find.text('Connected'), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      h.dispose();
    },
  );
  testWidgets(
    'callee may decline without granting microphone or camera permission',
    (t) async {
      var posts = 0;
      final h = await Harness.create((o) async {
        if (o.method == 'POST') {
          posts++;
          return _jsonResponse(200, {
            'callId': call,
            'status': 'rejected',
            'version': 3,
          });
        }
        return _jsonResponse(200, snapshot('ringing', video: true));
      });
      await t.pumpWidget(h.screen(video: true, permissions: false));
      await t.pumpAndSettle();
      expect(find.text('Ringing'), findsOneWidget);
      await t.tap(find.text('Accept'));
      await t.pumpAndSettle();
      expect(posts, 0);
      expect(h.media.connects, 0);
      expect(
        find.text('Microphone and camera permissions are required.'),
        findsOneWidget,
      );
      await t.tap(find.text('Decline'));
      await t.pumpAndSettle();
      expect(posts, 1);
      expect(find.text('Call declined'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      h.dispose();
    },
  );
  test(
    'initiation uses canonical participant request and requires exact 201',
    () async {
      final h = await Harness.create((o) async {
        expect(o.uri.path, '/api/v1/communication/calls');
        expect(jsonDecode(o.data as String), {
          'module': 'social',
          'conversationId': conversation,
          'callId': call,
          'calleeProfileId': peer,
          'callType': 'video',
        });
        return _jsonResponse(201, {
          'callId': call,
          'conversationId': conversation,
          'module': 'social',
          'status': 'ringing',
          'version': 2,
        });
      });
      final r = await h.api.initiateCall(
        h.session.backendSession!,
        module: NotificationModuleWireValue.social,
        conversationId: conversation,
        callId: call,
        calleeProfileId: peer,
        video: true,
        authorizeAccess: () {},
      );
      expect(r['status'], 'ringing');
      h.dispose();
    },
  );
  test(
    'versioned transition sends no identity or provider credentials',
    () async {
      final h = await Harness.create((o) async {
        expect(o.uri.path, '/api/v1/communication/calls/' + call + '/accept');
        expect(jsonDecode(o.data as String), {
          'module': 'social',
          'expectedVersion': 2,
        });
        return _jsonResponse(200, {
          'callId': call,
          'status': 'accepted',
          'version': 3,
        });
      });
      await h.api.transitionCall(
        h.session.backendSession!,
        module: NotificationModuleWireValue.social,
        callId: call,
        action: CallAction.accept,
        expectedVersion: 2,
        authorizeAccess: () {},
      );
      h.dispose();
    },
  );
  test('cross-module initiation dispatches no request', () async {
    var count = 0;
    final h = await Harness.create((_) async {
      count++;
      return _jsonResponse(200, {});
    });
    await expectLater(
      h.api.initiateCall(
        h.session.backendSession!,
        module: NotificationModuleWireValue.learning,
        conversationId: conversation,
        callId: call,
        calleeProfileId: peer,
        video: false,
        authorizeAccess: () {},
      ),
      throwsA(isA<HandoffFailure>()),
    );
    expect(count, 0);
    h.dispose();
  });
  test('foreign conversation and malformed state are rejected', () async {
    final h = await Harness.create(
      (_) async =>
          _jsonResponse(200, {...snapshot('active'), 'conversationId': peer}),
    );
    await expectLater(
      h.api.getCallSession(
        h.session.backendSession!,
        module: NotificationModuleWireValue.social,
        conversationId: conversation,
        callId: call,
        authorizeAccess: () {},
      ),
      throwsA(isA<HandoffFailure>()),
    );
    h.dispose();
  });
  test(
    'credential security binds identity, expiry and secure endpoint and redacts token',
    () {
      final r = credential();
      expect(
        CallMediaCredentials.fromResponse(r, ownProfileId: own).toString(),
        'CallMediaCredentials(redacted)',
      );
      for (final bad in [
        {...r, 'endpoint': 'ws://media.example.invalid'},
        {...r, 'identity': peer},
        {...r, 'expiresAtUtc': '2020-01-01T00:00:00Z'},
      ]) {
        expect(
          () => CallMediaCredentials.fromResponse(bad, ownProfileId: own),
          throwsFormatException,
        );
      }
    },
  );
  testWidgets('permission denial performs zero signaling/provider calls', (
    t,
  ) async {
    var requests = 0;
    final h = await Harness.create((_) async {
      requests++;
      return _jsonResponse(503, {});
    });
    await t.pumpWidget(h.screen(incoming: false, permissions: false));
    await t.pumpAndSettle();
    expect(find.text('Microphone permission is required.'), findsOneWidget);
    expect(requests, 0);
    expect(h.media.connects, 0);
    await t.pumpWidget(const SizedBox.shrink());
    h.dispose();
  });
  testWidgets(
    'provider failure cannot manufacture ringing or connected states',
    (t) async {
      final h = await Harness.create((_) async => _jsonResponse(503, {}));
      await t.pumpWidget(h.screen(incoming: false));
      await t.pumpAndSettle();
      expect(find.text('Connected'), findsNothing);
      expect(find.text('Ringing'), findsNothing);
      expect(h.media.connects, 0);
      await t.pumpWidget(const SizedBox.shrink());
      h.dispose();
    },
  );
  for (final video in [false, true])
    for (final size in [
      const Size(320, 600),
      const Size(390, 844),
      const Size(430, 932),
    ]) {
      testWidgets(
        'real incoming ' +
            (video ? 'video' : 'audio') +
            ' ringing and decline at $size',
        (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          var posts = 0;
          final h = await Harness.create((o) async {
            if (o.method == 'POST') {
              posts++;
              return _jsonResponse(200, {
                'callId': call,
                'status': 'rejected',
                'version': 3,
              });
            }
            return _jsonResponse(200, snapshot('ringing', video: video));
          });
          await t.pumpWidget(h.screen(video: video));
          await t.pumpAndSettle();
          expect(find.text('Ringing'), findsOneWidget);
          expect(h.media.connects, 0);
          await t.tap(find.text('Decline'));
          await t.pumpAndSettle();
          expect(find.text('Call declined'), findsOneWidget);
          expect(posts, 1);
          expect(find.text('Connected'), findsNothing);
          expect(t.takeException(), isNull);
          await t.pumpWidget(const SizedBox.shrink());
          h.dispose();
        },
      );
    }
  testWidgets(
    'accepted signaling connects SDK, renders real adapter tracks and ends with current version',
    (t) async {
      var version = 3;
      var ended = false;
      final h = await Harness.create((o) async {
        if (o.uri.path.endsWith('/token')) {
          version = 4;
          return _jsonResponse(200, credential());
        }
        if (o.uri.path.endsWith('/end')) {
          expect(jsonDecode(o.data as String), {
            'module': 'social',
            'expectedVersion': 4,
          });
          ended = true;
          return _jsonResponse(200, {
            'callId': call,
            'status': 'ended',
            'version': 5,
          });
        }
        return _jsonResponse(
          200,
          snapshot(
            ended
                ? 'ended'
                : version == 3
                ? 'accepted'
                : 'connecting',
            version: version,
            video: true,
          ),
        );
      });
      await t.pumpWidget(h.screen(video: true));
      await t.pumpAndSettle();
      expect(h.media.connects, 1);
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Controlled remote track'), findsOneWidget);
      await t.ensureVisible(find.byTooltip('Mute microphone'));
      await t.tap(find.byTooltip('Mute microphone'));
      await t.pumpAndSettle();
      expect(h.media.mic, isFalse);
      h.media.reconnecting();
      await t.pumpAndSettle();
      expect(h.media.connects, 2);
      await t.ensureVisible(find.text('End call'));
      await t.tap(find.text('End call'));
      await t.pumpAndSettle();
      expect(ended, isTrue);
      expect(find.text('Call ended'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      h.dispose();
    },
  );
  testWidgets('revocation disconnects media and rejects a late token', (
    t,
  ) async {
    final pending = Completer<ResponseBody>();
    final h = await Harness.create((o) async {
      if (o.uri.path.endsWith('/token')) return pending.future;
      return _jsonResponse(200, snapshot('accepted', version: 3));
    });
    await t.pumpWidget(h.screen());
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    h.signal.value = false;
    await t.pump();
    pending.complete(_jsonResponse(200, credential()));
    await t.pumpAndSettle();
    expect(find.text('Call access unavailable.'), findsOneWidget);
    expect(h.media.connects, 0);
    expect(h.media.closes, greaterThan(0));
    await t.pumpWidget(const SizedBox.shrink());
    h.dispose();
  });
}
