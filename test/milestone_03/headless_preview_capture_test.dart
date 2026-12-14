import 'dart:io';

import 'package:andril_mobile/shared_core/authentication/login/screens/login_screen.dart';
import '../shared_core/authentication/test_doubles/mock_auth_repository.dart';
import 'package:andril_mobile/shared_core/module_activation/domain/entities/starter_module.dart';
import 'package:andril_mobile/shared_core/module_activation/domain/repositories/starter_module_repository.dart';
import 'package:andril_mobile/shared_core/module_activation/domain/entities/starter_selection_result.dart';
import 'package:andril_mobile/shared_core/module_activation/presentation/screens/starter_module_selection_screen.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/screens/welcome_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/onboarding/visual_test_font.dart';
import 'preview_capture.dart';

class _StaticStarterModules implements StarterModuleRepository {
  @override
  Future<List<StarterModule>> getAvailableModules() async =>
      StarterModule.defaults;

  @override
  Future<StarterSelectionResult> selectStarterModule({
    required String moduleId,
    bool socialConsentConfirmed = false,
  }) async =>
      StarterSelectionResult(
        selectedModuleId: moduleId,
        isSuccess: false,
        errorMessage: 'preview-only',
      );
}

void main() {
  setUpAll(loadVisualTestFont);

  testWidgets('captures signed-out welcome (test data)', (tester) async {
    await captureMilestone03Preview(
      tester: tester,
      child: const WelcomeScreen(),
      fileName: 'signed_out_welcome.png',
    );
    expect(
      File(
        '${milestone03PreviewDirectory().path}/signed_out_welcome.png',
      ).existsSync(),
      isTrue,
    );
  });

  testWidgets('captures login screen (mock auth)', (tester) async {
    await captureMilestone03Preview(
      tester: tester,
      child: LoginScreen(authRepository: MockAuthRepository()),
      fileName: 'login_mock_auth.png',
    );
    expect(
      File('${milestone03PreviewDirectory().path}/login_mock_auth.png')
          .existsSync(),
      isTrue,
    );
  });

  testWidgets('captures session loading bootstrap', (tester) async {
    await captureMilestone03Preview(
      tester: tester,
      child: const _BootstrapMessage(null),
      fileName: 'session_loading.png',
    );
    expect(
      File('${milestone03PreviewDirectory().path}/session_loading.png')
          .existsSync(),
      isTrue,
    );
  });

  testWidgets('captures handoff error scaffold', (tester) async {
    await captureMilestone03Preview(
      tester: tester,
      child: Scaffold(
        appBar: AppBar(title: const Text('ANDRIL')),
        body: const Center(
          child: Text(
            'Account verification unavailable. Please try again.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
      fileName: 'session_handoff_error.png',
    );
    expect(
      File('${milestone03PreviewDirectory().path}/session_handoff_error.png')
          .existsSync(),
      isTrue,
    );
  });

  testWidgets('captures starter module selection (static repo)', (tester) async {
    await captureMilestone03Preview(
      tester: tester,
      child: StarterModuleSelectionScreen(
        repository: _StaticStarterModules(),
        isSocialAuthorizedByServer: false,
      ),
      fileName: 'starter_module_selection.png',
    );
    expect(
      File('${milestone03PreviewDirectory().path}/starter_module_selection.png')
          .existsSync(),
      isTrue,
    );
  });
}

/// Mirrors [AndrilApp] bootstrap loading UI for preview only.
class _BootstrapMessage extends StatelessWidget {
  const _BootstrapMessage(this.message);
  final String? message;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ANDRIL')),
        body: Center(
          child: message == null
              ? const CircularProgressIndicator(
                  semanticsLabel: 'Restoring authentication',
                )
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(message!, textAlign: TextAlign.center),
                ),
        ),
      );
}