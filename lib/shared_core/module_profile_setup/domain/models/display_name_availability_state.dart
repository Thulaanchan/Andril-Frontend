/// Availability status of a module display name during live or debounced validation.
enum DisplayNameAvailabilityState {
  /// Initial or empty field; availability has not been evaluated.
  none,

  /// Display name does not satisfy local validation rules (e.g., < 3 or > 30 characters).
  invalid,

  /// Asynchronous availability query is actively in-flight.
  checking,

  /// Display name is verified available for the specific module.
  available,

  /// Display name is already taken by another account within this module.
  unavailable,

  /// Availability service or network endpoint is temporarily unreachable.
  serviceUnavailable,
}
