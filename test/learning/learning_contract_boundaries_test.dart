import 'package:andril_mobile/features/learning/learning_contract_boundaries.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LearningContractBoundaries', () {
    test('contains all 7 required feature areas', () {
      expect(LearningContractBoundaries.all.length, 7);
    });

    test('ready features have approved endpoints documented', () {
      final ready = LearningContractBoundaries.all
          .where((b) => b.isBackendReady)
          .toList();

      expect(ready.length, 6);
      expect(ready.any((b) => b.featureArea.contains('Profile')), isTrue);
      expect(ready.any((b) => b.featureArea.contains('CV Project Import')),
          isTrue);
      expect(LearningContractBoundaries.remoteDocumentPersistence.approvedEndpoints,
          contains('/api/learning/diary'));
      expect(LearningContractBoundaries.collaborationFeatures.approvedEndpoints,
          contains('/api/learning/activities/'));

      for (final feature in ready) {
        expect(feature.approvedEndpoints, isNotNull);
        expect(feature.approvedEndpoints!.isNotEmpty, isTrue);
      }
    });

    test('blocked features have dependency owners and blockers recorded', () {
      final blocked = LearningContractBoundaries.all
          .where((b) => !b.isBackendReady)
          .toList();

      expect(blocked.length, 1);

      for (final feature in blocked) {
        expect(feature.dependencyOwner, isNotNull);
        expect(feature.dependencyOwner!.isNotEmpty, isTrue);
        expect(feature.blockerDetails, isNotNull);
        expect(feature.blockerDetails!.isNotEmpty, isTrue);
      }
    });

    test('AI Chat Box remains blocked until its sender is integrated', () {
      final ai = LearningContractBoundaries.aiChatBox;
      expect(ai.isBackendReady, isFalse);
      expect(ai.dependencyOwner, contains('AI Team'));
      expect(ai.blockerDetails, contains('no integrated authenticated sender'));
    });
  });
}
