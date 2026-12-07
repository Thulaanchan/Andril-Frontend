import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import '../../account/account_handoff_controller.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../models/settings_destination.dart';
import '../screens/about_andril_screen.dart';
import '../screens/coin_wallet_screen.dart';
import '../screens/delete_account_screen.dart';
import '../screens/invite_friends_screen.dart';
import '../screens/language_settings_screen.dart';
import '../screens/main_account_settings_screen.dart';
import '../screens/manage_modules_screen.dart';
import '../screens/payment_history_screen.dart';
import '../screens/premium_membership_screen.dart';
import '../screens/privacy_settings_screen.dart';
import '../screens/security_settings_screen.dart';
import '../viewmodels/settings_access_controller.dart';

abstract final class SettingsRoutes {
  static const main = '/settings';
  static const mainName = 'main-account-settings';

  static const manageModules = '/settings/modules';
  static const language = '/settings/language';
  static const security = '/settings/security';
  static const privacy = '/settings/privacy';
  static const premium = '/settings/premium';
  static const paymentHistory = '/settings/payment-history';
  static const coinWallet = '/settings/wallet';
  static const deleteAccount = '/settings/delete-account';
  static const inviteFriends = '/settings/invite-friends';
  static const about = '/settings/about';

  static String? routeForDestination(SettingsDestination destination) =>
      switch (destination) {
        SettingsDestination.manageModules => manageModules,
        SettingsDestination.language => language,
        SettingsDestination.security => security,
        SettingsDestination.privacy => privacy,
        SettingsDestination.premium => premium,
        SettingsDestination.paymentHistory => paymentHistory,
        SettingsDestination.coinWallet => coinWallet,
        SettingsDestination.deleteAccount => deleteAccount,
        SettingsDestination.inviteFriends => inviteFriends,
        SettingsDestination.about => about,
        _ => null,
      };

  static AndrilApiClient? _resolveApiClient(
    BuildContext context,
    AndrilApiClient? explicit,
  ) {
    if (explicit != null) return explicit;
    try {
      return context.read<AccountHandoffController?>()?.api;
    } on ProviderNotFoundException {
      return null;
    }
  }

  static Route<void>? onGenerateRoute(
    RouteSettings settings, {
    SessionController? session,
    AndrilApiClient? apiClient,
  }) {
    final appLanguage = settings.arguments is AppLanguage
        ? settings.arguments as AppLanguage
        : null;

    return switch (settings.name) {
      main => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => MainAccountSettingsScreen(
            session: session ?? context.read<SessionController?>(),
            language: appLanguage,
          ),
        ),
      manageModules => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => ManageModulesScreen(
            session: session ?? context.read<SessionController?>(),
            language: appLanguage,
          ),
        ),
      language => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => LanguageSettingsScreen(
            session: session ?? context.read<SessionController?>(),
            language: appLanguage,
          ),
        ),
      security => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => SecuritySettingsScreen(
            session: session ?? context.read<SessionController?>(),
            language: appLanguage,
          ),
        ),
      privacy => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => PrivacySettingsScreen(
            session: session ?? context.read<SessionController?>(),
            language: appLanguage,
          ),
        ),
      premium => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => PremiumMembershipScreen(
            session: session ?? context.read<SessionController?>(),
            apiClient: _resolveApiClient(context, apiClient),
            language: appLanguage,
          ),
        ),
      paymentHistory => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => PaymentHistoryScreen(
            session: session ?? context.read<SessionController?>(),
            language: appLanguage,
          ),
        ),
      coinWallet => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => CoinWalletScreen(
            session: session ?? context.read<SessionController?>(),
            apiClient: _resolveApiClient(context, apiClient),
            language: appLanguage,
          ),
        ),
      deleteAccount => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => DeleteAccountScreen(
            session: session ?? context.read<SessionController?>(),
            language: appLanguage,
          ),
        ),
      inviteFriends => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => InviteFriendsScreen(
            session: session ?? context.read<SessionController?>(),
            language: appLanguage,
          ),
        ),
      about => MaterialPageRoute<void>(
          settings: settings,
          builder: (context) => AboutAndrilScreen(
            session: session ?? context.read<SessionController?>(),
            language: appLanguage,
          ),
        ),
      _ => null,
    };
  }
}

/// One shared interface for owner-approved Profile callbacks. Uses the nearest
/// navigator so back returns to the originating Profile, including nested shells.
abstract final class SettingsNavigation {
  static final _opening = Expando<bool>('shared-settings-navigation');

  static Future<bool> open(BuildContext context) async {
    final session = context.read<SessionController?>();
    if (session == null) return false;
    final access = SettingsAccessController(session);
    final permitted = access.hasAccountAccess;
    access.dispose();
    if (!permitted) return false;
    final navigator = Navigator.of(context);
    if (_opening[navigator] == true) return false;
    _opening[navigator] = true;
    try {
      final language =
          AppLanguage.fromCode(Localizations.localeOf(context).languageCode);
      // Explicit factory resolution also works inside module-owned navigators
      // that have not yet delegated their named route registries to Shared Core.
      final route = SettingsRoutes.onGenerateRoute(
          RouteSettings(name: SettingsRoutes.main, arguments: language),
          session: session)!;
      await navigator.push<void>(route);
      return true;
    } finally {
      _opening[navigator] = false;
    }
  }
}
