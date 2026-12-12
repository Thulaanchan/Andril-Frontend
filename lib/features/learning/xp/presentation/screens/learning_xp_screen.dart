import 'package:flutter/material.dart';

import '../../../../../app/themes/learning/learning_colors.dart';
import '../../../presentation/widgets/learning_wave_backdrop.dart';

/// Presentation data must come from an authorized Learning-only source.
/// An absent snapshot is deliberately different from a zero balance.
@immutable
class LearningXpSnapshot {
  const LearningXpSnapshot({
    required this.balance,
    this.level,
    this.levelLabel,
    this.progress,
    this.achievements = const [],
    this.recentActivity = const [],
  });

  final int balance;
  final int? level;
  final String? levelLabel;
  final double? progress;
  final List<String> achievements;
  final List<String> recentActivity;
}

enum LearningXpState { unavailable, loading, ready, error, accessDenied }

/// CF-09 Learning XP overview. This screen never awards points or infers rules.
class LearningXpScreen extends StatelessWidget {
  const LearningXpScreen({
    super.key,
    this.state = LearningXpState.unavailable,
    this.snapshot,
    this.errorMessage,
    this.onBack,
    this.onRetry,
  });

  final LearningXpState state;
  final LearningXpSnapshot? snapshot;
  final String? errorMessage;
  final VoidCallback? onBack;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final data = state == LearningXpState.ready ? snapshot : null;
    return Scaffold(
      backgroundColor: LearningColors.background,
      appBar: AppBar(
        backgroundColor: LearningColors.background,
        foregroundColor: LearningColors.heading,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back to Learning',
          onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Learning XP'),
      ),
      body: LearningWaveBackdrop(
        child: SafeArea(
          child: CustomScrollView(
            key: const Key('learning_xp_scroll'),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                sliver: SliverList.list(children: [
                  _intro(),
                  const SizedBox(height: 20),
                  _scopeNotice(),
                  const SizedBox(height: 20),
                  if (state == LearningXpState.loading)
                    const _XpNotice(
                      key: Key('learning_xp_loading'),
                      icon: Icons.hourglass_top_rounded,
                      title: 'Loading Learning XP',
                      body: 'Checking your Learning progress.',
                      busy: true,
                    )
                  else if (state == LearningXpState.accessDenied)
                    const _XpNotice(
                      key: Key('learning_xp_denied'),
                      icon: Icons.lock_outline_rounded,
                      title: 'Learning XP is private',
                      body:
                          'This Learning identity cannot access these records.',
                    )
                  else if (state == LearningXpState.error)
                    _XpNotice(
                      key: const Key('learning_xp_error'),
                      icon: Icons.error_outline_rounded,
                      title: 'Unable to load Learning XP',
                      body: errorMessage ??
                          'Your progress could not be loaded. Try again when the service is available.',
                      action: onRetry,
                    )
                  else if (data == null)
                    const _XpNotice(
                      key: Key('learning_xp_unavailable'),
                      icon: Icons.auto_awesome_outlined,
                      title: 'Learning XP is not available yet',
                      body:
                          'Your balance, level and earning rules will appear when an authorized Learning XP service is configured.',
                    )
                  else ...[
                    _balanceCards(data),
                    const SizedBox(height: 20),
                    _collection(
                      title: 'Achievements',
                      icon: Icons.workspace_premium_outlined,
                      emptyTitle: 'No verified achievements to show',
                      emptyBody: 'Approved achievements will appear here.',
                      items: data.achievements,
                    ),
                    const SizedBox(height: 20),
                    _collection(
                      title: 'Recent XP activity',
                      icon: Icons.history_rounded,
                      emptyTitle: 'No approved activity to show',
                      emptyBody:
                          'Learning XP history will appear when it is available.',
                      items: data.recentActivity,
                    ),
                  ],
                  const SizedBox(height: 20),
                  _policyNote(),
                  const SizedBox(height: 28),
                  if (onBack != null)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('learning_xp_back_home'),
                        onPressed: onBack,
                        style: FilledButton.styleFrom(
                          backgroundColor: LearningColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Back to Learning Home'),
                      ),
                    ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _intro() => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('YOUR LEARNING SPACE',
              style: TextStyle(
                  color: LearningColors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  fontSize: 12)),
          SizedBox(height: 8),
          Text('XP & Achievements',
              style: TextStyle(
                  color: LearningColors.heading,
                  fontWeight: FontWeight.w800,
                  fontSize: 28)),
          SizedBox(height: 6),
          Text('Your private Learning progress overview.',
              style:
                  TextStyle(color: LearningColors.secondaryText, fontSize: 15)),
        ],
      );

  Widget _scopeNotice() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFDCE7FF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(children: [
          Icon(Icons.lock_outline_rounded, color: LearningColors.primary),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Learning only. This progress is separate from Hobbies XP, Social XP, Flight Points and purchased coins.',
              style: TextStyle(
                  color: LearningColors.heading,
                  fontWeight: FontWeight.w600,
                  fontSize: 13),
            ),
          ),
        ]),
      );

  Widget _balanceCards(LearningXpSnapshot data) {
    final progress = data.progress;
    final validProgress = progress != null && progress >= 0 && progress <= 1;
    return LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 330;
      final cards = [
        _metric(Icons.school_outlined, 'XP balance', '${data.balance} XP'),
        _metric(
            Icons.layers_outlined,
            'Level',
            data.level == null
                ? 'Pending configuration'
                : 'Level ${data.level}'),
      ];
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (narrow)
          ...cards.expand((card) => [card, const SizedBox(height: 12)]).toList()
        else
          Row(children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 12),
            Expanded(child: cards[1]),
          ]),
        if (data.levelLabel?.trim().isNotEmpty == true) ...[
          const SizedBox(height: 12),
          Text(data.levelLabel!,
              style: const TextStyle(color: LearningColors.heading)),
        ],
        if (validProgress) ...[
          const SizedBox(height: 16),
          Semantics(
            label: 'Learning level progress',
            value: '${(progress * 100).round()} percent',
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              color: LearningColors.primary,
              backgroundColor: const Color(0xFFDCE7FF),
            ),
          ),
        ],
      ]);
    });
  }

  Widget _metric(IconData icon, String label, String value) => Container(
        constraints: const BoxConstraints(minHeight: 120),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
                color: Color(0x11090D2B), blurRadius: 12, offset: Offset(0, 4))
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: LearningColors.primary, size: 30),
          const SizedBox(height: 12),
          Text(label,
              style: const TextStyle(
                  color: LearningColors.secondaryText, fontSize: 13)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: LearningColors.heading,
                  fontWeight: FontWeight.w800,
                  fontSize: 18)),
        ]),
      );

  Widget _collection({
    required String title,
    required IconData icon,
    required String emptyTitle,
    required String emptyBody,
    required List<String> items,
  }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(
                color: LearningColors.heading,
                fontWeight: FontWeight.w800,
                fontSize: 21)),
        const SizedBox(height: 10),
        if (items.isEmpty)
          _XpNotice(icon: icon, title: emptyTitle, body: emptyBody)
        else
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _XpNotice(icon: icon, title: item, body: ''),
              )),
      ]);

  Widget _policyNote() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF1EEFF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'XP activities, amounts and level thresholds await approval. This screen does not award points.',
          style: TextStyle(color: LearningColors.heading, fontSize: 13),
        ),
      );
}

class _XpNotice extends StatelessWidget {
  const _XpNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? action;
  final bool busy;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(children: [
          if (busy)
            const CircularProgressIndicator(color: LearningColors.primary)
          else
            Icon(icon, size: 38, color: LearningColors.primary),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: LearningColors.heading,
                  fontWeight: FontWeight.w700,
                  fontSize: 16)),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(body,
                textAlign: TextAlign.center,
                style: const TextStyle(color: LearningColors.secondaryText)),
          ],
          if (action != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: action, child: const Text('Retry')),
          ],
        ]),
      );
}
