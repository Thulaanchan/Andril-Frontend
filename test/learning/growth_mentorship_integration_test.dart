import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/data/repositories/learning_growth_repository.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/domain/entities/learning_growth_evidence.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/domain/entities/learning_mentorship.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/domain/entities/learning_topic_gap.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/domain/repositories/i_learning_growth_repository.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/presentation/viewmodels/learning_growth_viewmodel.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/presentation/viewmodels/learning_mentorship_viewmodel.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/presentation/viewmodels/learning_topic_gap_viewmodel.dart';
import 'package:andril_mobile/features/learning/profile/domain/entities/learning_profile.dart';
import 'package:andril_mobile/features/learning/profile/domain/repositories/profile_repository.dart';

class _Session extends ChangeNotifier implements SessionController {
  final Set<VoidCallback> clearers = {};
  @override
  SessionPhase get phase => SessionPhase.signedIn;
  @override
  VoidCallback registerPrivateStateClearer(VoidCallback clear) {
    clearers.add(clear);
    return () => clearers.remove(clear);
  }

  void revoke() {
    for (final clear in List.of(clearers)) {
      clear();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Profiles implements ProfileRepository {
  final Future<ProfileResult<LearningProfile>> Function() load;
  _Profiles(this.load);
  @override
  Future<ProfileResult<LearningProfile>> getProfile() => load();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _mentor = LearningMentorshipParticipant(
    accountId: 'mentor-account',
    learningProfileId: 'mentor',
    displayName: 'Mentor');
final _learner = LearningMentorshipParticipant(
    accountId: 'owner-account',
    learningProfileId: 'owner',
    displayName: 'Learner');
LearningMentorshipOffer _offer(String id) =>
    LearningMentorshipOffer(id: id, mentor: _mentor);
LearningMentorship _request() => LearningMentorship.request(
    id: 'request',
    learner: _learner,
    offer: _offer('offer'),
    learningGoal: 'Learn',
    message: 'Please mentor');

class _Repo extends LearningGrowthRepository {
  List<LearningGrowthEvidence> evidence = [];
  List<LearningMentorship> records = [];
  LearningTopicGap? gap;
  bool deny = false;
  int writes = 0;
  Future<LearningGrowthResult<LearningMentorship>> Function()? write;
  Future<LearningGrowthResult<LearningGrowthEvidence>> Function()? record;
  @override
  Future<LearningGrowthResult<LearningGrowthSummary>>
      getGrowthSummary() async =>
          const LearningGrowthResult.success(LearningGrowthSummary());
  @override
  Future<LearningGrowthResult<List<LearningGrowthEvidence>>> getEvidenceList(
          {LearningEvidenceKind? kindFilter, String? skillId}) async =>
      deny
          ? const LearningGrowthResult.failure(
              errorMessage: 'Denied',
              failureType: LearningGrowthFailureType.accessDenied)
          : LearningGrowthResult.success(evidence);
  @override
  Future<LearningGrowthResult<List<LearningTrackedSkill>>>
      getTrackedSkills() async => const LearningGrowthResult.success([]);
  @override
  Future<LearningGrowthResult<LearningGrowthEvidence>>
      recordSelfReportedEvidence(
          {required String title,
          required String description,
          Iterable<String>? skillIds,
          Iterable<String>? skillNames,
          String? sourceReference}) async {
    writes++;
    return record == null
        ? const LearningGrowthResult.failure(
            errorMessage: 'Unavailable',
            failureType: LearningGrowthFailureType.serviceUnavailable)
        : record!();
  }

  @override
  Future<LearningGrowthResult<List<LearningMentorshipOffer>>>
      getMentorshipOffers() async => LearningGrowthResult.success(
          [_offer('offer'), _offer('other-offer')]);
  @override
  Future<LearningGrowthResult<List<LearningMentorship>>>
      getMentorships() async => LearningGrowthResult.success(records);
  Future<LearningGrowthResult<LearningMentorship>> _write() async {
    writes++;
    return write == null
        ? const LearningGrowthResult.failure(
            errorMessage: 'Unavailable',
            failureType: LearningGrowthFailureType.serviceUnavailable)
        : write!();
  }

  @override
  Future<LearningGrowthResult<LearningMentorship>> requestMentorship(
          {required String offerId,
          required String learningGoal,
          required String message}) =>
      _write();
  @override
  Future<LearningGrowthResult<LearningMentorship>> acceptMentorship(
          String id) =>
      _write();
  @override
  Future<LearningGrowthResult<LearningMentorship>> declineMentorship(
          String id) =>
      _write();
  @override
  Future<LearningGrowthResult<LearningMentorship>> cancelMentorship(
          String id) =>
      _write();
  @override
  Future<LearningGrowthResult<LearningTopicGap>> getTopicGapById(
          String id) async =>
      LearningGrowthResult.success(gap);
}

LearningGrowthEvidence _evidence(String owner) =>
    LearningGrowthEvidence.recordSelfReport(
        id: 'e-$owner',
        accountId: '$owner-account',
        learningProfileId: owner,
        title: 'Practice',
        description: 'Self-reported practice');
void main() {
  test('activation flag never fabricates Growth or mentorship persistence',
      () async {
    const repo = LearningGrowthRepository(isBackendActivated: true);
    expect((await repo.getGrowthSummary()).isFailure, isTrue);
    expect((await repo.getEvidenceList()).isFailure, isTrue);
    expect((await repo.getTrackedSkills()).isFailure, isTrue);
    expect((await repo.getTopicGaps()).isFailure, isTrue);
    expect((await repo.getMentorshipOffers()).isFailure, isTrue);
    expect((await repo.getMentorships()).isFailure, isTrue);
    expect(
        (await repo.requestMentorship(
                offerId: 'offer', learningGoal: 'Learn', message: 'Hello'))
            .isFailure,
        isTrue);
  });
  test('Growth resolves backend identity and withholds foreign evidence',
      () async {
    final repo = _Repo()..evidence = [_evidence('owner'), _evidence('foreign')];
    final vm = LearningGrowthViewModel(
        repository: repo,
        isLearningActivated: true,
        currentProfileId: '',
        profileRepository: _Profiles(() async =>
            ProfileSuccess<LearningProfile>(LearningProfile(
                profileId: 'owner',
                accountId: 'owner-account',
                displayName: 'Learner',
                isActivated: true))));
    addTearDown(vm.dispose);
    await vm.initialize();
    expect(vm.currentProfileId, 'owner');
    expect(vm.allEvidence.map((e) => e.id), ['e-owner']);
    expect(vm.verifiedEvidenceCount, 0);
    repo.deny = true;
    await vm.initialize(force: true);
    expect(vm.allEvidence, isEmpty);
    expect(vm.isAccessDenied, isTrue);
  });
  test('Growth failure cannot create self-reported evidence', () async {
    final repo = _Repo();
    final vm = LearningGrowthViewModel(
        repository: repo, isLearningActivated: true, currentProfileId: 'owner');
    addTearDown(vm.dispose);
    expect(
        await vm.recordSelfReportedEvidence(
            title: 'Practice', description: 'Practice'),
        isFalse);
    expect(vm.allEvidence, isEmpty);
  });
  test('late Growth write cannot restore data after revocation', () async {
    final pending = Completer<LearningGrowthResult<LearningGrowthEvidence>>();
    final repo = _Repo()..record = () => pending.future;
    final session = _Session();
    final vm = LearningGrowthViewModel(
        repository: repo,
        sessionController: session,
        isLearningActivated: true,
        currentProfileId: 'owner');
    addTearDown(vm.dispose);
    addTearDown(session.dispose);
    final future = vm.recordSelfReportedEvidence(
        title: 'Practice', description: 'Practice');
    session.revoke();
    pending.complete(LearningGrowthResult.success(_evidence('owner')));
    expect(await future, isFalse);
    expect(vm.allEvidence, isEmpty);
  });
  for (final foreign in [false, true]) {
    test(
        'topic gaps require owner-private supporting evidence: foreign=$foreign',
        () async {
      final repo = _Repo()
        ..gap = LearningTopicGap(
            id: 'gap',
            accountId: foreign ? 'foreign' : 'owner-account',
            learningProfileId: foreign ? 'foreign' : 'owner',
            topicTitle: 'Dart',
            topicDomain: 'Programming',
            reviewedEvidenceTitles: const [],
            explanation: 'No approved evidence',
            suggestedNextStep: 'Await authorized evidence');
      final vm = LearningTopicGapViewModel(
          repository: repo,
          currentProfileId: 'owner',
          currentAccountId: 'owner-account',
          isLearningActivated: true,
          gapId: 'gap');
      addTearDown(vm.dispose);
      await vm.initialize();
      expect(vm.isReady, isFalse);
      expect(foreign ? vm.isAccessDenied : vm.isInsufficientEvidence, isTrue);
    });
  }
  test(
      'mentorship validates exact offer binding and rejects unknown or self offers',
      () async {
    final repo = _Repo();
    final vm = LearningMentorshipViewModel(
        repository: repo,
        currentProfileId: 'owner',
        currentAccountId: 'owner-account',
        isLearningActivated: true);
    addTearDown(vm.dispose);
    await vm.initialize();
    for (final offer in [
      _offer('unknown'),
      LearningMentorshipOffer(id: 'offer', mentor: _learner)
    ]) {
      expect(
          await vm.sendMentorshipRequest(
              offer: offer, learningGoal: 'Learn', message: 'Hello'),
          isFalse);
    }
    expect(repo.writes, 0);
  });
  for (final name in ['request', 'accept', 'decline', 'cancel']) {
    for (final revoked in [false, true]) {
      test(
          '$name cannot fabricate success or restore revoked state: revoked=$revoked',
          () async {
        final repo = _Repo()..records = [_request()];
        final session = _Session();
        final mentorAction = name == 'accept' || name == 'decline';
        final vm = LearningMentorshipViewModel(
            repository: repo,
            sessionController: session,
            currentProfileId: mentorAction ? 'mentor' : 'owner',
            currentAccountId: mentorAction ? 'mentor-account' : 'owner-account',
            isLearningActivated: true);
        addTearDown(vm.dispose);
        addTearDown(session.dispose);
        if (name == 'request') repo.records = [];
        await vm.initialize();
        final pending = Completer<LearningGrowthResult<LearningMentorship>>();
        if (revoked) repo.write = () => pending.future;
        final future = switch (name) {
          'request' => vm.sendMentorshipRequest(
              offer: _offer('offer'), learningGoal: 'Learn', message: 'Hello'),
          'accept' => vm.acceptMentorship('request'),
          'decline' => vm.declineMentorship('request'),
          _ => vm.cancelMentorship('request'),
        };
        if (revoked) {
          session.revoke();
          pending.complete(LearningGrowthResult.success(_request()));
        }
        expect(await future, isFalse);
        expect(repo.writes, 1);
        if (revoked) expect(vm.mentorships, isEmpty);
      });
    }
  }
  test('pending requests block another offer for the same pair', () async {
    final repo = _Repo()..records = [_request()];
    final vm = LearningMentorshipViewModel(
        repository: repo,
        currentProfileId: 'owner',
        currentAccountId: 'owner-account',
        isLearningActivated: true);
    addTearDown(vm.dispose);
    await vm.initialize();
    expect(
        await vm.sendMentorshipRequest(
            offer: _offer('other-offer'),
            learningGoal: 'Learn',
            message: 'Hello'),
        isFalse);
    expect(repo.writes, 0);
  });
}
