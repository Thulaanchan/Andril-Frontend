import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/discovery/data/repositories/learning_discovery_repository.dart';
import 'package:andril_mobile/features/learning/discovery/domain/entities/learning_partner_filters.dart';
import 'package:andril_mobile/features/learning/discovery/domain/repositories/i_learning_discovery_repository.dart';
import 'package:andril_mobile/features/learning/discovery/presentation/viewmodels/learning_partner_explorer_viewmodel.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../shared_core/authentication/foundation_fakes.dart';

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source() : super(restored: const SessionEvent(SessionEventKind.initial, subject: 'learner'));

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'learner', 'controlled.jwt.token', emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final Future<ResponseBody> Function(RequestOptions) reply;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) =>
      reply(options);
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body), status,
      headers: const {'content-type': ['application/json']},
    );

void main() {
  test('remote discovery follows current server module admission', () async {
    final session = SessionController(_Source());
    await session.start();
    final viewModel = LearningPartnerExplorerViewModel(
      repository: const LearningDiscoveryRepository(),
      sessionController: session,
      isLearningActivated: false,
      remoteSearch: true,
    );
    addTearDown(() {
      viewModel.dispose();
      session.dispose();
    });
    expect(viewModel.isAuthorized, isFalse);
    session.setModuleAdmission(
      owner: session.backendSession!, module: 'learning', authorized: true,
    );
    expect(viewModel.isAuthorized, isTrue);
    session.setModuleAdmission(
      owner: session.backendSession!, module: 'learning', authorized: false,
    );
    expect(viewModel.isAuthorized, isFalse);
  });

  test('Learning people HTTP maps only disclosed fields and preserves scope', () async {
    var calls = 0;
    final session = SessionController(_Source());
    await session.start();
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _Adapter((options) async {
        calls++;
        expect(options.uri.path, '/api/learning/people');
        expect(options.uri.queryParameters, {'query': 'Flutter', 'limit': '10'});
        expect(options.headers['Authorization'], 'Bearer controlled.jwt.token');
        return _json(200, {
          'outcome': 'Available',
          'people': [
            {
              'profileId': '01234567-89ab-cdef-0123-456789abcdef',
              'displayName': 'Learner A',
            },
          ],
        });
      }),
    );
    addTearDown(() {
      api.close();
      session.dispose();
    });
    final repository = LearningDiscoveryRepository(
      api: api, sessionController: session, isBackendActivated: true,
    );
    final filters = LearningPartnerFilters(searchQuery: 'Flutter');

    final denied = await repository.getCandidates(filters: filters, limit: 10);
    expect(denied.failureType, LearningDiscoveryFailureType.unauthorized);
    expect(calls, 0);

    session.setModuleAdmission(
      owner: session.backendSession!, module: 'learning', authorized: true,
    );
    final result = await repository.getCandidates(filters: filters, limit: 10);
    expect(result.isSuccess, isTrue);
    expect(result.data, hasLength(1));
    expect(result.data!.single.id, '01234567-89ab-cdef-0123-456789abcdef');
    expect(result.data!.single.skillsToShare, isEmpty);
    expect(result.data!.single.languages, isEmpty);
    expect(result.data!.single.proficiencyLevel, isEmpty);
    expect(calls, 1);

    final unsupported = await repository.getCandidates(
      filters: LearningPartnerFilters(
        searchQuery: 'Flutter', selectedSkills: ['Dart'],
      ),
    );
    expect(unsupported.failureType, LearningDiscoveryFailureType.serviceUnavailable);
    expect(calls, 1);
  });
}
