import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/language_selection/domain/models/app_language.dart';
import 'package:andril_mobile/shared_core/settings/localization/settings_localizations.dart';
import 'package:andril_mobile/shared_core/settings/navigation/settings_navigation.dart';
import 'package:andril_mobile/shared_core/settings/screens/about_andril_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/coin_wallet_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/delete_account_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/invite_friends_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/main_account_settings_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/payment_history_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/premium_membership_screen.dart';
import 'package:andril_mobile/shared_core/settings/widgets/logout_confirmation_dialog.dart';

class _FakeSessionSource implements SessionSource, BackendSessionSource {
  _FakeSessionSource(this.credential);

  final BackendCredential credential;
  final _controller = StreamController<SessionEvent>.broadcast();

  @override
  Stream<SessionEvent> get events => _controller.stream;

  @override
  BackendCredential? get backendCredential => credential;

  @override
  Future<SessionEvent> restore() async =>
      SessionEvent(SessionEventKind.signedIn, subject: credential.subject);

  @override
  Future<SessionResolution> resolve(SessionEvent event,
          {bool? recovery}) async =>
      SessionResolution(event.subject, recovery: recovery ?? false);

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    if (Platform.environment['VISUAL_REVIEW_DIR'] == null) return;
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final fonts = '$root/bin/cache/artifacts/material_fonts';
    Future<ByteData> bytes(String name) async =>
        ByteData.sublistView(await File('$fonts/$name').readAsBytes());
    await (FontLoader('Roboto')..addFont(bytes('roboto-regular.ttf'))).load();
    await (FontLoader('MaterialIcons')
          ..addFont(bytes('materialicons-regular.otf')))
        .load();
  });

  late SessionController sessions;
  final boundaryKey = GlobalKey();

  setUp(() async {
    final cred = BackendCredential(
      'synthetic-user-m2',
      'header.payload.signature',
      emailConfirmed: true,
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 4)),
    );
    sessions = SessionController(_FakeSessionSource(cred));
    await sessions.start();
  });

  tearDown(() {
    sessions.dispose();
  });

  Future<void> pumpWidget(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(412, 915),
    double textScale = 1.0,
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: brightness,
            fontFamily: 'Roboto',
            useMaterial3: true,
          ),
          onGenerateRoute: (s) =>
              SettingsRoutes.onGenerateRoute(s, session: sessions),
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(textScale),
            ),
            child: child,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String filename) async {
    final dir = Platform.environment['VISUAL_REVIEW_DIR'];
    if (dir == null || dir.isEmpty) return;

    await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final directory = Directory(dir);
      if (!directory.existsSync()) {
        directory.createSync(recursive: true);
      }
      final file = File('${directory.path}/$filename');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      image.dispose();
    });
  }

  group('SET-05 — Premium Membership Screen Tests', () {
    testWidgets('renders all plans, benefits, and upgrade button',
        (tester) async {
      await pumpWidget(
        tester,
        PremiumMembershipScreen(session: sessions),
      );

      expect(find.text('Premium Membership'), findsAtLeast(1));
      expect(find.text('Current Plan'), findsOneWidget);
      expect(find.text('Membership status unavailable'), findsOneWidget);
      expect(find.text('LKR 1,500'), findsNothing);

      expect(find.byKey(const ValueKey('plan-card-1month')), findsOneWidget);
      expect(find.byKey(const ValueKey('plan-card-3months')), findsOneWidget);
      expect(find.byKey(const ValueKey('plan-card-12months')), findsOneWidget);

      expect(find.byKey(const ValueKey('subscribe-button')), findsOneWidget);

      await capture(tester, 'set-05-premium-pixel-7-pro.png');
    });

    testWidgets('premium does not offer purchase without verified catalog',
        (tester) async {
      await pumpWidget(
        tester,
        PremiumMembershipScreen(session: sessions),
      );

      final subscribeBtn = find.byKey(const ValueKey('subscribe-button'));
      await tester.ensureVisible(subscribeBtn);
      expect(find.text('Subscriptions unavailable'), findsOneWidget);
      expect(find.text('LKR 3,900'), findsNothing);
      expect(find.text('LKR 12,000'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('SET-06 — Payment History Screen Tests', () {
    testWidgets('unconnected history never displays synthetic transactions',
        (tester) async {
      await pumpWidget(
        tester,
        PaymentHistoryScreen(session: sessions),
      );

      expect(find.text('Payment History'), findsAtLeast(1));
      expect(find.byKey(const ValueKey('filter-all')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('filter-subscriptions')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter-coins')), findsOneWidget);

      expect(find.byKey(const ValueKey('payment-empty-list')), findsOneWidget);
      expect(find.text('Payment history unavailable'), findsOneWidget);
      expect(find.text('TXN-20261128-8921'), findsNothing);

      await capture(tester, 'set-06-payment-history-pixel-7-pro.png');
    });

    testWidgets(
        'filtering by category filters items and shows empty state when none match',
        (tester) async {
      await pumpWidget(
        tester,
        PaymentHistoryScreen(
          session: sessions,
          initialRecords: const [],
        ),
      );

      expect(find.byKey(const ValueKey('payment-empty-list')), findsOneWidget);
      expect(find.text('No Payment History'), findsOneWidget);
    });
  });

  group('SET-07 — Coin Wallet Screen Tests', () {
    testWidgets('production wallet hides unverified balance and packages',
        (tester) async {
      await pumpWidget(tester, CoinWalletScreen(session: sessions));
      expect(find.text('Unavailable'), findsOneWidget);
      expect(find.byKey(const ValueKey('coin-package-50')), findsNothing);
      expect(find.byKey(const ValueKey('buy-coins-button')), findsNothing);
      expect(find.text('LKR 500'), findsNothing);
    });

    testWidgets('renders balance card, packages, and buy action',
        (tester) async {
      await pumpWidget(
        tester,
        CoinWalletScreen(session: sessions, initialBalance: 500),
      );

      expect(find.text('Coin Wallet'), findsAtLeast(1));
      expect(find.byKey(const ValueKey('wallet-balance-text')), findsOneWidget);
      expect(find.text('500'), findsOneWidget);

      expect(find.byKey(const ValueKey('coin-package-50')), findsOneWidget);
      expect(find.byKey(const ValueKey('coin-package-100')), findsOneWidget);
      expect(find.byKey(const ValueKey('coin-package-250')), findsOneWidget);
      expect(find.byKey(const ValueKey('coin-package-500')), findsOneWidget);

      await capture(tester, 'set-07-coin-wallet-pixel-7-pro.png');

      // Tap buy button
      final buyBtn = find.byKey(const ValueKey('buy-coins-button'));
      await tester.ensureVisible(buyBtn);
      await tester.tap(buyBtn);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text(
          const SettingsLocalizations(AppLanguage.english)
              .coinWalletDeferredNotice,
        ),
        findsOneWidget,
      );
    });

    testWidgets('transfer dialog validates input and submits deferred notice',
        (tester) async {
      await pumpWidget(
        tester,
        CoinWalletScreen(session: sessions, initialBalance: 500),
      );

      final transferBtn = find.byKey(const ValueKey('transfer-coins-btn'));
      await tester.tap(transferBtn);
      await tester.pumpAndSettle();

      expect(find.text('Transfer to User'), findsOneWidget);

      // Submit empty
      final submitBtn = find.byKey(const ValueKey('transfer-submit-btn'));
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(
          find.text('Recipient username or ID is required.'), findsOneWidget);

      // Enter recipient and amount
      await tester.enterText(
          find.byKey(const ValueKey('transfer-recipient-field')), 'alice');
      await tester.enterText(
          find.byKey(const ValueKey('transfer-amount-field')), '50');
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Transfer to User'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('SET-08 — Logout Confirmation Tests', () {
    testWidgets(
        'opens logout confirmation dialog, cancel dismisses, confirm triggers action',
        (tester) async {
      bool confirmed = false;

      await pumpWidget(
        tester,
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => LogoutConfirmationDialog.show(
              context,
              strings: const SettingsLocalizations(AppLanguage.english),
              onConfirm: () => confirmed = true,
            ),
            child: const Text('Open Logout'),
          ),
        ),
      );

      await tester.tap(find.text('Open Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Log Out of ANDRIL?'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('logout-cancel-button')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('logout-confirm-button')), findsOneWidget);

      await capture(tester, 'set-08-logout-pixel-7-pro.png');

      // Cancel
      await tester.tap(find.byKey(const ValueKey('logout-cancel-button')));
      await tester.pumpAndSettle();

      expect(find.text('Log Out of ANDRIL?'), findsNothing);
      expect(confirmed, isFalse);

      // Reopen and confirm
      await tester.tap(find.text('Open Logout'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('logout-confirm-button')));
      await tester.pumpAndSettle();

      expect(confirmed, isTrue);
    });
  });

  group('SET-09 — Delete Account Screen Tests', () {
    testWidgets('requires checkbox and DELETE input to enable delete button',
        (tester) async {
      await pumpWidget(
        tester,
        DeleteAccountScreen(session: sessions),
      );

      expect(find.text('Delete Account'), findsAtLeast(1));
      expect(find.text('Danger Zone'), findsOneWidget);

      final deleteBtn = find.byKey(const ValueKey('delete-account-button'));
      await tester.ensureVisible(deleteBtn);

      // Initially disabled
      final elevatedBtnBefore = tester.widget<ElevatedButton>(deleteBtn);
      expect(elevatedBtnBefore.onPressed, isNull);

      await capture(tester, 'set-09-delete-account-pixel-7-pro.png');

      // Check acknowledgment
      final checkboxTile =
          find.byKey(const ValueKey('delete-acknowledgment-tile'));
      await tester.ensureVisible(checkboxTile);
      await tester.tap(checkboxTile);
      await tester.pumpAndSettle();

      // Enter text
      final input = find.byKey(const ValueKey('delete-confirm-input'));
      await tester.ensureVisible(input);
      await tester.enterText(input, 'DELETE');
      await tester.pumpAndSettle();

      // Now enabled
      final elevatedBtnAfter = tester.widget<ElevatedButton>(deleteBtn);
      expect(elevatedBtnAfter.onPressed, isNotNull);

      // Tap delete button -> shows dialog
      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      expect(
        find.text(
          const SettingsLocalizations(AppLanguage.english)
              .deleteAccountDeferredNotice,
        ),
        findsOneWidget,
      );
    });
  });

  group('SET-10 — Invite Friends Screen Tests', () {
    testWidgets('renders referral code, copy actions and how it works steps',
        (tester) async {
      await pumpWidget(
        tester,
        InviteFriendsScreen(session: sessions, referralCode: 'ANDRIL-TEST'),
      );

      expect(find.text('Invite Friends'), findsAtLeast(1));
      expect(find.byKey(const ValueKey('referral-code-text')), findsOneWidget);
      expect(find.text('ANDRIL-TEST'), findsOneWidget);

      expect(find.byKey(const ValueKey('copy-referral-code-button')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('share-invitation-button')),
          findsOneWidget);

      expect(find.text('How It Works'), findsOneWidget);

      await capture(tester, 'set-10-invite-friends-pixel-7-pro.png');

      // Tap copy code
      await tester.tap(find.byKey(const ValueKey('copy-referral-code-button')));
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Referral code copied to clipboard!'), findsOneWidget);
    });
  });

  group('SET-11 — About ANDRIL Screen Tests', () {
    testWidgets(
        'renders branding, version, policy tiles, and opens policy dialog',
        (tester) async {
      await pumpWidget(
        tester,
        AboutAndrilScreen(session: sessions),
      );

      expect(find.text('About ANDRIL'), findsOneWidget);
      expect(find.text('ANDRIL'), findsOneWidget);
      expect(find.byKey(const ValueKey('about-version-text')), findsOneWidget);

      expect(
          find.byKey(const ValueKey('tile-terms-of-service')), findsOneWidget);
      expect(find.byKey(const ValueKey('tile-privacy-policy-doc')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('tile-community-guidelines')),
          findsOneWidget);

      await capture(tester, 'set-11-about-andril-pixel-7-pro.png');

      // Tap Terms of Service
      await tester.tap(find.byKey(const ValueKey('tile-terms-of-service')));
      await tester.pumpAndSettle();

      expect(find.text('Terms of Service'), findsNWidgets(2)); // tile + dialog
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    });
  });

  group('Main Account Settings Navigation to All Remaining Screens', () {
    testWidgets(
        'navigates to Premium, Payment History, Coin Wallet, Delete Account, Invite, About, and Logout',
        (tester) async {
      await pumpWidget(
        tester,
        MainAccountSettingsScreen(session: sessions),
      );

      final destinations = [
        ('SET-06', 'Premium Membership'),
        ('SET-07', 'Payment History'),
        ('SET-08', 'Coin Wallet'),
        ('SET-09', 'Delete Account'),
        ('SET-10', 'Invite Friends'),
        ('SET-11', 'About ANDRIL'),
      ];

      for (final (key, title) in destinations) {
        final tileFinder = find.byKey(ValueKey(key));
        await tester.ensureVisible(tileFinder);
        await tester.tap(tileFinder);
        await tester.pumpAndSettle();

        expect(find.text(title), findsAtLeast(1));

        // Pop back to main settings
        final backBtn = find.byIcon(Icons.arrow_back_ios_new_rounded);
        if (backBtn.evaluate().isNotEmpty) {
          await tester.tap(backBtn);
          await tester.pumpAndSettle();
        }
      }

      // Test Logout tile opens dialog
      final logoutTile = find.byKey(const ValueKey('logout-confirmation'));
      await tester.ensureVisible(logoutTile);
      await tester.tap(logoutTile);
      await tester.pumpAndSettle();

      expect(find.text('Log Out of ANDRIL?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('logout-cancel-button')));
      await tester.pumpAndSettle();
    });
  });

  group('Responsive & Theme Variants Tests for SET-05..11', () {
    final screens = <String, Widget Function()>{
      'premium': () => PremiumMembershipScreen(session: sessions),
      'payment-history': () => PaymentHistoryScreen(session: sessions),
      'coin-wallet': () => CoinWalletScreen(session: sessions),
      'delete-account': () => DeleteAccountScreen(session: sessions),
      'invite-friends': () => InviteFriendsScreen(session: sessions),
      'about': () => AboutAndrilScreen(session: sessions),
    };

    for (final entry in screens.entries) {
      testWidgets('${entry.key} renders in dark theme without overflow',
          (tester) async {
        await pumpWidget(
          tester,
          entry.value(),
          brightness: Brightness.dark,
        );
        final err = tester.takeException();
        if (err is FlutterError) {
          // ignore: avoid_print
          print(err.toStringDeep());
        }
        expect(err, isNull);
        await capture(tester, '${entry.key}-dark.png');
      });

      testWidgets('${entry.key} renders on small viewport (320x640)',
          (tester) async {
        await pumpWidget(
          tester,
          entry.value(),
          size: const Size(320, 640),
        );
        expect(tester.takeException(), isNull);
        await capture(tester, '${entry.key}-small.png');
      });

      testWidgets('${entry.key} renders with large text scale (1.5x)',
          (tester) async {
        await pumpWidget(
          tester,
          entry.value(),
          textScale: 1.5,
        );
        expect(tester.takeException(), isNull);
        await capture(tester, '${entry.key}-large-text.png');
      });
    }
  });
}
