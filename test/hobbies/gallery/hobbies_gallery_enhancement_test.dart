import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/gallery/presentation/screens/hobbies_photo_lightbox_screen.dart';
import 'package:andril_mobile/features/hobbies/gallery/presentation/widgets/hobbies_gallery_modals.dart';
import 'package:andril_mobile/features/hobbies/presentation/screens/hobbies_gallery_screen.dart';

void main() {
  const photoItem = HobbiesGalleryItem(
    id: 'img_1',
    title: 'Sunset Mist',
    hobbyTag: 'Photography',
    mediaType: HobbiesGalleryMediaType.photo,
    visibility: HobbiesGalleryMediaVisibility.visible,
  );
  const videoItem = HobbiesGalleryItem(
    id: 'vid_1',
    title: 'Wheel Throwing Clip',
    hobbyTag: 'Pottery',
    mediaType: HobbiesGalleryMediaType.video,
    durationLabel: '0:18',
  );

  group('Hobbies Gallery enhancements (HOB-01)', () {
    testWidgets(
      'Gallery renders All/Photos/Videos filter tabs when populated',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesGalleryScreen(
              status: HobbiesGalleryStatus.populated,
              items: const <HobbiesGalleryItem>[photoItem, videoItem],
              onUploadPressed: () {},
            ),
          ),
        );
        expect(find.text('All (2)'), findsOneWidget);
        expect(find.text('Photos (1)'), findsOneWidget);
        expect(find.text('Videos (1)'), findsOneWidget);

        await tester.tap(find.text('Videos (1)'));
        await tester.pumpAndSettle();
        expect(find.text('Wheel Throwing Clip'), findsOneWidget);
        expect(find.text('Sunset Mist'), findsNothing);
      },
    );

    testWidgets('Lightbox fails closed when isAccessDenied is true', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesPhotoLightboxScreen(
            item: photoItem,
            isAccessDenied: true,
          ),
        ),
      );
      expect(find.text('Sunset Mist'), findsNothing);
      expect(
        find.byKey(const Key('hobbies_lightbox_access_denied')),
        findsOneWidget,
      );
    });

    testWidgets('Lightbox displays an authorized photo and zoom control',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: HobbiesPhotoLightboxScreen(
          item: HobbiesGalleryItem(
            id: 'signed-photo',
            title: 'Authorized photo',
            mediaUrl: 'https://example.com/signed-photo.jpg',
          ),
        ),
      ));
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.byKey(const Key('hobbies_authorized_media_image')),
          findsOneWidget);
    });

    testWidgets('Lightbox rejects a non-HTTPS media URL', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: HobbiesPhotoLightboxScreen(
          item: HobbiesGalleryItem(
            id: 'unsafe-photo',
            title: 'Unavailable photo',
            mediaUrl: 'http://example.com/photo.jpg',
          ),
        ),
      ));
      expect(find.byKey(const Key('hobbies_authorized_media_image')),
          findsNothing);
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    });

    testWidgets('Two-step delete flow and Upload modal validate actions', (
      tester,
    ) async {
      var confirmedDelete = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  confirmedDelete = await showHobbiesTwoStepMediaDeleteFlow(
                    context,
                    mediaTitle: 'Sunset Mist',
                  );
                },
                child: const Text('Trigger Delete'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger Delete'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('hobbies_delete_photo_step1_dialog')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('hobbies_delete_step1_continue')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('hobbies_delete_photo_step2_dialog')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('hobbies_delete_step2_confirm')));
      await tester.pumpAndSettle();
      expect(confirmedDelete, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: HobbiesUploadMediaModal(onUpload: (_) {})),
        ),
      );
      await tester.tap(find.byKey(const Key('hobbies_upload_submit_btn')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('hobbies_upload_error_text')),
        findsOneWidget,
      );
    });
  });
}
