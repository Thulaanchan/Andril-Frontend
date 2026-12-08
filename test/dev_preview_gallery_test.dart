import 'dart:io';

import 'package:andril_mobile/dev_preview_main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'DevScreenGalleryApp navigates, filters modules, and switches states',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const DevScreenGalleryApp());
    await tester.pumpAndSettle();

    expect(find.text('SC-03: Welcome to Andril'), findsOneWidget);

    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();
    expect(find.text('SC-ERR: Shared Core Access Denied'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous'));
    await tester.pumpAndSettle();
    expect(find.text('SC-03: Welcome to Andril'), findsOneWidget);

    await tester.tap(find.text('all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('learning').last);
    await tester.pumpAndSettle();
    expect(find.text('L-01: Learning Home'), findsOneWidget);

    await tester.tap(find.text('loaded'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('error').last);
    await tester.pumpAndSettle();
    expect(find.text('Preview error: Learning service unavailable.'),
        findsOneWidget);
  });

  test('Production entry point main.dart remains isolated from dev_preview_main',
      () {
    final mainSource = File('lib/main.dart').readAsStringSync();
    expect(mainSource, isNot(contains('dev_preview_main')));
  });
}
