import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/gallery/data/datasources/http_hobbies_gallery_data_source.dart';
import 'package:andril_mobile/features/hobbies/gallery/data/repositories/hobbies_gallery_repository_impl.dart';
import 'package:andril_mobile/features/hobbies/gallery/domain/usecases/get_hobbies_gallery_media_usecase.dart';
import 'package:andril_mobile/features/hobbies/gallery/presentation/viewmodels/hobbies_gallery_viewmodel.dart';
import 'package:andril_mobile/features/hobbies/presentation/screens/hobbies_gallery_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../shared_core/authentication/foundation_fakes.dart';

const _photoId = '11111111-1111-4111-8111-111111111111';

class _HobbiesSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _HobbiesSessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'hobbies-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'hobbies-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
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

ResponseBody _jsonResponse(int statusCode, Object? body) {
  final headers = statusCode == 204
      ? <String, List<String>>{}
      : <String, List<String>>{
          'content-type': ['application/json; charset=utf-8'],
        };
  final bytes = statusCode == 204
      ? Uint8List(0)
      : Uint8List.fromList(utf8.encode(jsonEncode(body)));
  return ResponseBody.fromBytes(bytes, statusCode, headers: headers);
}

Future<SessionController> _createAuthorizedHobbiesSession({
  String activeModule = 'hobbies',
}) async {
  final source = _HobbiesSessionSource();
  final controller = SessionController(source);
  await controller.start();
  controller.setModuleAdmission(
    owner: controller.backendSession!,
    module: activeModule,
    authorized: true,
    setActive: true,
  );
  return controller;
}

AppConfig _testConfig() => AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://api.example.invalid',
    );

void main() {
  group('HttpHobbiesGalleryDataSource', () {
    test('lists gallery photos and drives HobbiesGalleryViewModel to populated',
        () async {
      final session = await _createAuthorizedHobbiesSession();
      final requests = <RequestOptions>[];
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((options) async {
          requests.add(options);
          return _jsonResponse(200, [
            {
              'id': _photoId,
              'title': 'Clay Vase',
              'description': 'First wheel throw',
              'category': 'Pottery',
              'mediaType': 'image/jpeg',
              'createdAtUtc': '2026-12-01T10:00:00Z',
              'isPrivate': true,
              'isCover': true,
            },
          ]);
        }),
      );

      final dataSource = HttpHobbiesGalleryDataSource(
        sessionController: session,
        apiClient: api,
      );
      final vm = HobbiesGalleryViewModel(
        GetHobbiesGalleryMediaUseCase(HobbiesGalleryRepositoryImpl(dataSource)),
      );

      await vm.load();

      expect(requests, hasLength(1));
      expect(requests.single.method, 'GET');
      expect(requests.single.uri.path, '/api/v1/hobbies/gallery');
      expect(requests.single.headers['Authorization'],
          'Bearer controlled.jwt.token');
      expect(vm.status, HobbiesGalleryStatus.populated);
      expect(vm.items, hasLength(1));
      expect(vm.items.single.id, _photoId);
      expect(vm.items.single.title, 'Clay Vase');
      expect(vm.items.single.caption, 'First wheel throw');
      expect(vm.items.single.hobbyTag, 'Pottery');
      api.close();
      session.dispose();
    });

    test('executes access, title, cover, and delete routes', () async {
      final session = await _createAuthorizedHobbiesSession();
      final calls = <String>[];
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((options) async {
          calls.add('${options.method} ${options.uri.path}');
          if (options.uri.path.endsWith('/access')) {
            return _jsonResponse(200, {
              'mediaId': _photoId,
              'signedUrl': 'https://storage.andril.test/signed/1',
              'expiresAtUtc': '2026-12-01T10:05:00Z',
            });
          }
          return _jsonResponse(204, null);
        }),
      );

      final dataSource = HttpHobbiesGalleryDataSource(
        sessionController: session,
        apiClient: api,
      );

      final signedUrl = await dataSource.getSignedAccessUrl(_photoId);
      await dataSource.updateTitle(_photoId, 'Updated Vase');
      await dataSource.selectCover(_photoId);
      await dataSource.deleteMedia(_photoId);

      expect(signedUrl, 'https://storage.andril.test/signed/1');
      expect(calls, [
        'GET /api/v1/hobbies/gallery/$_photoId/access',
        'PATCH /api/v1/hobbies/gallery/$_photoId/title',
        'PUT /api/v1/hobbies/gallery/$_photoId/cover',
        'DELETE /api/v1/hobbies/gallery/$_photoId',
      ]);
      api.close();
      session.dispose();
    });

    test('fails closed with HobbiesGalleryAccessDeniedException on 403 or wrong module',
        () async {
      final wrongModuleSession =
          await _createAuthorizedHobbiesSession(activeModule: 'learning');
      final apiWrongModule = AndrilApiClient(
        _testConfig(),
        wrongModuleSession,
        adapter: _TestAdapter((_) async => _jsonResponse(200, [])),
      );
      final dsWrongModule = HttpHobbiesGalleryDataSource(
        sessionController: wrongModuleSession,
        apiClient: apiWrongModule,
      );
      await expectLater(
        dsWrongModule.getGalleryMedia(),
        throwsA(isA<HobbiesGalleryAccessDeniedException>()),
      );
      apiWrongModule.close();
      wrongModuleSession.dispose();

      final session = await _createAuthorizedHobbiesSession();
      final apiForbidden = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((_) async => _jsonResponse(403, {'status': 403})),
      );
      final dsForbidden = HttpHobbiesGalleryDataSource(
        sessionController: session,
        apiClient: apiForbidden,
      );
      final vm = HobbiesGalleryViewModel(
        GetHobbiesGalleryMediaUseCase(
          HobbiesGalleryRepositoryImpl(dsForbidden),
        ),
      );

      await vm.load();
      expect(vm.status, HobbiesGalleryStatus.denied);
      expect(vm.isRevoked, isTrue);
      expect(vm.items, isEmpty);
      apiForbidden.close();
      session.dispose();
    });
  });
}
