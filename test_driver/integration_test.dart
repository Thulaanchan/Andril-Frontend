import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final outputPath = Platform.environment['VISUAL_REVIEW_DIR'] ??
      'build/ANDRIL_ONBOARDING_UI_POLISH/03_AFTER_SCREENSHOTS';
  final outputDirectory = Directory(outputPath);
  outputDirectory.createSync(recursive: true);

  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      File('${outputDirectory.path}/$name.png').writeAsBytesSync(bytes);
      return true;
    },
  );
}
