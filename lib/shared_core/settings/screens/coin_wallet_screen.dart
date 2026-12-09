import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/components/m2_buttons.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../localization/settings_localizations.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/settings_components.dart';
import '../widgets/settings_info_banner.dart';
import '../widgets/settings_top_banner.dart';

class _CoinPackage {
  const _CoinPackage({
    required this.coins,
    required this.price,
    this.badge,
    this.discount,
  });

  final int coins;
  final String price;
  final String? badge;
  final String? discount;
}

/// Screen SET-07 — Coin Wallet.
///
/// Implements coin balance presentation, package selection, mock purchase actions,
/// user transfer interaction with numeric validation, and truthful deferred notices.
class CoinWalletScreen extends StatefulWidget {
  const CoinWalletScreen({
    super.key,
    required this.session,
    this.apiClient,
    this.language,
    this.initialBalance,
  });

  final SessionController? session;
  final AndrilApiClient? apiClient;
  final AppLanguage? language;
  final int? initialBalance;

  @override
  State<CoinWalletScreen> createState() => _CoinWalletScreenState();
}

class _CoinWalletScreenState extends State<CoinWalletScreen> {
  SettingsAccessController? _access;
  int? _balance;
  int _selectedPackageIndex = 1; // Default to 100 Coins
  bool _isProcessing = false;

  static const List<_CoinPackage> _packages = [
    _CoinPackage(coins: 50, price: 'LKR 500'),
    _CoinPackage(coins: 100, price: 'LKR 950', discount: '5% OFF'),
    _CoinPackage(
        coins: 250, price: 'LKR 2,250', badge: 'POPULAR', discount: '10% OFF'),
    _CoinPackage(
        coins: 500,
        price: 'LKR 4,000',
        badge: 'BEST VALUE',
        discount: '20% OFF'),
  ];

  @override
  void initState() {
    super.initState();
    // The only balance input is an explicitly supplied presentation fixture.
    // Production routing supplies none until an authoritative wallet is wired.
    _balance = widget.initialBalance;
    final session = widget.session;
    if (session != null) {
      _access = SettingsAccessController(session)..addListener(_changed);
      _loadWalletReadState();
    }
  }

  Future<void> _loadWalletReadState() async {
    final api = widget.apiClient;
    final backendSession = widget.session?.backendSession;
    if (api == null || backendSession == null) return;
    try {
      final wallet = await api.getEconomyWallet(backendSession);
      await api.getEconomyWalletHistory(backendSession);
      if (!mounted || widget.session?.backendSession != backendSession) return;
      final rawCoins = wallet['coins'] ?? wallet['balance'];
      if (rawCoins is int) {
        setState(() => _balance = rawCoins);
      }
    } catch (_) {
      // Fail closed: retain unavailable state when wallet read is not active.
    }
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _access?.removeListener(_changed);
    _access?.dispose();
    super.dispose();
  }

  void _handleBuyCoins(SettingsLocalizations strings) {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(strings.coinWalletDeferredNotice),
            behavior: SnackBarBehavior.floating,
          ),
        );
    });
  }

  void _showTransferDialog(SettingsLocalizations strings) {
    final userController = TextEditingController();
    final amountController = TextEditingController();
    String? userError;
    String? amountError;

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: SettingsStyle.surface(ctx),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(
              strings.transferToUser,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: SettingsStyle.text(ctx),
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const ValueKey('transfer-recipient-field'),
                  controller: userController,
                  decoration: InputDecoration(
                    labelText: strings.recipientUsername,
                    errorText: userError,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('transfer-amount-field'),
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: strings.amountInCoins,
                    errorText: amountError,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(strings.cancel),
              ),
              ElevatedButton(
                key: const ValueKey('transfer-submit-btn'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: M2Colors.primaryTeal,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  final recipient = userController.text.trim();
                  final amount = int.tryParse(amountController.text.trim());

                  setDialogState(() {
                    userError =
                        recipient.isEmpty ? strings.recipientRequired : null;
                    amountError = (amount == null || amount <= 0)
                        ? strings.enterValidCoinAmount
                        : null;
                  });

                  if (userError == null && amountError == null) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context)
                      ..removeCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(strings.coinWalletDeferredNotice),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  }
                },
                child: Text(strings.transferCoins),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.language == null
        ? SettingsLocalizations.of(context)
        : SettingsLocalizations(widget.language!);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? Theme.of(context).colorScheme.surface
          : SettingsStyle.background,
      appBar: SettingsHeader(
        title: strings.coinWalletTitle,
        backLabel: strings.back,
      ),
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
                    key: const ValueKey('coin-wallet-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Screen Banner with Coins Icon
                        SettingsTopBanner(
                          icon: Icons.account_balance_wallet_rounded,
                          title: strings.coinWalletTitle,
                          subtitle: strings.coinWalletSubtitle,
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Balance Card
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF0F766E)
                                    .withValues(alpha: 0.25),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.monetization_on_rounded,
                                    color: Color(0xFFFDE047),
                                    size: 28,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      strings.currentBalance,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    _balance?.toString() ?? 'Unavailable',
                                    key: const ValueKey('wallet-balance-text'),
                                    style: const TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    strings.coinsUnit,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      key: const ValueKey('top-up-coins-btn'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        foregroundColor:
                                            const Color(0xFF0F766E),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12, horizontal: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: _balance == null
                                          ? null
                                          : () => _handleBuyCoins(strings),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.add_rounded,
                                                size: 18),
                                            const SizedBox(width: 4),
                                            Text(strings.topUpCoins),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: OutlinedButton(
                                      key: const ValueKey('transfer-coins-btn'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(
                                            color: Colors.white70),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12, horizontal: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: _balance == null
                                          ? null
                                          : () => _showTransferDialog(strings),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.send_rounded,
                                                size: 16),
                                            const SizedBox(width: 4),
                                            Text(strings.transferCoins),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        if (_balance == null)
                          const SettingsInfoBanner(
                            icon: Icons.info_outline,
                            message:
                                'Verified wallet balance, coin packages and transfers are unavailable.',
                          ),

                        // Explicit fixture presentations only; never shown by
                        // the production route without an authoritative input.
                        if (_balance != null) ...[
                          // Packages Section
                          Text(
                            strings.coinPackages,
                            style: M2Typography.cardTitle.copyWith(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: SettingsStyle.text(context),
                            ),
                          ),
                          const SizedBox(height: M2Spacing.sm),

                          ...List.generate(_packages.length, (index) {
                            final pkg = _packages[index];
                            final isSelected = _selectedPackageIndex == index;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _PackageCard(
                                key: ValueKey('coin-package-${pkg.coins}'),
                                package: pkg,
                                isSelected: isSelected,
                                coinsLabel: strings.coinsUnit,
                                onTap: () => setState(
                                    () => _selectedPackageIndex = index),
                              ),
                            );
                          }),
                          const SizedBox(height: M2Spacing.md),

                          // Buy Button
                          M2PrimaryButton(
                            key: const ValueKey('buy-coins-button'),
                            text:
                                '${strings.buyCoins} (${_packages[_selectedPackageIndex].price})',
                            isLoading: _isProcessing,
                            onPressed: () => _handleBuyCoins(strings),
                          ),
                          const SizedBox(height: M2Spacing.md),
                        ],

                        // Wallet Safety Banner
                        SettingsInfoBanner(
                          icon: Icons.shield_outlined,
                          message: strings.walletSafetyNotice,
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

class _PackageCard extends StatelessWidget {
  const _PackageCard({
    super.key,
    required this.package,
    required this.isSelected,
    required this.coinsLabel,
    required this.onTap,
  });

  final _CoinPackage package;
  final bool isSelected;
  final String coinsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isSelected
        ? M2Colors.primaryTeal
        : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0));

    return InkWell(
      onTap: onTap,
      borderRadius: SettingsStyle.radius,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SettingsStyle.surface(context),
          borderRadius: SettingsStyle.radius,
          border: Border.all(
            color: borderColor,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: M2Colors.primaryTeal.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.monetization_on_rounded,
                color: Color(0xFFD97706),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    '${package.coins} $coinsLabel',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: SettingsStyle.text(context),
                    ),
                  ),
                  if (package.discount != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        package.discount!,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF16A34A),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              package.price,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: SettingsStyle.text(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
