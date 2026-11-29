import 'dart:async';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/profile/data/models/learning_setup_snapshot_dto.dart';
import 'package:andril_mobile/features/learning/profile/data/repositories/learning_setup_api_repository.dart';
import 'package:andril_mobile/features/learning/profile/viewmodels/learning_setup_read_controller.dart';
import 'package:andril_mobile/features/learning/profile/widgets/learning_saved_setup_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../shared_core/authentication/foundation_fakes.dart';

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source()
      : super(
            restored:
                const SessionEvent(SessionEventKind.initial, subject: 'owner'));
  @override
  BackendCredential? backendCredential = const BackendCredential(
      'owner', 'synthetic.a.token',
      emailConfirmed: true);
  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _Repository implements ILearningSetupRepository {
  int reads = 0;
  Future<SetupResult<LearningSetupSnapshotDto>> Function() reply = () async =>
      const SetupSuccess(LearningSetupSnapshotDto(revision: 'server-revision'));
  @override
  Future<SetupResult<LearningSetupSnapshotDto>> readSetup() {
    reads++;
    return reply();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('No mutation is allowed from the read-only controller');
}

void main() {
  test(
      'Setup DTO rejects incomplete or malformed collections without empty-success fallback',
      () {
    final valid = <String, dynamic>{
      'revision': ' opaque revision ',
      'teachingSkills': <String>[],
      'learningSkills': <String>[],
      'goals': <dynamic>[]
    };
    expect(
        LearningSetupSnapshotDto.fromJson(valid).revision, ' opaque revision ');
    for (final field in ['teachingSkills', 'learningSkills', 'goals']) {
      final missing = Map<String, dynamic>.from(valid)..remove(field);
      expect(() => LearningSetupSnapshotDto.fromJson(missing),
          throwsFormatException);
    }
    expect(
        () => LearningSetupSnapshotDto.fromJson({
              ...valid,
              'learningSkills': [42]
            }),
        throwsFormatException);
    expect(
        () => LearningSetupSnapshotDto.fromJson({
              ...valid,
              'teachingSkills': ['same', 'same']
            }),
        throwsFormatException);
    expect(
        () => LearningSetupSnapshotDto.fromJson({
              ...valid,
              'goals': [null]
            }),
        throwsFormatException);
    final goal = {'goalId': 'one', 'text': '  Exact private goal  '};
    expect(
        LearningSetupSnapshotDto.fromJson({
          ...valid,
          'goals': [goal]
        }).goals.single.text,
        '  Exact private goal  ');
    expect(
        () => LearningSetupSnapshotDto.fromJson({
              ...valid,
              'goals': [goal, goal]
            }),
        throwsFormatException);
  });
  late _Source source;
  late SessionController session;
  late _Repository repository;
  late LearningSetupReadController controller;
  setUp(() async {
    source = _Source();
    session = SessionController(source);
    await session.start();
    repository = _Repository();
    controller = LearningSetupReadController(
        repository: repository, sessionController: session);
  });
  tearDown(() async {
    controller.dispose();
    session.dispose();
    await source.signals.close();
  });
  test('initial read does not require a fabricated Home or completion grant',
      () async {
    expect(session.moduleHomeAuthorized, false);
    await controller.refresh();
    expect(controller.state, LearningSetupReadState.available);
    expect(controller.snapshot!.revision, 'server-revision');
    expect(repository.reads, 1);
  });
  test(
      'logout immediately erases private state and late replies cannot restore it',
      () async {
    await controller.refresh();
    expect(controller.snapshot, isNotNull);
    final pending = Completer<SetupResult<LearningSetupSnapshotDto>>();
    repository.reply = () => pending.future;
    final read = controller.refresh();
    source.signals.add(const SessionEvent(SessionEventKind.signedOut));
    await flushSessionWork();
    expect(controller.snapshot, isNull);
    expect(controller.state, LearningSetupReadState.denied);
    pending.complete(const SetupSuccess(
        LearningSetupSnapshotDto(revision: 'PRIVATE_LATE_REPLY')));
    await read;
    expect(controller.snapshot, isNull);
    await controller.refresh();
    expect(repository.reads, 2);
  });
  test(
      'unavailable responses replace saved data instead of stale-success fallback',
      () async {
    await controller.refresh();
    repository.reply =
        () async => const SetupUnavailable('PRIVATE_EXCEPTION_MARKER');
    await controller.refresh();
    expect(controller.state, LearningSetupReadState.unavailable);
    expect(controller.snapshot, isNull);
    repository.reply = () async => const SetupUnauthorized();
    await controller.refresh();
    expect(controller.state, LearningSetupReadState.denied);
  });
  test('in-flight refresh is single-flight and snapshots cannot be mutated',
      () async {
    final pending = Completer<SetupResult<LearningSetupSnapshotDto>>();
    repository.reply = () => pending.future;
    final read = controller.refresh();
    await controller.refresh();
    expect(repository.reads, 1);
    final values = <String>['opaque-skill'];
    pending.complete(SetupSuccess(LearningSetupSnapshotDto(
        revision: 'revision', learningSkills: values)));
    await read;
    values.clear();
    expect(controller.snapshot!.learningSkills, ['opaque-skill']);
    expect(() => controller.snapshot!.learningSkills.clear(),
        throwsUnsupportedError);
  });
  test('private exceptions never become presentation text', () async {
    repository.reply = () async => throw StateError('PRIVATE_EXCEPTION_MARKER');
    await controller.refresh();
    expect(controller.state, LearningSetupReadState.unavailable);
    expect(controller.snapshot, isNull);
  });
  testWidgets(
      'saved preferences are read-only, do not label opaque skills and scroll at narrow widths',
      (tester) async {
    repository.reply = () async => SetupSuccess(LearningSetupSnapshotDto(
        revision: 'HIDDEN_REVISION',
        learningSkills: ['HIDDEN_SKILL'],
        goals: List.generate(
            30,
            (i) => LearningGoalItemDto(
                goalId: 'HIDDEN_ID_$i', text: 'Saved goal $i'))));
    await controller.refresh();
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: LearningSavedSetupPanel(controller: controller))));
    await tester.tap(find.text('Saved Learning preferences'));
    await tester.pumpAndSettle();
    expect(find.text('Saved goal 0'), findsOneWidget);
    expect(find.text('HIDDEN_SKILL'), findsNothing);
    expect(find.text('HIDDEN_REVISION'), findsNothing);
    expect(tester.takeException(), isNull);
    source.signals.add(const SessionEvent(SessionEventKind.signedOut));
    await tester.pumpAndSettle();
    expect(find.text('Saved goal 0'), findsNothing);
  });
}
