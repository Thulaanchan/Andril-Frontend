import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/dependencies/registrations/learning/learning_dependencies.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/skill_exchange/data/repositories/learning_skill_exchange_repository.dart';
import 'package:andril_mobile/features/learning/skill_exchange/domain/entities/skill_exchange.dart';
import 'package:andril_mobile/features/learning/skill_exchange/domain/entities/skill_exchange_participant.dart';
import 'package:andril_mobile/features/learning/skill_exchange/presentation/screens/skill_exchange_hub_screen.dart';
import 'package:andril_mobile/features/learning/skill_exchange/presentation/widgets/learning_skill_exchange_route_entry.dart';
import 'package:andril_mobile/shared_core/account/data/account_repository.dart';
import 'package:andril_mobile/shared_core/account/data/learning_profile_binding.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/authentication/foundation_fakes.dart';

class _LearningSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _LearningSessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'learning-se-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'learning-se-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _SkillExchangeAdapter implements HttpClientAdapter {
  int getCount = 0;
  int postCount = 0;
  String? lastPath;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastPath = options.uri.path;
    if (options.method == 'GET') {
      getCount++;
      return ResponseBody.fromBytes(
        Uint8List.fromList(utf8.encode(jsonEncode({
          'outcome': 'Available',
          'activities': [
            {
              'id': '11111111-1111-4111-8111-111111111111',
              'kind': 'SkillExchange',
              'revision': {'generation': 'gen1', 'version': 1},
              'status': 'Pending',
              'offeredSkillId': 'Flutter',
              'wantedSkillId': 'Rust',
              'skillIds': <String>[],
              'commitments': <Map<String, Object?>>[],
              'goals': <Map<String, Object?>>[],
            }
          ],
        }))),
        200,
        headers: const <String, List<String>>{
          'content-type': ['application/json; charset=utf-8'],
        },
      );
    }
    postCount++;
    return ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(jsonEncode({
        'outcome': 'Saved',
        'activity': {
          'id': '22222222-2222-4222-8222-222222222222',
          'kind': 'SkillExchange',
          'revision': {'generation': 'gen1', 'version': 1},
          'status': 'Pending',
          'offeredSkillId': 'Dart',
          'wantedSkillId': 'Go',
          'skillIds': <String>[],
          'commitments': <Map<String, Object?>>[],
          'goals': <Map<String, Object?>>[],
        },
      }))),
      200,
      headers: const <String, List<String>>{
        'content-type': ['application/json; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _StubSkillExchangeRepo extends LearningSkillExchangeRepository {
  _StubSkillExchangeRepo() : super(isBackendActivated: true);

  @override
  Future<List<SkillExchange>> loadExchanges() async => [
        SkillExchange.propose(
          id: '11111111-1111-4111-8111-111111111111',
          sender: SkillExchangeParticipant(
            accountId: 'account_self',
            learningProfileId: 'learn-prof-1',
          ),
          recipient: SkillExchangeParticipant(
            accountId: 'account_peer',
            learningProfileId: 'peer-1',
          ),
          offeredSkill: 'Flutter',
          wantedSkill: 'Rust',
        ),
      ];
}

void main() {
  test(
      'LearningSkillExchangeRepository lists and proposes /api/learning/activities/SkillExchange',
      () async {
    final session = SessionController(_LearningSessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'learning',
      authorized: true,
      setActive: true,
    );

    final adapter = _SkillExchangeAdapter();
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: adapter,
    );
    final binding = LearningProfileBinding.fromJson(
      const {
        'module': 'learning',
        'profileId': '11111111-1111-4111-8111-111111111111',
        'createdAtUtc': '2026-12-06T00:00:00Z',
      },
      owner: session.backendSession!,
      account: Account.fromJson(const {
        'accountId': '22222222-2222-4222-8222-222222222222',
        'createdAtUtc': '2026-12-06T00:00:00Z',
        'updatedAtUtc': '2026-12-06T00:00:00Z',
      }),
    );
    final deps = LearningDependenciesScope(
      sessionController: session,
      apiClient: api,
      learningProfileBinding: binding,
    );
    final repo = deps.createSkillExchangeRepository();

    final list = await repo.loadExchanges();
    expect(adapter.getCount, 1);
    expect(adapter.lastPath, '/api/learning/activities/SkillExchange');
    expect(list.single.offeredSkill, 'Flutter');

    final created = await repo.proposeExchange(
      offeredSkillId: 'Dart',
      wantedSkillId: 'Go',
    );
    expect(adapter.postCount, 1);
    expect(created.offeredSkill, 'Dart');
    expect(created.wantedSkill, 'Go');

    deps.dispose();
    session.dispose();
  });

  testWidgets('LearningSkillExchangeRouteEntry renders SkillExchangeHubScreen',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LearningSkillExchangeRouteEntry(
          repositoryBuilder: _StubSkillExchangeRepo.new,
          currentUserId: 'learn-prof-1',
          isLearningActivated: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(SkillExchangeHubScreen), findsOneWidget);
    final hub = tester.widget<SkillExchangeHubScreen>(
      find.byType(SkillExchangeHubScreen),
    );
    expect(hub.isUnavailable, isFalse);
    expect(hub.initialExchanges, hasLength(1));
  });
}
