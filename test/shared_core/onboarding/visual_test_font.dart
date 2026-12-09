import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Gives opt-in widget screenshots readable text on this Windows review host.
/// Production fonts and application behavior are unaffected.
Future<void> loadVisualTestFont() async {
  if (Platform.environment['VISUAL_REVIEW_DIR'] == null) return;
  final font = File(r'C:\Windows\Fonts\arial.ttf');
  if (!font.existsSync()) return;
  await ui.loadFontFromList(font.readAsBytesSync(), fontFamily: 'AndrilVisual');
  final serif = File(r'C:\Windows\Fonts\times.ttf');
  if (serif.existsSync()) {
    await ui.loadFontFromList(serif.readAsBytesSync(), fontFamily: 'serif');
  }
  final icons = File(
    r'C:\src\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
  );
  if (icons.existsSync()) {
    await ui.loadFontFromList(
      icons.readAsBytesSync(),
      fontFamily: 'MaterialIcons',
    );
  }
}

ThemeData get visualTestTheme => ThemeData(fontFamily: 'AndrilVisual');
