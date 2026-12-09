import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/features/hobbies/onboarding/presentation/screens/hobbies_welcome_screen.dart';

class _Access implements HobbiesAccessPolicy {
  const _Access(this.isAuthenticated, this.isHobbiesActivated);
  @override
  final bool isAuthenticated;
  @override
  final bool isHobbiesActivated;
}

void main() {
  testWidgets('welcome retains the router-owned access decision',
      (tester) async {
    var continued = false;
    await tester.pumpWidget(MaterialApp(
      home: HobbiesWelcomeScreen(
        canEnter: false,
        onContinue: () => continued = true,
      ),
    ));

    expect(find.text('View Hobbies access requirements'), findsOneWidget);
    await tester.ensureVisible(
        find.byKey(const Key('hobbies_welcome_continue_button')));
    await tester.tap(find.byKey(const Key('hobbies_welcome_continue_button')));
    expect(continued, isTrue);
  });

  testWidgets('welcome does not bypass inactive module guard', (tester) async {
    final router = createHobbiesRouter(
      accessPolicy: const _Access(false, false),
      initialLocation: HobbiesRoutes.welcome,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.byType(HobbiesWelcomeScreen), findsOneWidget);
    await tester.ensureVisible(
        find.byKey(const Key('hobbies_welcome_continue_button')));
    await tester.tap(find.byKey(const Key('hobbies_welcome_continue_button')));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path,
        HobbiesRoutes.accessDenied);
  });
}
