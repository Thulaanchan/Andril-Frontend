import 'package:flutter/material.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/widgets/andril_hobbies_scaffold.dart';
import '../../domain/entities/hobbies_discovery_person.dart';

/// Connection standing between the active Hobbies user and a discovered peer.
enum HobbiesVisitorConnectionStatus {
  none,
  pendingSent,
  pendingReceived,
  connected,
  blocked,
}

/// Presentation states for [HobbiesVisitorProfileScreen].
enum HobbiesVisitorProfileState {
  ready,
  loading,
  unavailable,
  privateRestricted,
  blocked,
  error,
  accessDenied,
}

/// Hobbies Visitor Profile Screen (CF-04 / CF-05 / H88).
///
/// Privacy & Security Invariants:
/// - Fail-closed on [HobbiesVisitorProfileState.blocked], [privateRestricted],
///   [accessDenied], or null [person] (withholds all profile details).
/// - Excludes Learning/Social identifiers and MoodTone.
class HobbiesVisitorProfileScreen extends StatelessWidget {
  final HobbiesDiscoveryPerson? person;
  final HobbiesVisitorProfileState state;
  final HobbiesVisitorConnectionStatus connectionStatus;
  final List<String> mutualInterests;
  final String? errorMessage;
  final VoidCallback? onConnectTap;
  final VoidCallback? onCancelRequestTap;
  final VoidCallback? onAcceptRequestTap;
  final VoidCallback? onChatTap;
  final VoidCallback? onConnectionsTap;
  final ValueChanged<String>? onReportUser;
  final VoidCallback? onBlockUser;
  final VoidCallback? onRetry;
  final VoidCallback? onBackTap;

  const HobbiesVisitorProfileScreen({
    super.key,
    this.person,
    this.state = HobbiesVisitorProfileState.unavailable,
    this.connectionStatus = HobbiesVisitorConnectionStatus.none,
    this.mutualInterests = const <String>[],
    this.errorMessage,
    this.onConnectTap,
    this.onCancelRequestTap,
    this.onAcceptRequestTap,
    this.onChatTap,
    this.onConnectionsTap,
    this.onReportUser,
    this.onBlockUser,
    this.onRetry,
    this.onBackTap,
  });

  void _showSafetySheet(BuildContext context, HobbiesDiscoveryPerson target) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (BuildContext ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                key: const Key('hobbies_visitor_report_option'),
                leading: const Icon(
                  Icons.report_problem_outlined,
                  color: Color(0xFFB45309),
                ),
                title: Text('Report ${target.displayName}'),
                subtitle: const Text('Spam, harassment, or policy violation'),
                onTap: onReportUser == null
                    ? null
                    : () {
                        Navigator.of(ctx).pop();
                        onReportUser!('Inappropriate behavior');
                      },
              ),
              ListTile(
                key: const Key('hobbies_visitor_block_option'),
                leading: const Icon(
                  Icons.block_rounded,
                  color: HobbiesTheme.errorColor,
                ),
                title: Text('Block ${target.displayName}'),
                subtitle: const Text(
                  'Hide profile and revoke Hobbies interactions',
                ),
                onTap: onBlockUser == null
                    ? null
                    : () {
                        Navigator.of(ctx).pop();
                        onBlockUser!();
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Member Profile',
      showWave: true,
      onBack: onBackTap,
      actions: state == HobbiesVisitorProfileState.ready && person != null
          ? <Widget>[
              IconButton(
                key: const Key('hobbies_visitor_safety_btn'),
                icon: const Icon(Icons.more_vert_rounded),
                tooltip: 'Safety options',
                onPressed: () => _showSafetySheet(context, person!),
              ),
            ]
          : null,
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (state) {
      case HobbiesVisitorProfileState.loading:
        return const Center(
          child: CircularProgressIndicator(color: HobbiesColors.primary),
        );
      case HobbiesVisitorProfileState.blocked:
        return const Center(
          key: Key('hobbies_visitor_blocked_state'),
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'This Hobbies profile is blocked and hidden.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      case HobbiesVisitorProfileState.privateRestricted:
        return const Center(
          key: Key('hobbies_visitor_private_state'),
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'This profile is private and only visible to approved connections.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      case HobbiesVisitorProfileState.accessDenied:
        return const Center(
          key: Key('hobbies_visitor_denied_state'),
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text('Access denied.', textAlign: TextAlign.center),
          ),
        );
      case HobbiesVisitorProfileState.error:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(errorMessage ?? 'Unable to load visitor profile.'),
              if (onRetry != null) ...<Widget>[
                const SizedBox(height: 12.0),
                ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
              ],
            ],
          ),
        );
      case HobbiesVisitorProfileState.unavailable:
        return const Center(
          key: Key('hobbies_visitor_unavailable_state'),
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'This Hobbies profile is unavailable right now.',
              textAlign: TextAlign.center,
            ),
          ),
        );
      case HobbiesVisitorProfileState.ready:
        if (person == null ||
            connectionStatus == HobbiesVisitorConnectionStatus.blocked) {
          return const Center(
            key: Key('hobbies_visitor_unavailable_state'),
            child: Text('Profile unavailable.'),
          );
        }
        final HobbiesDiscoveryPerson p = person!;
        return Column(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Row(
                          children: <Widget>[
                            CircleAvatar(
                              radius: 30.0,
                              backgroundColor: const Color(0xFFDCFCE7),
                              child: Text(
                                p.displayName.isNotEmpty
                                    ? p.displayName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  fontSize: 22.0,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF064E3B),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14.0),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    p.displayName,
                                    style: const TextStyle(
                                      fontSize: 18.0,
                                      fontWeight: FontWeight.w800,
                                      color: HobbiesTheme.textDark,
                                    ),
                                  ),
                                  Text(
                                    '${p.primaryHobby} • ${p.city}',
                                    style: const TextStyle(
                                      fontSize: 13.0,
                                      color: HobbiesTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12.0),
                    if (p.bio.isNotEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'About',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: HobbiesTheme.textDark,
                                ),
                              ),
                              const SizedBox(height: 6.0),
                              Text(
                                p.bio,
                                style: const TextStyle(
                                  color: HobbiesTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 12.0),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'Hobbies & Interests',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: HobbiesTheme.textDark,
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            Wrap(
                              spacing: 6.0,
                              runSpacing: 6.0,
                              children: p.interests
                                  .map((String tag) {
                                    final bool isMutual = mutualInterests
                                        .contains(tag);
                                    return Chip(
                                      label: Text(
                                        isMutual ? '$tag • Mutual' : tag,
                                      ),
                                      backgroundColor: isMutual
                                          ? const Color(0xFFDCFCE7)
                                          : const Color(0xFFF1F5F9),
                                    );
                                  })
                                  .toList(growable: false),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: _buildActionButton(),
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildActionButton() {
    switch (connectionStatus) {
      case HobbiesVisitorConnectionStatus.none:
        return ElevatedButton(
          key: const Key('hobbies_visitor_connect_btn'),
          onPressed: onConnectTap,
          child: const Text('Connect'),
        );
      case HobbiesVisitorConnectionStatus.pendingSent:
        return OutlinedButton(
          key: const Key('hobbies_visitor_cancel_request_btn'),
          onPressed: onCancelRequestTap,
          child: const Text('Request Sent (Cancel)'),
        );
      case HobbiesVisitorConnectionStatus.pendingReceived:
        return ElevatedButton(
          key: const Key('hobbies_visitor_accept_request_btn'),
          onPressed: onAcceptRequestTap,
          child: const Text('Accept Connection Request'),
        );
      case HobbiesVisitorConnectionStatus.connected:
        return ElevatedButton.icon(
          key: const Key('hobbies_visitor_chat_btn'),
          onPressed: onChatTap ?? onConnectionsTap,
          icon: const Icon(Icons.chat_bubble_outline_rounded),
          label: Text(
            onChatTap == null && onConnectionsTap != null
                ? 'Open Connections'
                : 'Message Connection',
          ),
        );
      case HobbiesVisitorConnectionStatus.blocked:
        return const SizedBox.shrink();
    }
  }
}
