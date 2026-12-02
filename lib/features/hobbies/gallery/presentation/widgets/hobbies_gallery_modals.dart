import 'package:flutter/material.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/screens/hobbies_gallery_screen.dart';

/// Bottom sheet presenting authorized owner actions for a gallery media item (H23).
class HobbiesOwnerPhotoActionsSheet extends StatelessWidget {
  final HobbiesGalleryItem item;
  final VoidCallback? onViewDetails;
  final VoidCallback? onSetCover;
  final VoidCallback? onEditTitle;
  final VoidCallback? onDeleteTap;

  const HobbiesOwnerPhotoActionsSheet({
    super.key,
    required this.item,
    this.onViewDetails,
    this.onSetCover,
    this.onEditTitle,
    this.onDeleteTap,
  });

  static Future<void> show(
    BuildContext context, {
    required HobbiesGalleryItem item,
    VoidCallback? onViewDetails,
    VoidCallback? onSetCover,
    VoidCallback? onEditTitle,
    VoidCallback? onDeleteTap,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (_) => HobbiesOwnerPhotoActionsSheet(
        item: item,
        onViewDetails: onViewDetails,
        onSetCover: onSetCover,
        onEditTitle: onEditTitle,
        onDeleteTap: onDeleteTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      key: const Key('hobbies_owner_photo_actions_sheet'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 36.0,
              height: 4.0,
              margin: const EdgeInsets.only(bottom: 10.0),
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2.0),
              ),
            ),
            ListTile(
              key: const Key('hobbies_photo_action_details'),
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('View Media Details'),
              onTap: () {
                Navigator.of(context).pop();
                onViewDetails?.call();
              },
            ),
            if (onSetCover != null)
              ListTile(
                key: const Key('hobbies_photo_action_cover'),
                leading: const Icon(
                  Icons.star_outline_rounded,
                  color: HobbiesColors.primary,
                ),
                title: const Text('Set as Cover Media'),
                onTap: () {
                  Navigator.of(context).pop();
                  onSetCover!();
                },
              ),
            if (onEditTitle != null)
              ListTile(
                key: const Key('hobbies_photo_action_edit'),
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit Title'),
                onTap: () {
                  Navigator.of(context).pop();
                  onEditTitle!();
                },
              ),
            if (onDeleteTap != null)
              ListTile(
                key: const Key('hobbies_photo_action_delete'),
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: HobbiesTheme.errorColor,
                ),
                title: const Text(
                  'Delete Media',
                  style: TextStyle(color: HobbiesTheme.errorColor),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  onDeleteTap!();
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Step 1 of mandatory two-step deletion confirmation for Hobbies media (H24 / HP-04).
class HobbiesDeletePhotoStep1Dialog extends StatelessWidget {
  final String mediaTitle;

  const HobbiesDeletePhotoStep1Dialog({super.key, required this.mediaTitle});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('hobbies_delete_photo_step1_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      title: const Text(
        'Remove Media? (Step 1 of 2)',
        style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
      ),
      content: Text(
        'You are about to delete "$mediaTitle" from your private Hobbies gallery. '
        'Continue to final confirmation?',
        style: const TextStyle(
          fontSize: 13.0,
          color: HobbiesTheme.textSecondary,
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('hobbies_delete_step1_cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('hobbies_delete_step1_continue'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Continue'),
        ),
      ],
    );
  }
}

/// Step 2 of mandatory two-step deletion confirmation for Hobbies media (H25 / HP-04).
class HobbiesDeletePhotoStep2Dialog extends StatelessWidget {
  final String mediaTitle;

  const HobbiesDeletePhotoStep2Dialog({super.key, required this.mediaTitle});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('hobbies_delete_photo_step2_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      title: const Row(
        children: <Widget>[
          Icon(Icons.warning_amber_rounded, color: HobbiesTheme.errorColor),
          SizedBox(width: 8.0),
          Expanded(
            child: Text(
              'Confirm Deletion (Step 2 of 2)',
              style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Text(
        'Deleting "$mediaTitle" cannot be undone once confirmed by the server.',
        style: const TextStyle(
          fontSize: 13.0,
          color: HobbiesTheme.textSecondary,
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('hobbies_delete_step2_cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Keep Media'),
        ),
        ElevatedButton(
          key: const Key('hobbies_delete_step2_confirm'),
          style: ElevatedButton.styleFrom(
            backgroundColor: HobbiesTheme.errorColor,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete Permanently'),
        ),
      ],
    );
  }
}

/// Executes the mandatory two-step deletion confirmation flow (H24 -> H25).
Future<bool> showHobbiesTwoStepMediaDeleteFlow(
  BuildContext context, {
  required String mediaTitle,
}) async {
  final bool? step1 = await showDialog<bool>(
    context: context,
    builder: (_) => HobbiesDeletePhotoStep1Dialog(mediaTitle: mediaTitle),
  );
  if (step1 != true || !context.mounted) return false;

  final bool? step2 = await showDialog<bool>(
    context: context,
    builder: (_) => HobbiesDeletePhotoStep2Dialog(mediaTitle: mediaTitle),
  );
  return step2 == true;
}

/// Draft payload emitted by [HobbiesUploadMediaModal].
@immutable
class HobbiesUploadMediaDraft {
  final String title;
  final String hobbyTag;
  final String? caption;
  final int fileSizeBytes;

  const HobbiesUploadMediaDraft({
    required this.title,
    required this.hobbyTag,
    this.caption,
    required this.fileSizeBytes,
  });
}

/// Upload modal enforcing the 5 MB limit (H118 / H66 / HP-02) and fail-closed
/// storage boundaries for Hobbies Media Gallery.
class HobbiesUploadMediaModal extends StatefulWidget {
  static const int maxFileSizeBytes = 5 * 1024 * 1024;
  final ValueChanged<HobbiesUploadMediaDraft>? onUpload;

  const HobbiesUploadMediaModal({super.key, this.onUpload});

  static Future<void> show(
    BuildContext context, {
    ValueChanged<HobbiesUploadMediaDraft>? onUpload,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (_) => HobbiesUploadMediaModal(onUpload: onUpload),
    );
  }

  @override
  State<HobbiesUploadMediaModal> createState() =>
      _HobbiesUploadMediaModalState();
}

class _HobbiesUploadMediaModalState extends State<HobbiesUploadMediaModal> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _captionController = TextEditingController();
  String _selectedCategory = 'Photography';
  int _selectedBytes = 1024 * 1024;
  String? _errorText;

  static const List<String> _categories = <String>[
    'Photography',
    'Pottery',
    'Gardening',
    'Crafts',
    'Baking',
    'Music',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _captionController.dispose();
    super.dispose();
  }

  void _submit() {
    final String title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorText = 'Please enter a media title.');
      return;
    }
    if (_selectedBytes > HobbiesUploadMediaModal.maxFileSizeBytes) {
      setState(
        () => _errorText = 'File exceeds 5 MB maximum upload limit (HP-02).',
      );
      return;
    }
    widget.onUpload?.call(
      HobbiesUploadMediaDraft(
        title: title,
        hobbyTag: _selectedCategory,
        caption: _captionController.text.trim().isEmpty
            ? null
            : _captionController.text.trim(),
        fileSizeBytes: _selectedBytes,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bool isAvailable = widget.onUpload != null;

    return Padding(
      key: const Key('hobbies_upload_media_modal'),
      padding: EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 20.0 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text(
              'Add Hobbies Media',
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.w800,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 6.0),
            const Text(
              'Private to your Hobbies gallery (max 5 MB). Not shared to Learning or Social.',
              style: TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 12.0),
            TextField(
              key: const Key('hobbies_upload_title_field'),
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Media Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10.0),
            DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Hobby Category',
                border: OutlineInputBorder(),
              ),
              items: _categories
                  .map(
                    (String c) =>
                        DropdownMenuItem<String>(value: c, child: Text(c)),
                  )
                  .toList(growable: false),
              onChanged: (String? val) {
                if (val != null) {
                  setState(() => _selectedCategory = val);
                }
              },
            ),
            const SizedBox(height: 10.0),
            TextField(
              key: const Key('hobbies_upload_caption_field'),
              controller: _captionController,
              decoration: const InputDecoration(
                labelText: 'Notes (Optional)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: 8.0),
              Text(
                _errorText!,
                key: const Key('hobbies_upload_error_text'),
                style: const TextStyle(
                  color: HobbiesTheme.errorColor,
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14.0),
            ElevatedButton(
              key: const Key('hobbies_upload_submit_btn'),
              onPressed: isAvailable ? _submit : null,
              child: Text(
                isAvailable ? 'Upload Media' : 'Upload Integration Pending',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
