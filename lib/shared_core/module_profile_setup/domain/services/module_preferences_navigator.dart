/// Handoff coordinator mapping successful module profile creation to verified Preferences routes.
///
/// Features:
/// - Maps Learning profile -> `/learning/preferences`
/// - Maps Hobbies profile -> `/hobbies/preferences`
/// - Maps Social profile -> `/social/preferences`
/// - Safe fallback when route is unregistered or unavailable (shows advisory without crashing).
/// - Strictly prevents bypassing to Module Home before completing Preferences.
class ModulePreferencesNavigator {
  ModulePreferencesNavigator._();

  /// Canonical destination routes per module.
  static const String learningPreferencesRoute = '/learning/preferences';
  static const String hobbiesPreferencesRoute = '/hobbies/preferences';
  static const String socialPreferencesRoute = '/social/preferences';

  /// Returns the canonical destination Preferences route for the given module ID.
  static String? getPreferencesRoute(String moduleId) {
    switch (moduleId.toLowerCase().trim()) {
      case 'hobbies':
        return hobbiesPreferencesRoute;
      case 'social':
        return socialPreferencesRoute;
      case 'learning':
        return learningPreferencesRoute;
      default:
        return null;
    }
  }

  /// Determines whether the given path represents an authorized Preferences route.
  static bool isAuthorizedPreferencesRoute(String? route) {
    if (route == null) return false;
    final r = route.toLowerCase().trim();
    return r == learningPreferencesRoute ||
        r == hobbiesPreferencesRoute ||
        r == socialPreferencesRoute;
  }

  /// Alias for verifying route registration.
  static bool isPreferencesRouteRegistered(String? route,
          {Set<String> registeredRoutes = const {}}) =>
      isAuthorizedPreferencesRoute(route) && registeredRoutes.contains(route);

  /// Checks if a given destination attempts to illegally bypass Preferences to Module Home.
  static bool isBypassToModuleHome(String? route) {
    if (route == null) return false;
    final r = route.toLowerCase().trim();
    return r.contains('/home');
  }
}
