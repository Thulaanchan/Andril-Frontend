import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/features/social/discovery/presentation/social_discovery_scaffold.dart';
import 'package:andril_mobile/features/social/discovery/presentation/social_discovery_filters_screen.dart';
import 'package:andril_mobile/features/social/discovery/presentation/social_member_photo_gallery_screen.dart';
import 'package:andril_mobile/features/social/interests_preferences/domain/social_preferences_model.dart';

void main() {
  testWidgets('source filter disclosure changes only the submitted local draft',
      (tester) async {
    SocialPreferencesModel? applied;
    await tester.pumpWidget(MaterialApp(
        home: SocialDiscoveryFiltersScreen(
            initialFilters: SocialPreferencesModel(relationshipGoals: {}),
            onApply: (draft) => applied = draft)));
    expect(find.widgetWithText(FilterChip, 'Friendship'), findsNothing);
    await tester.tap(find.text('Looking For'));
    await tester.pumpAndSettle();
    final choice = find.widgetWithText(FilterChip, 'Friendship');
    await tester.ensureVisible(choice);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    expect(applied, isNull);
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    expect(applied?.relationshipGoals, contains('Friendship'));
    expect(applied!.minAge, greaterThanOrEqualTo(18));
    expect(tester.takeException(), isNull);
  });
  testWidgets('denied source gallery never constructs a peer network image',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: SocialMemberPhotoGalleryScreen(
            memberName: 'Fixture',
            memberId: 'fixture',
            photoUrls: ['https://private.invalid/photo'],
            isAuthorized: false)));
    expect(find.text('Access Restricted'), findsOneWidget);
    expect(
        find.byWidgetPredicate(
            (widget) => widget is Image && widget.image is NetworkImage),
        findsNothing);
    expect(find.byType(GridView), findsNothing);
  });
  testWidgets('source frame retains implicit route back navigation',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                            builder: (_) => SocialDiscoveryScaffold(
                                appBar: AppBar(),
                                body: const Text('Route fixture')))),
                    child: const Text('Open'))))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Route fixture'), findsNothing);
  });
}
