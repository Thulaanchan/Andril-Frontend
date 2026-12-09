import 'package:andril_mobile/shared_core/module_profile_setup/domain/repositories/module_profile_repository.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/module_profile_draft.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/profile_setup_access.dart';

const testProfileAccess = ProfileSetupAccess(
  accountId: 'fixture-account',
  eligibleModules: {'learning', 'hobbies', 'social'},
  currentPoliciesAccepted: true,
  socialOptIn: true,
);

/// Test double implementing [ModuleProfileRepository] for automated unit and widget tests.
class MockModuleProfileRepository
    implements
        ModuleProfileRepository,
        DisplayNameAvailabilityChecker,
        ProfileLocationCatalogRepository {
  MockModuleProfileRepository({
    this.shouldSucceed = true,
    this.shouldVerifyFace = true,
    this.delay = Duration.zero,
  });

  static const fixtureLocations = [
    'Colombo',
    'Kandy',
    'Galle',
    'Jaffna',
    'Gampaha',
    'Kurunegala',
    'Batticaloa',
    'Matara',
    'Negombo',
    'Anuradhapura',
    'Trincomalee',
    'Badulla',
    'Ratnapura',
    'Kalutara',
    'Nuwara Eliya',
    'Kegalle',
    'Puttalam',
    'Matale',
    'Hambantota',
    'Remote / Online',
  ];
  List<String> locations = List.of(fixtureLocations);
  bool locationServiceAvailable = true;

  @override
  Future<List<String>> loadProfileLocations() async {
    if (!locationServiceAvailable) throw StateError('Catalog unavailable.');
    return List.unmodifiable(locations);
  }

  bool shouldSucceed;
  bool shouldVerifyFace;
  bool isAvailabilityServiceAvailable = true;
  final Duration delay;
  final List<ModuleProfileDraft> savedDrafts = [];
  final Map<String, Set<String>> takenNamesByModule = {};
  int saveCount = 0;
  int faceVerificationCount = 0;
  int availabilityCheckCount = 0;

  void registerTakenName(String moduleId, String name) {
    takenNamesByModule
        .putIfAbsent(moduleId.toLowerCase(), () => <String>{})
        .add(name.toLowerCase());
  }

  @override
  Future<bool> checkDisplayNameAvailability(
    String moduleId,
    String displayName,
  ) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    availabilityCheckCount++;
    if (!isAvailabilityServiceAvailable) {
      throw Exception('Availability service unavailable');
    }
    final taken = takenNamesByModule[moduleId.toLowerCase()];
    if (taken != null && taken.contains(displayName.trim().toLowerCase())) {
      return false;
    }
    return true;
  }

  @override
  Future<bool> saveProfile(ModuleProfileDraft draft) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    saveCount++;
    if (shouldSucceed) {
      savedDrafts.add(draft);
      return true;
    }
    return false;
  }

  @override
  Future<bool> verifyFace(String photoPath) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    faceVerificationCount++;
    return shouldVerifyFace;
  }

  @override
  Future<ModuleProfileDraft?> getProfile(String moduleId) async {
    return savedDrafts.cast<ModuleProfileDraft?>().firstWhere(
          (d) => d?.moduleId == moduleId,
          orElse: () => null,
        );
  }
}
