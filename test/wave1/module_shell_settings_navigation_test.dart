import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/app/router/learning_router.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/settings/screens/main_account_settings_screen.dart';
import 'package:andril_mobile/shared_core/settings/screens/manage_modules_screen.dart';
import 'package:andril_mobile/shared_core/settings/widgets/logout_confirmation_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../shared_core/authentication/foundation_fakes.dart';
import '../shared_core/settings/settings_test_fixture.dart';

class _LearningPolicy implements LearningAccessPolicy {
  @override
  bool get isAuthenticated => true;
  @override
  bool get isLearningActivated => true;
}

class _HobbiesPolicy implements HobbiesAccessPolicy {
  @override
  bool get isAuthenticated => true;
  @override
  bool get isHobbiesActivated => true;
}

void main() {
  for (final module in ['Learning', 'Hobbies']) {
    testWidgets('$module shell opens Settings, Modules and Logout dialog',
        (tester) async {
      final source = SettingsTestSource();
      final session = SessionController(source);
      await session.start();
      source.signIn('member-1');
      await tester.runAsync(flushSessionWork);
      final router = module == 'Learning'
          ? createLearningRouter(
              accessPolicy: _LearningPolicy(),
              initialLocation: '/learning/home',
            )
          : createHobbiesRouter(
              accessPolicy: _HobbiesPolicy(),
              initialLocation: HobbiesRoutes.home,
            );
      await tester.pumpWidget(ChangeNotifierProvider<SessionController?>.value(
        value: session,
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();
      final settings = find.byKey(Key(module == 'Learning'
          ? 'learning_settings_button'
          : 'hobbies_settings_button'));
      expect(settings, findsOneWidget);
      await tester.tap(settings);
      await tester.pumpAndSettle();
      expect(find.byType(MainAccountSettingsScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('SET-02')));
      await tester.pumpAndSettle();
      expect(find.byType(ManageModulesScreen), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(MainAccountSettingsScreen), findsOneWidget);
      await tester
          .ensureVisible(find.byKey(const ValueKey('logout-confirmation')));
      await tester.tap(find.byKey(const ValueKey('logout-confirmation')));
      await tester.pumpAndSettle();
      expect(find.byType(LogoutConfirmationDialog), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      session.dispose();
      await source.signals.close();
    });
  }
}
