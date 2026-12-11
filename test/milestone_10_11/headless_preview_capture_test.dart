import 'dart:io';

import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/module_welcome_screen.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/screens/welcome_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/onboarding/visual_test_font.dart';
import 'preview_capture.dart';

const _banner = 'TEST FIXTURE — account session security (M10/M11)';

class _SessionBootstrapMessage extends StatelessWidget {
  const _SessionBootstrapMessage(this.message);

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message ?? 'Restoring session…',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

void main() {
  setUpAll(loadVisualTestFont);

  Future<void> cap(WidgetTester tester, String file, Widget child) async {
    await captureMilestone1011Preview(
      tester: tester,
      fileName: file,
      child: child,
      banner: _banner,
    );
    expect(
      File(
        '${milestone1011PreviewDirectory().path}${Platform.pathSeparator}$file',
      ).existsSync(),
      isTrue,
    );
  }

  testWidgets('signed-out entry and session boundary states', (tester) async {
    await cap(
      tester,
      'welcome_signed_out_entry.png',
      const WelcomeScreen(),
    );
    await cap(
      tester,
      'session_unavailable_boundary.png',
      const _SessionBootstrapMessage('Authentication session unavailable.'),
    );
    await cap(
      tester,
      'module_selection_learning_fixture.png',
      ModuleWelcomeScreen.learning(
        onGetStarted: () {},
        onBackToModuleSelection: () {},
      ),
    );
  });
}