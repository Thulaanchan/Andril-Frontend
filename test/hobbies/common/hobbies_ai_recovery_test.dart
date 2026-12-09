import 'dart:async';

import 'package:andril_mobile/features/hobbies/shared_integrations/presentation/widgets/hobbies_ai_assistant_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final premium in [false, true]) {
    testWidgets(
        'AI rejects 501 characters for premium=$premium before dispatch',
        (tester) async {
      var submitted = false;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: HobbiesAiAssistantSheet(
        isAvailable: true,
        isPremium: premium,
        onSubmitPrompt: (_) async {
          submitted = true;
          return 'Synthetic answer';
        },
      ))));
      tester
          .widget<TextField>(find.byKey(const Key('hobbies_ai_prompt_field')))
          .controller!
          .text = 'a' * 501;
      await tester.tap(find.byKey(const Key('hobbies_ai_send_button')));
      await tester.pump();
      expect(submitted, isFalse);
      expect(
          find.textContaining('Messages are limited to 500'), findsOneWidget);
    });
    testWidgets('AI accepts exactly 500 characters for premium=$premium',
        (tester) async {
      String? submitted;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: HobbiesAiAssistantSheet(
        isAvailable: true,
        isPremium: premium,
        onSubmitPrompt: (prompt) async {
          submitted = prompt;
          return 'Synthetic answer';
        },
      ))));
      await tester.enterText(
          find.byKey(const Key('hobbies_ai_prompt_field')), 'a' * 500);
      await tester.tap(find.byKey(const Key('hobbies_ai_send_button')));
      await tester.pump();
      expect(submitted?.length, 500);
      expect(find.text('Synthetic answer'), findsOneWidget);
    });
  }
  testWidgets(
      'AI restores failed prompt for retry and suppresses duplicate sends',
      (tester) async {
    final response = Completer<String>();
    var sends = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HobbiesAiAssistantSheet(
      isAvailable: true,
      onSubmitPrompt: (_) {
        sends++;
        return response.future;
      },
    ))));
    final field = find.byKey(const Key('hobbies_ai_prompt_field'));
    final send = find.byKey(const Key('hobbies_ai_send_button'));
    await tester.enterText(field, 'Find hobby ideas');
    await tester.tap(send);
    await tester.pump();
    await tester.tap(send);
    expect(sends, 1);
    response.completeError(StateError('private error'));
    await tester.pump();
    expect(
        tester.widget<TextField>(field).controller!.text, 'Find hobby ideas');
    expect(find.textContaining('AI response failed'), findsOneWidget);
    expect(find.textContaining('private error'), findsNothing);
  });

  testWidgets('blank AI input has a validation message', (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: HobbiesAiAssistantSheet())));
    await tester.tap(find.byKey(const Key('hobbies_ai_send_button')));
    await tester.pump();
    expect(find.text('Enter a message before sending.'), findsOneWidget);
  });

  testWidgets(
      'empty AI responses display failure instead of a successful answer',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HobbiesAiAssistantSheet(
      isAvailable: true,
      onSubmitPrompt: (_) async => ' ',
    ))));
    await tester.enterText(
        find.byKey(const Key('hobbies_ai_prompt_field')), 'Hello');
    await tester.tap(find.byKey(const Key('hobbies_ai_send_button')));
    await tester.pump();
    expect(find.textContaining('AI response failed'), findsOneWidget);
  });
}
