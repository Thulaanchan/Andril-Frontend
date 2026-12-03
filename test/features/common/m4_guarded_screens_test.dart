import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/live_streaming/presentation/live_streaming_screen.dart';
import 'package:andril_mobile/features/common/safety_reporting/presentation/safety_report_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
