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
  });

  final bool isAvailable;
  final List<HobbiesXpTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    final hobbyTransactions = transactions
        .where((tx) => tx.moduleScope == 'hobbies')
        .toList(growable: false);

    return AndrilHobbiesScaffold(
      title: 'Hobbies XP History',
      body: !isAvailable
          ? const HobbiesStatusNoticeCard(
              icon: Icons.history_toggle_off_rounded,
              title: 'XP History Unavailable',
              message: HobbiesXpPolicy.unavailableNotice,
            )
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
                            '${tx.xpDelta > 0 ? '+' : ''}${tx.xpDelta} XP',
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
}
