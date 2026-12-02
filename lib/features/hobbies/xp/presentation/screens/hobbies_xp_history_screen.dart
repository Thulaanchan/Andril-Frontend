import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';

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
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.history_toggle_off_rounded,
                          size: 40,
                          color: HobbiesColors.primary,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'XP History Unavailable',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: HobbiesTheme.textDark,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          HobbiesXpPolicy.unavailableNotice,
                          style: TextStyle(
                            fontSize: 13,
                            color: HobbiesTheme.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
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
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final tx = hobbyTransactions[index];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFDCFCE7),
                          child: Icon(
                            Icons.bolt_rounded,
                            color: HobbiesColors.primary,
                          ),
                        ),
                        title: Text(tx.description),
                        subtitle: Text(
                          tx.recordedAt.toIso8601String().split('T').first,
                        ),
                        trailing: Text(
                          '+${tx.xpDelta} XP',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: HobbiesColors.primary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
