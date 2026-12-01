import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/gallery/domain/entities/hobbies_media.dart';
import '../domain/entities/hobbies_profile.dart';

/// Displays up to 3 authorized Hobbies gallery/hobby photos for the profile owner.
///
/// Strictly scoped to Hobbies media under HOB-01 and Screen 14 inline slots.
/// Excludes Learning/Social photos and unapproved standalone Photo Portfolios.
class HobbiesProfileGalleryPreview extends StatelessWidget {
  final List<HobbiesMedia> galleryPreview;
  final List<String> profilePhotoUrls;
  final bool isUnavailable;
  final bool isAccessDenied;
  final VoidCallback? onGalleryTap;
  final Widget Function(BuildContext context, String url)? mediaImageBuilder;

  const HobbiesProfileGalleryPreview({
    super.key,
    this.galleryPreview = const <HobbiesMedia>[],
    this.profilePhotoUrls = const <String>[],
    this.isUnavailable = false,
    this.isAccessDenied = false,
    this.onGalleryTap,
    this.mediaImageBuilder,
  });

  static const Color _emeraldDark = Color(0xFF064E3B);
  static const Color _borderColor = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    final List<_PreviewItem> items = _resolveItems();
    final VoidCallback? safeGalleryTap =
        (isAccessDenied || isUnavailable) ? null : onGalleryTap;

    return Semantics(
      container: true,
      label: 'Authorized Hobbies gallery preview section',
      child: Container(
        key: const Key('hobbies_profile_gallery_section'),
        width: double.infinity,
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.0),
          border: Border.all(color: _borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.photo_library_outlined,
                  size: 18.0,
                  color: _emeraldDark,
                ),
                const SizedBox(width: 8.0),
                const Expanded(
                  child: Text(
                    'Hobby Photos & Gallery',
                    style: TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w800,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                ),
                if (items.isNotEmpty)
                  Text(
                    '${items.length}/${HobbiesProfile.maxHobbyPhotos}',
                    style: const TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      color: _emeraldDark,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10.0),
            if (isAccessDenied) ...<Widget>[
              const Text(
                'Hobbies gallery preview is restricted pending verified identity binding.',
                key: Key('hobbies_profile_gallery_access_denied'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
              if (items.isNotEmpty) const SizedBox(height: 10.0),
            ] else if (isUnavailable) ...<Widget>[
              const Text(
                'Hobbies media service is currently unavailable.',
                key: Key('hobbies_profile_gallery_unavailable'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
              if (items.isNotEmpty) const SizedBox(height: 10.0),
            ] else if (items.isEmpty)
              const Text(
                'No hobby photos added yet.',
                key: Key('hobbies_profile_gallery_empty'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
            if (items.isNotEmpty)
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: items
                    .asMap()
                    .entries
                    .map(
                      (MapEntry<int, _PreviewItem> entry) =>
                          _buildMediaTile(context, entry.key, entry.value),
                    )
                    .toList(),
              ),
            if (!isAccessDenied) ...<Widget>[
              const SizedBox(height: 12.0),
              SizedBox(
                width: double.infinity,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48.0),
                  child: ElevatedButton.icon(
                    key: const Key('hobbies_profile_gallery_button'),
                    onPressed: safeGalleryTap,
                    icon: const Icon(Icons.photo_library_rounded, size: 18.0),
                    label: Text(
                      safeGalleryTap != null
                          ? 'Open Hobbies Gallery'
                          : 'Gallery Route Unavailable',
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<_PreviewItem> _resolveItems() {
    if (!isAccessDenied && !isUnavailable && galleryPreview.isNotEmpty) {
      return galleryPreview
          .take(HobbiesProfile.maxHobbyPhotos)
          .map(
            (HobbiesMedia m) => _PreviewItem(
              title: m.title,
              tag: m.hobbyTag,
              url: m.mediaUrl,
            ),
          )
          .toList();
    }

    return profilePhotoUrls
        .take(HobbiesProfile.maxHobbyPhotos)
        .toList()
        .asMap()
        .entries
        .map(
          (MapEntry<int, String> entry) => _PreviewItem(
            title: 'Hobby Photo ${entry.key + 1}',
            tag: null,
            url: entry.value,
          ),
        )
        .toList();
  }

  Widget _buildMediaTile(BuildContext context, int index, _PreviewItem item) {
    Widget visualChild;
    final String? url = item.url;
    if (url != null && mediaImageBuilder != null) {
      visualChild = mediaImageBuilder!(context, url);
    } else if (url != null && url.startsWith('assets/')) {
      visualChild = Image.asset(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildPlaceholderGraphic(),
      );
    } else {
      visualChild = _buildPlaceholderGraphic();
    }

    return Container(
      key: Key('hobbies_profile_gallery_item_$index'),
      width: 132.0,
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: _borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            height: 76.0,
            width: double.infinity,
            child: visualChild,
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                ),
                if (item.tag != null) ...<Widget>[
                  const SizedBox(height: 2.0),
                  Text(
                    item.tag!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: _emeraldDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderGraphic() {
    return Container(
      color: const Color(0xFFE6FAF4),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        size: 28.0,
        color: _emeraldDark,
      ),
    );
  }
}

class _PreviewItem {
  final String title;
  final String? tag;
  final String? url;

  const _PreviewItem({
    required this.title,
    this.tag,
    this.url,
  });
}
