import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/widgets/andril_hobbies_scaffold.dart';
import '../../domain/entities/hobbies_map_contribution.dart';
import '../widgets/hobbies_map_dialogs.dart';

/// Presentation states for [HobbiesMyMapSubmissionsScreen].
enum HobbiesMapSubmissionsState {
  ready,
  loading,
  empty,
  unavailable,
  error,
  accessDenied,
}

/// My Map Photo Submissions Roster Screen (HOB-03 / H35).
class HobbiesMyMapSubmissionsScreen extends StatefulWidget {
  final List<HobbiesMapContribution>? submissions;
  final HobbiesMapSubmissionsState state;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const HobbiesMyMapSubmissionsScreen({
    super.key,
    this.submissions,
    this.state = HobbiesMapSubmissionsState.unavailable,
    this.errorMessage,
    this.onRetry,
  });

  @override
  State<HobbiesMyMapSubmissionsScreen> createState() =>
      _HobbiesMyMapSubmissionsScreenState();
}

class _HobbiesMyMapSubmissionsScreenState
    extends State<HobbiesMyMapSubmissionsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'My Map Submissions',
      showWave: true,
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (widget.state) {
      case HobbiesMapSubmissionsState.loading:
        return const Center(
          child: CircularProgressIndicator(color: HobbiesColors.primary),
        );
      case HobbiesMapSubmissionsState.accessDenied:
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'Access to map submissions requires an active Hobbies profile.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      case HobbiesMapSubmissionsState.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(widget.errorMessage ?? 'Unable to load submissions.'),
                if (widget.onRetry != null) ...<Widget>[
                  const SizedBox(height: 12.0),
                  ElevatedButton(
                    onPressed: widget.onRetry,
                    child: const Text('Retry'),
                  ),
                ],
              ],
            ),
          ),
        );
      case HobbiesMapSubmissionsState.unavailable:
        return const Center(
          key: Key('hobbies_map_submissions_unavailable'),
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'Map submissions history is awaiting backend integration.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      case HobbiesMapSubmissionsState.empty:
      case HobbiesMapSubmissionsState.ready:
        final List<HobbiesMapContribution> list =
            widget.submissions ?? const <HobbiesMapContribution>[];
        if (widget.state == HobbiesMapSubmissionsState.ready &&
            widget.submissions == null) {
          return const Center(
            key: Key('hobbies_map_submissions_unavailable'),
            child: Text(
              'Map submissions history is awaiting backend integration.',
            ),
          );
        }

        return Column(
          children: <Widget>[
            Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                labelColor: const Color(0xFF064E3B),
                unselectedLabelColor: HobbiesTheme.textSecondary,
                indicatorColor: const Color(0xFF064E3B),
                tabs: const <Tab>[
                  Tab(text: 'All'),
                  Tab(text: 'Approved'),
                  Tab(text: 'Pending'),
                  Tab(text: 'Rejected'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: <Widget>[
                  _buildList(list),
                  _buildList(
                    list.where((c) => c.isApproved).toList(growable: false),
                  ),
                  _buildList(
                    list.where((c) => c.isPending).toList(growable: false),
                  ),
                  _buildList(
                    list.where((c) => c.isRejected).toList(growable: false),
                  ),
                ],
              ),
            ),
          ],
        );
    }
  }

  Widget _buildList(List<HobbiesMapContribution> items) {
    if (items.isEmpty) {
      return const Center(
        key: Key('hobbies_map_submissions_empty'),
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'No submissions in this category yet.',
            style: TextStyle(color: HobbiesTheme.textSecondary),
          ),
        ),
      );
    }

    final DateFormat fmt = DateFormat('MMM d, yyyy');
    return ListView.separated(
      padding: const EdgeInsets.all(16.0),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10.0),
      itemBuilder: (BuildContext context, int index) {
        final HobbiesMapContribution c = items[index];
        final String fpText = switch (c.status) {
          HobbiesMapContributionStatus.approved =>
            '+${c.awardedFlightPoints} FP',
          HobbiesMapContributionStatus.pending => '0 FP (Pending)',
          HobbiesMapContributionStatus.rejected => '0 FP (Rejected)',
        };
        return Card(
          child: ListTile(
            key: Key('hobbies_map_submission_${c.id}'),
            title: Text(
              c.attractionName,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${fmt.format(c.submittedAt.toLocal())} • $fpText',
              style: const TextStyle(fontSize: 12.0),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (_) =>
                    HobbiesMapContributionDetailDialog(contribution: c),
              );
            },
          ),
        );
      },
    );
  }
}
