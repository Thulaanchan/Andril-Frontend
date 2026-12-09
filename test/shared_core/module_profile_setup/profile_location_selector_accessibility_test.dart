import 'package:andril_mobile/shared_core/module_profile_setup/presentation/widgets/profile_location_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'location clear has a labeled target and respects unavailable state',
      (tester) async {
    var clears = 0;
    Widget screen({bool unavailable = false}) => MaterialApp(
          home: Scaffold(
            body: ProfileLocationSelector(
              selectedLocation: 'Colombo',
              placeholder: 'Choose location',
              helperText: 'Private to this module',
              options: const ['Colombo'],
              primaryColor: Colors.blue,
              onChanged: (_) {},
              onClear: () => clears++,
              isUnavailable: unavailable,
            ),
          ),
        );

    await tester.pumpWidget(screen());
    final clear = find.byTooltip('Clear location');
    expect(clear, findsOneWidget);
    expect(tester.getSize(clear).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(clear).height, greaterThanOrEqualTo(48));
    await tester.tap(clear);
    expect(clears, 1);

    await tester.pumpWidget(screen(unavailable: true));
    expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed, isNull);
  });
}
