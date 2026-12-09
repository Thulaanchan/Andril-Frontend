import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/app/router/learning_router.dart';
import 'package:andril_mobile/features/learning/xp/presentation/screens/learning_xp_screen.dart';

class _Access implements LearningAccessPolicy {
  const _Access(this.isAuthenticated, this.isLearningActivated);
  @override
  final bool isAuthenticated;
  @override
  final bool isLearningActivated;
}

void main() {
  testWidgets('unavailable XP never displays a fabricated balance',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LearningXpScreen()));

    expect(find.byKey(const Key('learning_xp_unavailable')), findsOneWidget);
    expect(find.text('0 XP'), findsNothing);
    expect(find.text('Learning XP is not available yet'), findsOneWidget);
  });

  testWidgets('authorized snapshot is labeled as Learning data',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: LearningXpScreen(
        state: LearningXpState.ready,
        snapshot: LearningXpSnapshot(balance: 120, level: 2, progress: 0.5),
      ),
    ));

    expect(find.text('120 XP'), findsOneWidget);
    expect(find.text('Level 2'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('XP route remains behind Learning access guard', (tester) async {
    final denied = createLearningRouter(
      accessPolicy: const _Access(false, false),
      initialLocation: '/learning/xp',
    );
    addTearDown(denied.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: denied));
    await tester.pumpAndSettle();
    expect(denied.routeInformationProvider.value.uri.path, '/learning/welcome');
    expect(find.byType(LearningXpScreen), findsNothing);

    final allowed = createLearningRouter(
      accessPolicy: const _Access(true, true),
      initialLocation: '/learning/xp',
    );
    addTearDown(allowed.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: allowed));
    await tester.pumpAndSettle();
    expect(allowed.routeInformationProvider.value.uri.path, '/learning/xp');
    expect(find.byType(LearningXpScreen), findsOneWidget);
  });
}
