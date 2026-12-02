import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/security/session/session_controller.dart';
import '../../authentication/domain/canonical_logout_service.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../localization/settings_localizations.dart';
import '../models/settings_destination.dart';
import '../navigation/settings_navigation.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/logout_confirmation_dialog.dart';
import '../widgets/settings_components.dart';

class MainAccountSettingsScreen extends StatefulWidget {
  const MainAccountSettingsScreen({
    super.key,
    required this.session,
    this.language,
    this.logoutService,
  });
  final SessionController? session;
  final AppLanguage? language;
  final CanonicalLogoutService? logoutService;

  @override
  State<MainAccountSettingsScreen> createState() =>
      _MainAccountSettingsScreenState();
}

class _MainAccountSettingsScreenState extends State<MainAccountSettingsScreen> {
  SettingsAccessController? _access;
  bool _loggingOut = false;

  CanonicalLogoutService? _resolveLogoutService() {
    if (widget.logoutService != null) return widget.logoutService;
    try {
      final provided = Provider.of<CanonicalLogoutService?>(
        context,
        listen: false,
      );
      if (provided != null) return provided;
    } catch (_) {}
    final session = widget.session;
    if (session == null) return null;
    return CanonicalLogoutService(session: session);
  }

  Future<void> _performLogout(SettingsLocalizations strings) async {
    if (_loggingOut) return;
    final service = _resolveLogoutService();
    if (service == null) return;
    setState(() => _loggingOut = true);
    try {
      final result = await service.logout();
      if (!mounted) return;
      if (result.message != null) {
        ScaffoldMessenger.maybeOf(context)
          ?..removeCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(result.message!),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
      Navigator.of(context).popUntil((route) => route.isFirst);
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    if (session != null) {
      _access = SettingsAccessController(session)..addListener(_changed);
    }
  }

  void _changed() {
    if (!mounted) return;
    if (!(_access?.hasAccountAccess ?? false)) {
      ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
    }
    setState(() {});
  }

  @override
  void dispose() {
    _access?.removeListener(_changed);
    _access?.dispose();
    super.dispose();
  }

  void _open(SettingsDestination destination, SettingsLocalizations strings) {
    if (!(_access?.hasAccountAccess ?? false)) return;
    final availability = SettingsDestinationRegistry.availabilityFor(
      destination,
      hasAccountAccess: _access!.hasAccountAccess,
    );
    if (availability != SettingsAvailability.implementedAndAuthorized) {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(strings.unavailable),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    if (destination == SettingsDestination.logout) {
      if (_loggingOut) return;
      LogoutConfirmationDialog.show(
        context,
        strings: strings,
        onConfirm: () => unawaited(_performLogout(strings)),
      );
      return;
    }

    final routeName = SettingsRoutes.routeForDestination(destination);
    if (routeName != null) {
      final route = SettingsRoutes.onGenerateRoute(
        RouteSettings(name: routeName, arguments: widget.language),
        session: widget.session,
      );
      if (route != null) {
        Navigator.of(context).push(route);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.language == null
        ? SettingsLocalizations.of(context)
        : SettingsLocalizations(widget.language!);
    Widget tile(
      SettingsDestination destination,
      IconData? icon, {
      String? value,
      bool centered = false,
    }) => SettingsTile(
      key: ValueKey(destination.id),
      title: strings.label(destination),
      icon: icon,
      leading: destination == SettingsDestination.premium
          ? SettingsCrownIcon(color: SettingsStyle.text(context))
          : null,
      value: value,
      centered: centered,
      destructive: destination == SettingsDestination.deleteAccount,
      unavailableHint: strings.unavailable,
      onPressed: () => _open(destination, strings),
    );
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surface
          : SettingsStyle.background,
      appBar: SettingsHeader(title: strings.title, backLabel: strings.back),
      body: SafeArea(
        top: false,
        child: !(_access?.hasAccountAccess ?? false)
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    strings.accessDenied,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: SingleChildScrollView(
                    key: const ValueKey('settings-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SettingsSection(
                          title: strings.account,
                          children: [
                            tile(
                              SettingsDestination.manageModules,
                              Icons.sync_alt,
                            ),
                            tile(
                              SettingsDestination.security,
                              Icons.lock_outline,
                            ),
                            tile(
                              SettingsDestination.privacy,
                              Icons.shield_outlined,
                            ),
                          ],
                        ),
                        SettingsSection(
                          title: strings.preferences,
                          children: [
                            tile(
                              SettingsDestination.language,
                              Icons.language,
                              value: strings.languageName,
                            ),
                            tile(
                              SettingsDestination.appearance,
                              Icons.dark_mode,
                              value:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? strings.dark
                                  : strings.light,
                            ),
                          ],
                        ),
                        SettingsSection(
                          title: strings.membership,
                          children: [
                            tile(
                              SettingsDestination.premium,
                              Icons.workspace_premium_outlined,
                            ),
                            tile(
                              SettingsDestination.paymentHistory,
                              Icons.receipt_long_outlined,
                            ),
                            tile(
                              SettingsDestination.coinWallet,
                              Icons.account_balance_wallet_outlined,
                            ),
                          ],
                        ),
                        SettingsSection(
                          title: strings.support,
                          children: [
                            tile(
                              SettingsDestination.inviteFriends,
                              Icons.people_outline,
                            ),
                            tile(SettingsDestination.about, Icons.info_outline),
                          ],
                        ),
                        SettingsSection(
                          title: strings.actions,
                          children: [
                            tile(SettingsDestination.logout, Icons.logout),
                          ],
                        ),
                        SettingsSection(
                          children: [
                            tile(
                              SettingsDestination.deleteAccount,
                              null,
                              centered: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
