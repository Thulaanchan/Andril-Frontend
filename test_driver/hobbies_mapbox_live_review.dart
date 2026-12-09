// Real Android input is required for the native platform view; WidgetTester
// pointer events do not establish native double-tap / pan / annotation behavior.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final sdk =
      Platform.environment['ANDROID_HOME'] ??
      Platform.environment['ANDROID_SDK_ROOT'] ??
      r'C:\Android\Sdk';
  final adb =
      '$sdk${Platform.pathSeparator}platform-tools${Platform.pathSeparator}adb${Platform.isWindows ? '.exe' : ''}';
  final serial = Platform.environment['ANDROID_SERIAL'] ?? 'emulator-5554';
  final seen = <String>{};
  var polling = false;
  Future<void> input(List<String> args) async {
    final result = await Process.run(adb, [
      '-s',
      serial,
      'shell',
      'input',
      ...args,
    ]);
    if (result.exitCode != 0) throw StateError('Native Android input failed.');
  }

  final poll = Timer.periodic(const Duration(milliseconds: 250), (_) async {
    if (polling) return;
    polling = true;
    try {
      final result = await Process.run(adb, [
        '-s',
        serial,
        'shell',
        'run-as',
        'com.andril.mobile',
        'cat',
        'code_cache/m3_mapbox_native_input.json',
      ]);
      if (result.exitCode != 0) return;
      final request =
          jsonDecode(result.stdout as String) as Map<String, dynamic>;
      final id = request['id'] as String;
      final x = request['x'] as int;
      final y = request['y'] as int;
      if (x < 0 || y < 0 || x > 10000 || y > 10000 || !seen.add(id)) return;
      stdout.writeln('M3_NATIVE_INPUT_${request['action']}');
      switch (request['action']) {
        case 'zoom':
          // One adb shell keeps both taps inside Android's double-tap interval.
          final result = await Process.run(adb, [
            '-s',
            serial,
            'shell',
            'input tap $x $y; input tap $x $y',
          ]);
          if (result.exitCode != 0)
            throw StateError('Native double-tap failed.');
        case 'pan':
          await input(['swipe', '$x', '$y', '${x + 270}', '$y', '350']);
        case 'marker':
          await input(['tap', '$x', '$y']);
        default:
          throw StateError('Unknown native acceptance input.');
      }
    } on FormatException {
      // A read may race the test writing its next small request. Retry it.
    } finally {
      polling = false;
    }
  });

  final output = Directory('build/m3_post_pr359/screenshots');
  await output.create(recursive: true);
  try {
    await integrationDriver(
      onScreenshot: (name, bytes, [args]) async {
        await File('${output.path}/$name.png').writeAsBytes(bytes);
        return bytes.isNotEmpty;
      },
    );
  } finally {
    poll.cancel();
  }
}
