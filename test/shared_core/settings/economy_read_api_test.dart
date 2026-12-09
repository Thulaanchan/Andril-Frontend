import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/account/account_handoff_controller.dart';
import 'package:andril_mobile/shared_core/settings/navigation/settings_navigation.dart';
import 'package:andril_mobile/shared_core/settings/screens/coin_wallet_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/premium_membership_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../authentication/foundation_fakes.dart';

class _EconomySessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _EconomySessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'economy-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'economy-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _EconomyAdapter implements HttpClientAdapter {
  _EconomyAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object payload) => ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: const {
        'content-type': ['application/json'],
      },
    );

void main() {
  test('AndrilApiClient reads wallet, wallet history, and premium coverage', () async {
    final paths = <String>[];
    final config = AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://andril.invalid:8443/',
    );
    final session = SessionController(_EconomySessionSource());
    await session.start();

    final api = AndrilApiClient(
      config,
      session,
      adapter: _EconomyAdapter((options) {
        paths.add('${options.method} ${options.uri.path}');
        if (options.uri.path == '/api/v1/economy/wallet') {
          return _json({'coins': 275});
        }
        if (options.uri.path == '/api/v1/economy/wallet/history') {
          return _json([
            {'transactionId': 'tx-1', 'amount': 50, 'balanceAfter': 275},
          ]);
        }
        if (options.uri.path == '/api/v1/economy/premium') {
          return _json([
            {'coverage': 'Plus Monthly', 'revoked': false},
          ]);
        }
        return ResponseBody.fromString('', 404);
      }),
    );

    final wallet = await api.getEconomyWallet(session.backendSession!);
    final history = await api.getEconomyWalletHistory(session.backendSession!);
    final premium = await api.getEconomyPremiumCoverage(session.backendSession!);

    expect(wallet['coins'], 275);
    expect(history, hasLength(1));
    expect(premium.single['coverage'], 'Plus Monthly');
    expect(paths, [
      'GET /api/v1/economy/wallet',
      'GET /api/v1/economy/wallet/history',
      'GET /api/v1/economy/premium',
    ]);

    session.dispose();
  });

  testWidgets('CoinWalletScreen and PremiumMembershipScreen render live read state when apiClient is supplied', (tester) async {
    final config = AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://andril.invalid:8443/',
    );
    final session = SessionController(_EconomySessionSource());
    await session.start();

    final api = AndrilApiClient(
      config,
      session,
      adapter: _EconomyAdapter((options) {
        if (options.uri.path == '/api/v1/economy/wallet') {
          return _json({'coins': 420});
        }
        if (options.uri.path == '/api/v1/economy/wallet/history') {
          return _json(const []);
        }
        if (options.uri.path == '/api/v1/economy/premium') {
          return _json([
            {'coverage': 'Andril Pro', 'revoked': false},
          ]);
        }
        return ResponseBody.fromString('', 404);
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CoinWalletScreen(session: session, apiClient: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('420'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: PremiumMembershipScreen(session: session, apiClient: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Andril Pro'), findsOneWidget);
    expect(find.text('ACTIVE'), findsOneWidget);

    session.dispose();
  });

  testWidgets('SettingsRoutes.onGenerateRoute injects AccountHandoffController api into CoinWalletScreen', (tester) async {
    final config = AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://andril.invalid:8443/',
    );
    final session = SessionController(_EconomySessionSource());
    await session.start();
    final api = AndrilApiClient(
      config,
      session,
      adapter: _EconomyAdapter((options) {
        if (options.uri.path == '/api/v1/economy/wallet') {
          return _json({'coins': 990});
        }
        if (options.uri.path == '/api/v1/economy/wallet/history') {
          return _json(const []);
        }
        return ResponseBody.fromString('', 404);
      }),
    );
    final handoff = AccountHandoffController(session, api);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SessionController?>.value(value: session),
          ChangeNotifierProvider<AccountHandoffController?>.value(value: handoff),
        ],
        child: const MaterialApp(
          initialRoute: SettingsRoutes.coinWallet,
          onGenerateRoute: SettingsRoutes.onGenerateRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('990'), findsOneWidget);

    handoff.dispose();
    session.dispose();
  });
}
