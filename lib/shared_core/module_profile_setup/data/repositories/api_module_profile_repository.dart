import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import '../../domain/models/module_profile_draft.dart';
import '../../domain/models/profile_submission_result.dart';
import '../../domain/repositories/module_profile_repository.dart';
import '../../domain/services/module_preferences_navigator.dart';

/// Genuine HTTP adapter for `/api/v1/account/profiles/{module}` and related
/// display-name availability, location catalog, and profile setup submission endpoints.
class ApiModuleProfileRepository
    implements
        ModuleProfileRepository,
        DisplayNameAvailabilityChecker,
        ProfileSubmissionRepository,
        ProfileLocationCatalogRepository {
  const ApiModuleProfileRepository(this._api, this._session);

  final AndrilApiClient _api;
  final SessionController _session;

  @override
  Future<ModuleProfileDraft?> getProfile(String moduleId) async {
    final session = _session.backendSession;
    if (session == null) return null;
    try {
      final json =
          await _api.requestModuleProfile('GET', moduleId, '', session);
      final name = json['displayName'] as String? ?? '';
      final bio = json['bio'] as String? ?? '';
      return ModuleProfileDraft(
        moduleId: moduleId,
        displayName: name,
        aboutMe: bio,
      );
    } on HandoffFailure {
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> saveProfile(ModuleProfileDraft draft) async {
    final result = await submitProfile(draft);
    return result.isSuccess;
  }

  @override
  Future<ProfileSubmissionResult> submitProfile(
      ModuleProfileDraft draft) async {
    final session = _session.backendSession;
    if (session == null) {
      return ProfileSubmissionResult.failure(
        moduleId: draft.moduleId,
        errorMessage: 'Authenticated session required. Please sign in again.',
      );
    }

    final normModule = draft.moduleId.trim().toLowerCase();
    final nextRoute =
        ModulePreferencesNavigator.getPreferencesRoute(normModule);
    try {
      final body = <String, Object?>{
        'displayName': draft.displayName.trim(),
        if (draft.aboutMe.trim().isNotEmpty) 'bio': draft.aboutMe.trim(),
        if (draft.location.trim().isNotEmpty)
          'locationCity': draft.location.trim(),
      };
      final json = await _api.requestModuleProfile(
        'POST',
        normModule,
        '/submit',
        session,
        body: body,
      );
      final route = json['handoffRoute'] as String? ??
          nextRoute ??
          '/$normModule/preferences';
      return ProfileSubmissionResult.success(
        moduleId: normModule,
        nextRoute: route,
      );
    } on HandoffFailure catch (e) {
      if (e.issue == HandoffIssue.conflict) {
        return ProfileSubmissionResult.failure(
          moduleId: normModule,
          errorMessage:
              'That display name is already in use for this module or by another of your profiles.',
        );
      }
      if (e.issue == HandoffIssue.badRequest) {
        return ProfileSubmissionResult.failure(
          moduleId: normModule,
          errorMessage:
              'Please check your display name, bio (max 100 chars), and required fields.',
        );
      }
      if (e.issue == HandoffIssue.forbidden) {
        return ProfileSubmissionResult.failure(
          moduleId: normModule,
          errorMessage:
              'You are not authorized to complete profile setup for this module.',
        );
      }
      if (e.issue == HandoffIssue.reauthenticationRequired ||
          e.issue == HandoffIssue.sessionChanged) {
        return ProfileSubmissionResult.failure(
          moduleId: normModule,
          errorMessage: 'Session expired. Please sign in again.',
        );
      }
      return ProfileSubmissionResult.failure(
        moduleId: normModule,
        errorMessage: 'Profile service temporarily unavailable. Please retry.',
      );
    } catch (_) {
      return ProfileSubmissionResult.failure(
        moduleId: normModule,
        errorMessage: 'Unable to save profile. Please check your connection.',
      );
    }
  }

  @override
  Future<bool> verifyFace(String photoPath) async {
    // Face verification cannot be fabricated client-side; requires backend/approved verifier.
    return false;
  }

  @override
  Future<bool> checkDisplayNameAvailability(
    String moduleId,
    String displayName,
  ) async {
    final session = _session.backendSession;
    if (session == null) {
      throw StateError('Authenticated session required.');
    }
    final encoded = Uri.encodeQueryComponent(displayName.trim());
    final json = await _api.requestModuleProfile(
      'GET',
      moduleId,
      '/display-name/availability',
      session,
      queryString: 'name=$encoded',
    );
    final available = json['available'];
    if (available is! bool) {
      throw StateError('Invalid availability response.');
    }
    return available;
  }

  @override
  Future<List<String>> loadProfileLocations() async {
    final session = _session.backendSession;
    if (session == null) {
      throw StateError('Authenticated session required.');
    }
    final items = await _api.requestAccountList(
      AccountEndpoint.locationsGet,
      session,
    );
    final cities = <String>[];
    for (final item in items) {
      if (item is Map<String, Object?>) {
        final city = item['city'] ?? item['name'];
        if (city is String && city.trim().isNotEmpty) {
          cities.add(city.trim());
        }
      } else if (item is String && item.trim().isNotEmpty) {
        cities.add(item.trim());
      }
    }
    return cities;
  }
}
