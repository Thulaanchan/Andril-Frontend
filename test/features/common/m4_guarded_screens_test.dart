import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/groups/presentation/group_messaging_screen.dart';
import 'package:andril_mobile/features/common/live_streaming/presentation/live_streaming_screen.dart';
import 'package:andril_mobile/features/common/safety_reporting/presentation/safety_report_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _GroupGateway implements GroupMessagingGateway {
  GroupMessagingSnapshot snapshot;
  bool accept = false;
  int sends = 0;

  _GroupGateway(this.snapshot);

  @override
  Future<GroupMessagingSnapshot> load(String groupId) async => snapshot;

  @override
  Future<bool> send(String groupId, String text) async {
    sends++;
    return accept;
  }
}

void main() {
  testWidgets('group denies messages and composer without membership',
      (tester) async {
    final gateway = _GroupGateway(const GroupMessagingSnapshot(
      groupId: 'zone-1',
      title: 'Private Zone',
      status: GroupMessagingStatus.denied,
      messages: [
        GroupMessage(sender: 'Private', text: 'secret', timestamp: 'now'),
      ],
    ));
    await tester.pumpWidget(MaterialApp(
      home: GroupMessagingScreen(
        groupId: 'zone-1',
        moduleName: 'Social',
        accentColor: Colors.deepPurple,
        gateway: gateway,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Group membership is required.'), findsOneWidget);
    expect(find.text('secret'), findsNothing);
    expect(find.byKey(const Key('group_composer')), findsNothing);
  });

  testWidgets('group send waits for confirmation and retries failure',
      (tester) async {
    final gateway = _GroupGateway(const GroupMessagingSnapshot(
      groupId: 'zone-1',
      title: 'Travel Friends',
      status: GroupMessagingStatus.ready,
    ));
    await tester.pumpWidget(MaterialApp(
      home: GroupMessagingScreen(
        groupId: 'zone-1',
        moduleName: 'Social',
        accentColor: Colors.deepPurple,
        gateway: gateway,
      ),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('group_composer')), 'Hello');
    await tester.tap(find.byKey(const Key('group_send')));
    await tester.pumpAndSettle();
    expect(find.text('Message could not be sent. Retry.'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    gateway.accept = true;
    await tester.tap(find.byKey(const Key('group_send')));
    await tester.pumpAndSettle();
    expect(gateway.sends, 2);
    expect(find.text('Hello'), findsNothing);
    expect(find.text('No group messages yet.'), findsOneWidget);
  });

  testWidgets('live preview stays unavailable without a media service',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: LiveStreamingScreen(
        role: LiveStreamRole.host,
        status: LiveStreamStatus.preview,
        title: 'Travel Friends',
        hasSessionAuthority: true,
        hasMediaPermission: true,
      ),
    ));
    expect(
        find.text('Live streaming is currently unavailable.'), findsOneWidget);
    expect(find.byKey(const Key('live_stream_start')), findsNothing);
  });

  testWidgets('report form never claims success before positive result',
      (tester) async {
    var accepted = false;
    var attempts = 0;
    await tester.pumpWidget(MaterialApp(
      home: SafetyReportScreen(
        module: AndrilModuleType.social,
        targetId: 'member-1',
        targetLabel: 'Member',
        onSubmit: (_) async {
          attempts++;
          return accepted;
        },
      ),
    ));
    await tester.tap(find.byKey(const Key('safety_report_submit')));
    await tester.pump();
    expect(find.text('Select a reason for reporting.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('safety_report_reason')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spam or scam').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('safety_report_submit')));
    await tester.tap(find.byKey(const Key('safety_report_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Report could not be submitted. Please retry.'),
        findsOneWidget);
    accepted = true;
    await tester.ensureVisible(find.byKey(const Key('safety_report_submit')));
    await tester.tap(find.byKey(const Key('safety_report_submit')));
    await tester.pumpAndSettle();
    expect(find.text('Report submitted for review.'), findsOneWidget);
    expect(attempts, 2);
  });
}
