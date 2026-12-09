import 'dart:async';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/widgets/hobbies_map_binding.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Map read shows loading then empty from an authoritative response',
      (tester) async {
    final response = Completer<List<HobbiesMapAttraction>>();
    await tester.pumpWidget(MaterialApp(
        home: HobbiesMapBinding(loadAttractions: () => response.future)));
    expect(find.byKey(const Key('hobbies_map_loading_state')), findsOneWidget);
    response.complete([]);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hobbies_map_empty_state')), findsOneWidget);
  });

  testWidgets(
      'Map read retries network failure without inventing empty success',
      (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
        MaterialApp(home: HobbiesMapBinding(loadAttractions: () async {
      if (++attempts == 1) throw StateError('private transport details');
      return [];
    })));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hobbies_map_error_state')), findsOneWidget);
    expect(find.textContaining('private transport details'), findsNothing);
    await tester.tap(find.byKey(const Key('hobbies_map_retry_btn')));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byKey(const Key('hobbies_map_empty_state')), findsOneWidget);
  });

  testWidgets('authorization failure renders denial without a retry bypass',
      (tester) async {
    await tester.pumpWidget(
        MaterialApp(home: HobbiesMapBinding(loadAttractions: () async {
      throw const HandoffFailure(HandoffIssue.forbidden);
    })));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hobbies_map_access_denied_state')),
        findsOneWidget);
    expect(find.byKey(const Key('hobbies_map_retry_btn')), findsNothing);
  });

  testWidgets('late Map read cannot restore disposed route content',
      (tester) async {
    final response = Completer<List<HobbiesMapAttraction>>();
    await tester.pumpWidget(MaterialApp(
        home: HobbiesMapBinding(loadAttractions: () => response.future)));
    await tester.pumpWidget(const SizedBox());
    response.complete([]);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
