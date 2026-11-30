import 'dart:io';
import 'dart:ui' as ui;

import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/language_selection/domain/repositories/language_preference_repository.dart';
import 'package:andril_mobile/shared_core/settings/models/settings_destination.dart';
import 'package:andril_mobile/shared_core/settings/navigation/settings_navigation.dart';
import 'package:andril_mobile/shared_core/settings/screens/language_settings_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/main_account_settings_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/manage_modules_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/privacy_settings_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/security_settings_screen.dart';
import 'package:andril_mobile/shared_core/settings/widgets/settings_module_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../authentication/foundation_fakes.dart';
import 'settings_test_fixture.dart';

class _FakeLanguageRepo implements LanguagePreferenceRepository {
  String? saved;

  @override
  Future<String?> getSavedLanguage() async => saved;

  @override
  Future<void> saveLanguage(String languageCode) async {
    saved = languageCode;
  }
}

void main() {
  late SettingsTestSource source;
  late SessionController sessions;
  final boundaryKey = GlobalKey();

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

  Future<void> pumpWidget(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(412, 892),
    Brightness brightness = Brightness.light,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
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
          ),
          onGenerateRoute: (s) =>
              SettingsRoutes.onGenerateRoute(s, session: sessions),
          builder: (context, c) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: c!,
          ),
          home: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    final output = Platform.environment['VISUAL_REVIEW_DIR'];
    if (output == null || output.isEmpty) return;
    await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final directory = await Directory(output).create(recursive: true);
      await File('${directory.path}/$name')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  group('SET-01 — Manage Modules Screen Tests', () {
    testWidgets('renders all three modules, rules, and privacy notice',
        (tester) async {
      await pumpWidget(
        tester,
        ManageModulesScreen(session: sessions),
      );

      expect(find.text('Manage Modules'), findsAtLeast(1));
      expect(find.text('Activate, switch or deactivate your ANDRIL modules.'),
          findsOneWidget);

      // Verify module cards
      expect(find.byKey(const ValueKey('module-card-learning')), findsOneWidget);
      expect(find.byKey(const ValueKey('module-card-hobbies')), findsOneWidget);
      expect(find.byKey(const ValueKey('module-card-social')), findsOneWidget);

      expect(find.text('Learning'), findsOneWidget);
      expect(find.text('Hobbies'), findsOneWidget);
      expect(find.text('Social'), findsOneWidget);

      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Not Activated'), findsNWidgets(2));

      // Privacy banner
      expect(
          find.text(
              'Each module has its own private profile, interests, connections and privacy settings.'),
          findsOneWidget);

      // Module rules
      expect(find.text('Module Rules'), findsOneWidget);
      expect(find.text('Reactivation Period'), findsOneWidget);
      expect(find.text('After 21 Days'), findsOneWidget);
      expect(find.text('Independent & Private'), findsOneWidget);

      await capture(tester, 'set-01-manage-modules-pixel-7-pro.png');
    });

    testWidgets('module toggle prevents false activation and explains advisory',
        (tester) async {
      await pumpWidget(
        tester,
        ManageModulesScreen(session: sessions),
      );

      final switchWidget = find.descendant(
        of: find.byKey(const ValueKey('module-card-hobbies')),
        matching: find.byType(Switch),
      );
      expect(switchWidget, findsOneWidget);

      await tester.tap(switchWidget);
      await tester.pump(const Duration(milliseconds: 300));

      expect(
          find.text(
              'Module lifecycle actions are managed in controlled updates.'),
          findsOneWidget);
    });

    testWidgets('signed out session denies access safely', (tester) async {
      final unauthedSource = SettingsTestSource();
      final unauthedSessions = SessionController(unauthedSource);
      await unauthedSessions.start();

      await pumpWidget(
        tester,
        ManageModulesScreen(session: unauthedSessions),
      );

      expect(
          find.text(
              'A valid verified account session is required to open settings.'),
          findsOneWidget);
      expect(find.byType(SettingsModuleCard), findsNothing);

      unauthedSessions.dispose();
      await unauthedSource.signals.close();
    });
  });

  group('SET-02 — Language Settings Screen Tests', () {
    testWidgets('renders all three supported languages and radio selection',
        (tester) async {
      final repo = _FakeLanguageRepo()..saved = 'en';

      await pumpWidget(
        tester,
        LanguageSettingsScreen(
          session: sessions,
          repository: repo,
        ),
      );

      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Choose your preferred app language.'), findsOneWidget);
      expect(find.text('App Language'), findsOneWidget);

      expect(find.text('English'), findsNWidgets(2)); // Title & native name
      expect(find.text('Tamil'), findsOneWidget);
      expect(find.text('தமிழ்'), findsOneWidget);
      expect(find.text('Sinhala'), findsOneWidget);
      expect(find.text('සිංහල'), findsOneWidget);

      expect(
          find.text(
              'Your selection applies to the shared app interface across all three modules.'),
          findsOneWidget);
      expect(
          find.text(
              'Private messages and profile content are not automatically translated.'),
          findsOneWidget);
      expect(find.text('Save Language'), findsOneWidget);

      await capture(tester, 'set-02-language-pixel-7-pro.png');
    });

    testWidgets('selecting Tamil and saving updates repository and local state',
        (tester) async {
      final repo = _FakeLanguageRepo()..saved = 'en';

      await pumpWidget(
        tester,
        LanguageSettingsScreen(
          session: sessions,
          repository: repo,
        ),
      );

      final taRadio = find.byKey(const ValueKey('lang-radio-ta'));
      await tester.ensureVisible(taRadio);
      await tester.tap(taRadio);
      await tester.pumpAndSettle();

      final saveBtn = find.byKey(const ValueKey('save-language-button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(repo.saved, 'ta');
      expect(find.text('மொழி விருப்பம் சேமிக்கப்பட்டது.'), findsOneWidget);
    });

    testWidgets('signed out session denies access safely', (tester) async {
      final unauthedSource = SettingsTestSource();
      final unauthedSessions = SessionController(unauthedSource);
      await unauthedSessions.start();

      await pumpWidget(
        tester,
        LanguageSettingsScreen(session: unauthedSessions),
      );

      expect(
          find.text(
              'A valid verified account session is required to open settings.'),
          findsOneWidget);

      unauthedSessions.dispose();
      await unauthedSource.signals.close();
    });
  });

  group('SET-03 — Security & Password Screen Tests', () {
    testWidgets('renders all fields, forgot password link, and protection card',
        (tester) async {
      await pumpWidget(
        tester,
        SecuritySettingsScreen(session: sessions),
      );

      expect(find.text('Security & Password'), findsOneWidget);
      expect(find.text('Keep your ANDRIL account secure.'), findsOneWidget);
      expect(find.text('Change Password'), findsOneWidget);
      expect(find.text('Current Password'), findsOneWidget);
      expect(find.text('New Password'), findsOneWidget);
      expect(find.text('Confirm New Password'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Account Protection'), findsOneWidget);
      expect(find.text('Update Password'), findsOneWidget);

      await capture(tester, 'set-03-security-pixel-7-pro.png');
    });

    testWidgets('validates required fields, password length, and confirmation match',
        (tester) async {
      await pumpWidget(
        tester,
        SecuritySettingsScreen(session: sessions),
      );

      final updateBtn = find.byKey(const ValueKey('btn-update-password'));
      await tester.ensureVisible(updateBtn);

      // Submit empty
      await tester.tap(updateBtn);
      await tester.pumpAndSettle();

      expect(find.text('Current password is required.'), findsOneWidget);
      expect(find.text('Password must be at least 8 characters.'), findsOneWidget);

      // Enter short password
      final currentField = find.descendant(
          of: find.byKey(const ValueKey('field-current-password')),
          matching: find.byType(TextField));
      final newField = find.descendant(
          of: find.byKey(const ValueKey('field-new-password')),
          matching: find.byType(TextField));
      final confirmField = find.descendant(
          of: find.byKey(const ValueKey('field-confirm-password')),
          matching: find.byType(TextField));

      await tester.ensureVisible(currentField);
      await tester.enterText(currentField, 'current123');
      await tester.enterText(newField, 'short');
      await tester.enterText(confirmField, 'short');

      await tester.ensureVisible(updateBtn);
      await tester.tap(updateBtn);
      await tester.pumpAndSettle();

      expect(find.text('Password must be at least 8 characters.'), findsOneWidget);

      // Mismatch
      await tester.enterText(newField, 'strongPassword1');
      await tester.enterText(confirmField, 'strongPassword2');

      await tester.ensureVisible(updateBtn);
      await tester.tap(updateBtn);
      await tester.pumpAndSettle();

      expect(find.text('New passwords do not match.'), findsOneWidget);

      // Valid inputs -> shows deferred reauthentication notice
      await tester.enterText(confirmField, 'strongPassword1');

      await tester.ensureVisible(updateBtn);
      await tester.tap(updateBtn);
      await tester.pumpAndSettle();

      expect(
          find.text(
              'Direct password change requires an active reauthentication service (deferred to SET-B.2).'),
          findsOneWidget);
    });

    testWidgets('forgot password link displays recovery instructions dialog',
        (tester) async {
      await pumpWidget(
        tester,
        SecuritySettingsScreen(session: sessions),
      );

      await tester.tap(find.byKey(const ValueKey('btn-forgot-password-link')));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
          find.text(
              'Password recovery can be initiated from the sign-in screen via authorized email verification.'),
          findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('SET-04 — Privacy & Personal Data Screen Tests', () {
    testWidgets('renders all privacy sections and bottom notice',
        (tester) async {
      await pumpWidget(
        tester,
        PrivacySettingsScreen(session: sessions),
      );

      expect(find.text('Privacy & Personal Data'), findsOneWidget);
      expect(find.text('Your privacy stays in your control.'), findsOneWidget);

      expect(find.text('Account Privacy'), findsOneWidget);
      expect(find.text('Private Module Settings'), findsOneWidget);
      expect(find.text('Learning Privacy'), findsOneWidget);
      expect(find.text('Hobbies Privacy'), findsOneWidget);
      expect(find.text('Social Privacy'), findsOneWidget);

      expect(find.text('Account Safety & Data'), findsOneWidget);
      expect(find.text('Blocked Accounts'), findsOneWidget);
      expect(find.text('Personal Data Information'), findsOneWidget);

      expect(
          find.text(
              'Your Learning, Hobbies and Social identities remain separate and private.'),
          findsOneWidget);

      await capture(tester, 'set-04-privacy-pixel-7-pro.png');
    });

    testWidgets('tapping privacy tiles provides scoped feedback without data leakage',
        (tester) async {
      await pumpWidget(
        tester,
        PrivacySettingsScreen(session: sessions),
      );

      final learningTile = find.byKey(const ValueKey('tile-learning-privacy'));
      await tester.ensureVisible(learningTile);
      await tester.tap(learningTile);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
          find.descendant(
              of: find.byType(SnackBar),
              matching:
                  find.text('Control visibility of your Learning identity.')),
          findsOneWidget);

      final socialTile = find.byKey(const ValueKey('tile-social-privacy'));
      await tester.ensureVisible(socialTile);
      await tester.tap(socialTile);
      await tester.pump(const Duration(milliseconds: 300));
      expect(
          find.descendant(
              of: find.byType(SnackBar),
              matching:
                  find.text('Manage your independent Social identity.')),
          findsOneWidget);
    });
  });

  group('Main Account Settings Navigation Integration Tests', () {
    testWidgets('navigates to Manage Modules, Language, Security, and Privacy',
        (tester) async {
      await pumpWidget(
        tester,
        MainAccountSettingsScreen(session: sessions),
      );

      final backBtn = find.byIcon(Icons.arrow_back_ios_new_rounded);

      // 1. Open Manage Modules
      final modulesTile = find.byKey(ValueKey(SettingsDestination.manageModules.id));
      await tester.ensureVisible(modulesTile);
      await tester.tap(modulesTile);
      await tester.pumpAndSettle();

      expect(find.byType(ManageModulesScreen), findsOneWidget);
      await tester.tap(backBtn);
      await tester.pumpAndSettle();
      expect(find.byType(MainAccountSettingsScreen), findsOneWidget);

      // 2. Open Language
      final languageTile = find.byKey(ValueKey(SettingsDestination.language.id));
      await tester.ensureVisible(languageTile);
      await tester.tap(languageTile);
      await tester.pumpAndSettle();

      expect(find.byType(LanguageSettingsScreen), findsOneWidget);
      await tester.tap(backBtn);
      await tester.pumpAndSettle();
      expect(find.byType(MainAccountSettingsScreen), findsOneWidget);

      // 3. Open Security
      final securityTile = find.byKey(ValueKey(SettingsDestination.security.id));
      await tester.ensureVisible(securityTile);
      await tester.tap(securityTile);
      await tester.pumpAndSettle();

      expect(find.byType(SecuritySettingsScreen), findsOneWidget);
      await tester.tap(backBtn);
      await tester.pumpAndSettle();
      expect(find.byType(MainAccountSettingsScreen), findsOneWidget);

      // 4. Open Privacy
      final privacyTile = find.byKey(ValueKey(SettingsDestination.privacy.id));
      await tester.ensureVisible(privacyTile);
      await tester.tap(privacyTile);
      await tester.pumpAndSettle();

      expect(find.byType(PrivacySettingsScreen), findsOneWidget);
      await tester.tap(backBtn);
      await tester.pumpAndSettle();
      expect(find.byType(MainAccountSettingsScreen), findsOneWidget);
    });
  });

  group('Responsive & Theme Variants Tests', () {
    for (final screenEntry in [
      (
        'manage-modules',
        () => ManageModulesScreen(session: sessions),
      ),
      (
        'language',
        () => LanguageSettingsScreen(session: sessions),
      ),
      (
        'security',
        () => SecuritySettingsScreen(session: sessions),
      ),
      (
        'privacy',
        () => PrivacySettingsScreen(session: sessions),
      ),
    ]) {
      testWidgets('${screenEntry.$1} renders in dark theme without overflow',
          (tester) async {
        await pumpWidget(
          tester,
          screenEntry.$2(),
          brightness: Brightness.dark,
        );
        expect(tester.takeException(), isNull);
        await capture(tester, '${screenEntry.$1}-dark.png');
      });

      testWidgets('${screenEntry.$1} renders on small viewport (320x640)',
          (tester) async {
        await pumpWidget(
          tester,
          screenEntry.$2(),
          size: const Size(320, 640),
        );
        expect(tester.takeException(), isNull);
        await capture(tester, '${screenEntry.$1}-small.png');
      });

      testWidgets('${screenEntry.$1} renders with large text scale (1.5x)',
          (tester) async {
        await pumpWidget(
          tester,
          screenEntry.$2(),
          textScale: 1.5,
        );
        expect(tester.takeException(), isNull);
        await capture(tester, '${screenEntry.$1}-large-text.png');
      });
    }
  });
}
