import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification_request_context.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notification_presentation.dart';

void main() {
  test('three independent module accents', () {
    expect(NotificationModule.values.map(notificationAccent).toSet().length, 3);
  });
  for (final read in [false, true]) {
    testWidgets('summary hides private snippet and exposes read=$read',
        (tester) async {
      var opened = false;
      final item = Notification(
          id: 'fixture',
          type: 'server-defined',
          title: 'Notification',
          preview: 'PROTECTED MESSAGE CONTENT',
          createdAtUtc: DateTime.utc(2026),
          readAtUtc: read ? DateTime.utc(2026, 1, 2) : null);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: NotificationSummaryTile(
                  item: item, onTap: () => opened = true))));
      expect(find.textContaining('PROTECTED MESSAGE CONTENT'), findsNothing);
      expect(
          find.bySemanticsLabel(
              RegExp(read ? 'Read notification' : 'Unread notification')),
          findsOneWidget);
      await tester.tap(find.byType(ListTile));
      expect(opened, isTrue);
    });
  }
  testWidgets('long summary fits narrow viewport with large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
                body: SingleChildScrollView(
                    child: NotificationSummaryTile(
                        item: Notification(
                            id: 'fixture',
                            type: 'unknown',
                            title:
                                'A long notification title for an accessible notification inbox',
                            preview: null,
                            createdAtUtc: DateTime.utc(2026),
                            readAtUtc: null),
                        onTap: () {}))))));
    expect(tester.takeException(), isNull);
  });
}
