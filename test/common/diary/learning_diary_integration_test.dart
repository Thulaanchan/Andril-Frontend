import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/diary/data/learning_diary_repository.dart';
import 'package:andril_mobile/features/common/diary/domain/diary_models.dart';
import '../../learning/documents/learning_document_integration_test.dart'
    show Source, Transport, jsonResponse;
import '../../shared_core/authentication/foundation_fakes.dart';

void main() {
  late Source source;
  late SessionController session;
  late Transport http;
  late AndrilApiClient api;
  late LearningDiaryRepository repo;
  final day = DateTime.utc(2026, 11, 29);
  Map<String, Object?> entry() => {
        'date': '2026-11-29',
        'reflection': {'title': 'Private', 'body': 'Reflection'},
        'plans': <Object>[]
      };
  setUp(() async {
    source = Source();
    session = SessionController(source);
    await session.start();
    http = Transport();
    api = AndrilApiClient(
        AppConfig.fromValues(
            environment: 'development',
            supabaseUrl: 'https://synthetic.supabase.co',
            publicKey: 'sb_publishable_synthetic',
            apiBaseUrl: 'https://andril.invalid'),
        session,
        adapter: http);
    repo = LearningDiaryRepository(api, session, 'server-learning-profile');
  });
  tearDown(() async {
    repo.dispose();
    api.close();
    session.dispose();
    await source.signals.close();
  });
  test(
      'literal calendar query and entry owner are scoped to current Learning session',
      () async {
    http.reply = (r) => jsonResponse(
        200,
        r.uri.path == '/api/learning/diary'
            ? {
                'dates': ['2026-11-29']
              }
            : entry());
    expect(await repo.calendar(day, day), [day]);
    expect(http.calls.first.uri.queryParameters,
        {'from': '2026-11-29', 'through': '2026-11-29'});
    final saved = await repo.read(day);
    expect(saved!.ownerModuleProfileId, 'server-learning-profile');
    expect(saved.module, 'learning');
    expect(saved.reflection!.body, 'Reflection');
  });
  test(
      'create edit and delete require confirmed responses and send no owner or module fields',
      () async {
    http.reply = (_) => jsonResponse(200, null);
    final value = ModuleDiaryEntry.create(
        ownerModuleProfileId: 'server-learning-profile',
        module: 'learning',
        date: day,
        reflection: const DiaryReflection(body: 'Reflection'));
    await repo.save(value, exists: false);
    await repo.save(value, exists: true);
    await repo.delete(day);
    expect(http.calls.map((r) => r.method), ['POST', 'PUT', 'DELETE']);
    final body = jsonDecode(http.calls.first.data as String) as Map;
    expect(body.keys.toSet(), {'reflection', 'plans'});
    expect(http.calls.first.followRedirects, isFalse);
  });
  test(
      'missing entry is empty while denial unavailable and conflict never become successful saves',
      () async {
    http.reply = (_) => jsonResponse(404, null);
    expect(await repo.read(day), isNull);
    for (final code in [403, 409, 503, 302]) {
      http.reply = (_) => jsonResponse(code, null);
      await expectLater(
          repo.save(
              ModuleDiaryEntry.create(
                  ownerModuleProfileId: 'server-learning-profile',
                  module: 'learning',
                  date: day),
              exists: true),
          throwsA(isA<HandoffFailure>()));
    }
    expect(http.calls.length, 5);
  });
  test('invalid dates and cross-module writes are rejected before dispatch',
      () async {
    for (final date in ['2026-02-30', '../other', '2026-11-29?owner=other']) {
      await expectLater(
          api.requestLearningDiary('GET', session.backendSession!, date: date),
          throwsArgumentError);
    }
    await expectLater(
        repo.save(
            ModuleDiaryEntry.create(
                ownerModuleProfileId: 'foreign', module: 'social', date: day),
            exists: false),
        throwsArgumentError);
    expect(http.calls, isEmpty);
  });
  test(
      'mismatched entry date and duplicate calendar values cannot release private data',
      () async {
    http.reply = (_) => jsonResponse(200, {...entry(), 'date': '2026-11-28'});
    await expectLater(repo.read(day), throwsFormatException);
    http.reply = (_) => jsonResponse(200, {
          'dates': ['2026-11-29', '2026-11-29']
        });
    await expectLater(repo.calendar(day, day), throwsFormatException);
  });
  test('logout rejects late private reads and blocks future writes', () async {
    final pending = Completer<void>();
    http.reply = (_) async {
      await pending.future;
      return jsonResponse(200, entry());
    };
    final read = repo.read(day);
    final expected = expectLater(read, throwsA(isA<HandoffFailure>()));
    await Future<void>.delayed(Duration.zero);
    source.signals.add(const SessionEvent(SessionEventKind.signedOut));
    await flushSessionWork();
    pending.complete();
    await expected;
    final count = http.calls.length;
    await expectLater(repo.delete(day), throwsA(isA<HandoffFailure>()));
    expect(http.calls.length, count);
  });
}
