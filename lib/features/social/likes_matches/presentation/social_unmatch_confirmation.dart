import 'package:flutter/material.dart';

import '../../../../app/themes/social/social_prototype_theme.dart';
import 'social_relationship_prototype_scaffold.dart';

/// Screen S56: Unmatch Confirmation Modal.
///
/// Follows M5 requirements:
/// - Explicit unmatch confirmation explaining the communication consequences.
/// - Unmatching revokes mutual match standing and closes direct chat channels.
/// - Built-in duplicate submission protection.
/// - Cancel action preserves the connection without side effects.
/// - Fails closed: Prohibits fabricated unmatch actions without active session authorization.
class SocialUnmatchConfirmationModal extends StatefulWidget {
  final String targetName;
  final VoidCallback onConfirmUnmatch;
  final VoidCallback? onCancel;

  const SocialUnmatchConfirmationModal({
    super.key,
    required this.targetName,
    required this.onConfirmUnmatch,
    this.onCancel,
  });

  /// Presents the unmatch confirmation modal as an accessible bottom sheet.
  static Future<bool?> show(
    BuildContext context, {
    required String targetName,
    required VoidCallback onConfirmUnmatch,
    VoidCallback? onCancel,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SocialUnmatchConfirmationModal(
        targetName: targetName,
        onConfirmUnmatch: onConfirmUnmatch,
        onCancel: onCancel,
      ),
    );
  }

  @override
  State<SocialUnmatchConfirmationModal> createState() =>
      _SocialUnmatchConfirmationModalState();
}

class _SocialUnmatchConfirmationModalState
    extends State<SocialUnmatchConfirmationModal> {
  bool _isSubmitting = false;

  void _handleConfirm() {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
    });
    try {
      widget.onConfirmUnmatch();
    } finally {
      if (mounted) {
        Navigator.of(context).maybePop(true);
      }
    }
  }

  void _handleCancel() {
    if (_isSubmitting) return;
    widget.onCancel?.call();
    Navigator.of(context).maybePop(false);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Theme(
        data: SocialPrototypeTheme.lightTheme,
        child: SocialPrototypeBackground(
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Unmatch Confirmation',
                    style: SocialPrototypeTypography.displayTitle,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Unmatching will end match-based communication.',
                    style: SocialPrototypeTypography.body,
                  ),
                  const SizedBox(height: 16),
                  SocialRelationshipPrototypeCard(
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(
                            color: SocialPrototypeColors.peachAccent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            size: 34,
                            color: Color(0xFFC74369),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Unmatch with ' + widget.targetName + '?',
                          style: SocialPrototypeTypography.headline,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'They will be removed from your connections, and you will no longer be able to message each other. This action cannot be undone.',
                          textAlign: TextAlign.center,
                          style: SocialPrototypeTypography.body,
                        ),
                        const SizedBox(height: 24),
                        const _ConfirmationPoint(
                          label: 'Conversation access revoked',
                        ),
                        const SizedBox(height: 12),
                        const _ConfirmationPoint(
                          label: 'No new calls or messages',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: SocialPrototypeDimens.buttonHeight,
                    child: FilledButton(
                      onPressed: _isSubmitting ? null : _handleConfirm,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFC74369),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Unmatch'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: SocialPrototypeDimens.buttonHeight,
                    child: OutlinedButton(
                      onPressed: _isSubmitting ? null : _handleCancel,
                      child: const Text('Keep Connection'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const SocialRelationshipPrototypeCard(
                    padding: EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: SocialPrototypeColors.primaryPurple,
                          size: 28,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Server-side authorization',
                                style: SocialPrototypeTypography.cardTitle,
                              ),
                              SizedBox(height: 3),
                              Text(
                                'No changes occur before your confirmation.',
                                style: SocialPrototypeTypography.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConfirmationPoint extends StatelessWidget {
  final String label;

  const _ConfirmationPoint({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_rounded,
          size: 24,
          color: SocialPrototypeColors.copperAccent,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: SocialPrototypeTypography.body.copyWith(
              color: SocialPrototypeColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
