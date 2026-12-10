import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final phase = Platform.environment['M3_VISUAL_PHASE'] ?? 'after';
  if (!{'before', 'after'}.contains(phase))
    throw StateError('Invalid visual phase');
  final directory = Directory('build/m3_independent/$phase');
  await directory.create(recursive: true);
  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      await File('${directory.path}/$name.png').writeAsBytes(bytes);
      return bytes.isNotEmpty;
    },
  );
}
