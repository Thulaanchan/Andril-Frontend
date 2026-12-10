import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';

/// Moderation outcome for club reports (`H85`, `H91`, `H92`).
enum HobbiesClubReportDecision {
  dismiss('Dismiss'),
  hideContent('Hide Content');

  const HobbiesClubReportDecision(this.label);

  final String label;
}

/// Immutable club moderation report item.
@immutable
class HobbiesClubReportItem {
  const HobbiesClubReportItem({
    required this.reportId,
    required this.reason,
    required this.reportedMemberName,
    required this.reportedAt,
    this.isResolved = false,
  });

  final String reportId;
  final String reason;
  final String reportedMemberName;
  final DateTime reportedAt;
  final bool isResolved;
}

/// Fail-closed Club Moderation Reports Queue (`H85`, `H91`, `H92`).
class HobbiesClubReportsScreen extends StatelessWidget {
  const HobbiesClubReportsScreen({
    super.key,
    required this.clubId,
    this.isModeratorAuthorized = false,
    this.isBackendAvailable = false,
    this.reports = const <HobbiesClubReportItem>[],
    this.onResolveReport,
  });

  final String clubId;
  final bool isModeratorAuthorized;
  final bool isBackendAvailable;
  final List<HobbiesClubReportItem> reports;
  final void Function(
    HobbiesClubReportItem report,
    HobbiesClubReportDecision decision,
  )?
  onResolveReport;

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Club Moderation Reports',
      body: !isModeratorAuthorized
          ? const Center(
              child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.shield_outlined,
                          size: 40,
                          color: HobbiesTheme.errorColor,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Moderator Authority Required',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: HobbiesTheme.textDark,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Only club owners and designated moderators may review club reports.',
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
              ),
            )
          : !isBackendAvailable
              ? const Center(
              child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Club reports cannot be resolved right now. Please try again later.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ),
                )
              : reports.isEmpty
                  ? const Center(
                      child: Text(
                        'No pending moderation reports for this club.',
                        style: TextStyle(color: HobbiesTheme.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: reports.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final report = reports[index];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '${report.reason} — ${report.reportedMemberName}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: HobbiesTheme.textDark,
                                  ),
                                ),
                                const SizedBox(height: 8),
                        if (onResolveReport != null && !report.isResolved)
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: <Widget>[
                                      TextButton(
                                        onPressed: () => onResolveReport!(
                                          report,
                                          HobbiesClubReportDecision.dismiss,
                                        ),
                                        child: const Text('Dismiss'),
                                      ),
                                      const SizedBox(width: 8),
                                      FilledButton(
                                        onPressed: () => onResolveReport!(
                                          report,
                                          HobbiesClubReportDecision.hideContent,
                                        ),
                                        child: const Text('Hide Content'),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
    );
  }
}
