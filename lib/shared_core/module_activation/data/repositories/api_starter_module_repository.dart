import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import '../../domain/entities/starter_module.dart';
import '../../domain/entities/starter_selection_result.dart';
import '../../domain/repositories/starter_module_repository.dart';

/// Genuine HTTP adapter for `/api/v1/account/starter-module`.
class ApiStarterModuleRepository implements StarterModuleRepository {
  const ApiStarterModuleRepository(this._api, this._session);

  final AndrilApiClient _api;
  final SessionController _session;

  @override
  Future<List<StarterModule>> getAvailableModules() async {
    final session = _session.backendSession;
    if (session == null) {
      return StarterModule.defaults
          .map((m) => m.copyWith(isAgeEligible: false, canSelect: false))
          .toList(growable: false);
    }

    try {
      final json =
          await _api.request(AccountEndpoint.starterModuleGet, session);
      final rawModules = json['modules'];
      if (rawModules is! List) return StarterModule.defaults;

      final eligibilityById = <String, ({bool ageEligible, bool canSelect})>{};
      for (final item in rawModules) {
        if (item is Map<String, Object?>) {
          final id = item['module'];
          final ageEligible = item['ageEligible'];
          final canSelect = item['canSelect'];
          if (id is String && ageEligible is bool && canSelect is bool) {
            eligibilityById[id] =
                (ageEligible: ageEligible, canSelect: canSelect);
          }
        }
      }

      return StarterModule.defaults.map((m) {
        final info = eligibilityById[m.id];
        if (info == null) {
          return m.copyWith(isAgeEligible: false, canSelect: false);
        }
        return m.copyWith(
          isAgeEligible: info.ageEligible,
          canSelect: info.canSelect,
        );
      }).toList(growable: false);
    } catch (_) {
      return StarterModule.defaults
          .map((m) => m.copyWith(isAgeEligible: false, canSelect: false))
          .toList(growable: false);
    }
  }

  @override
  Future<StarterSelectionResult> selectStarterModule({
    required String moduleId,
    bool socialConsentConfirmed = false,
  }) async {
    final session = _session.backendSession;
    if (session == null) {
      return const StarterSelectionResult(
        selectedModuleId: '',
        isSuccess: false,
        errorMessage: 'Authenticated session required. Please sign in again.',
      );
    }

    final normalized = moduleId.trim().toLowerCase();
    if (!const {'learning', 'hobbies', 'social'}.contains(normalized)) {
      return const StarterSelectionResult(
        selectedModuleId: '',
        isSuccess: false,
        errorMessage: 'Unsupported module selection.',
      );
    }

    if (normalized == 'social' && !socialConsentConfirmed) {
      return const StarterSelectionResult(
        selectedModuleId: 'social',
        isSuccess: false,
        errorMessage: 'Explicit 18+ opt-in is required for Social.',
      );
    }

    try {
      final body = <String, Object?>{
        'module': normalized,
        if (normalized == 'social') 'socialOptIn': true,
      };
      final json = await _api.request(
        AccountEndpoint.starterModulePost,
        session,
        body: body,
      );

      final membership = json['membership'];
      final selectedFromServer =
          membership is Map<String, Object?> ? membership['module'] : null;
      final nextStep = json['nextStep'] as String? ?? 'profile_setup';

      if (selectedFromServer != normalized) {
        return const StarterSelectionResult(
          selectedModuleId: '',
          isSuccess: false,
          errorMessage: 'Module selection could not be confirmed by server.',
        );
      }

      return StarterSelectionResult(
        selectedModuleId: normalized,
        isSuccess: true,
        nextStep: nextStep,
      );
    } on HandoffFailure catch (e) {
      if (e.issue == HandoffIssue.forbidden && normalized == 'social') {
        return const StarterSelectionResult(
          selectedModuleId: 'social',
          isSuccess: false,
          isSocialAgeRestricted: true,
          errorMessage:
              'You are not eligible for the Social module (18+ and explicit opt-in required).',
        );
      }
      if (e.issue == HandoffIssue.conflict) {
        return const StarterSelectionResult(
          selectedModuleId: '',
          isSuccess: false,
          errorMessage:
              'A starter module has already been selected for this account.',
        );
      }
      if (e.issue == HandoffIssue.unavailable ||
          e.issue == HandoffIssue.rateLimited) {
        return StarterSelectionResult.serviceUnavailable;
      }
      return const StarterSelectionResult(
        selectedModuleId: '',
        isSuccess: false,
        errorMessage:
            'Unable to save starter module selection. Please try again.',
      );
    } catch (_) {
      return StarterSelectionResult.serviceUnavailable;
    }
  }
}
