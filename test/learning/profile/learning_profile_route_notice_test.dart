import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/features/learning/profile/screens/learning_profile_route_notice.dart';

void main() {
  testWidgets('unverified profile offers a working return path',
      (tester) async {
    var returns = 0;
    await tester.pumpWidget(MaterialApp(
      home: LearningProfileRouteNotice(onReturn: () => returns++),
    ));
    expect(find.text('Profile unavailable'), findsOneWidget);
    expect(
        find.textContaining('profile could not be verified'), findsOneWidget);
    await tester.tap(find.text('Return to Learning'));
    expect(returns, 1);
  });
}
