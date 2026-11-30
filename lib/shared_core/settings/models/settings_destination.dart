/// Reserved SET-A and SET-B destinations.
enum SettingsDestination {
  manageModules('SET-02'),
  language('SET-03'),
  security('SET-04'),
  privacy('SET-05'),
  premium('SET-06'),
  paymentHistory('SET-07'),
  coinWallet('SET-08'),
  deleteAccount('SET-09'),
  inviteFriends('SET-10'),
  about('SET-11'),
  appearance('appearance'),
  logout('logout-confirmation');

  const SettingsDestination(this.id);

  final String id;

  static SettingsDestination? fromId(String id) {
    for (final destination in values) {
      if (destination.id == id) return destination;
    }
    return null;
  }
}

enum SettingsAvailability {
  implementedAndAuthorized,
  implementedButUnauthorized,
  unimplemented,
  temporarilyUnavailable,
}

/// Centralizes destination availability. In SET-B.1, the four Account Management
/// screens (Manage Modules, Language, Security, Privacy) are implemented.
/// Remaining destinations remain unimplemented until subsequent phases.
abstract final class SettingsDestinationRegistry {
  static SettingsAvailability availabilityFor(
    SettingsDestination destination, {
    required bool hasAccountAccess,
  }) {
    switch (destination) {
      case SettingsDestination.manageModules:
      case SettingsDestination.language:
      case SettingsDestination.security:
      case SettingsDestination.privacy:
        return hasAccountAccess
            ? SettingsAvailability.implementedAndAuthorized
            : SettingsAvailability.implementedButUnauthorized;
      case SettingsDestination.premium:
      case SettingsDestination.paymentHistory:
      case SettingsDestination.coinWallet:
      case SettingsDestination.deleteAccount:
      case SettingsDestination.inviteFriends:
      case SettingsDestination.about:
      case SettingsDestination.appearance:
      case SettingsDestination.logout:
        return SettingsAvailability.unimplemented;
    }
  }
}
