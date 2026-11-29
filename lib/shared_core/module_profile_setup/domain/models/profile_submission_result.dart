/// Typed outcome of a module profile submission attempt.
class ProfileSubmissionResult {
  const ProfileSubmissionResult({
    required this.isSuccess,
    required this.moduleId,
    this.nextRoute,
    this.errorMessage,
    this.isNameConflict = false,
    this.isPartialFailure = false,
  });

  /// Factory for a successful submission.
  factory ProfileSubmissionResult.success({
    required String moduleId,
    required String nextRoute,
  }) {
    return ProfileSubmissionResult(
      isSuccess: true,
      moduleId: moduleId,
      nextRoute: nextRoute,
    );
  }

  /// Factory for a failed submission.
  factory ProfileSubmissionResult.failure({
    required String moduleId,
    required String errorMessage,
    bool isNameConflict = false,
    bool isPartialFailure = false,
  }) {
    return ProfileSubmissionResult(
      isSuccess: false,
      moduleId: moduleId,
      errorMessage: errorMessage,
      isNameConflict: isNameConflict,
      isPartialFailure: isPartialFailure,
    );
  }

  /// Whether the profile draft was successfully accepted and saved.
  final bool isSuccess;

  /// The target module identifier ('learning', 'hobbies', 'social').
  final String moduleId;

  /// The verified destination route for Preferences handoff (e.g. '/learning/preferences').
  final String? nextRoute;

  /// Localized or user-facing error message upon failure.
  final String? errorMessage;

  /// Whether failure was caused specifically by an authoritative display name collision.
  final bool isNameConflict;

  /// A backend adapter reports that only part of its coordinated operation completed.
  final bool isPartialFailure;
}
