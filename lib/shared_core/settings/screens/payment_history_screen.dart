import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../core/security/session/session_controller.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../localization/settings_localizations.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/settings_components.dart';
import '../widgets/settings_top_banner.dart';

class _PaymentRecord {
  const _PaymentRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
    required this.status,
    required this.method,
    required this.icon,
  });

  final String id;
  final String title;
  final String category; // 'sub' or 'coin'
  final String date;
  final String amount;
  final String status;
  final String method;
  final IconData icon;
}

/// Screen SET-06 — Payment History.
///
/// Implements transaction list rendering, category filtering (All, Subscriptions, Coins),
/// transaction detail presentation, and graceful empty/unavailable state handling.
class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({
    super.key,
    required this.session,
    this.language,
    this.initialRecords,
  });

  final SessionController? session;
  final AppLanguage? language;
  final List<_PaymentRecord>? initialRecords;

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  SettingsAccessController? _access;
  int _selectedFilter = 0; // 0: All, 1: Subscriptions, 2: Coins
  late List<_PaymentRecord> _records;

  @override
  void initState() {
    super.initState();
    _records = widget.initialRecords ?? _syntheticRecords();
    final session = widget.session;
    if (session != null) {
      _access = SettingsAccessController(session)..addListener(_changed);
    }
  }

  static List<_PaymentRecord> _syntheticRecords() => const [
        _PaymentRecord(
          id: 'TXN-20261128-8921',
          title: 'Premium Membership (1 Month)',
          category: 'sub',
          date: '28 Nov 2026, 14:32',
          amount: 'LKR 1,500.00',
          status: 'Completed',
          method: 'Card •••• 4242',
          icon: Icons.workspace_premium_rounded,
        ),
        _PaymentRecord(
          id: 'TXN-20261115-4412',
          title: '100 Coins Top-Up Package',
          category: 'coin',
          date: '15 Nov 2026, 10:15',
          amount: 'LKR 950.00',
          status: 'Completed',
          method: 'Card •••• 4242',
          icon: Icons.monetization_on_rounded,
        ),
        _PaymentRecord(
          id: 'TXN-20261028-1092',
          title: 'Premium Membership (1 Month)',
          category: 'sub',
          date: '28 Oct 2026, 14:30',
          amount: 'LKR 1,500.00',
          status: 'Completed',
          method: 'Card •••• 4242',
          icon: Icons.workspace_premium_rounded,
        ),
      ];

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

  List<_PaymentRecord> get _filteredRecords {
    if (_selectedFilter == 1) {
      return _records.where((r) => r.category == 'sub').toList();
    }
    if (_selectedFilter == 2) {
      return _records.where((r) => r.category == 'coin').toList();
    }
    return _records;
  }

  void _showTransactionDetails(_PaymentRecord record, SettingsLocalizations strings) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SettingsStyle.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          strings.transactionDetails,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: SettingsStyle.text(context),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailItem(label: strings.transactionId, value: record.id),
            const SizedBox(height: 8),
            _DetailItem(label: strings.date, value: record.date),
            const SizedBox(height: 8),
            _DetailItem(label: strings.amount, value: record.amount),
            const SizedBox(height: 8),
            _DetailItem(label: strings.status, value: record.status),
            const SizedBox(height: 8),
            _DetailItem(label: strings.paymentMethod, value: record.method),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(strings.ok, style: const TextStyle(color: M2Colors.primaryTeal)),
          ),
        ],
      ),
    );
  }

  Future<void> _refresh() async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.language == null
        ? SettingsLocalizations.of(context)
        : SettingsLocalizations(widget.language!);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = _filteredRecords;

    return Scaffold(
      backgroundColor: isDark
          ? Theme.of(context).colorScheme.surface
          : SettingsStyle.background,
      appBar: SettingsHeader(
        title: strings.paymentHistoryTitle,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header banner
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: SettingsTopBanner(
                          icon: Icons.receipt_long_rounded,
                          title: strings.paymentHistoryTitle,
                          subtitle: strings.paymentHistorySubtitle,
                        ),
                      ),

                      // Filter chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          children: [
                            _FilterChip(
                              key: const ValueKey('filter-all'),
                              label: strings.filterAll,
                              isSelected: _selectedFilter == 0,
                              onTap: () => setState(() => _selectedFilter = 0),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              key: const ValueKey('filter-subscriptions'),
                              label: strings.filterSubscriptions,
                              isSelected: _selectedFilter == 1,
                              onTap: () => setState(() => _selectedFilter = 1),
                            ),
                            const SizedBox(width: 8),
                            _FilterChip(
                              key: const ValueKey('filter-coins'),
                              label: strings.filterCoins,
                              isSelected: _selectedFilter == 2,
                              onTap: () => setState(() => _selectedFilter = 2),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),

                      // Content List or Empty State
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: _refresh,
                          color: M2Colors.primaryTeal,
                          child: items.isEmpty
                              ? ListView(
                                  key: const ValueKey('payment-empty-list'),
                                  padding: const EdgeInsets.all(32),
                                  children: [
                                    const SizedBox(height: 48),
                                    Icon(
                                      Icons.receipt_outlined,
                                      size: 64,
                                      color: isDark
                                          ? const Color(0xFF475569)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      strings.noPaymentHistory,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: SettingsStyle.text(context),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      strings.noPaymentHistoryDesc,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: isDark
                                            ? Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.separated(
                                  key: const ValueKey('payment-history-list'),
                                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                  itemCount: items.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final record = items[index];
                                    return _TransactionCard(
                                      key: ValueKey('transaction-${record.id}'),
                                      record: record,
                                      onTap: () => _showTransactionDetails(record, strings),
                                    );
                                  },
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? M2Colors.primaryTeal
              : (isDark
                  ? Theme.of(context).colorScheme.surfaceContainerHighest
                  : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? Colors.white
                : (isDark ? Colors.white70 : const Color(0xFF475569)),
          ),
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    super.key,
    required this.record,
    required this.onTap,
  });

  final _PaymentRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: SettingsStyle.surface(context),
      borderRadius: SettingsStyle.radius,
      clipBehavior: Clip.antiAlias,
      elevation: isDark ? 0 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.04),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: record.category == 'sub'
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  record.icon,
                  color: record.category == 'sub'
                      ? const Color(0xFFD97706)
                      : M2Colors.primaryTeal,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: SettingsStyle.text(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      record.date,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    record.amount,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: SettingsStyle.text(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      record.status,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  const _DetailItem({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
