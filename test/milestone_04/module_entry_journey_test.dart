import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/profile_creation_config.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/profile_setup_access.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/viewmodels/module_profile_viewmodel.dart';
import 'package:andril_mobile/shared_core/onboarding/domain/onboarding_status_repository.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/screens/onboarding_flow_coordinator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/module_profile_setup/test_doubles/mock_module_profile_repository.dart';

OnboardingStatus _status({
  required String nextStep,
  String? selectedModule,
  bool privateProfileComplete = false,
}) =>
    OnboardingStatus.fromJson({
      'nextStep': nextStep,
      'selectedModule': selectedModule,
      'blockingDependency': null,
      'onboardingComplete': nextStep == 'onboarding_complete',
      'moduleHomeAuthorized': false,
      'progress': {
        'identityVerified': true,
        'accountInitialized': true,
        'demographicsComplete': true,
        'currentPoliciesAccepted': true,
        'starterModuleSelected': true,
        'privateProfileComplete': privateProfileComplete,
      },
    });

void main() {
  group('onboarding_complete resume mapping', () {
    test('learning with incomplete profile maps to welcome step 10', () {
      expect(
        OnboardingFlowCoordinator.stepFromOnboardingStatus(
          _status(nextStep: 'onboarding_complete', selectedModule: 'learning'),
        ),
        10,
      );
    });

    test('learning with complete profile maps to profile step 13', () {
      expect(
        OnboardingFlowCoordinator.stepFromOnboardingStatus(
          _status(
            nextStep: 'onboarding_complete',
            selectedModule: 'learning',
            privateProfileComplete: true,
          ),
        ),
        13,
      );
    });

    test('social incomplete maps to welcome step 12', () {
      expect(
        OnboardingFlowCoordinator.stepFromOnboardingStatus(
          _status(nextStep: 'onboarding_complete', selectedModule: 'social'),
        ),
        12,
      );
    });
  });

  group('Social profile photo enforcement', () {
    test('social config requires profile photo', () {
      final config = ProfileCreationConfig.social();
      expect(config.isProfilePhotoRequired, isTrue);
      expect(config.requiresSocialEligibility, isTrue);
    });

    test('ModuleProfileViewModel blocks social submit without photo', () async {
      final vm = ModuleProfileViewModel(
        config: ProfileCreationConfig.social(),
        repository: MockModuleProfileRepository(),
        access: const ProfileSetupAccess(
          accountId: '11111111-1111-4111-8111-111111111111',
          eligibleModules: {'social'},
          currentPoliciesAccepted: true,
          socialOptIn: true,
          sessionSubject: 'subject-a',
        ),
        isSocialAuthorizedByServer: true,
      );
      addTearDown(vm.dispose);
      vm.setDisplayName('Valid Name', debounce: false);
      await vm.checkDisplayNameAvailability();
      expect(vm.hasValidProcessedMainPhoto, isFalse);
      expect(vm.isFormValid, isFalse);
    });

    test('learning config does not require profile photo', () {
      expect(ProfileCreationConfig.learning().isProfilePhotoRequired, isFalse);
    });
  });
}