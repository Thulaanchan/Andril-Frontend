import 'package:flutter/material.dart';

/// Displays only a media URL already returned by the authorized gallery scope.
/// An absent or invalid URL stays visibly unavailable instead of implying that
/// a placeholder is the member's photo.
class HobbiesGalleryMediaPreview extends StatelessWidget {
  const HobbiesGalleryMediaPreview({
    required this.mediaUrl,
    required this.title,
    this.fit = BoxFit.cover,
    this.isVideo = false,
    super.key,
  });

  final String? mediaUrl;
  final String title;
  final BoxFit fit;
  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(mediaUrl ?? '');
    final valid = uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
    if (!valid || isVideo) {
      return _UnavailableMedia(isVideo: isVideo);
    }
    return Image.network(
      uri.toString(),
      key: const Key('hobbies_authorized_media_image'),
      fit: fit,
      semanticLabel: title,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const Center(child: CircularProgressIndicator.adaptive()),
      errorBuilder: (context, error, stackTrace) =>
          const _UnavailableMedia(isVideo: false),
    );
  }
}

class _UnavailableMedia extends StatelessWidget {
  const _UnavailableMedia({required this.isVideo});

  final bool isVideo;

  @override
  Widget build(BuildContext context) => Center(
        child: Icon(
          isVideo
              ? Icons.play_circle_outline_rounded
              : Icons.broken_image_outlined,
          size: 48,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          semanticLabel:
              isVideo ? 'Video preview unavailable' : 'Photo unavailable',
        ),
      );
}
