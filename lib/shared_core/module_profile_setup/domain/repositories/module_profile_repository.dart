import '../models/module_profile_draft.dart';
import '../models/profile_submission_result.dart';
import '../services/module_preferences_navigator.dart';

/// Abstract repository defining the contract for module profile creation and persistence.
///
/// Ensures compliance with backend rules:
/// - Does not invent live HTTP endpoints or fake DTOs
/// - Strictly encapsulates human face verification boundary
/// - Ensures per-module state isolation
abstract class ModuleProfileRepository {
  /// Persists the module profile draft.
  ///
  /// Throws [Exception] or returns `false` if backend service is unavailable,
  /// display name conflicts, or validation fails.
  Future<bool> saveProfile(ModuleProfileDraft draft);

  /// Performs face verification for Social module.
  ///
  /// Returns `true` only if verified by the authorized facial detection engine.
  /// Image selection alone does NOT constitute verification.
  Future<bool> verifyFace(String photoPath);

  /// Retrieves the saved profile for the given module ID, if one exists.
  Future<ModuleProfileDraft?> getProfile(String moduleId);
}

/// Interface for repositories or services supporting display-name uniqueness checking.
abstract class DisplayNameAvailabilityChecker {
  /// Checks whether a display name is available for the given module ID.
  Future<bool> checkDisplayNameAvailability(
      String moduleId, String displayName);
}

/// Backwards-compatible extension enabling display name availability verification on [ModuleProfileRepository].
extension ModuleProfileRepositoryAvailabilityExtension
    on ModuleProfileRepository {
  /// Checks whether a display name is available for the given module ID.
  ///
  /// Dispatches to [DisplayNameAvailabilityChecker] if implemented; otherwise reports that the service is unavailable.
  Future<bool> checkDisplayNameAvailability(
    String moduleId,
    String displayName,
  ) {
    final self = this;
    if (self is DisplayNameAvailabilityChecker) {
      return (self as DisplayNameAvailabilityChecker)
          .checkDisplayNameAvailability(moduleId, displayName);
    }
    return Future.error(
        StateError('Display-name availability is unconfigured.'));
  }
}

/// Optional typed contract for adapters that can distinguish conflicts and partial failures.
abstract interface class ProfileSubmissionRepository {
  Future<ProfileSubmissionResult> submitProfile(ModuleProfileDraft draft);
}

extension ModuleProfileSubmissionExtension on ModuleProfileRepository {
  Future<ProfileSubmissionResult> submitProfile(
      ModuleProfileDraft draft) async {
    final repository = this;
    if (repository is ProfileSubmissionRepository) {
      return (repository as ProfileSubmissionRepository).submitProfile(draft);
    }
    final saved = await saveProfile(draft);
    final route =
        ModulePreferencesNavigator.getPreferencesRoute(draft.moduleId);
    if (saved && route != null) {
      return ProfileSubmissionResult.success(
          moduleId: draft.moduleId, nextRoute: route);
    }
    return ProfileSubmissionResult.failure(
      moduleId: draft.moduleId,
      errorMessage: 'Unable to save profile. Service temporarily unavailable.',
    );
  }
}

/// Supplied by an approved catalog adapter or an explicit offline test fixture.
abstract interface class ProfileLocationCatalogRepository {
  Future<List<String>> loadProfileLocations();
}
