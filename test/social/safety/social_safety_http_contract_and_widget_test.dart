import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/dependencies/registrations/social/social_dependencies.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/social/likes_matches/domain/authorization/social_access_boundary.dart';
import 'package:andril_mobile/features/social/safety/data/social_safety_repository.dart';
import 'package:andril_mobile/features/social/safety/presentation/social_safety_report_host.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../shared_core/authentication/foundation_fakes.dart';

const _target = '01234567-89ab-cdef-0123-456789abcdef';
const _report = '22234567-89ab-cdef-0123-456789abcdef';
const _reporter = '33234567-89ab-cdef-0123-456789abcdef';

class _TestSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _TestSessionSource({bool expired = false})
      : _expired = expired,
        super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'adult-safety-subject',
          ),
        );

  bool _expired;

  void expire() => _expired = true;

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'adult-safety-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: _expired
            ? DateTime.now().toUtc().subtract(const Duration(minutes: 5))
            : DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _TestAdapter implements HttpClientAdapter {
  _TestAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: const {
        'content-type': ['application/json']
      },
    );

ResponseBody _noContent() => ResponseBody.fromString('', 204);

void main() {
  late _TestSessionSource source;
  late SessionController session;
  late AndrilApiClient api;
  late Future<ResponseBody> Function(RequestOptions) handler;
  late bool allowed;
  late int calls;
  late int blockCallbacks;
  late SocialSafetyRepository repository;

  setUp(() async {
    allowed = true;
    calls = 0;
    blockCallbacks = 0;
    source = _TestSessionSource();
    session = SessionController(source);
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'social',
      authorized: true,
      setActive: true,
    );
    api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _TestAdapter((options) {
        calls++;
        return handler(options);
      }),
    );
    repository = SocialSafetyRepository(
      api: api,
      session: session,
      isAuthorized: () => allowed,
      onBlockCommitted: () => blockCallbacks++,
    );
  });

  tearDown(() {
    api.close();
    session.dispose();
  });

  group('SocialSafetyRepository HTTP contracts', () {
    test('submits Social abuse report and validates 201 Created receipt',
        () async {
      RequestOptions? seen;
      handler = (options) async {
        seen = options;
        return _json(201, {
          'reportId': _report,
          'moduleScope': 'social',
          'reportedResourceId': _target,
          'reportedResourceType': 'social_profile',
          'submittedAtUtc': '2026-12-06T12:00:00Z',
        });
      };

      final result = await repository.submitReport(
        reportId: _report,
        reportedResourceId: _target,
        reportedResourceType: SocialReportedResourceType.socialProfile,
      );

      expect(result.isSuccess, isTrue);
      expect(result.data!.reportId, _report);
      expect(result.data!.reportedResourceId, _target);
      expect(result.data!.reportedResourceType,
          SocialReportedResourceType.socialProfile);
      expect(result.data!.moduleScope, 'social');
      expect(seen!.method, 'POST');
      expect(seen!.uri.path, '/api/v1/social/safety/reports');
      expect(jsonDecode(seen!.data as String), {
        'reportId': _report,
        'reportedResourceId': _target,
        'reportedResourceType': 'social_profile',
      });
    });

    test('rejects invalid report input locally and maps server 400 safely',
        () async {
      handler = (_) async => _json(400, {'error': 'invalid_social_abuse_report'});

      final badLocal = await repository.submitReport(
        reportId: 'not-a-uuid',
        reportedResourceId: _target,
        reportedResourceType: SocialReportedResourceType.socialProfile,
      );
      expect(badLocal.isFailure, isTrue);
      expect(badLocal.failureType, SocialSafetyFailureType.badRequest);
      expect(calls, 0);

      final zeroTarget = await repository.submitReport(
        reportId: _report,
        reportedResourceId: '00000000-0000-0000-0000-000000000000',
        reportedResourceType: SocialReportedResourceType.socialProfile,
      );
      expect(zeroTarget.isFailure, isTrue);
      expect(zeroTarget.failureType, SocialSafetyFailureType.badRequest);
      expect(calls, 0);

      final badServer = await repository.submitReport(
        reportId: _report,
        reportedResourceId: _target,
        reportedResourceType: SocialReportedResourceType.socialProfile,
      );
      expect(badServer.isFailure, isTrue);
      expect(badServer.failureType, SocialSafetyFailureType.badRequest);
      expect(calls, 1);
    });

    test('retrieves authorized report status and denies unauthorized or foreign access',
        () async {
      handler = (options) async {
        expect(options.method, 'GET');
        expect(options.uri.path, '/api/v1/social/safety/reports/$_report');
        return _json(200, {
          'reportId': _report,
          'reporterProfileId': _reporter,
          'reportedResourceId': _target,
          'reportedResourceType': 'social_profile',
          'moduleScope': 'social',
          'submittedAtUtc': '2026-12-06T12:00:00Z',
        });
      };

      final ok = await repository.getReportStatus(reportId: _report);
      expect(ok.isSuccess, isTrue);
      expect(ok.data!.reporterProfileId, _reporter);

      handler = (_) async => _json(404, {'error': 'not_found'});
      final foreign = await repository.getReportStatus(reportId: _report);
      expect(foreign.isFailure, isTrue);
      expect(foreign.failureType, SocialSafetyFailureType.notFound);

      handler = (_) async => _json(403, {'error': 'forbidden'});
      final denied = await repository.getReportStatus(reportId: _report);
      expect(denied.isFailure, isTrue);
      expect(denied.failureType, SocialSafetyFailureType.forbidden);
    });

    test('rejects cross-module scope or leaked accountId in server payloads',
        () async {
      handler = (_) async => _json(201, {
            'reportId': _report,
            'moduleScope': 'learning',
            'reportedResourceId': _target,
            'reportedResourceType': 'social_profile',
            'submittedAtUtc': '2026-12-06T12:00:00Z',
          });
      final wrongModule = await repository.submitReport(
        reportId: _report,
        reportedResourceId: _target,
        reportedResourceType: SocialReportedResourceType.socialProfile,
      );
      expect(wrongModule.isFailure, isTrue);
      expect(wrongModule.failureType, SocialSafetyFailureType.serviceUnavailable);

      handler = (_) async => _json(200, {
            'reportId': _report,
            'reporterProfileId': _reporter,
            'reportedResourceId': _target,
            'reportedResourceType': 'social_profile',
            'moduleScope': 'social',
            'submittedAtUtc': '2026-12-06T12:00:00Z',
            'accountId': 'leaked-account-id',
          });
      final leakedAccount = await repository.getReportStatus(reportId: _report);
      expect(leakedAccount.isFailure, isTrue);
      expect(
          leakedAccount.failureType, SocialSafetyFailureType.serviceUnavailable);
    });

    test('commits block and unblock only on exact 204 and invalidates on block',
        () async {
      final methods = <String>[];
      handler = (options) async {
        methods.add('${options.method} ${options.uri.path}');
        return _noContent();
      };

      final blocked = await repository.blockProfile(targetProfileId: _target);
      expect(blocked.isSuccess, isTrue);
      expect(blockCallbacks, 1);

      final unblocked =
          await repository.unblockProfile(targetProfileId: _target);
      expect(unblocked.isSuccess, isTrue);
      expect(blockCallbacks, 1);
      expect(methods, [
        'PUT /api/v1/social/safety/blocks/$_target',
        'DELETE /api/v1/social/safety/blocks/$_target',
      ]);

      // HTTP 200 is not an accepted block confirmation; must fail closed.
      handler = (_) async => _json(200, {'ok': true});
      final bogus = await repository.blockProfile(targetProfileId: _target);
      expect(bogus.isFailure, isTrue);
      expect(blockCallbacks, 1);
    });

    test('supports operator restriction changes and fails closed on 403',
        () async {
      final payloads = <Object?>[];
      handler = (options) async {
        expect(options.method, 'PUT');
        expect(options.uri.path, '/api/v1/social/safety/restrictions/$_target');
        payloads.add(jsonDecode(options.data as String));
        return _noContent();
      };

      final apply = await repository.setRestriction(
        targetProfileId: _target,
        restricted: true,
      );
      final clear = await repository.setRestriction(
        targetProfileId: _target,
        restricted: false,
      );
      expect(apply.isSuccess, isTrue);
      expect(clear.isSuccess, isTrue);
      expect(payloads, [
        {'restricted': true},
        {'restricted': false},
      ]);

      handler = (_) async => _json(403, {'title': 'Forbidden'});
      final nonOperator = await repository.setRestriction(
        targetProfileId: _target,
        restricted: true,
      );
      expect(nonOperator.isFailure, isTrue);
      expect(nonOperator.failureType, SocialSafetyFailureType.forbidden);
    });

    test('prevents duplicate concurrent submission and handles network failure',
        () async {
      final pending = Completer<ResponseBody>();
      final started = Completer<void>();
      handler = (_) {
        if (!started.isCompleted) started.complete();
        return pending.future;
      };

      final first = repository.submitReport(
        reportId: _report,
        reportedResourceId: _target,
        reportedResourceType: SocialReportedResourceType.socialProfile,
      );
      final duplicate = await repository.submitReport(
        reportId: _report,
        reportedResourceId: _target,
        reportedResourceType: SocialReportedResourceType.socialProfile,
      );
      expect(duplicate.isFailure, isTrue);
      expect(duplicate.failureType, SocialSafetyFailureType.duplicateInFlight);
      await started.future;
      expect(calls, 1);

      pending.completeError(
        DioException(
          requestOptions: RequestOptions(path: '/api/v1/social/safety/reports'),
          type: DioExceptionType.connectionTimeout,
        ),
      );
      final failed = await first;
      expect(failed.isFailure, isTrue);
      expect(failed.failureType, SocialSafetyFailureType.serviceUnavailable);
    });

    test('blocks expired session, module admission loss, and suppresses late responses',
        () async {
      // 1. Expired session prevents dispatch
      source.expire();
      handler = (_) async => _noContent();
      final expired = await repository.blockProfile(targetProfileId: _target);
      expect(expired.isFailure, isTrue);
      expect(expired.failureType, SocialSafetyFailureType.unauthorized);
      expect(calls, 0);
      expect(blockCallbacks, 0);

      // Restore valid credential, lose Social module admission before dispatch
      source = _TestSessionSource();
      session = SessionController(source);
      await session.start();
      session.setModuleAdmission(
        owner: session.backendSession!,
        module: 'learning',
        authorized: true,
        setActive: true,
      );
      api = AndrilApiClient(
        AppConfig.fromValues(
          environment: 'testing',
          supabaseUrl: 'https://synthetic.supabase.co',
          publicKey: 'sb_publishable_synthetic',
          apiBaseUrl: 'https://api.example.invalid',
        ),
        session,
        adapter: _TestAdapter((options) {
          calls++;
          return handler(options);
        }),
      );
      repository = SocialSafetyRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
        onBlockCommitted: () => blockCallbacks++,
      );
      final wrongModule =
          await repository.blockProfile(targetProfileId: _target);
      expect(wrongModule.isFailure, isTrue);
      expect(wrongModule.failureType, SocialSafetyFailureType.forbidden);
      expect(calls, 0);

      // 2. Late response suppressed when admission is lost in-flight
      session.setModuleAdmission(
        owner: session.backendSession!,
        module: 'social',
        authorized: true,
        setActive: true,
      );
      final pending = Completer<ResponseBody>();
      handler = (_) => pending.future;
      final inFlight = repository.blockProfile(targetProfileId: _target);
      allowed = false;
      pending.complete(_noContent());
      final suppressed = await inFlight;
      expect(suppressed.isFailure, isTrue);
      expect(suppressed.failureType, SocialSafetyFailureType.sessionExpired);
      expect(blockCallbacks, 0);
    });
  });

  group('SocialSafetyReportHost widget integration', () {
    testWidgets(
        'submits report with idempotent retry, checks status, blocks/unblocks, and invalidates scope',
        (tester) async {
      final seenReportIds = <String>[];
      var failFirstReport = true;
      handler = (options) async {
        if (options.method == 'POST' &&
            options.uri.path == '/api/v1/social/safety/reports') {
          final body = jsonDecode(options.data as String) as Map<String, dynamic>;
          seenReportIds.add(body['reportId'] as String);
          if (failFirstReport) {
            failFirstReport = false;
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            );
          }
          return _json(201, {
            'reportId': body['reportId'],
            'moduleScope': 'social',
            'reportedResourceId': _target,
            'reportedResourceType': 'social_profile',
            'submittedAtUtc': '2026-12-06T12:00:00Z',
          });
        }
        if (options.method == 'GET' &&
            options.uri.path.startsWith('/api/v1/social/safety/reports/')) {
          final id = options.uri.path.split('/').last;
          return _json(200, {
            'reportId': id,
            'reporterProfileId': _reporter,
            'reportedResourceId': _target,
            'reportedResourceType': 'social_profile',
            'moduleScope': 'social',
            'submittedAtUtc': '2026-12-06T12:00:00Z',
          });
        }
        if (options.uri.path == '/api/v1/social/safety/blocks/$_target' &&
            (options.method == 'PUT' || options.method == 'DELETE')) {
          return _noContent();
        }
        if (options.uri.path == '/api/v1/social/safety/restrictions/$_target' &&
            options.method == 'PUT') {
          return _noContent();
        }
        return _json(500, {'error': 'unexpected'});
      };

      final scope = SocialDependenciesScope(
        sessionController: session,
        isSocialOptedIn: true,
        accessEvidence: SocialAccessEvidence.authorized(
          userId: 'adult-safety-subject',
        ),
        apiClient: api,
      );
      var scopeInvalidations = 0;
      scope.notificationAuthorizationChanges.addListener(() {
        scopeInvalidations++;
      });
      final scopeRepo = scope.createSocialSafetyRepository()!;

      await tester.pumpWidget(
        MaterialApp(
          home: SocialSafetyReportHost(
            repository: scopeRepo,
            targetProfileId: _target,
            targetLabel: 'Synthetic Member',
            isAuthorized: () =>
                allowed && !scope.isDisposed && scope.isSocialAuthorized,
            authorizationChanges: Listenable.merge(
                [session, scope.notificationAuthorizationChanges]),
            allowOperatorRestrictionControls: true,
          ),
        ),
      );

      // Select reason and submit -> first attempt fails, draft retained
      await tester.tap(find.byKey(const Key('safety_report_reason')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spam or scam').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('safety_report_submit')));
      await tester.tap(find.byKey(const Key('safety_report_submit')));
      await tester.pumpAndSettle();
      expect(find.text('Report could not be submitted. Please retry.'),
          findsOneWidget);

      // Retry reuses exact same idempotent reportId and succeeds
      await tester.tap(find.byKey(const Key('safety_report_submit')));
      await tester.pumpAndSettle();
      expect(find.text('Report submitted for review.'), findsOneWidget);
      expect(seenReportIds.length, 2);
      expect(seenReportIds[0], seenReportIds[1]);

      // Check authorized report status
      await tester
          .ensureVisible(find.byKey(const Key('safety_report_check_status')));
      await tester.tap(find.byKey(const Key('safety_report_check_status')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('safety_report_lookup_status')),
          findsOneWidget);

      // Confirm block -> invalidates scope & reveals unblock
      await tester.ensureVisible(find.byKey(const Key('safety_report_block')));
      await tester.tap(find.byKey(const Key('safety_report_block')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();
      expect(find.text('Member blocked.'), findsOneWidget);
      expect(scopeInvalidations, 1);

      // Confirm unblock
      await tester
          .ensureVisible(find.byKey(const Key('safety_report_unblock')));
      await tester.tap(find.byKey(const Key('safety_report_unblock')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unblock'));
      await tester.pumpAndSettle();
      expect(find.text('Member unblocked.'), findsOneWidget);

      // Apply restriction (operator-enabled control)
      await tester
          .ensureVisible(find.byKey(const Key('safety_report_restrict')));
      await tester.tap(find.byKey(const Key('safety_report_restrict')));
      await tester.pumpAndSettle();
      expect(find.text('Restriction applied.'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      scope.dispose();
    });
  });
}
