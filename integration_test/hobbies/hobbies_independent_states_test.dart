// Android-only isolated fixtures. No approved account/environment is implied.
import 'dart:convert';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/gallery/data/datasources/http_hobbies_gallery_data_source.dart';
import 'package:andril_mobile/features/hobbies/gallery/presentation/widgets/hobbies_gallery_owner_route_entry.dart';
import 'package:andril_mobile/features/hobbies/gallery/presentation/screens/hobbies_gallery_camera_screen.dart';
import '../../test/shared_core/authentication/foundation_fakes.dart';
import 'hobbies_independent_visual_test.dart' show HobbiesFixtureImages;

const _id = '11111111-1111-4111-8111-111111111111';

class _Session extends FakeSessionSource implements BackendSessionSource {
  _Session()
    : super(
        restored: const SessionEvent(
          SessionEventKind.initial,
          subject: 'isolated-review',
        ),
      );
  @override
  BackendCredential get backendCredential => BackendCredential(
    'isolated-review',
    'synthetic.test.token',
    emailConfirmed: true,
    expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
  );
  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _Adapter implements HttpClientAdapter {
  String title = 'Isolated private photo';
  bool cover = false;
  bool deleted = false;
  bool rejectUpload = true;
  final writes = <String>[];
  final uploadKeys = <String>[];
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(
    RequestOptions request,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    Object body;
    var status = 200;
    if (request.method == 'POST') {
      uploadKeys.add(request.headers['Idempotency-Key'] as String);
      status = rejectUpload ? 503 : 200;
      body = rejectUpload ? {'status': 503} : {'mediaId': _id};
    } else if (request.method == 'PATCH') {
      writes.add('title');
      title = (jsonDecode(request.data as String) as Map)['title'] as String;
      status = 204;
      body = {};
    } else if (request.method == 'PUT') {
      writes.add('cover');
      cover = true;
      status = 204;
      body = {};
    } else if (request.method == 'DELETE') {
      writes.add('delete');
      deleted = true;
      status = 204;
      body = {};
    } else if (request.uri.path.endsWith('/access')) {
      body = {
        'mediaId': _id,
        'signedUrl': 'https://fixture.invalid/private-photo',
        'expiresAtUtc': DateTime.now()
            .toUtc()
            .add(const Duration(minutes: 5))
            .toIso8601String(),
      };
    } else {
      body = deleted
          ? []
          : [
              {
                'id': _id,
                'title': title,
                'description': 'Isolated fixture only',
                'category': 'Photography',
                'mediaType': 'image/jpeg',
                'isPrivate': true,
                'isCover': cover,
                'createdAtUtc': '2026-12-01T10:00:00Z',
              },
            ];
    }
    return ResponseBody.fromString(
      status == 204 ? '' : jsonEncode(body),
      status,
      headers: status == 204
          ? {}
          : {
              'content-type': ['application/json'],
            },
    );
  }
}

Future<(SessionController, AndrilApiClient, HttpHobbiesGalleryDataSource)>
_scope(_Adapter adapter) async {
  final session = SessionController(_Session());
  await session.start();
  session.setModuleAdmission(
    owner: session.backendSession!,
    module: 'hobbies',
    authorized: true,
    setActive: true,
  );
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
  return (
    session,
    api,
    HttpHobbiesGalleryDataSource(sessionController: session, apiClient: api),
  );
}

Future<void> _tick(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 150)),
  );
  await tester.pump(const Duration(milliseconds: 150));
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var converted = false;
  setUp(() => converted = false);
  Future<void> capture(WidgetTester tester, String name) async {
    await _tick(tester);
    if (!converted) {
      await binding.convertFlutterSurfaceToImage();
      converted = true;
      await tester.pump();
    }
    expect(tester.takeException(), isNull, reason: name);
    await binding.takeScreenshot(name);
  }

  testWidgets(
    'isolated owner thumbnails, metadata and confirmed management states',
    (tester) async {
      final bytes = (await rootBundle.load(
        'assets/images/hobbies/home/gallery_painting.jpg',
      )).buffer.asUint8List();
      HttpOverrides.global = HobbiesFixtureImages(bytes);
      final adapter = _Adapter();
      final (session, api, source) = await _scope(adapter);
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: HobbiesTheme.lightTheme,
            debugShowCheckedModeBanner: false,
            home: HobbiesGalleryOwnerRouteEntry(sourceBuilder: () => source),
          ),
        );
        for (
          var i = 0;
          i < 30 && find.text(adapter.title).evaluate().isEmpty;
          i++
        ) {
          await _tick(tester);
        }
        await _tick(tester);
        await capture(tester, 'gallery_owner_private_thumbnails_synthetic');
        await tester.ensureVisible(find.text(adapter.title));
        await tester.pumpAndSettle();
        await tester.tap(find.text(adapter.title));
        await tester.pumpAndSettle();
        await capture(tester, 'gallery_private_photo_synthetic');
        Future<void> action(String key) async {
          await tester.tap(find.byKey(const Key('hobbies_lightbox_more_btn')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(Key(key)));
          await tester.pumpAndSettle();
        }

        await action('hobbies_photo_action_edit');
        await capture(tester, 'gallery_edit_title_synthetic');
        await tester.enterText(
          find.byKey(const Key('hobbies_gallery_title_field')),
          'Updated isolated photo',
        );
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(adapter.title, 'Updated isolated photo');
        await action('hobbies_photo_action_cover');
        expect(adapter.cover, isTrue);
        await capture(tester, 'gallery_cover_confirmed_synthetic');
        await action('hobbies_photo_action_delete');
        await capture(tester, 'gallery_delete_step_one_synthetic');
        expect(adapter.writes, ['title', 'cover']);
        await tester.tap(
          find.byKey(const Key('hobbies_delete_step1_continue')),
        );
        await tester.pumpAndSettle();
        await capture(tester, 'gallery_delete_step_two_synthetic');
        await tester.tap(find.byKey(const Key('hobbies_delete_step2_cancel')));
        await tester.pumpAndSettle();
        expect(adapter.deleted, isFalse);
        await action('hobbies_photo_action_delete');
        await tester.tap(
          find.byKey(const Key('hobbies_delete_step1_continue')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('hobbies_delete_step2_confirm')));
        await tester.pumpAndSettle();
        expect(adapter.writes, ['title', 'cover', 'delete']);
        await capture(tester, 'gallery_delete_confirmed_empty_synthetic');
      } finally {
        await tester.pumpWidget(const SizedBox());
        api.close();
        session.dispose();
        HttpOverrides.global = null;
      }
    },
  );

  testWidgets(
    'isolated upload preview, stable retry and denied source states',
    (tester) async {
      final photo = (await rootBundle.load(
        'assets/images/hobbies/home/gallery_painting.jpg',
      )).buffer.asUint8List();
      final adapter = _Adapter();
      final (session, api, source) = await _scope(adapter);
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: HobbiesTheme.lightTheme,
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: FilledButton(
                    onPressed: () => showDialog<bool>(
                      context: context,
                      builder: (_) => HobbiesGalleryUploadDialog(
                        source: source,
                        pickPhoto: () async => photo,
                      ),
                    ),
                    child: const Text('Open isolated upload'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open isolated upload'));
        await tester.pumpAndSettle();
        await capture(tester, 'gallery_upload_choices_synthetic');
        await tester.tap(find.text('Choose photo'));
        await tester.pumpAndSettle();
        await capture(tester, 'gallery_upload_preview_synthetic');
        await tester.tap(find.text('Upload'));
        await tester.pumpAndSettle();
        expect(adapter.uploadKeys, hasLength(1));
        await capture(tester, 'gallery_upload_retry_synthetic');
        adapter.rejectUpload = false;
        await tester.tap(find.text('Upload'));
        await tester.pumpAndSettle();
        expect(adapter.uploadKeys, hasLength(2));
        expect(adapter.uploadKeys.toSet(), hasLength(1));
        expect(find.byType(HobbiesGalleryUploadDialog), findsNothing);
        await tester.tap(find.text('Open isolated upload'));
        await tester.pumpAndSettle();
        session.setModuleAdmission(
          owner: session.backendSession!,
          module: 'hobbies',
          authorized: false,
          setActive: true,
        );
        await tester.pump();
        await capture(tester, 'gallery_upload_authority_denied_synthetic');
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox());
        api.close();
        session.dispose();
      }
    },
  );

  testWidgets('native Gallery camera denial, retry and fresh local JPEG', (
    tester,
  ) async {
    final scale = ValueNotifier<double>(1);
    Uint8List? captured;
    try {
      await tester.pumpWidget(
        ValueListenableBuilder<double>(
          valueListenable: scale,
          builder: (context, value, _) => MaterialApp(
            theme: HobbiesTheme.lightTheme,
            debugShowCheckedModeBanner: false,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(value)),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: FilledButton(
                    onPressed: () async {
                      captured = await Navigator.of(context).push<Uint8List>(
                        MaterialPageRoute(
                          builder: (_) => const HobbiesGalleryCameraScreen(),
                        ),
                      );
                    },
                    child: const Text('Open isolated Gallery camera'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open isolated Gallery camera'));
      await tester.pump();
      for (
        var i = 0;
        i < 50 &&
            find
                .textContaining('Camera access is unavailable')
                .evaluate()
                .isEmpty;
        i++
      ) {
        await _tick(tester);
      }
      expect(
        find.textContaining('Camera access is unavailable'),
        findsOneWidget,
      );
      await capture(tester, 'gallery_camera_permission_denied');
      scale.value = 2;
      await tester.pump();
      await capture(tester, 'gallery_camera_denied_large_text');
      scale.value = 1;
      await tester.pump();
      await tester.runAsync(
        () => File(
          '${Directory.systemTemp.path}/m3_independent_permission.json',
        ).writeAsString('{"action":"grant-camera"}'),
      );
      for (var i = 0; i < 50; i++) {
        final ready = await tester.runAsync(
          () => File(
            '${Directory.systemTemp.path}/m3_independent_camera_granted',
          ).exists(),
        );
        if (ready == true) break;
        await _tick(tester);
      }
      await tester.tap(find.text('Retry camera'));
      await tester.pump();
      for (
        var i = 0;
        i < 80 && find.byType(CameraPreview).evaluate().isEmpty;
        i++
      ) {
        await _tick(tester);
      }
      expect(find.byType(CameraPreview), findsOneWidget);
      await capture(tester, 'gallery_native_camera_ready');
      await tester.tap(find.byKey(const Key('hobbies_gallery_camera_capture')));
      for (var i = 0; i < 80 && captured == null; i++) {
        await _tick(tester);
      }
      expect(captured, isNotNull);
      expect(captured!.take(2), orderedEquals([255, 216]));
      await tester.pumpWidget(
        MaterialApp(
          theme: HobbiesTheme.lightTheme,
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            appBar: AppBar(title: const Text('Isolated native JPEG preview')),
            body: Center(child: Image.memory(captured!, fit: BoxFit.contain)),
          ),
        ),
      );
      await tester.runAsync(
        () => precacheImage(
          MemoryImage(captured!),
          tester.element(find.byType(Image)),
        ),
      );
      await tester.pump();
      expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
      await capture(tester, 'gallery_native_fresh_jpeg');
    } finally {
      await tester.pumpWidget(const SizedBox());
      scale.dispose();
    }
  });
}
