import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/documents/learning_document_repository.dart';
import 'package:andril_mobile/features/learning/documents/learning_documents_screen.dart';
import 'package:andril_mobile/features/learning/portfolio_maker/data/services/learning_cv_import_api_adapter.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../shared_core/authentication/foundation_fakes.dart';

const cvId = '11111111-1111-1111-1111-111111111111';
const portfolioId = '22222222-2222-2222-2222-222222222222';
const projectId = '33333333-3333-3333-3333-333333333333';
const reviewId = '44444444-4444-4444-4444-444444444444';
String identity(int n) =>
    '55555555-5555-5555-5555-${n.toString().padLeft(12, '0')}';
Map<String, Object?> cv({bool contact = false}) => {
      'id': cvId,
      'template': 1,
      'includeContactInformation': contact,
      'sections': [
        for (var i = 1; i <= 7; i++)
          {
            'id': identity(i),
            'category': i,
            'entries': i == 6
                ? [
                    {
                      'id': identity(99),
                      'legacyText': 'PRIVATE_UNCLASSIFIED',
                      'fields': <String, String>{}
                    }
                  ]
                : <dynamic>[]
          }
      ]
    };
Map<String, Object?> portfolio() => {
      'id': portfolioId,
      'template': 1,
      'projects': [
        {
          'id': projectId,
          'title': 'Selected title',
          'description': 'Selected description',
          'mediaReferences': ['https://private.invalid/media'],
          'externalLinks': ['https://private.invalid/link']
        }
      ]
    };
ResponseBody jsonResponse(int code, Object? value) =>
    ResponseBody.fromString(value == null ? '' : jsonEncode(value), code,
        headers: {
          'content-type': ['application/json']
        });

class Transport implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  late FutureOr<ResponseBody> Function(RequestOptions) reply;
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add(options);
    return reply(options);
  }

  @override
  void close({bool force = false}) {}
}

class Source extends FakeSessionSource implements BackendSessionSource {
  Source()
      : super(
            restored:
                const SessionEvent(SessionEventKind.initial, subject: 'owner'));
  @override
  BackendCredential? backendCredential = const BackendCredential(
      'owner', 'synthetic.a.token',
      emailConfirmed: true);
  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

void main() {
  late Source source;
  late SessionController session;
  late Transport http;
  late AndrilApiClient api;
  late LearningDocumentRepository repo;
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
    repo = LearningDocumentRepository(
        api, session, LearningCvImportRemoteDataSource(api));
  });
  tearDown(() async {
    repo.dispose();
    api.close();
    session.dispose();
    await source.signals.close();
  });
  test(
      'private document list/open/create use exact paths and no client ownership',
      () async {
    http.reply = (r) {
      expect(r.headers['Authorization'], 'Bearer synthetic.a.token');
      if (r.method == 'POST') {
        expect(jsonDecode(r.data as String), {'template': 1});
        return jsonResponse(200, {'id': cvId});
      }
      return jsonResponse(
          200,
          r.path.endsWith('/$cvId')
              ? cv()
              : {
                  'ids': [cvId]
                });
    };
    expect(await repo.list(LearningDocumentKind.cv), [cvId]);
    final d = await repo.open(LearningDocumentKind.cv, cvId);
    expect(d.sections.length, 7);
    expect(d.contact, false);
    expect(d.sections[5].entries.single.fields, isEmpty);
    expect(await repo.create(LearningDocumentKind.cv, 1), cvId);
    expect(http.calls.every((r) => r.uri.host == 'andril.invalid'), true);
  });
  test(
      'structured save uses explicit approved names and preserves unclassified entries',
      () async {
    http.reply = (r) {
      final body = jsonDecode(r.data as String);
      expect(body, {
        'entries': [
          {
            'id': identity(99),
            'fields': {'ProjectTitle': 'Explicitly reviewed'}
          }
        ]
      });
      expect(r.path.endsWith('/sections/Projects/structured'), true);
      return jsonResponse(200, {'outcome': 'Available'});
    };
    await repo.fields(cvId, 'Projects', identity(99),
        {'ProjectTitle': 'Explicitly reviewed'});
    expect(
        () => repo.fields(
            cvId, 'Projects', identity(99), {'Email': 'private@invalid.test'}),
        throwsArgumentError);
    expect(http.calls.length, 1);
  });
  test(
      'template/consent empty 200 succeeds only after a real nonreplayed mutation',
      () async {
    http.reply = (r) {
      expect(r.method, 'PUT');
      return jsonResponse(200, null);
    };
    final d = PrivateLearningDocument.parse(LearningDocumentKind.cv, cv());
    await repo.template(d, 3);
    await repo.consent(cvId, false);
    expect(http.calls.length, 2);
    expect(jsonDecode(http.calls.last.data as String),
        {'includeContactInformation': false});
    http.reply =
        (_) => jsonResponse(503, {'status': 503, 'title': 'PRIVATE_ERROR'});
    await expectLater(repo.consent(cvId, true), throwsA(isA<HandoffFailure>()));
    expect(http.calls.length, 3);
  });
  test(
      'Portfolio project editing and ordering preserve IDs/media without external fetch',
      () async {
    final d = PrivateLearningDocument.parse(
        LearningDocumentKind.portfolio, portfolio());
    http.reply = (r) => jsonResponse(200, null);
    await repo.project(portfolioId, d.projects.single, create: false);
    final body = jsonDecode(http.calls.single.data as String);
    expect(body['mediaReferences'], ['https://private.invalid/media']);
    expect(body['externalLinks'], ['https://private.invalid/link']);
    await repo.order(d, [projectId]);
    expect(jsonDecode(http.calls.last.data as String), {
      'order': [projectId]
    });
    expect(http.calls.every((r) => r.uri.host == 'andril.invalid'), true);
  });
  test(
      'import reviews exact selected identities and never sends media or links',
      () async {
    http.reply = (r) {
      final body = jsonDecode(r.data as String);
      if (r.path.endsWith('/reviews')) {
        expect(body, {
          'portfolioId': portfolioId,
          'cvId': cvId,
          'projectIds': [projectId]
        });
        return jsonResponse(200, {
          'reviewId': reviewId,
          'portfolioId': portfolioId,
          'cvId': cvId,
          'projects': [
            {
              'projectId': projectId,
              'title': 'Selected title',
              'description': 'Selected description'
            }
          ]
        });
      }
      expect(body, {'confirmed': true});
      return jsonResponse(204, null);
    };
    final review = await repo.review(portfolioId, cvId, [projectId]);
    expect(http.calls.length, 1);
    await repo.confirm(review);
    expect(http.calls.length, 2);
    expect(http.calls.last.path.endsWith('/$reviewId/confirm'), true);
  });
  test(
      'unreviewed or already-dispatched import intent cannot be confirmed or replayed',
      () async {
    const unreviewed = ProjectImportReviewResult(
        reviewId: reviewId,
        portfolioId: portfolioId,
        cvId: cvId,
        projects: []);
    await expectLater(repo.confirm(unreviewed), throwsA(isA<HandoffFailure>()));
    expect(http.calls, isEmpty);
    http.reply = (r) => r.path.endsWith('/reviews')
        ? jsonResponse(200, {
            'reviewId': reviewId,
            'portfolioId': portfolioId,
            'cvId': cvId,
            'projects': [
              {'projectId': projectId, 'title': 'Selected'}
            ]
          })
        : jsonResponse(503, null);
    final review = await repo.review(portfolioId, cvId, [projectId]);
    await expectLater(repo.confirm(review), throwsA(isA<HandoffFailure>()));
    final count = http.calls.length;
    await expectLater(repo.confirm(review), throwsA(isA<HandoffFailure>()));
    expect(http.calls.length, count);
  });
  testWidgets(
      'Portfolio import requires selection, server review and explicit confirmation',
      (tester) async {
    http.reply = (r) {
      if (r.path.endsWith('/confirm')) return jsonResponse(204, null);
      if (r.path.endsWith('/reviews'))
        return jsonResponse(200, {
          'reviewId': reviewId,
          'portfolioId': portfolioId,
          'cvId': cvId,
          'projects': [
            {
              'projectId': projectId,
              'title': 'SERVER_REVIEW_TITLE',
              'description': 'SERVER_REVIEW_DESCRIPTION'
            }
          ]
        });
      return jsonResponse(
          200,
          r.path.endsWith('/$portfolioId')
              ? portfolio()
              : {
                  'ids': r.path.endsWith('/cvs') ? [cvId] : [portfolioId]
                });
    };
    await tester.pumpWidget(MaterialApp(
        home: LearningDocumentsScreen(
            kind: LearningDocumentKind.portfolio, repository: repo)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Portfolio 1'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Import selected projects to CV'));
    await tester.tap(find.text('Import selected projects to CV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CV 1'));
    await tester.pumpAndSettle();
    expect(http.calls.where((r) => r.path.endsWith('/reviews')), isEmpty);
    await tester.tap(find.text('Selected title').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review selected'));
    // The operation remains busy while explicit confirmation is pending.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('SERVER_REVIEW_TITLE'), findsOneWidget);
    expect(find.text('SERVER_REVIEW_DESCRIPTION'), findsOneWidget);
    expect(http.calls.where((r) => r.path.endsWith('/confirm')), isEmpty);
    await tester.tap(find.text('Confirm import'));
    await tester.pumpAndSettle();
    expect(http.calls.where((r) => r.path.endsWith('/confirm')).length, 1);
  });
  test('mismatched import results cannot reach confirmation', () async {
    http.reply = (_) => jsonResponse(200, {
          'reviewId': reviewId,
          'portfolioId': portfolioId,
          'cvId': cvId,
          'projects': [
            {'projectId': identity(80), 'title': 'foreign'}
          ]
        });
    await expectLater(
        repo.review(portfolioId, cvId, [projectId]), throwsFormatException);
    expect(http.calls.length, 1);
  });
  test('session revocation during a request prevents private release',
      () async {
    final pending = Completer<ResponseBody>();
    http.reply = (_) => pending.future;
    final read = repo.open(LearningDocumentKind.cv, cvId);
    final rejected = expectLater(read, throwsA(isA<HandoffFailure>()));
    await Future<void>.delayed(Duration.zero);
    source.signals.add(const SessionEvent(SessionEventKind.signedOut));
    await flushSessionWork();
    pending.complete(jsonResponse(200, cv()));
    await rejected;
  });
  test('malformed or incomplete CV cannot become a private successful snapshot',
      () async {
    for (final json in [
      <String, Object?>{},
      {...cv(), 'sections': []},
      {...cv(), 'includeContactInformation': null}
    ]) {
      expect(() => PrivateLearningDocument.parse(LearningDocumentKind.cv, json),
          throwsFormatException);
    }
    http.reply = (_) => jsonResponse(200, {...cv(), 'id': portfolioId});
    await expectLater(
        repo.open(LearningDocumentKind.cv, cvId), throwsFormatException);
  });
  test('private PDF requires exact content type, signature and current session',
      () async {
    http.reply =
        (_) => ResponseBody.fromString('%PDF-1.7\nsynthetic', 200, headers: {
              'content-type': ['application/pdf']
            });
    expect(ascii.decode((await repo.pdf(cvId)).take(5).toList()), '%PDF-');
    http.reply = (_) => ResponseBody.fromString('PRIVATE_ERROR', 200, headers: {
          'content-type': ['text/html']
        });
    await expectLater(repo.pdf(cvId), throwsA(isA<HandoffFailure>()));
    http.reply = (_) => ResponseBody.fromString('not a pdf', 200, headers: {
          'content-type': ['application/pdf']
        });
    await expectLater(repo.pdf(cvId), throwsA(isA<HandoffFailure>()));
  });
  test(
      'unapproved cross-module paths, document deletion and traversal are rejected before dispatch',
      () async {
    for (final path in [
      '/api/learning/cvs/$cvId/../../diary',
      'https://foreign.invalid/api/learning/cvs',
      '/api/learning/diary/$cvId',
      '/api/learning/cvs/$cvId?owner=foreign'
    ]) {
      await expectLater(
          api.requestLearningDocument('GET', path, session.backendSession!),
          throwsArgumentError);
    }
    await expectLater(
        api.requestLearningDocument(
            'DELETE', '/api/learning/cvs/$cvId', session.backendSession!),
        throwsArgumentError);
    expect(http.calls, isEmpty);
  });
  testWidgets(
      'remote CV UI hides private content after logout and never uses a local sample',
      (tester) async {
    http.reply = (r) => jsonResponse(
        200,
        r.path.endsWith('/$cvId')
            ? cv()
            : {
                'ids': [cvId]
              });
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: LearningDocumentsScreen(
            kind: LearningDocumentKind.cv, repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('CV 1'), findsOneWidget);
    await tester.tap(find.text('CV 1'));
    await tester.pumpAndSettle();
    expect(find.text('PersonalInformation'), findsOneWidget);
    expect(find.text('PRIVATE_UNCLASSIFIED'), findsNothing);
    expect(find.text('Include contact information in output'), findsOneWidget);
    expect(tester.takeException(), isNull);
    source.signals.add(const SessionEvent(SessionEventKind.signedOut));
    await tester.pumpAndSettle();
    expect(find.text('CV 1'), findsNothing);
    expect(find.text('PersonalInformation'), findsNothing);
  });
}
