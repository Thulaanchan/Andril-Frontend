import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/app/themes/shared_core/components/m2_onboarding_scroll.dart';

void main() {
  testWidgets(
      'Normal viewport is fixed; constrained contexts get fallback scroll',
      (tester) async {
    ScrollPhysics? physics;

    Future<void> pumpWith(MediaQueryData data) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: data,
            child: Builder(
              builder: (context) {
                physics = m2OnboardingScrollPhysics(context);
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
    }

    await pumpWith(const MediaQueryData(size: Size(393, 852)));
    expect(physics, isA<NeverScrollableScrollPhysics>());

    await pumpWith(const MediaQueryData(size: Size(320, 640)));
    expect(physics, isA<BouncingScrollPhysics>());

    await pumpWith(
      const MediaQueryData(
        size: Size(393, 852),
        viewInsets: EdgeInsets.only(bottom: 320),
      ),
    );
    expect(physics, isA<BouncingScrollPhysics>());

    await pumpWith(
      const MediaQueryData(
        size: Size(393, 852),
        textScaler: TextScaler.linear(1.2),
      ),
    );
    expect(physics, isA<BouncingScrollPhysics>());
  });
}
