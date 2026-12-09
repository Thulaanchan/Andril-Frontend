import 'dart:io';
import 'dart:ui' as ui;

import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/andril_chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    var sdk = File(Platform.resolvedExecutable).parent;
    while (!Directory('${sdk.path}/bin/cache/artifacts/material_fonts')
            .existsSync() &&
        sdk.parent.path != sdk.path) {
      sdk = sdk.parent;
    }
    final fonts = '${sdk.path}/bin/cache/artifacts/material_fonts';
    final textFont = FontLoader('Roboto');
    for (final name in [
      'roboto-regular.ttf',
      'roboto-bold.ttf',
      'roboto-medium.ttf'
    ]) {
      textFont.addFont(Future.value(
          ByteData.sublistView(File('$fonts/$name').readAsBytesSync())));
    }
    await textFont.load();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(
              File('$fonts/materialicons-regular.otf').readAsBytesSync()))))
        .load();
  });
  const phase = String.fromEnvironment('GIFT_REVIEW_PHASE',
      defaultValue: 'refinement_after');
  if (phase.endsWith('after')) {
    test('gift illustrations are high-resolution with transparent corners',
        () async {
      final paths = {
        for (final config in AndrilModuleConfig.values)
          for (final gift in config.giftCatalog) gift.assetPath,
        'assets/stickers/full_moon_sticker.png',
      };
      for (final path in paths) {
        final codec =
            await ui.instantiateImageCodec(File(path).readAsBytesSync());
        final frame = await codec.getNextFrame();
        final image = frame.image;
        expect(image.width, greaterThanOrEqualTo(512), reason: path);
        expect(image.height, greaterThanOrEqualTo(512), reason: path);
        final raw = (await image.toByteData())!.buffer.asUint8List();
        for (final pixel in [
          0,
          image.width - 1,
          (image.height - 1) * image.width,
          image.width * image.height - 1
        ]) {
          // Permit at most 2/255 alpha from PNG edge quantization; reject any
          // visibly opaque background rather than treating near-zero as solid.
          expect(raw[pixel * 4 + 3], lessThanOrEqualTo(2),
              reason: '$path transparent corner');
        }
        image.dispose();
        codec.dispose();
      }
    });
  }
  for (final config in AndrilModuleConfig.values) {
    for (final size in [const Size(390, 844), const Size(320, 600)]) {
      testWidgets('${config.type.name} gifts at ${size.width}x${size.height}',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        const capture = Key('gift_review_capture');
        await tester.pumpWidget(RepaintBoundary(
            key: capture,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
              home: AndrilChatScreen(moduleConfig: config, initialBalance: 47),
            )));
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          final context = tester.element(find.byType(AndrilChatScreen));
          for (final gift in config.giftCatalog) {
            await precacheImage(AssetImage(gift.assetPath), context);
          }
          await precacheImage(
              AssetImage(config.defaultPartner.avatarAsset), context);
        });
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('open_gifts_button')));
        await tester.pumpAndSettle();
        expect(tester.widget<Text>(find.byKey(const Key('coin_balance'))).data,
            '47');
        expect(find.byKey(const Key('buy_coins')), findsOneWidget);
        if (phase.endsWith('after')) {
          expect(find.text('Tap a gift to view details'), findsNothing);
          final badge = tester
              .widget<Container>(find.byKey(const Key('gift_balance_badge')))
              .decoration! as BoxDecoration;
          expect(badge.color, config.theme.primary);
          expect(badge.boxShadow, isNull);
          final action = tester.widget<Ink>(find.descendant(
              of: find.byKey(const Key('buy_coins')),
              matching: find.byType(Ink)));
          final gradient =
              (action.decoration! as BoxDecoration).gradient! as LinearGradient;
          expect(gradient.colors, contains(config.theme.primary));
          expect(
              tester
                  .widget<Text>(find.byKey(const Key('coin_balance')))
                  .style!
                  .color,
              Colors.white);
        }
        for (var i = 0; i < 10; i++) {
          expect(find.byKey(Key('gift_tile_$i')), findsOneWidget);
          expect(tester.widget<Image>(find.byKey(Key('gift_image_$i'))).fit,
              BoxFit.contain);
        }
        expect(tester.takeException(), isNull);
        final boundary =
            tester.renderObject<RenderRepaintBoundary>(find.byKey(capture));
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final folder = Directory('build/gift_visual_review')
            ..createSync(recursive: true);
          File('${folder.path}/${phase}_${config.type.name}_${size.width.toInt()}x${size.height.toInt()}.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      });
    }
  }
}
