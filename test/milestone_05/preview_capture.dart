import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/onboarding/visual_test_font.dart';

Directory milestone05PreviewDirectory() {
  var dir = Directory.current;
  while (!File('${dir.path}${Platform.pathSeparator}pubspec.yaml').existsSync()) {
    if (dir.parent.path == dir.path) {
      throw StateError('Flutter project root not found');
    }
    dir = dir.parent;
  }
  final auditRoot = Directory(
    '${dir.parent.path}${Platform.pathSeparator}_audit${Platform.pathSeparator}previews${Platform.pathSeparator}milestone-05',
  );
  if (!auditRoot.existsSync()) {
    auditRoot.createSync(recursive: true);
  }
  return auditRoot;
}

Future<void> captureMilestone05Preview({
  required WidgetTester tester,
  required Widget child,
  required String fileName,
  ThemeData? theme,
  String? banner,
}) async {
  final repaintKey = GlobalKey();
  tester.view.physicalSize = const Size(412 * 2.0, 892 * 2.0);
  tester.view.devicePixelRatio = 2.0;
  await tester.pumpWidget(
    RepaintBoundary(
      key: repaintKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme ?? visualTestTheme,
        home: Scaffold(
          body: Column(
            children: [
              if (banner != null)
                Material(
                  color: Colors.amber.shade100,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      banner,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.runAsync(() async {
    final boundary =
        repaintKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) return;
    final file = File(
      '${milestone05PreviewDirectory().path}${Platform.pathSeparator}$fileName',
    );
    await file.writeAsBytes(byteData.buffer.asUint8List());
  });
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
}