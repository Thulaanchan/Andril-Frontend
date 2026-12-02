import 'dart:io';

import 'package:andril_mobile/core/widgets/feedback/andril_access_denied_view.dart';
import 'package:andril_mobile/features/learning/profile/domain/entities/learning_profile.dart';
import 'package:andril_mobile/features/learning/profile/screens/learning_profile_owner_screen.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_app_header.dart';
import 'package:andril_mobile/features/shared/presentation/widgets/andril_module_app_bar.dart';
import 'package:andril_mobile/features/shared/presentation/scaffolds/learning_scaffold.dart';
import 'package:andril_mobile/app/themes/learning/learning_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/social/social_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    final flutterRoot = Platform.environment['FLUTTER_ROOT'];
    if (flutterRoot == null) return;
    final fontDir = '$flutterRoot/bin/cache/artifacts/material_fonts';
    Future<ByteData> bytes(String name) async =>
        ByteData.sublistView(await File('$fontDir/$name').readAsBytes());
    await (FontLoader('Roboto')..addFont(bytes('roboto-regular.ttf'))).load();
    await (FontLoader('MaterialIcons')
          ..addFont(bytes('materialicons-regular.otf')))
        .load();
  });

  final profile = LearningProfile(
    profileId: 'learning-owner-1',
    accountId: 'account-1',
    displayName: 'Ariun M.',
    bio: 'I enjoy learning Python and building practical projects.',
    skillsToLearn: const ['Python', 'UI/UX'],
    skillsToShare: const ['English'],
    learningGoals: const ['Build a Python mini project'],
  );

  for (final (label, size) in [
    ('compact', const Size(320, 700)),
    ('standard', const Size(390, 844)),
    ('large', const Size(800, 1100)),
  ]) {
    testWidgets('Learning owner view renders at $label width', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: LearningScaffold(
          currentIndex: 4,
          child: LearningProfileOwnerScreen(
            profile: profile,
            onEditProfile: () {},
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      expect(find.text('Ariun M.'), findsOneWidget);
      expect(find.textContaining('gallery service'), findsOneWidget);
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/learning_profile_$label.png'));
    });
  }

  testWidgets('owner actions use supplied callback', (tester) async {
    var editCount = 0;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: LearningProfileOwnerScreen(
          profile: profile,
          onEditProfile: () => editCount++,
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('learning_profile_edit_button')));
    expect(editCount, 1);
  });

  for (final (module, color) in [
    ('Learning', LearningColors.primary),
    ('Hobbies', HobbiesColors.primary),
    ('Social', AndrilSocialColors.royalPurple),
  ]) {
    testWidgets('$module denied view is responsive', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: module == 'Learning'
              ? LearningColors.background
              : module == 'Hobbies'
                  ? HobbiesColors.background
                  : AndrilSocialColors.cream,
          body: AndrilAccessDeniedView(
            moduleName: module,
            state: AndrilAccessState.denied,
            accentColor: color,
            onReturn: () {},
            onSwitchModule: () {},
          ),
        ),
      ));
      expect(tester.takeException(), isNull);
      expect(find.text('$module access restricted'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/${module.toLowerCase()}_denied.png'));
    });

    for (final (label, size) in [
      ('compact', const Size(320, 700)),
      ('large', const Size(800, 1100)),
    ]) {
      testWidgets('$module denial has no overflow at $label width',
          (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
              body: AndrilAccessDeniedView(
            moduleName: module,
            state: AndrilAccessState.denied,
            accentColor: color,
            onReturn: () {},
            onSwitchModule: () {},
          )),
        ));
        expect(tester.takeException(), isNull);
        expect(find.text('$module access restricted'), findsOneWidget);
      });
    }
  }

  testWidgets('retry is reserved for unavailable access', (tester) async {
    var retries = 0;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: AndrilAccessDeniedView(
          moduleName: 'Learning',
          state: AndrilAccessState.unavailable,
          accentColor: Colors.blue,
          onRetry: () => retries++,
        ),
      ),
    ));
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('Learning and Hobbies settings actions remain tappable at 320dp',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var opens = 0;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AndrilModuleAppBar(onSettingsTap: () => opens++),
        body: HobbiesAppHeader(
          useDarkForeground: true,
          onSettingsTap: () => opens++,
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('learning_settings_button')));
    await tester.tap(find.byKey(const Key('hobbies_settings_button')));
    expect(opens, 2);
  });
}
