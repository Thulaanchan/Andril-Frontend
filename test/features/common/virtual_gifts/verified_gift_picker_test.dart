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
import 'package:andril_mobile/features/common/virtual_gifts/presentation/screens/verified_gift_picker.dart';
import '../../../shared_core/authentication/foundation_fakes.dart';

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

const peer = '22222222-2222-4222-8222-222222222222';
const request = '33333333-3333-4333-8333-333333333333';
Map<String, Object> gift(String id, {int cost = 10}) => {
  'giftId': id,
  'name': 'Server gift',
  'description': 'Description',
  'coinCost': cost,
  'category': 'Social',
  'iconKey': 'icon_key',
  'isActive': true,
};

class Harness {
  Harness(this.session, this.api);
  final SessionController session;
  final AndrilApiClient api;
  final signal = ValueNotifier(true);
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

  Widget screen({VoidCallback? buy}) => MaterialApp(
    home: Scaffold(
      body: VerifiedGiftPicker(
        api: api,
        owner: session.backendSession!,
        module: AndrilModuleConfig.social,
        recipientProfile: peer,
        changes: signal,
        isAuthorized: () => signal.value,
        onBuyCoins: buy ?? () {},
      ),
    ),
  );
  void dispose() {
    api.close();
    session.dispose();
    signal.dispose();
  }
}

ResponseBody _problemResponse(
  Object body, {
  String media = 'application/problem+json',
}) => ResponseBody.fromString(
  jsonEncode(body),
  409,
  headers: {
    'content-type': [media],
  },
);
void main() {
  Map<String, Object?> historyRow() => {
    'id': request,
    'module': 'social',
    'kind': 'Gift',
    'coins': 17,
    'sent': true,
    'recipientProfile': peer,
    'at': '2026-12-09T08:00:00Z',
    'deliveryState': 'delivered',
  };
  for (final mismatch in [
    'module',
    'kind',
    'coins',
    'sent',
    'recipientProfile',
    'deliveryState',
    'duplicate',
  ]) {
    test(
      'confirmed gift status rejects mismatched history $mismatch',
      () async {
        final row = historyRow();
        if (mismatch != 'duplicate') row[mismatch] = 'wrong';
        final h = await Harness.create(
          (_) async =>
              _jsonResponse(200, mismatch == 'duplicate' ? [row, row] : [row]),
        );
        await expectLater(
          h.api.readSentGiftDeliveryState(
            h.session.backendSession!,
            module: NotificationModuleWireValue.social,
            transactionId: request,
            recipientProfile: peer,
            coins: 17,
            authorizeAccess: () {},
          ),
          throwsA(isA<HandoffFailure>()),
        );
        h.dispose();
      },
    );
  }
  test('gift status is read-only, bounded and current-module scoped', () async {
    var calls = 0;
    final h = await Harness.create((o) async {
      calls++;
      expect(o.method, 'GET');
      expect(o.uri.path, '/api/v1/economy/modules/social/transactions');
      expect(o.uri.queryParameters, {'limit': '100', 'offset': '0'});
      return _jsonResponse(200, [historyRow()]);
    });
    expect(
      await h.api.readSentGiftDeliveryState(
        h.session.backendSession!,
        module: NotificationModuleWireValue.social,
        transactionId: request,
        recipientProfile: peer,
        coins: 17,
        authorizeAccess: () {},
      ),
      'delivered',
    );
    await expectLater(
      h.api.readSentGiftDeliveryState(
        h.session.backendSession!,
        module: NotificationModuleWireValue.learning,
        transactionId: request,
        recipientProfile: peer,
        coins: 17,
        authorizeAccess: () {},
      ),
      throwsA(isA<HandoffFailure>()),
    );
    expect(calls, 1);
    h.dispose();
  });
  test('absent recent gift does not invent a delivery result', () async {
    final h = await Harness.create((_) async => _jsonResponse(200, []));
    expect(
      await h.api.readSentGiftDeliveryState(
        h.session.backendSession!,
        module: NotificationModuleWireValue.social,
        transactionId: request,
        recipientProfile: peer,
        coins: 17,
        authorizeAccess: () {},
      ),
      isNull,
    );
    h.dispose();
  });
  testWidgets(
    'confirmed gift refresh displays server delivery without another debit',
    (t) async {
      var posts = 0;
      var reads = 0;
      final id = AndrilModuleConfig.social.giftCatalog.first.id;
      final pendingRead = Completer<ResponseBody>();
      final h = await Harness.create((o) async {
        if (o.method == 'POST') {
          posts++;
          return _jsonResponse(200, {
            'id': request,
            'module': 'social',
            'kind': 'Gift',
            'coins': 17,
            'acceptedAt': '2026-12-09T08:00:00Z',
            'deliveryState': 'pending',
          });
        }
        if (o.uri.path.endsWith('/transactions')) {
          reads++;
          return reads == 1
              ? _jsonResponse(200, [historyRow()])
              : pendingRead.future;
        }
        return _jsonResponse(
          200,
          o.uri.path.endsWith('/catalog')
              ? [gift(id, cost: 17)]
              : {'coins': 100},
        );
      });
      await t.pumpWidget(h.screen());
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('gift_tile_0')));
      await t.pumpAndSettle();
      await t.tap(find.text('Send gift'));
      await t.pumpAndSettle();
      await t.tap(find.text('Refresh delivery status'));
      await t.pumpAndSettle();
      expect(find.textContaining('Gift delivered.'), findsOneWidget);
      expect(posts, 1);
      await t.tap(find.text('Refresh delivery status'));
      await t.pump();
      h.signal.value = false;
      pendingRead.complete(_jsonResponse(200, [historyRow()]));
      await t.pumpAndSettle();
      expect(
        find.text('Gifts are unavailable for this conversation.'),
        findsOneWidget,
      );
      expect(find.textContaining('Gift delivered.'), findsNothing);
      expect(posts, 1);
      await t.pumpWidget(const SizedBox.shrink());
      h.dispose();
    },
  );
  for (final invalidState in [
    'retryablefailure',
    'reconciliationrequired',
    'unknown',
  ]) {
    test('rejects unsupported gift delivery state $invalidState', () async {
      final h = await Harness.create(
        (_) async => _jsonResponse(200, {
          'id': request,
          'module': 'social',
          'kind': 'Gift',
          'coins': 17,
          'acceptedAt': '2026-12-09T08:00:00Z',
          'deliveryState': invalidState,
        }),
      );
      await expectLater(
        h.api.sendVirtualGift(
          h.session.backendSession!,
          module: NotificationModuleWireValue.social,
          recipientProfile: peer,
          product: 'SOC-G01',
          requestKey: request,
          authorizeAccess: () {},
        ),
        throwsA(
          isA<HandoffFailure>().having(
            (e) => e.issue,
            'issue',
            HandoffIssue.invalidResponse,
          ),
        ),
      );
      h.dispose();
    });
  }
  for (final state in [
    'pending',
    'delivering',
    'delivered',
    'retryable_failure',
    'reconciliation_required',
  ]) {
    testWidgets('SYNTHETIC canonical receipt delivery state $state', (t) async {
      final id = AndrilModuleConfig.social.giftCatalog.first.id;
      final h = await Harness.create(
        (o) async => _jsonResponse(
          200,
          o.method == 'POST'
              ? {
                  'id': request,
                  'module': 'social',
                  'kind': 'Gift',
                  'coins': 10,
                  'acceptedAt': '2026-12-09T08:00:00Z',
                  'deliveryState': state,
                }
              : o.uri.path.endsWith('/catalog')
              ? [gift(id)]
              : {'coins': 100},
        ),
      );
      await t.pumpWidget(h.screen());
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('gift_tile_0')));
      await t.pumpAndSettle();
      await t.tap(find.text('Send gift'));
      await t.pumpAndSettle();
      final expected = {
        'pending': 'Delivery is pending.',
        'delivering': 'Delivery is in progress.',
        'delivered': 'Gift delivered.',
        'retryable_failure':
            'Delivery failed and may be retried by the service.',
        'reconciliation_required': 'Delivery status requires reconciliation.',
      };
      expect(find.textContaining(expected[state]!), findsOneWidget);
      expect(find.textContaining('Transaction $request'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      h.dispose();
    });
  }

  test(
    'only the exact Phase04 insufficient-balance ProblemDetails is classified',
    () async {
      var requests = 0;
      final h = await Harness.create((_) async {
        requests++;
        return _problemResponse({
          'status': 409,
          'title': 'Insufficient coin balance',
        });
      });
      await expectLater(
        h.api.sendVirtualGift(
          h.session.backendSession!,
          module: NotificationModuleWireValue.social,
          recipientProfile: peer,
          product: 'gift_coffee',
          requestKey: request,
          authorizeAccess: () {},
        ),
        throwsA(isA<InsufficientGiftBalanceFailure>()),
      );
      expect(requests, 1);
      h.dispose();
    },
  );
  for (final variant in [0, 1, 2])
    test('other 409 shape remains ambiguous: ' + variant.toString(), () async {
      final h = await Harness.create(
        (_) async => _problemResponse(
          {
            'status': variant == 1 ? '409' : 409,
            'title': variant == 2
                ? 'Financial request unavailable or denied'
                : 'Insufficient coin balance',
          },
          media: variant == 0 ? 'application/json' : 'application/problem+json',
        ),
      );
      await expectLater(
        h.api.sendVirtualGift(
          h.session.backendSession!,
          module: NotificationModuleWireValue.social,
          recipientProfile: peer,
          product: 'gift_coffee',
          requestKey: request,
          authorizeAccess: () {},
        ),
        throwsA(
          isA<HandoffFailure>().having(
            (e) => e is InsufficientGiftBalanceFailure,
            'insufficient subtype',
            false,
          ),
        ),
      );
      h.dispose();
    });
  testWidgets(
    'authorized empty catalogue is distinct from an unmapped catalogue',
    (t) async {
      final h = await Harness.create(
        (o) async => _jsonResponse(
          200,
          o.uri.path.endsWith('/catalog') ? [] : {'coins': 19},
        ),
      );
      await t.pumpWidget(h.screen());
      await t.pumpAndSettle();
      expect(find.text('No gifts available right now.'), findsOneWidget);
      expect(find.text('Balance: 19 coins'), findsOneWidget);
      expect(
        find.text('Gift catalogue is unavailable for this module.'),
        findsNothing,
      );
      await t.pumpWidget(const SizedBox.shrink());
      h.dispose();
    },
  );
  testWidgets(
    'server insufficient balance reloads authoritative wallet and never deducts locally',
    (t) async {
      var posts = 0, wallets = 0;
      final id = AndrilModuleConfig.social.giftCatalog.first.id;
      final h = await Harness.create((o) async {
        if (o.method == 'POST') {
          posts++;
          return _problemResponse({
            'status': 409,
            'title': 'Insufficient coin balance',
          });
        }
        if (o.uri.path.endsWith('/catalog'))
          return _jsonResponse(200, [gift(id)]);
        wallets++;
        return _jsonResponse(200, {'coins': wallets == 1 ? 100 : 3});
      });
      await t.pumpWidget(h.screen());
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('gift_tile_0')));
      await t.pumpAndSettle();
      await t.tap(find.text('Send gift'));
      await t.pumpAndSettle();
      expect(posts, 1);
      expect(wallets, 2);
      expect(find.text('3'), findsOneWidget);
      expect(
        find.text(
          'Insufficient coin balance. Buy Coins or choose another gift.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Gift confirmed:'), findsNothing);
      expect(find.textContaining('Gift result is not confirmed'), findsNothing);
      await t.tap(find.byKey(const Key('gift_tile_0')));
      await t.pumpAndSettle();
      expect(posts, 1);
      await t.pumpWidget(const SizedBox.shrink());
      h.dispose();
    },
  );

  test(
    'real settlement serializes only recipient, product and stable request key',
    () async {
      var calls = 0;
      final h = await Harness.create((o) async {
        calls++;
        expect(o.method, 'POST');
        expect(o.uri.path, '/api/v1/economy/modules/social/gifts');
        expect(jsonDecode(o.data as String), {
          'recipientProfile': peer,
          'product': 'gift_coffee',
          'requestKey': request,
        });
        return _jsonResponse(200, {
          'id': request,
          'module': 'social',
          'kind': 'Gift',
          'coins': 25,
          'acceptedAt': '2026-12-09T08:00:00Z',
          'deliveryState': 'pending',
        });
      });
      final result = await h.api.sendVirtualGift(
        h.session.backendSession!,
        module: NotificationModuleWireValue.social,
        recipientProfile: peer,
        product: 'gift_coffee',
        requestKey: request,
        authorizeAccess: () {},
      );
      expect(result['coins'], 25);
      expect(calls, 1);
      h.dispose();
    },
  );
  test('cross-module send makes no request', () async {
    var calls = 0;
    final h = await Harness.create((_) async {
      calls++;
      return _jsonResponse(200, {});
    });
    await expectLater(
      h.api.sendVirtualGift(
        h.session.backendSession!,
        module: NotificationModuleWireValue.learning,
        recipientProfile: peer,
        product: 'gift_coffee',
        requestKey: request,
        authorizeAccess: () {},
      ),
      throwsA(isA<HandoffFailure>()),
    );
    expect(calls, 0);
    h.dispose();
  });
  test('catalogue rejects duplicate IDs and malformed prices', () async {
    final h = await Harness.create(
      (_) async =>
          _jsonResponse(200, [gift('gift_coffee'), gift('gift_coffee')]),
    );
    await expectLater(
      h.api.getVirtualGiftCatalog(
        h.session.backendSession!,
        module: NotificationModuleWireValue.social,
        authorizeAccess: () {},
      ),
      throwsA(isA<HandoffFailure>()),
    );
    h.dispose();
  });
  for (final size in [
    const Size(320, 600),
    const Size(390, 844),
    const Size(430, 932),
  ]) {
    testWidgets(
      'unmapped real catalogue preserves artwork and fails closed at $size',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        var posts = 0;
        var buys = 0;
        final h = await Harness.create((o) async {
          if (o.method == 'POST') posts++;
          return _jsonResponse(
            200,
            o.uri.path.endsWith('/catalog')
                ? [gift('gift_coffee')]
                : {'coins': 73},
          );
        });
        await t.pumpWidget(h.screen(buy: () => buys++));
        await t.pumpAndSettle();
        expect(find.text('Balance: 73 coins'), findsOneWidget);
        expect(
          find.text('Gift catalogue is unavailable for this module.'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('gift_picker_sheet')), findsNothing);
        await t.tap(find.text('Buy Coins'));
        expect(buys, 1);
        expect(posts, 0);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox.shrink());
        h.dispose();
      },
    );
  }
  testWidgets('scope revocation suppresses pending wallet data', (t) async {
    final pending = Completer<ResponseBody>();
    final h = await Harness.create((_) => pending.future);
    await t.pumpWidget(h.screen());
    await t.pump();
    h.signal.value = false;
    await t.pump();
    pending.complete(_jsonResponse(200, [gift('gift_coffee')]));
    await t.pumpAndSettle();
    expect(
      find.text('Gifts are unavailable for this conversation.'),
      findsOneWidget,
    );
    expect(find.textContaining('Balance:'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
    h.dispose();
  });
  testWidgets(
    'approved ID uses authoritative price, prevents duplicate confirm and reloads wallet',
    (t) async {
      final id = AndrilModuleConfig.social.giftCatalog.first.id;
      final pending = Completer<ResponseBody>();
      var posts = 0;
      var wallets = 0;
      final h = await Harness.create((o) async {
        if (o.method == 'POST') {
          posts++;
          return pending.future;
        }
        if (o.uri.path.endsWith('/catalog'))
          return _jsonResponse(200, [gift(id, cost: 17)]);
        wallets++;
        return _jsonResponse(200, {'coins': wallets == 1 ? 100 : 83});
      });
      await t.pumpWidget(h.screen());
      await t.pumpAndSettle();
      expect(find.text('100'), findsOneWidget);
      await t.tap(find.byKey(const Key('gift_tile_0')));
      await t.pumpAndSettle();
      expect(find.text('17 coins'), findsOneWidget);
      await t.tap(find.text('Send gift'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(posts, 1);
      expect(find.byKey(const Key('gift_tile_0')), findsNothing);
      pending.complete(
        _jsonResponse(200, {
          'id': request,
          'module': 'social',
          'kind': 'Gift',
          'coins': 17,
          'acceptedAt': '2026-12-09T08:00:00Z',
          'deliveryState': 'pending',
        }),
      );
      await t.pumpAndSettle();
      expect(wallets, 2);
      expect(find.text('83'), findsOneWidget);
      expect(
        find.text('Gift transaction confirmed: 17 coins. Delivery is pending.'),
        findsOneWidget,
      );
      await t.pumpWidget(const SizedBox.shrink());
      h.dispose();
    },
  );
  testWidgets('ambiguous settlement never retries or deducts local balance', (
    t,
  ) async {
    var posts = 0;
    final id = AndrilModuleConfig.social.giftCatalog.first.id;
    final h = await Harness.create((o) async {
      if (o.method == 'POST') {
        posts++;
        return _jsonResponse(503, {});
      }
      return _jsonResponse(
        200,
        o.uri.path.endsWith('/catalog') ? [gift(id)] : {'coins': 100},
      );
    });
    await t.pumpWidget(h.screen());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('gift_tile_0')));
    await t.pumpAndSettle();
    await t.tap(find.text('Send gift'));
    await t.pumpAndSettle();
    expect(posts, 1);
    expect(
      find.text(
        'Gift result is not confirmed. Check wallet history before another gift.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('gift_tile_0')), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(h.screen());
    await t.pumpAndSettle();
    expect(find.byKey(const Key('gift_tile_0')), findsNothing);
    expect(posts, 1);
    await t.pumpWidget(const SizedBox.shrink());
    h.dispose();
  });
}
