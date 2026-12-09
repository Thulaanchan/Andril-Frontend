import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/live_streaming/domain/live_stream_models.dart';
import 'package:andril_mobile/features/common/live_streaming/presentation/live_stream_route_factory.dart';
import 'package:andril_mobile/features/common/live_streaming/presentation/live_streaming_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const fixture = LiveStreamPreview(
  id: 'test-stream',
  module: AndrilModuleType.learning,
  title: 'Study together',
  hostName: 'Fixture host',
  viewerCount: 7,
  messages: ['Fixture chat'],
  previewGiftsEligible: true,
);

Future<void> mount(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: child));
}

void main() {
  for (final module in AndrilModuleType.values) {
    testWidgets('$module production discovery remains unavailable',
        (tester) async {
      await mount(tester, LiveStreamDiscoveryScreen(module: module));
      expect(find.text('Live streaming is unavailable.'), findsOneWidget);
      expect(find.textContaining('PROPOSED UI'), findsNothing);
    });
  }

  testWidgets('discovery filters preview streams by module', (tester) async {
    const other = LiveStreamPreview(
        id: 'other',
        module: AndrilModuleType.social,
        title: 'Private dating stream',
        hostName: 'Other');
    await mount(
        tester,
        const LiveStreamDiscoveryScreen(
            module: AndrilModuleType.learning,
            previewMode: true,
            eligible: true,
            previewStreams: [fixture, other]));
    expect(find.text('Study together'), findsOneWidget);
    expect(find.text('Private dating stream'), findsNothing);
  });

  testWidgets(
      'host setup is locked in production and starts local preview only',
      (tester) async {
    await mount(tester,
        const LiveStreamHostSetupScreen(module: AndrilModuleType.hobbies));
    expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('start_stream')))
            .onPressed,
        isNull);
    await tester.pumpWidget(const MaterialApp(
        home: LiveStreamHostSetupScreen(
            module: AndrilModuleType.hobbies,
            previewMode: true,
            eligible: true)));
    await tester.enterText(find.byType(TextField), 'Garden live');
    await tester.pump();
    await tester.tap(find.byKey(const Key('start_stream')));
    await tester.pumpAndSettle();
    expect(find.textContaining('no broadcast or camera feed'), findsOneWidget);
    expect(find.text('Garden live'), findsOneWidget);
    await tester.tap(find.text('End stream'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End preview'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Stream summary'), findsOneWidget);
  });

  testWidgets('viewer joins, sends fixture chat and can leave', (tester) async {
    await mount(tester,
        ActiveViewerStreamScreen.preview(stream: fixture, eligible: true));
    expect(find.text('Join preview'), findsOneWidget);
    await tester.tap(find.text('Join preview'));
    await tester.pump();
    expect(find.text('Fixture chat'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.tap(find.byTooltip('Send preview message'));
    await tester.pump();
    expect(find.text('Preview viewer: Hello'), findsOneWidget);
    await tester.tap(find.text('Leave preview'));
    await tester.pump();
    expect(find.text('Join preview'), findsOneWidget);
  });

  testWidgets('eligible fixture gift opens picker without transacting',
      (tester) async {
    await mount(tester,
        ActiveViewerStreamScreen.preview(stream: fixture, eligible: true));
    await tester.tap(find.text('Join preview'));
    await tester.pump();
    await tester.tap(find.text('Gift preview'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gift_picker_sheet')), findsOneWidget);
    expect(
        tester.widget<Text>(find.byKey(const Key('coin_balance'))).data, '0');
    await tester.tap(find.byKey(const Key('gift_tile_0')));
    await tester.pumpAndSettle();
    expect(find.text('Preview only · no gift sent or coins charged.'),
        findsOneWidget);
  });

  testWidgets('preview content is removed when module scope changes',
      (tester) async {
    await mount(tester,
        ActiveViewerStreamScreen.preview(stream: fixture, eligible: true));
    await tester.pumpWidget(const MaterialApp(
        home: ActiveViewerStreamScreen(
            module: AndrilModuleType.hobbies, eligible: true)));
    await tester.pump();
    expect(find.textContaining('no broadcast or camera feed'), findsNothing);
    expect(find.text('This stream is unavailable or access was denied.'),
        findsOneWidget);
  });

  testWidgets('unavailable and access denied states are distinct',
      (tester) async {
    await mount(
        tester,
        const StreamUnavailableScreen(
            module: AndrilModuleType.social,
            state: LiveStreamUiState.accessDenied));
    expect(find.text('Access denied. Stream eligibility was not confirmed.'),
        findsOneWidget);
  });

  test('production route factory returns fail-closed screen types', () {
    const routes = LiveStreamRouteFactory();
    for (final module in AndrilModuleType.values) {
      expect(routes.discovery(module), isA<StreamUnavailableScreen>());
      expect(routes.hostSetup(module), isA<LiveStreamHostSetupScreen>());
      expect(routes.host(module), isA<ActiveHostStreamScreen>());
      expect(routes.viewer(module), isA<ActiveViewerStreamScreen>());
      expect(routes.summary(module), isA<StreamEndSummaryScreen>());
    }
  });
}
