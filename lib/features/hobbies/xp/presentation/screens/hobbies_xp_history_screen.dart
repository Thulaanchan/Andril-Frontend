import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_motion.dart';

import '../../domain/entities/hobbies_xp_models.dart';

/// Hobbies XP Ledger History Screen (CF-09 / H95).
class HobbiesXpHistoryScreen extends StatelessWidget {
  const HobbiesXpHistoryScreen({
    super.key,
    this.isAvailable = false,
    this.transactions = const <HobbiesXpTransaction>[],
    this.onBackTap,
  });

  final bool isAvailable;
  final List<HobbiesXpTransaction> transactions;
  final VoidCallback? onBackTap;

  @override
  Widget build(BuildContext context) {
    final hobbyTransactions = transactions
        .where((tx) => tx.moduleScope == 'hobbies')
        .toList(growable: false);

    return AndrilHobbiesScaffold(
      title: 'Hobbies XP History',
      body: !isAvailable
          ? _buildUnavailableState()
          : hobbyTransactions.isEmpty
              ? const Center(
                  child: Text(
                    'No Hobbies XP entries recorded yet.',
                    style: TextStyle(color: HobbiesTheme.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: hobbyTransactions.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final tx = hobbyTransactions[index];
                    return HobbiesSurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: <Widget>[
                          const CircleAvatar(
                            backgroundColor: Color(0xFFDCFCE7),
                            child: Icon(
                              Icons.bolt_rounded,
                              color: HobbiesColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  tx.description,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: HobbiesTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tx.recordedAt
                                      .toIso8601String()
                                      .split('T')
                                      .first,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: HobbiesTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${tx.xpDelta >= 0 ? '+' : ''}${tx.xpDelta} XP',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: HobbiesColors.primary,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildUnavailableState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'XP history & achievements',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w900,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: HobbiesColors.primary,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 82),
          Center(
            child: Container(
              width: 94,
              height: 94,
              decoration: BoxDecoration(
                color: const Color(0xFFDEF5E8),
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(Icons.workspace_premium_outlined,
                  color: HobbiesColors.primary, size: 42),
            ),
          ),
          const SizedBox(height: 26),
          const Text(
            'Progress rules pending',
            key: Key('hobbies_xp_history_unavailable_title'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your XP activity and achievements will appear here when available.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: HobbiesTheme.textSecondary,
              fontSize: 15,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 56),
          OutlinedButton(
            key: const Key('hobbies_xp_history_back_button'),
            onPressed: onBackTap,
            child: const Text('Back to XP'),
          ),
        ],
      ),
    );
  }
}
