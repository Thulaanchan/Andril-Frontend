import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/features/common/ai_chat/domain/ai_chat_models.dart';
import 'package:andril_mobile/features/common/ai_chat/presentation/screens/learning_ai_chat_screen.dart';

import '../../shared_core/onboarding/visual_test_font.dart';

void main() {
  testWidgets('Learning AI revised empty state visual review', (tester) async {
    await loadVisualTestFont();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final boundary = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      theme: visualTestTheme,
      home: RepaintBoundary(
        key: boundary,
        child: const LearningAiChatScreen(
          currentUserId: 'visual-learning-profile',
          ownerLearningProfileId: 'visual-learning-profile',
          initialConversation: AiConversation(
            conversationId: 'visual-conversation',
            ownerLearningProfileId: 'visual-learning-profile',
            hasAcceptedPrivacyNotice: true,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('empty_chat_heading')), findsOneWidget);
    expect(tester.takeException(), isNull);
    final output = Platform.environment['VISUAL_REVIEW_DIR'];
    if (output == null || output.isEmpty) return;
    await tester.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final folder = await Directory(output).create(recursive: true);
      await File('${folder.path}/ai-chat-revised.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  });
}
