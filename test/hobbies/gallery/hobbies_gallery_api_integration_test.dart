import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/gallery/data/datasources/hobbies_gallery_api_data_source.dart';
import 'package:andril_mobile/features/hobbies/gallery/data/repositories/hobbies_gallery_repository_impl.dart';
import 'package:andril_mobile/features/hobbies/gallery/domain/usecases/get_hobbies_gallery_media_usecase.dart';
import 'package:andril_mobile/features/hobbies/gallery/presentation/viewmodels/hobbies_gallery_viewmodel.dart';
import 'package:andril_mobile/features/hobbies/presentation/screens/hobbies_gallery_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../shared_core/authentication/foundation_fakes.dart';

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source()
      : super(
            restored: const SessionEvent(SessionEventKind.initial,
                subject: 'synthetic-owner'));
  @override
  BackendCredential? backendCredential = const BackendCredential(
      'synthetic-owner', 'synthetic.test.token',
      emailConfirmed: true);
  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _Transport implements HttpClientAdapter {
  late FutureOr<ResponseBody> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? data,
      Future<void>? cancel) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

const _metadata = {
  'id': '11111111-1111-1111-1111-111111111111',
  'title': 'Synthetic private photo',
  'description': 'Test description',
  'category': 'Photography',
  'mediaType': 'photo',
  'createdAtUtc': '2026-12-01T10:00:00Z',
  'isPrivate': true,
  'isCover': true,
};

ResponseBody _json(int status, Object data) =>
    ResponseBody.fromString(jsonEncode(data), status, headers: {
      'content-type': ['application/json']
    });

void main() {
  late _Source source;
  late SessionController session;
  late _Transport transport;
  late AndrilApiClient api;
  late HobbiesGalleryApiDataSource dataSource;
  setUp(() async {
    source = _Source();
    session = SessionController(source);
    await session.start();
    transport = _Transport();
    api = AndrilApiClient(
        AppConfig.fromValues(
            environment: 'development',
            supabaseUrl: 'https://synthetic.supabase.co',
            publicKey: 'sb_publishable_synthetic',
            apiBaseUrl: 'https://synthetic-api.invalid'),
        session,
        adapter: transport);
    dataSource = HobbiesGalleryApiDataSource(api, session.backendSession!);
  });
  tearDown(() async {
    api.close();
    session.dispose();
    await source.signals.close();
  });

  test(
      'Gallery uses the verified fixed route and authenticated no-store transport',
      () async {
    transport.respond = (request) {
      expect(request.method, 'GET');
      expect(request.uri.path, '/api/v1/hobbies/gallery');
      expect(request.uri.query, isEmpty);
      expect(request.headers['Authorization'], 'Bearer synthetic.test.token');
      expect(request.headers['Cache-Control'], 'no-store');
      expect(request.headers.containsKey('X-Profile-Id'), isFalse);
      expect(request.followRedirects, isFalse);
      return _json(200, [_metadata]);
    };
    final items = await dataSource.getGalleryMedia();
    expect(items.single.isPrivate, isTrue);
    expect(items.single.isCover, isTrue);
    expect(items.single.mediaUrl, isNull);
    expect(items.single.caption, 'Test description');
    expect(() => items.clear(), throwsUnsupportedError);
  });

  test('view model retains private, cover and video metadata from server',
      () async {
    transport.respond = (_) => _json(200, [
          {..._metadata, 'mediaType': 'video'}
        ]);
    final vm = HobbiesGalleryViewModel(GetHobbiesGalleryMediaUseCase(
        HobbiesGalleryRepositoryImpl(dataSource)));
    addTearDown(vm.dispose);
    await vm.load();
    expect(vm.status, HobbiesGalleryStatus.populated);
    expect(
        vm.items.single.visibility, HobbiesGalleryMediaVisibility.privateOnly);
    expect(vm.items.single.isCover, isTrue);
    expect(vm.items.single.mediaType, HobbiesGalleryMediaType.video);
  });

  test('malformed mixed collection fails closed without partial media',
      () async {
    transport.respond = (_) => _json(200, [
          _metadata,
          {..._metadata, 'isPrivate': null}
        ]);
    await expectLater(
        dataSource.getGalleryMedia(), throwsA(isA<HandoffFailure>()));
  });

  for (final status in [401, 403]) {
    test(
        '$status revokes Gallery access instead of returning an empty collection',
        () async {
      transport.respond = (_) => _json(status, {'status': status});
      await expectLater(dataSource.getGalleryMedia(),
          throwsA(isA<HobbiesGalleryAccessDeniedException>()));
    });
  }

  for (final status in [404, 503]) {
    test('$status remains an unavailable failure', () async {
      transport.respond = (_) => _json(status, {'status': status});
      await expectLater(
          dataSource.getGalleryMedia(), throwsA(isA<HandoffFailure>()));
    });
  }

  test('session change rejects a late response containing private metadata',
      () async {
    final pending = Completer<ResponseBody>();
    transport.respond = (_) => pending.future;
    final result = dataSource.getGalleryMedia();
    await Future<void>.delayed(Duration.zero);
    source.signals.add(const SessionEvent(SessionEventKind.signedOut));
    await Future<void>.delayed(Duration.zero);
    pending.complete(_json(200, [_metadata]));
    await expectLater(
        result, throwsA(isA<HobbiesGalleryAccessDeniedException>()));
  });

  test(
      'Map discovery uses its verified endpoint without caller identity or filters',
      () async {
    transport.respond = (request) {
      expect(request.method, 'GET');
      expect(request.uri.path, '/api/v1/hobbies/map/attractions');
      expect(request.uri.query, isEmpty);
      expect(request.headers.containsKey('X-Profile-Id'), isFalse);
      return _json(200, []);
    };
    expect(await api.readHobbiesAttractions(session.backendSession!), isEmpty);
  });
}
