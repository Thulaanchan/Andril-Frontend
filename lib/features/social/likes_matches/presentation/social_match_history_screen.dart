import 'package:flutter/material.dart';

import '../../../../app/themes/social/social_prototype_theme.dart';
import '../domain/social_relationship.dart';
import 'social_relationship_prototype_scaffold.dart';

/// Immutable record of a past or current connection.
class SocialMatchHistoryRecord {
  final String id;
  final String displayName;
  final String? photoUrl;
  final DateTime matchedAt;
  final DateTime? endedAt;
  final SocialRelationshipState status;

  const SocialMatchHistoryRecord({
    required this.id,
    required this.displayName,
    this.photoUrl,
    required this.matchedAt,
    this.endedAt,
    required this.status,
  });
}

/// S86 authorized match history and S88 empty state.
class SocialMatchHistoryScreen extends StatelessWidget {
  final List<SocialMatchHistoryRecord> historyRecords;
  final VoidCallback? onBack;
  final VoidCallback? onExplore;
  final bool isAuthorized;

  const SocialMatchHistoryScreen({
    super.key,
    required this.historyRecords,
    this.onBack,
    this.onExplore,
    this.isAuthorized = true,
  });

  @override
  Widget build(BuildContext context) {
    return SocialRelationshipPrototypeScaffold(
      title: 'Match History',
      subtitle: 'View your authorized match history.',
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (!isAuthorized) {
      return _accessDeniedState();
    }
    if (historyRecords.isEmpty) {
      return _emptyState();
    }

    final current = historyRecords
        .where((record) => record.status == SocialRelationshipState.matched)
        .toList();
    final former = historyRecords
        .where((record) => record.status != SocialRelationshipState.matched)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        if (current.isNotEmpty) ...[
          _sectionTitle('Current matches'),
          const SizedBox(height: 10),
          ...current.map(
            (record) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _historyCard(record, isCurrent: true),
            ),
          ),
        ],
        if (former.isNotEmpty) ...[
          _sectionTitle('Former matches · privacy-safe'),
          const SizedBox(height: 10),
          ...former.map(
            (record) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _historyCard(record, isCurrent: false),
            ),
          ),
        ],
        const SizedBox(height: 4),
        SizedBox(
          height: SocialPrototypeDimens.buttonHeight,
          child: FilledButton(
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            child: const Text('My Connections'),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String label) => Text(
        label,
        style: SocialPrototypeTypography.sectionTitle,
      );

  Widget _historyCard(
    SocialMatchHistoryRecord record, {
    required bool isCurrent,
  }) {
    return SocialRelationshipPrototypeCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          SocialRelationshipAvatar(
            photoUrl: record.photoUrl,
            size: 72,
            semanticLabel: isCurrent
                ? 'Authorized match image for ' + record.displayName
                : 'Privacy-safe former match image for ' + record.displayName,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.displayName,
                  style: SocialPrototypeTypography.cardTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  isCurrent ? 'Connected' : 'Unmatched',
                  style: SocialPrototypeTypography.body.copyWith(
                    color: isCurrent
                        ? const Color(0xFF168B68)
                        : SocialPrototypeColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Matched · ' + _formatDate(record.matchedAt),
                  style: SocialPrototypeTypography.caption,
                ),
                if (record.endedAt != null)
                  Text(
                    'Ended · ' + _formatDate(record.endedAt!),
                    style: SocialPrototypeTypography.caption,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.people_outline_rounded,
              size: 64,
              color: SocialPrototypeColors.primaryPurple,
            ),
            const SizedBox(height: 16),
            const Text(
              'No Connections Yet',
              style: SocialPrototypeTypography.headline,
            ),
            const SizedBox(height: 8),
            const Text(
              "When you and another member mutually like each other, you'll see your connection history here.",
              textAlign: TextAlign.center,
              style: SocialPrototypeTypography.body,
            ),
            if (onExplore != null) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onExplore,
                child: const Text('Discover People'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _accessDeniedState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 52,
              color: SocialPrototypeColors.copperAccent,
            ),
            SizedBox(height: 14),
            Text(
              'Access Restricted',
              style: SocialPrototypeTypography.headline,
            ),
            SizedBox(height: 8),
            Text(
              'Match history requires an active authorized Social session.',
              textAlign: TextAlign.center,
              style: SocialPrototypeTypography.body,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return date.year.toString() + '-' + month + '-' + day;
  }
}
