import 'dart:io';
import 'dart:ui' as ui;

import 'package:andril_mobile/app/andril_app.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/language_selection/domain/models/app_language.dart';
import 'package:andril_mobile/shared_core/settings/localization/settings_localizations.dart';
import 'package:andril_mobile/shared_core/settings/models/settings_destination.dart';
import 'package:andril_mobile/shared_core/settings/navigation/settings_navigation.dart';
import 'package:andril_mobile/shared_core/settings/screens/main_account_settings_screen.dart';
import 'package:andril_mobile/shared_core/settings/widgets/settings_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../authentication/foundation_fakes.dart';
import 'settings_test_fixture.dart';

void main() {
  late SettingsTestSource source;
  late SessionController sessions;
  final boundaryKey = GlobalKey();

  setUpAll(() async {
    final fontDirectory = Platform.environment['SETTINGS_TEST_FONT_DIR'];
    if (fontDirectory != null) {
      final loader = FontLoader('Roboto');
      for (final file in [
        'roboto-regular.ttf',
        'roboto-medium.ttf',
        'roboto-bold.ttf'
      ]) {
        loader.addFont(File('$fontDirectory/$file')
            .readAsBytes()
            .then(ByteData.sublistView));
      }
      await loader.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(File('$fontDirectory/materialicons-regular.otf')
            .readAsBytes()
            .then(ByteData.sublistView));
      await icons.load();
    }
    final fallbackFont = Platform.environment['SETTINGS_TEST_FALLBACK_FONT'];
    if (fallbackFont != null) {
      final fallback = FontLoader('SettingsReviewFallback')
        ..addFont(File(fallbackFont).readAsBytes().then(ByteData.sublistView));
      await fallback.load();
    }
  });

  setUp(() async {
    source = SettingsTestSource();
    sessions = SessionController(source);
    await sessions.start();
    source.signIn('synthetic-account-A');
    await flushSessionWork();
  });

  tearDown(() async {
    sessions.dispose();
    await source.signals.close();
  });

  Future<void> pumpScreen(WidgetTester tester,
      {Size size = const Size(412, 892),
      double scale = 1,
      AppLanguage language = AppLanguage.english,
      Brightness brightness = Brightness.light}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
                brightness: brightness,
                fontFamily: 'Roboto',
                fontFamilyFallback: Platform.environment
                        .containsKey('SETTINGS_TEST_FALLBACK_FONT')
                    ? const ['SettingsReviewFallback']
                    : null),
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!),
            home: MainAccountSettingsScreen(
                session: sessions, language: language))));
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    final output = Platform.environment['VISUAL_REVIEW_DIR'];
    if (output == null || output.isEmpty) return;
    await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final directory = await Directory(output).create(recursive: true);
      await File('${directory.path}/$name')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets(
      'approved sections and twelve ordered entries render without personal data',
      (tester) async {
    await pumpScreen(tester);
    expect(find.text('Settings'), findsOneWidget);
    final labels = tester
        .widgetList<SettingsTile>(find.byType(SettingsTile))
        .map((tile) => tile.title)
        .toList();
    expect(labels, [
      'Manage Modules',
      'Security & Password',
      'Privacy & Personal Data',
      'Language',
      'Appearance',
      'Premium Membership',
      'Payment History',
      'Coin Wallet',
      'Invite Friends',
      'About ANDRIL',
      'Log Out',
      'Delete Account'
    ]);
    for (final heading in [
      'ACCOUNT',
      'PREFERENCES',
      'PREMIUM & WALLET',
      'MORE & SUPPORT',
      'ACCOUNT ACTIONS'
    ]) {
      expect(find.text(heading), findsOneWidget);
    }
    expect(find.textContaining('synthetic-account'), findsNothing);
    expect(find.byType(Image), findsNothing);
    await capture(tester, 'settings-pixel-7-pro.png');
    await tester.drag(
        find.byKey(const ValueKey('settings-scroll')), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Delete Account').hitTestable(), findsOneWidget);
    await capture(tester, 'settings-lower-section.png');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'all unavailable actions retain route and account without operations',
      (tester) async {
    await pumpScreen(tester);
    const unimplemented = [
      SettingsDestination.appearance,
      SettingsDestination.premium,
      SettingsDestination.paymentHistory,
      SettingsDestination.coinWallet,
      SettingsDestination.inviteFriends,
      SettingsDestination.about,
      SettingsDestination.logout,
      SettingsDestination.deleteAccount,
    ];
    for (final destination in unimplemented) {
      final tile = find.byKey(ValueKey(destination.id));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
          find.text(
              const SettingsLocalizations(AppLanguage.english).unavailable),
          findsOneWidget);
      expect(sessions.subject, 'synthetic-account-A');
      expect(sessions.moduleHomeAuthorized, isFalse);
    }
    await tester.pumpAndSettle();
    expect(
        find
            .text(const SettingsLocalizations(AppLanguage.english).unavailable)
            .hitTestable(),
        findsOneWidget);
    await capture(tester, 'settings-unavailable.png');
    await tester.pumpWidget(const SizedBox());
  });

  for (final scenario in [
    (
      name: 'small',
      size: const Size(320, 640),
      scale: 1.0,
      language: AppLanguage.english
    ),
    (
      name: 'large-text',
      size: const Size(412, 892),
      scale: 2.0,
      language: AppLanguage.english
    ),
    (
      name: 'tablet',
      size: const Size(800, 1100),
      scale: 1.0,
      language: AppLanguage.english
    ),
    (
      name: 'landscape',
      size: const Size(892, 412),
      scale: 1.0,
      language: AppLanguage.english
    ),
    (
      name: 'tamil',
      size: const Size(320, 640),
      scale: 1.5,
      language: AppLanguage.tamil
    ),
    (
      name: 'sinhala',
      size: const Size(320, 640),
      scale: 1.5,
      language: AppLanguage.sinhala
    ),
  ]) {
    testWidgets('responsive ${scenario.name} has accessible lower actions',
        (tester) async {
      await pumpScreen(tester,
          size: scenario.size,
          scale: scenario.scale,
          language: scenario.language);
      expect(tester.takeException(), isNull);
      await capture(tester, 'settings-${scenario.name}.png');
      final last = find.byKey(ValueKey(SettingsDestination.deleteAccount.id));
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      expect(last.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('dark theme uses actual appearance without changing preferences',
      (tester) async {
    await pumpScreen(tester, brightness: Brightness.dark);
    expect(find.text('Dark'), findsOneWidget);
    final delete = find.byKey(ValueKey(SettingsDestination.deleteAccount.id));
    await tester.ensureVisible(delete);
    await tester.pumpAndSettle();
    final label = tester.widget<Text>(
        find.descendant(of: delete, matching: find.text('Delete Account')));
    final foreground = label.style!.color!.computeLuminance();
    final background =
        SettingsStyle.surface(tester.element(delete)).computeLuminance();
    final contrast = (foreground + 0.05) / (background + 0.05);
    expect(contrast, greaterThanOrEqualTo(4.5));
    expect(tester.takeException(), isNull);
    await capture(tester, 'settings-dark.png');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'logout and account switch remove controls and close transient feedback',
      (tester) async {
    await pumpScreen(tester);
    await tester
        .tap(find.byKey(ValueKey(SettingsDestination.manageModules.id)));
    await tester.pump();
    source.signals.add(const SessionEvent(SessionEventKind.signedOut));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsTile), findsNothing);
    expect(
        find.text(
            const SettingsLocalizations(AppLanguage.english).accessDenied),
        findsOneWidget);
    source.signIn('synthetic-account-B');
    await tester.pumpAndSettle();
    expect(find.byType(SettingsTile), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('provider expiry removes access while route is idle',
      (tester) async {
    source.credential = BackendCredential(
        'synthetic-account-A', 'synthetic-token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(seconds: 2)));
    await pumpScreen(tester);
    expect(find.byType(SettingsTile), findsNWidgets(12));
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(SettingsTile), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'missing provider direct route denies safely; unknown routes stay unregistered',
      (tester) async {
    expect(
        SettingsRoutes.onGenerateRoute(
            const RouteSettings(name: '/settings/wallet')),
        isNull);
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                    SettingsRoutes.onGenerateRoute(
                        const RouteSettings(name: SettingsRoutes.main))!),
                child: const Text('Open')))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsTile), findsNothing);
    expect(
        find.text(
            const SettingsLocalizations(AppLanguage.english).accessDenied),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final origin in ['Learning', 'Hobbies', 'Social']) {
    testWidgets(
        'shared navigation returns to $origin harness and prevents duplicate pushes',
        (tester) async {
      final results = <bool>[];
      await tester.pumpWidget(ChangeNotifierProvider<SessionController?>.value(
          value: sessions,
          child: MaterialApp(
              home: Builder(
                  builder: (context) => Scaffold(
                      body: TextButton(
                          onPressed: () async {
                            results.add(await SettingsNavigation.open(context));
                          },
                          child: Text('$origin origin')))))));
      final button = tester.widget<TextButton>(find.byType(TextButton));
      button.onPressed!();
      button.onPressed!();
      await tester.pumpAndSettle();
      expect(find.byType(MainAccountSettingsScreen), findsOneWidget);
      expect(results, [false]);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('$origin origin'), findsOneWidget);
      expect(results, [false, true]);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('reusable tile invokes once and exposes unavailable semantics',
      (tester) async {
    var calls = 0;
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SettingsSection(title: 'Group', children: [
      SettingsTile(
          title: 'Action',
          subtitle: 'Detail',
          unavailableHint: 'Unavailable',
          onPressed: () => calls++),
    ]))));
    await tester.tap(find.byType(SettingsTile));
    expect(calls, 1);
    expect(find.bySemanticsLabel('Action'), findsOneWidget);
    semantics.dispose();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'normal application registers the protected centralized named route without a toolbar',
      (tester) async {
    await tester.pumpWidget(AndrilApp(
        initialize: () async => sessions,
        createHandoff: (_) => null,
        unauthenticatedHome: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(SettingsRoutes.main),
                    child: const Text('Synthetic entry'))))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Synthetic entry'));
    await tester.pumpAndSettle();
    expect(find.byType(MainAccountSettingsScreen), findsOneWidget);
    expect(find.byType(SettingsTile), findsNWidgets(12));
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Synthetic entry'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('nested module navigator retains its originating route',
      (tester) async {
    await tester.pumpWidget(ChangeNotifierProvider<SessionController?>.value(
        value: sessions,
        child: MaterialApp(
            home: Navigator(
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                    builder: (context) => Scaffold(
                        body: TextButton(
                            onPressed: () => SettingsNavigation.open(context),
                            child: const Text('Nested origin'))))))));
    await tester.tap(find.text('Nested origin'));
    await tester.pumpAndSettle();
    expect(find.byType(MainAccountSettingsScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Nested origin'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
