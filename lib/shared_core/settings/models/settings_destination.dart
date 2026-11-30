/// Reserved SET-A destinations. Identifiers do not register routes or actions.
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

/// SET-A deliberately supplies no future-screen implementations. Centralizing
/// this decision prevents a reserved identifier from implying route availability.
abstract final class SettingsDestinationRegistry {
  static SettingsAvailability availabilityFor(
    SettingsDestination destination, {
    required bool hasAccountAccess,
  }) =>
      SettingsAvailability.unimplemented;
}
