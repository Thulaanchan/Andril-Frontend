import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/screens/hobbies_gallery_screen.dart';
import '../widgets/hobbies_gallery_modals.dart';
import '../widgets/hobbies_gallery_media_preview.dart';

/// Fullscreen Hobbies Photo Lightbox & Metadata Viewer (HOB-01 / H22).
///
/// Security Invariants:
/// - Fails closed when [isAccessDenied] is true, withholding title/caption/URLs.
/// - Delegates mutations (`onSetCover`, `onEditTitle`, `onDeleteConfirmed`) to
///   explicitly injected authorized callbacks only.
class HobbiesPhotoLightboxScreen extends StatelessWidget {
  final HobbiesGalleryItem? item;
  final bool isAccessDenied;
  final VoidCallback? onSetCover;
  final VoidCallback? onEditTitle;
  final Future<void> Function(HobbiesGalleryItem item)? onDeleteConfirmed;

  const HobbiesPhotoLightboxScreen({
    super.key,
    required this.item,
    this.isAccessDenied = false,
    this.onSetCover,
    this.onEditTitle,
    this.onDeleteConfirmed,
  });

  void _showMetadataDialog(BuildContext context, HobbiesGalleryItem media) {
    final DateFormat fmt = DateFormat('MMM d, yyyy');
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        key: const Key('hobbies_lightbox_metadata_dialog'),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18.0),
        ),
        title: const Text(
          'Media Metadata',
          style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Title: ${media.title}'),
            const SizedBox(height: 4.0),
            Text('Category: ${media.hobbyTag ?? 'General'}'),
            const SizedBox(height: 4.0),
            Text('Type: ${media.mediaType.name.toUpperCase()}'),
            const SizedBox(height: 4.0),
            Text('Visibility: ${media.visibility.name}'),
            if (media.createdAt != null) ...<Widget>[
              const SizedBox(height: 4.0),
              Text('Date: ${fmt.format(media.createdAt!.toLocal())}'),
            ],
            if (media.caption != null) ...<Widget>[
              const SizedBox(height: 8.0),
              Text(
                media.caption!,
                style: const TextStyle(color: HobbiesTheme.textSecondary),
              ),
            ],
          ],
        ),
        actions: <Widget>[
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDelete(
    BuildContext context,
    HobbiesGalleryItem media,
  ) async {
    final bool confirmed = await showHobbiesTwoStepMediaDeleteFlow(
      context,
      mediaTitle: media.title,
    );
    if (confirmed && onDeleteConfirmed != null) {
      await onDeleteConfirmed!(media);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isAccessDenied || item == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: const Text('Media Viewer'),
        ),
        body: Center(
          key: Key(
            isAccessDenied
                ? 'hobbies_lightbox_access_denied'
                : 'hobbies_lightbox_unavailable',
          ),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              isAccessDenied
                  ? 'Access denied: you are not authorized to view this private Hobbies media.'
                  : 'Media details are unavailable.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
        ),
      );
    }

    final HobbiesGalleryItem media = item!;
    return Scaffold(
      key: const Key('hobbies_photo_lightbox_screen'),
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(media.title),
        actions: <Widget>[
          IconButton(
            key: const Key('hobbies_lightbox_info_btn'),
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: 'View metadata',
            onPressed: () => _showMetadataDialog(context, media),
          ),
          IconButton(
            key: const Key('hobbies_lightbox_more_btn'),
            icon: const Icon(Icons.more_vert_rounded),
            tooltip: 'Media actions',
            onPressed: () {
              HobbiesOwnerPhotoActionsSheet.show(
                context,
                item: media,
                onViewDetails: () => _showMetadataDialog(context, media),
                onSetCover: onSetCover,
                onEditTitle: onEditTitle,
                onDeleteTap: onDeleteConfirmed == null
                    ? null
                    : () => _handleDelete(context, media),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: Center(
              child: Container(
                margin: const EdgeInsets.all(20.0),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(18.0),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: SizedBox.expand(
                      child: HobbiesGalleryMediaPreview(
                        mediaUrl: media.mediaUrl,
                        title: media.title,
                        fit: BoxFit.contain,
                        isVideo:
                            media.mediaType == HobbiesGalleryMediaType.video,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    media.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (media.caption != null) ...<Widget>[
                    const SizedBox(height: 4.0),
                    Text(
                      media.caption!,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13.0,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
