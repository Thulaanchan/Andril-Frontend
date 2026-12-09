import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import '../../domain/entities/hobbies_club.dart';
import '../../domain/entities/hobbies_club_creation_policy.dart';
import '../../domain/entities/hobbies_club_member_preview.dart';

/// Shared modal dialogs and confirmation sheets for Club Creation and
/// Management (CF-06, CF-07, H47, H61, H62, H82, H83, H84).
///
/// Security & UX invariants:
/// - Constraint-aware, scrollable sheet/dialog bodies with pinned footers so
///   Close, Cancel, Save, and Confirm controls remain reachable at 320x568,
///   390x844, 412x915, and 800x600 viewports.
/// - All sensitive management confirmation modals wrap content in
///   [_ConfirmationAuthorizationGate] so authorization withdrawal or Club
///   context replacement immediately withholds sensitive details, disables
///   confirmation actions, and dismisses the modal route.
abstract final class HobbiesClubManagementDialogs {
  HobbiesClubManagementDialogs._();

  static Future<bool?> showDiscardDraftDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext ctx) => Dialog(
        key: const Key('hobbies_club_discard_draft_dialog'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.0),
        ),
        backgroundColor: Colors.white,
        insetPadding:
            const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 52.0,
                height: 52.0,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.edit_off_rounded,
                  color: Color(0xFFD97706),
                  size: 26.0,
                ),
              ),
              const SizedBox(height: 14.0),
              const Text(
                'Discard Unsaved Changes?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17.0,
                  fontWeight: FontWeight.w800,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 8.0),
              const Text(
                'You have unsaved club details in this draft. Leaving now will discard your changes.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.0,
                  color: HobbiesTheme.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20.0),
              SizedBox(
                width: double.infinity,
                height: 44.0,
                child: ElevatedButton(
                  key: const Key('hobbies_club_discard_confirm_button'),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HobbiesTheme.errorColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  child: const Text(
                    'Discard & Leave',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
              SizedBox(
                width: double.infinity,
                height: 44.0,
                child: TextButton(
                  key: const Key('hobbies_club_discard_keep_button'),
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text(
                    'Keep Editing',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: HobbiesTheme.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> showRolesPermissionsSheet(
    BuildContext context, {
    ValueListenable<bool>? authorizedListenable,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => _ConfirmationAuthorizationGate(
        authorizedListenable: authorizedListenable,
        builder: (BuildContext gatedCtx, bool isAuthorized) {
          if (!isAuthorized) {
            return const _RevokedModalSheet();
          }
          return const _RolesPermissionsSheet();
        },
      ),
    );
  }

  static Future<HobbiesClubMemberRole?> showRoleChangeSheet(
    BuildContext context, {
    required HobbiesClubMemberPreview member,
    ValueListenable<bool>? authorizedListenable,
  }) {
    return showModalBottomSheet<HobbiesClubMemberRole>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => _ConfirmationAuthorizationGate(
        authorizedListenable: authorizedListenable,
        builder: (BuildContext gatedCtx, bool isAuthorized) {
          if (!isAuthorized) {
            return const _RevokedModalSheet();
          }
          return _RoleChangeSheet(member: member);
        },
      ),
    );
  }

  static Future<bool?> showRemoveMemberDialog(
    BuildContext context, {
    required HobbiesClubMemberPreview member,
    required String clubName,
    ValueListenable<bool>? authorizedListenable,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext ctx) => _ConfirmationAuthorizationGate(
        authorizedListenable: authorizedListenable,
        builder: (BuildContext gatedCtx, bool isAuthorized) {
          if (!isAuthorized) {
            return const _RevokedModalDialog();
          }
          return Dialog(
            key: const Key('hobbies_club_remove_member_dialog'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22.0),
            ),
            backgroundColor: Colors.white,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 56.0,
                    height: 56.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFFECACA),
                        width: 2.0,
                      ),
                    ),
                    child: const Icon(
                      Icons.person_remove_rounded,
                      color: HobbiesTheme.errorColor,
                      size: 28.0,
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  Text(
                    'Remove ${member.displayName}?',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18.0,
                      fontWeight: FontWeight.w800,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    '${member.displayName} will be removed from "$clubName" and will lose member access.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.0,
                      color: HobbiesTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20.0),
                  SizedBox(
                    width: double.infinity,
                    height: 46.0,
                    child: ElevatedButton(
                      key: const Key('hobbies_club_remove_confirm_button'),
                      onPressed: () => Navigator.of(gatedCtx).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: HobbiesTheme.errorColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      child: const Text(
                        'Remove Member',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  SizedBox(
                    width: double.infinity,
                    height: 44.0,
                    child: TextButton(
                      key: const Key('hobbies_club_remove_cancel_button'),
                      onPressed: () => Navigator.of(gatedCtx).pop(false),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: HobbiesTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static Future<bool?> showPrivacyConfirmDialog(
    BuildContext context, {
    required String clubName,
    required bool targetPrivate,
    ValueListenable<bool>? authorizedListenable,
  }) {
    final String nextLabel = targetPrivate ? 'Private Club' : 'Public Club';
    final String impactText = targetPrivate
        ? 'Prospective members will be required to submit join requests for organizer review.'
        : 'Any eligible member may join directly while capacity allows.';

    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext ctx) => _ConfirmationAuthorizationGate(
        authorizedListenable: authorizedListenable,
        builder: (BuildContext gatedCtx, bool isAuthorized) {
          if (!isAuthorized) {
            return const _RevokedModalDialog();
          }
          return Dialog(
            key: const Key('hobbies_club_privacy_confirm_dialog'),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22.0),
            ),
            backgroundColor: Colors.white,
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 52.0,
                    height: 52.0,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE6FAF4),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      targetPrivate
                          ? Icons.lock_outline_rounded
                          : Icons.public_rounded,
                      color: const Color(0xFF064E3B),
                      size: 26.0,
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  Text(
                    'Switch "$clubName" to $nextLabel?',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17.0,
                      fontWeight: FontWeight.w800,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    impactText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.0,
                      color: HobbiesTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20.0),
                  SizedBox(
                    width: double.infinity,
                    height: 46.0,
                    child: ElevatedButton(
                      key: const Key('hobbies_club_privacy_confirm_button'),
                      onPressed: () => Navigator.of(gatedCtx).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF064E3B),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      child: Text(
                        'Confirm $nextLabel',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  SizedBox(
                    width: double.infinity,
                    height: 44.0,
                    child: TextButton(
                      key: const Key('hobbies_club_privacy_cancel_button'),
                      onPressed: () => Navigator.of(gatedCtx).pop(false),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: HobbiesTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Two-step permanent closure safeguard (H61 Review -> H62 Name Confirmation).
  static Future<bool?> showTwoStepClosureFlow(
    BuildContext context, {
    required HobbiesClub club,
    ValueListenable<bool>? authorizedListenable,
  }) async {
    final bool? reviewAccepted = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext ctx) => _ConfirmationAuthorizationGate(
        authorizedListenable: authorizedListenable,
        builder: (BuildContext gatedCtx, bool isAuthorized) {
          if (!isAuthorized) {
            return const _RevokedModalDialog();
          }
          return _ClosureReviewDialog(club: club);
        },
      ),
    );
    if (reviewAccepted != true ||
        !context.mounted ||
        (authorizedListenable != null && !authorizedListenable.value)) {
      return false;
    }
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext ctx) => _ConfirmationAuthorizationGate(
        authorizedListenable: authorizedListenable,
        builder: (BuildContext gatedCtx, bool isAuthorized) {
          if (!isAuthorized) {
            return const _RevokedModalDialog();
          }
          return _ClosureNameConfirmDialog(club: club);
        },
      ),
    );
  }

  static Future<HobbiesClubEditDraft?> showEditInfoDialog(
    BuildContext context, {
    required HobbiesClub club,
    ValueListenable<bool>? authorizedListenable,
  }) {
    return showDialog<HobbiesClubEditDraft>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext ctx) => _ConfirmationAuthorizationGate(
        authorizedListenable: authorizedListenable,
        builder: (BuildContext gatedCtx, bool isAuthorized) {
          if (!isAuthorized) {
            return const _RevokedModalDialog();
          }
          return _EditInfoDialog(club: club);
        },
      ),
    );
  }

  static Future<List<String>?> showRulesEditorDialog(
    BuildContext context, {
    required List<String> initialRules,
    ValueListenable<bool>? authorizedListenable,
  }) {
    return showDialog<List<String>>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext ctx) => _ConfirmationAuthorizationGate(
        authorizedListenable: authorizedListenable,
        builder: (BuildContext gatedCtx, bool isAuthorized) {
          if (!isAuthorized) {
            return const _RevokedModalDialog();
          }
          return _RulesEditorDialog(initialRules: initialRules);
        },
      ),
    );
  }
}

/// Guards an open confirmation dialog/sheet against mid-confirmation authorization
/// revocation or Club context swaps.
class _ConfirmationAuthorizationGate extends StatefulWidget {
  final ValueListenable<bool>? authorizedListenable;
  final Widget Function(BuildContext context, bool isAuthorized) builder;

  const _ConfirmationAuthorizationGate({
    required this.authorizedListenable,
    required this.builder,
  });

  @override
  State<_ConfirmationAuthorizationGate> createState() =>
      _ConfirmationAuthorizationGateState();
}

class _ConfirmationAuthorizationGateState
    extends State<_ConfirmationAuthorizationGate> {
  bool _dismissScheduled = false;

  bool get _isAuthorized => widget.authorizedListenable?.value ?? true;

  @override
  void initState() {
    super.initState();
    widget.authorizedListenable?.addListener(_onAuthorizationChanged);
    if (!_isAuthorized) {
      _scheduleDismiss();
    }
  }

  @override
  void didUpdateWidget(_ConfirmationAuthorizationGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authorizedListenable != widget.authorizedListenable) {
      oldWidget.authorizedListenable?.removeListener(_onAuthorizationChanged);
      widget.authorizedListenable?.addListener(_onAuthorizationChanged);
    }
    if (!_isAuthorized) {
      _scheduleDismiss();
    }
  }

  @override
  void dispose() {
    widget.authorizedListenable?.removeListener(_onAuthorizationChanged);
    super.dispose();
  }

  void _onAuthorizationChanged() {
    if (!mounted) return;
    if (!_isAuthorized) {
      _scheduleDismiss();
    }
    setState(() {});
  }

  void _scheduleDismiss() {
    if (_dismissScheduled) return;
    _dismissScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ModalRoute<dynamic>? route = ModalRoute.of(context);
      if (route == null || !route.isActive) return;
      final NavigatorState? navigator = route.navigator;
      if (navigator == null) return;
      if (route.isCurrent) {
        navigator.pop();
      } else {
        navigator.removeRoute(route);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _isAuthorized);
  }
}

class _RevokedModalDialog extends StatelessWidget {
  const _RevokedModalDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const Key('hobbies_club_confirmation_revoked_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.lock_outline_rounded,
              color: Color(0xFF475569),
              size: 36.0,
            ),
            const SizedBox(height: 10.0),
            const Text(
              'Authorization Changed',
              style: TextStyle(
                fontSize: 16.0,
                fontWeight: FontWeight.w800,
                color: HobbiesTheme.textDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6.0),
            const Text(
              'This confirmation was cancelled because your management context changed.',
              style: TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14.0),
            SizedBox(
              width: double.infinity,
              height: 44.0,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RevokedModalSheet extends StatelessWidget {
  const _RevokedModalSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        key: const Key('hobbies_club_confirmation_revoked_sheet'),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
        ),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.lock_outline_rounded,
              color: Color(0xFF475569),
              size: 36.0,
            ),
            const SizedBox(height: 10.0),
            const Text(
              'Authorization Changed',
              style: TextStyle(
                fontSize: 16.0,
                fontWeight: FontWeight.w800,
                color: HobbiesTheme.textDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6.0),
            const Text(
              'This confirmation was cancelled because your management context changed.',
              style: TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14.0),
            SizedBox(
              width: double.infinity,
              height: 44.0,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RolesPermissionsSheet extends StatelessWidget {
  const _RolesPermissionsSheet();

  @override
  Widget build(BuildContext context) {
    final double maxSheetHeight = MediaQuery.sizeOf(context).height * 0.85;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Container(
          key: const Key('hobbies_club_roles_matrix_sheet'),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 10.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 40.0,
                        height: 4.0,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2.0),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12.0),
                    const Text(
                      'Club Roles & Permissions Matrix',
                      style: TextStyle(
                        fontSize: 18.0,
                        fontWeight: FontWeight.w800,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    const Text(
                      'Authority and moderation scope across Club roles. Server authority remains authoritative.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: HobbiesTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  key: const Key('hobbies_club_roles_matrix_scroll'),
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _buildTierCard(
                        title: 'Club Creator / Organizer',
                        badgeColor: const Color(0xFFFEF3C7),
                        textColor: const Color(0xFF92400E),
                        permissions: const <String>[
                          'Full club governance and configuration control',
                          'Appoint or update Admins and Moderators',
                          'Initiate permanent club closure',
                          'Cannot be removed via member roster controls',
                        ],
                      ),
                      const SizedBox(height: 10.0),
                      _buildTierCard(
                        title: 'Club Admin',
                        badgeColor: const Color(0xFFE0E7FF),
                        textColor: const Color(0xFF3730A3),
                        permissions: const <String>[
                          'Review pending join requests',
                          'Update club guidelines and configuration',
                          'Remove disruptive members when authorized',
                        ],
                      ),
                      const SizedBox(height: 10.0),
                      _buildTierCard(
                        title: 'Moderator',
                        badgeColor: const Color(0xFFD1FAE5),
                        textColor: const Color(0xFF065F46),
                        permissions: const <String>[
                          'Review join applications when authorized',
                          'Help uphold community guidelines',
                        ],
                      ),
                      const SizedBox(height: 10.0),
                      _buildTierCard(
                        title: 'Member',
                        badgeColor: const Color(0xFFF1F5F9),
                        textColor: const Color(0xFF334155),
                        permissions: const <String>[
                          'View member-only club details and roster',
                          'Participate in authorized club discussions',
                        ],
                      ),
                      const SizedBox(height: 12.0),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20.0, 10.0, 20.0, 16.0),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 46.0,
                  child: ElevatedButton(
                    key: const Key('hobbies_club_roles_matrix_close_button'),
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF064E3B),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    child: const Text(
                      'Close Matrix',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTierCard({
    required String title,
    required Color badgeColor,
    required Color textColor,
    required List<String> permissions,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(8.0),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ),
          const SizedBox(height: 8.0),
          ...permissions.map(
            (String item) => Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: Text(
                '• $item',
                style: const TextStyle(
                  fontSize: 12.0,
                  color: HobbiesTheme.textDark,
                  height: 1.3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleChangeSheet extends StatefulWidget {
  final HobbiesClubMemberPreview member;

  const _RoleChangeSheet({required this.member});

  @override
  State<_RoleChangeSheet> createState() => _RoleChangeSheetState();
}

class _RoleChangeSheetState extends State<_RoleChangeSheet> {
  late HobbiesClubMemberRole _selectedRole;

  @override
  void initState() {
    super.initState();
    final HobbiesClubMemberRole? initial = widget.member.role;
    _selectedRole = (initial != null && initial != HobbiesClubMemberRole.owner)
        ? initial
        : HobbiesClubMemberRole.member;
  }

  @override
  Widget build(BuildContext context) {
    final double maxSheetHeight = MediaQuery.sizeOf(context).height * 0.85;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Container(
          key: const Key('hobbies_club_role_change_sheet'),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 10.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 40.0,
                        height: 4.0,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2.0),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12.0),
                    Text(
                      'Change Role: ${widget.member.displayName}',
                      style: const TextStyle(
                        fontSize: 17.0,
                        fontWeight: FontWeight.w800,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      'Current: ${widget.member.role?.label ?? 'Unavailable'}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: HobbiesTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  key: const Key('hobbies_club_role_change_scroll'),
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _buildRoleTile(
                        role: HobbiesClubMemberRole.admin,
                        title: 'Admin',
                        description:
                            'Can review join requests, update club guidelines, and manage roles.',
                        icon: Icons.admin_panel_settings_rounded,
                      ),
                      const SizedBox(height: 8.0),
                      _buildRoleTile(
                        role: HobbiesClubMemberRole.moderator,
                        title: 'Moderator',
                        description:
                            'Can review join applications and enforce community guidelines.',
                        icon: Icons.shield_rounded,
                      ),
                      const SizedBox(height: 8.0),
                      _buildRoleTile(
                        role: HobbiesClubMemberRole.member,
                        title: 'Member',
                        description:
                            'Participates in authorized club roster and discussions.',
                        icon: Icons.person_rounded,
                      ),
                      const SizedBox(height: 12.0),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20.0, 10.0, 20.0, 16.0),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SizedBox(
                      width: double.infinity,
                      height: 46.0,
                      child: ElevatedButton(
                        key: const Key('hobbies_club_role_save_button'),
                        onPressed: () =>
                            Navigator.of(context).pop(_selectedRole),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF064E3B),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.0),
                          ),
                        ),
                        child: const Text(
                          'Save Role Assignment',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6.0),
                    SizedBox(
                      width: double.infinity,
                      height: 44.0,
                      child: TextButton(
                        key: const Key('hobbies_club_role_cancel_button'),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: HobbiesTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleTile({
    required HobbiesClubMemberRole role,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final bool isSelected = _selectedRole == role;
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: '$title role',
      child: InkWell(
        key: Key('hobbies_club_role_option_${role.name}'),
        onTap: () => setState(() => _selectedRole = role),
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          padding: const EdgeInsets.all(12.0),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFE6FAF4) : Colors.white,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF064E3B)
                  : const Color(0xFFE2E8F0),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                icon,
                color: isSelected
                    ? const Color(0xFF064E3B)
                    : HobbiesTheme.textSecondary,
                size: 20.0,
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? const Color(0xFF064E3B)
                            : HobbiesTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: HobbiesTheme.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isSelected
                    ? const Color(0xFF064E3B)
                    : HobbiesTheme.textSecondary,
                size: 20.0,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClosureReviewDialog extends StatelessWidget {
  final HobbiesClub club;

  const _ClosureReviewDialog({required this.club});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const Key('hobbies_club_closure_review_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22.0)),
      backgroundColor: Colors.white,
      insetPadding:
          const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 56.0,
                height: 56.0,
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFFECACA),
                    width: 2.0,
                  ),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: HobbiesTheme.errorColor,
                  size: 28.0,
                ),
              ),
            ),
            const SizedBox(height: 14.0),
            Center(
              child: Text(
                'Close "${club.name}"?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18.0,
                  fontWeight: FontWeight.w800,
                  color: HobbiesTheme.textDark,
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            const Center(
              child: Text(
                'Please review what happens when a club is permanently closed:',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 16.0),
            _buildConsequence(
              Icons.archive_outlined,
              'Discussions Archived',
              'Club feeds become read-only and no new posts can be added.',
            ),
            const SizedBox(height: 10.0),
            _buildConsequence(
              Icons.visibility_off_outlined,
              'Removed from Discovery',
              'The club no longer accepts new members or join requests.',
            ),
            const SizedBox(height: 10.0),
            _buildConsequence(
              Icons.person_remove_outlined,
              'Active Memberships Conclude',
              'Existing members are notified that the club has closed.',
            ),
            const SizedBox(height: 20.0),
            SizedBox(
              width: double.infinity,
              height: 46.0,
              child: ElevatedButton(
                key: const Key('hobbies_club_closure_proceed_button'),
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: HobbiesTheme.errorColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
                child: const Text(
                  'I Understand, Proceed',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            SizedBox(
              width: double.infinity,
              height: 44.0,
              child: TextButton(
                key: const Key('hobbies_club_closure_keep_button'),
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text(
                  'Keep Club Open',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConsequence(IconData icon, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(7.0),
          decoration: BoxDecoration(
            color: const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(9.0),
          ),
          child: Icon(icon, color: HobbiesTheme.errorColor, size: 18.0),
        ),
        const SizedBox(width: 10.0),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                desc,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: HobbiesTheme.textSecondary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ClosureNameConfirmDialog extends StatefulWidget {
  final HobbiesClub club;

  const _ClosureNameConfirmDialog({required this.club});

  @override
  State<_ClosureNameConfirmDialog> createState() =>
      _ClosureNameConfirmDialogState();
}

class _ClosureNameConfirmDialogState extends State<_ClosureNameConfirmDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _isMatch = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    final bool match = _controller.text.trim().toLowerCase() ==
        widget.club.name.trim().toLowerCase();
    if (_isMatch != match) {
      setState(() => _isMatch = match);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const Key('hobbies_club_closure_confirm_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22.0)),
      backgroundColor: Colors.white,
      insetPadding:
          const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Final Confirmation',
              style: TextStyle(
                fontSize: 19.0,
                fontWeight: FontWeight.w800,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              'Type "${widget.club.name}" below to confirm permanent closure.',
              style: const TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14.0),
            TextField(
              key: const Key('hobbies_club_closure_name_input'),
              controller: _controller,
              decoration: InputDecoration(
                hintText: widget.club.name,
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
              ),
            ),
            const SizedBox(height: 18.0),
            SizedBox(
              width: double.infinity,
              height: 46.0,
              child: ElevatedButton(
                key: const Key('hobbies_club_closure_final_confirm_button'),
                onPressed: _isMatch
                    ? () => Navigator.of(context).pop(true)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: HobbiesTheme.errorColor,
                  disabledBackgroundColor: const Color(0xFFFCA5A5),
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white70,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
                child: const Text(
                  'Permanently Close Club',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            SizedBox(
              width: double.infinity,
              height: 44.0,
              child: TextButton(
                key: const Key('hobbies_club_closure_final_cancel_button'),
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditInfoDialog extends StatefulWidget {
  final HobbiesClub club;

  const _EditInfoDialog({required this.club});

  @override
  State<_EditInfoDialog> createState() => _EditInfoDialogState();
}

class _EditInfoDialogState extends State<_EditInfoDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final TextEditingController _tagController;
  late String _selectedCategory;
  late List<String> _tags;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.club.name);
    _descController = TextEditingController(text: widget.club.description);
    _tagController = TextEditingController();
    _selectedCategory =
        HobbiesClubCategories.supported.contains(widget.club.category)
            ? widget.club.category
            : HobbiesClubCategories.supported.first;
    _tags = List<String>.from(widget.club.tags);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  void _addTag() {
    final String text = _tagController.text.trim();
    if (text.isNotEmpty && !_tags.contains(text) && _tags.length < 5) {
      setState(() {
        _tags.add(text);
        _tagController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const Key('hobbies_club_edit_info_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      backgroundColor: Colors.white,
      insetPadding:
          const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Edit Club Information',
                style: TextStyle(
                  fontSize: 17.0,
                  fontWeight: FontWeight.w800,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 14.0),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      TextFormField(
                key: const Key('hobbies_club_edit_name_input'),
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Club Name',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
                validator: (String? val) {
                  final String trimmed = val?.trim() ?? '';
                  if (trimmed.isEmpty) return 'Club name is required';
                  if (trimmed.length < 3) {
                    return 'Name must be at least 3 characters';
                  }
                  if (trimmed.length > 50) {
                    return 'Name must be 50 characters or less';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12.0),
              const Text(
                'Category',
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w700,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 6.0),
              Wrap(
                spacing: 6.0,
                runSpacing: 6.0,
                children: HobbiesClubCategories.supported.map((String cat) {
                  final bool isSelected = _selectedCategory == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (bool selected) {
                      if (selected) setState(() => _selectedCategory = cat);
                    },
                    selectedColor: const Color(0xFF064E3B),
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : HobbiesTheme.textDark,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12.0),
              TextFormField(
                key: const Key('hobbies_club_edit_desc_input'),
                controller: _descController,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: 'Description',
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
                validator: (String? val) {
                  final String trimmed = val?.trim() ?? '';
                  if (trimmed.isEmpty) return 'Description is required';
                  if (trimmed.length < 10) {
                    return 'Please provide at least 10 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10.0),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      key: const Key('hobbies_club_edit_tag_input'),
                      controller: _tagController,
                      decoration: InputDecoration(
                        hintText: 'Add tag (max 5)',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                      ),
                      onSubmitted: (_) => _addTag(),
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  IconButton(
                    key: const Key('hobbies_club_edit_add_tag_button'),
                    onPressed: _tags.length < 5 ? _addTag : null,
                    tooltip: 'Add tag',
                    icon: const Icon(
                      Icons.add_circle,
                      color: Color(0xFF064E3B),
                    ),
                  ),
                ],
              ),
              if (_tags.isNotEmpty) ...[
                const SizedBox(height: 8.0),
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: _tags
                      .map(
                        (String tag) => Chip(
                          label: Text('#$tag'),
                          onDeleted: () => setState(() => _tags.remove(tag)),
                        ),
                      )
                      .toList(),
                ),
              ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16.0),
              SizedBox(
                width: double.infinity,
                height: 46.0,
                child: ElevatedButton(
                  key: const Key('hobbies_club_edit_save_button'),
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) return;
                    Navigator.of(context).pop(
                      HobbiesClubEditDraft(
                        name: _nameController.text.trim(),
                        description: _descController.text.trim(),
                        category: _selectedCategory,
                        tags: _tags,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF064E3B),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  child: const Text(
                    'Save Changes',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
              SizedBox(
                width: double.infinity,
                height: 44.0,
                child: TextButton(
                  key: const Key('hobbies_club_edit_cancel_button'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: HobbiesTheme.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RulesEditorDialog extends StatefulWidget {
  final List<String> initialRules;

  const _RulesEditorDialog({required this.initialRules});

  @override
  State<_RulesEditorDialog> createState() => _RulesEditorDialogState();
}

class _RulesEditorDialogState extends State<_RulesEditorDialog> {
  final TextEditingController _inputController = TextEditingController();
  late List<String> _rules;

  @override
  void initState() {
    super.initState();
    _rules = List<String>.from(widget.initialRules);
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _addRule() {
    final String text = _inputController.text.trim();
    if (text.isNotEmpty && _rules.length < 10) {
      setState(() {
        _rules.add(text);
        _inputController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const Key('hobbies_club_rules_editor_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      backgroundColor: Colors.white,
      insetPadding:
          const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'Rules & Guidelines',
              style: TextStyle(
                fontSize: 17.0,
                fontWeight: FontWeight.w800,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 6.0),
            const Text(
              'Add up to 10 guidelines to keep community discussions welcoming.',
              style: TextStyle(
                fontSize: 12.0,
                color: HobbiesTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 12.0),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
              children: <Widget>[
                Expanded(
                  child: TextField(
                    key: const Key('hobbies_club_rules_dialog_input'),
                    controller: _inputController,
                    decoration: InputDecoration(
                      hintText: 'Add a community rule...',
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                    ),
                    onSubmitted: (_) => _addRule(),
                  ),
                ),
                const SizedBox(width: 8.0),
                ElevatedButton(
                  key: const Key('hobbies_club_rules_dialog_add_button'),
                  onPressed: _rules.length < 10 ? _addRule : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF064E3B),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14.0,
                      vertical: 12.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                  child: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            if (_rules.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12.0),
                child: Text(
                  'No rules added yet.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
              )
            else
              ...List<Widget>.generate(_rules.length, (int i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${i + 1}.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF064E3B),
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: Text(
                          _rules[i],
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: HobbiesTheme.textDark,
                          ),
                        ),
                      ),
                      IconButton(
                        key: Key('hobbies_club_rules_dialog_remove_$i'),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: HobbiesTheme.errorColor,
                          size: 18.0,
                        ),
                        tooltip: 'Remove rule',
                        onPressed: () => setState(() => _rules.removeAt(i)),
                      ),
                    ],
                  ),
                );
              }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14.0),
            SizedBox(
              width: double.infinity,
              height: 46.0,
              child: ElevatedButton(
                key: const Key('hobbies_club_rules_dialog_save_button'),
                onPressed: () =>
                    Navigator.of(context).pop(List<String>.unmodifiable(_rules)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF064E3B),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
                child: const Text(
                  'Save Guidelines',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            SizedBox(
              width: double.infinity,
              height: 44.0,
              child: TextButton(
                key: const Key('hobbies_club_rules_dialog_cancel_button'),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Cancel',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
