import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import '../../domain/entities/eligibility_result.dart';
import '../../domain/entities/gender_type.dart';
import '../../domain/entities/policy_document.dart';
import '../../domain/repositories/eligibility_repository.dart';

/// Genuine HTTP adapter for `/api/v1/account/eligibility` and `/api/v1/account/policies/*`.
class ApiEligibilityRepository implements EligibilityRepository {
  ApiEligibilityRepository(this._api, this._session);

  final AndrilApiClient _api;
  final SessionController _session;
  List<PolicyDocument>? _cachedDocs;

  @override
  Future<bool> checkPolicyAvailability() async {
    try {
      final docs = await getPolicyDocuments();
      final hasTerms = docs.any((d) => d.id == 'terms_of_service');
      final hasPrivacy = docs.any((d) => d.id == 'privacy_policy');
      return hasTerms && hasPrivacy;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<PolicyDocument>> getPolicyDocuments() async {
    final session = _session.backendSession;
    if (session == null) return const [];
    try {
      final json = await _api.request(AccountEndpoint.policiesStatus, session);
      final rawDocs = json['documents'];
      if (rawDocs is! Map<String, Object?>) return const [];

      final parsed = <PolicyDocument>[];
      void addDoc(String id, String title, Object? raw) {
        if (raw is! Map<String, Object?>) return;
        final version = raw['version'];
        final url = raw['url'];
        final language = raw['language'];
        if (version is! String ||
            version.isEmpty ||
            url is! String ||
            language is! String) {
          return;
        }
        final doc = PolicyDocument(
          id: id,
          title: title,
          version: version,
          languageCode: language,
          url: url,
        );
        if (doc.hasValidHttpsUrl) {
          parsed.add(doc);
        }
      }

      addDoc('terms_of_service', 'Terms of Service', rawDocs['terms']);
      addDoc('privacy_policy', 'Privacy Policy', rawDocs['privacy']);
      addDoc('community_guidelines', 'Community Guidelines',
          rawDocs['communityGuidelines']);

      _cachedDocs = parsed;
      return parsed;
    } on HandoffFailure {
      return const [];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<EligibilityResult> submitEligibility({
    required DateTime dateOfBirth,
    required GenderType gender,
    required bool termsAccepted,
    required bool privacyAccepted,
  }) async {
    final session = _session.backendSession;
    if (session == null) {
      return const EligibilityResult(
        isEligible: false,
        isSocialEligible: false,
        errorMessage: 'Authenticated session required. Please sign in again.',
      );
    }

    try {
      final docs = _cachedDocs ?? await getPolicyDocuments();
      PolicyDocument? docFor(String id) {
        for (final d in docs) {
          if (d.id == id) return d;
        }
        return null;
      }

      final termsDoc = docFor('terms_of_service');
      final privacyDoc = docFor('privacy_policy');
      if (termsDoc == null || privacyDoc == null) {
        return EligibilityResult.serviceUnavailable;
      }

      final dobStr = '${dateOfBirth.year.toString().padLeft(4, '0')}-'
          '${dateOfBirth.month.toString().padLeft(2, '0')}-'
          '${dateOfBirth.day.toString().padLeft(2, '0')}';

      final eligibilityJson = await _api.request(
        AccountEndpoint.eligibilityPut,
        session,
        body: {
          'dateOfBirth': dobStr,
          'gender': gender.backendValue,
        },
      );

      final ageMap = eligibilityJson['ageEligibility'];
      if (ageMap is! Map<String, Object?>) {
        return const EligibilityResult(
          isEligible: false,
          isSocialEligible: false,
          errorMessage: 'Unexpected eligibility response from server.',
        );
      }

      final learningOk = ageMap['learning'] == true;
      final hobbiesOk = ageMap['hobbies'] == true;
      final socialOk = ageMap['social'] == true;

      if (!learningOk && !hobbiesOk) {
        return const EligibilityResult(
          isEligible: false,
          isSocialEligible: false,
          nextStep: 'age_ineligible',
          errorMessage:
              'You must be at least 16 years old to participate in ANDRIL modules.',
        );
      }

      if (!termsAccepted || !privacyAccepted) {
        return EligibilityResult(
          isEligible: true,
          isSocialEligible: socialOk,
          nextStep: 'review_policies',
          errorMessage:
              'Please accept the Terms of Service and Privacy Policy to continue.',
        );
      }

      final policyJson = await _api.request(
        AccountEndpoint.policiesAcknowledgments,
        session,
        body: {
          'actions': [
            {'action': 'terms_agreed', 'version': termsDoc.version},
            {'action': 'privacy_acknowledged', 'version': privacyDoc.version},
          ],
        },
      );

      if (policyJson['requiredActionsComplete'] != true) {
        return EligibilityResult(
          isEligible: true,
          isSocialEligible: socialOk,
          nextStep: 'review_policies',
          errorMessage:
              'Required policy acknowledgments were not completed. Please retry.',
        );
      }

      return EligibilityResult(
        isEligible: true,
        isSocialEligible: socialOk,
        nextStep: 'starter_selection',
      );
    } on HandoffFailure catch (e) {
      switch (e.issue) {
        case HandoffIssue.unavailable:
        case HandoffIssue.rateLimited:
          return EligibilityResult.serviceUnavailable;
        case HandoffIssue.reauthenticationRequired:
        case HandoffIssue.sessionChanged:
          return const EligibilityResult(
            isEligible: false,
            isSocialEligible: false,
            errorMessage: 'Session expired. Please sign in again.',
          );
        case HandoffIssue.verificationRequired:
          return const EligibilityResult(
            isEligible: false,
            isSocialEligible: false,
            errorMessage: 'Please verify your email address before continuing.',
          );
        case HandoffIssue.badRequest:
          return const EligibilityResult(
            isEligible: false,
            isSocialEligible: false,
            errorMessage:
                'Please provide a valid date of birth and gender selection.',
          );
        default:
          return const EligibilityResult(
            isEligible: false,
            isSocialEligible: false,
            errorMessage:
                'Unable to verify eligibility right now. Please try again.',
          );
      }
    } catch (_) {
      return EligibilityResult.serviceUnavailable;
    }
  }
}
