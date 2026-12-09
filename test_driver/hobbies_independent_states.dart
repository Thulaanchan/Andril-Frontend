import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final sdk = Platform.environment['ANDROID_HOME'] ?? r'C:\Android\Sdk';
  final adb =
      '$sdk${Platform.pathSeparator}platform-tools${Platform.pathSeparator}adb.exe';
  Future<ProcessResult> run(List<String> arguments) =>
      Process.run(adb, ['-s', 'emulator-5554', ...arguments]);
  await run([
    'shell',
    'run-as',
    'com.andril.mobile',
    'rm',
    '-f',
    'code_cache/m3_independent_permission.json',
    'code_cache/m3_independent_camera_granted',
  ]);
  var polling = false;
  var granted = false;
  Object? failure;
  final poll = Timer.periodic(const Duration(milliseconds: 250), (_) async {
    if (polling || granted) return;
    polling = true;
    try {
      final result = await run([
        'shell',
        'run-as',
        'com.andril.mobile',
        'cat',
        'code_cache/m3_independent_permission.json',
      ]);
      if (result.exitCode != 0) return;
      final request =
          jsonDecode(result.stdout as String) as Map<String, dynamic>;
      if (request['action'] != 'grant-camera') return;
      for (final args in [
        [
          'shell',
          'pm',
          'clear-permission-flags',
          'com.andril.mobile',
          'android.permission.CAMERA',
          'user-fixed',
          'user-set',
        ],
        [
          'shell',
          'pm',
          'grant',
          'com.andril.mobile',
          'android.permission.CAMERA',
        ],
        [
          'shell',
          'run-as',
          'com.andril.mobile',
          'touch',
          'code_cache/m3_independent_camera_granted',
        ],
      ]) {
        if ((await run(args)).exitCode != 0)
          throw StateError('Isolated emulator permission transition failed');
      }
      granted = true;
    } on FormatException {
      /* Request write may still be in progress. */
    } catch (error) {
      failure = error;
    } finally {
      polling = false;
    }
  });
  final output = Directory('build/m3_independent/after_states');
  await output.create(recursive: true);
  try {
    await integrationDriver(
      onScreenshot: (name, bytes, [args]) async {
        await File('${output.path}/$name.png').writeAsBytes(bytes);
        return bytes.isNotEmpty;
      },
    );
    if (failure != null)
      throw StateError('Native emulator acceptance driver failed');
  } finally {
    poll.cancel();
  }
}
