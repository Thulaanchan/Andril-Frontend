import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/features/social/profile/screens/social_profile_prototype.dart';
import 'package:andril_mobile/features/social/interests_preferences/presentation/social_preferences_screen.dart';
import 'package:andril_mobile/features/social/interests_preferences/domain/social_preferences_model.dart';

void main() {
  testWidgets(
      'source choice exposes selection and enabled accessibility tap action',
      (tester) async {
    final handle = tester.ensureSemantics();
    bool selected = false;
    await tester.pumpWidget(MaterialApp(
        home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
                body: SocialProfileChoice(
                    key: const Key('choice'),
                    label: 'Friendship',
                    selected: selected,
                    onTap: () => setState(() => selected = !selected))))));
    var data =
        tester.getSemantics(find.byKey(const Key('choice'))).getSemanticsData();
    expect(data.label, 'Friendship');
    expect(data.hasAction(ui.SemanticsAction.tap), isTrue);
    expect(data.flagsCollection.isSelected, ui.Tristate.isFalse);
    await tester.tap(find.byKey(const Key('choice')));
    await tester.pumpAndSettle();
    data =
        tester.getSemantics(find.byKey(const Key('choice'))).getSemanticsData();
    expect(data.flagsCollection.isSelected, ui.Tristate.isTrue);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: SocialProfileChoice(
                key: Key('choice'), label: 'Friendship', selected: true))));
    data =
        tester.getSemantics(find.byKey(const Key('choice'))).getSemanticsData();
    expect(data.hasAction(ui.SemanticsAction.tap), isFalse);
    expect(data.flagsCollection.isEnabled, ui.Tristate.isFalse);
    handle.dispose();
  });
  testWidgets(
      'Preferences preserves embedded constructor and rejects failed persistence at small scaled viewport',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    int continued = 0;
    SocialPreferencesModel? saved;
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
                disableAnimations: true),
            child: child!),
        home: SocialPreferencesScreen(
            initialPreferences:
                SocialPreferencesModel(selectedInterests: {'music'}),
            interestCatalog: const [
              SocialInterestItem(id: 'music', label: 'Music')
            ],
            onBack: () {},
            onContinue: (_) => continued++,
            onSave: (draft) async {
              saved = draft;
              return false;
            })));
    final button = find.byKey(const Key('continueButton'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(saved, isNotNull);
    expect(continued, 0);
    expect(
        find.text(
            'Preferences could not be saved. This service is unavailable right now.'),
        findsOneWidget);
    expect(find.byType(SocialPreferencesScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
