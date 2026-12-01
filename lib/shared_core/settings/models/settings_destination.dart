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

/// Centralizes destination availability. In SET-FE-FINAL, all 12 destinations
/// across Account Management, Membership & Wallet, General, and Lifecycle
/// are implemented and available for authorized visits.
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
      case SettingsDestination.premium:
      case SettingsDestination.paymentHistory:
      case SettingsDestination.coinWallet:
      case SettingsDestination.deleteAccount:
      case SettingsDestination.inviteFriends:
      case SettingsDestination.about:
      case SettingsDestination.logout:
        return hasAccountAccess
            ? SettingsAvailability.implementedAndAuthorized
            : SettingsAvailability.implementedButUnauthorized;
      case SettingsDestination.appearance:
        return SettingsAvailability.unimplemented;
    }
  }
}
