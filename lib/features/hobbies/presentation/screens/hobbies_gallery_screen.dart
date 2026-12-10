import 'package:flutter/material.dart';

import '../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../../app/themes/hobbies/hobbies_typography.dart';
import '../../gallery/presentation/widgets/hobbies_gallery_media_preview.dart';
import '../widgets/andril_hobbies_scaffold.dart';

/// Available presentation states for [HobbiesGalleryScreen].
enum HobbiesGalleryStatus {
  /// Gallery content is being retrieved.
  loading,

  /// The gallery was retrieved successfully but contains zero items.
  empty,

  /// The gallery contains authorized media items to display.
  populated,

  /// Access to the gallery is not authorized or denied by policy.
  denied,

  /// An unexpected error occurred while loading gallery media.
  error,
}

/// Supported media kinds in the Hobbies Media Gallery (HOB-01 / HOB-09).
enum HobbiesGalleryMediaType { photo, video }

/// Visibility / review status of a gallery item.
enum HobbiesGalleryMediaVisibility { visible, privateOnly, pendingReview }

/// Presentation model representing an item in the Hobbies Media Gallery.
///
/// Encapsulates display-only properties for media thumbnails, captions, and tags.
///
/// Architectural & Privacy Boundaries:
/// - Isolated to the Hobbies module; must never reveal Learning or Dating profile identities.
/// - Distinct from HOB-03 Andril Map contributions (which require fresh in-app camera capture and moderation).
/// - Excludes Hobbies Photo Portfolios (which are permanently excluded per BRD v2.4-R1).
class HobbiesGalleryItem {
  /// Unique identifier for the media item.
  final String id;

  /// Human-readable title of the hobby media item.
  final String title;

  /// Optional descriptive caption or hobby milestone note.
  final String? caption;

  /// Optional media URI or thumbnail reference.
  final String? mediaUrl;

  /// Optional associated hobby category or tag (e.g., 'Pottery', 'Gardening').
  final String? hobbyTag;

  /// Timestamp when the media was recorded or uploaded.
  final DateTime? createdAt;

  /// Media kind (photo or video).
  final HobbiesGalleryMediaType mediaType;

  /// Visibility / review status badge.
  final HobbiesGalleryMediaVisibility visibility;

  /// Optional formatted video duration label (e.g. '0:34').
  final String? durationLabel;

  /// Whether this item is marked as profile cover media.
  final bool isCover;

  /// Creates a [HobbiesGalleryItem].
  const HobbiesGalleryItem({
    required this.id,
    required this.title,
    this.caption,
    this.mediaUrl,
    this.hobbyTag,
    this.createdAt,
    this.mediaType = HobbiesGalleryMediaType.photo,
    this.visibility = HobbiesGalleryMediaVisibility.visible,
    this.durationLabel,
    this.isCover = false,
  });
}

/// Explicitly labeled mock fixtures for development and widget testing.
///
/// These items are presentation-only placeholders and must never be treated
/// as production persistence or real user profile media.
abstract final class HobbiesGalleryMockFixtures {
  HobbiesGalleryMockFixtures._();

  /// Standard development mock items for testing gallery presentation.
  static final List<HobbiesGalleryItem> sampleItems = <HobbiesGalleryItem>[
    HobbiesGalleryItem(
      id: 'mock-hob-01',
      title: 'Ceramic Glazing Workshop',
      caption: 'Testing cobalt blue glaze at 1200 degrees.',
      hobbyTag: 'Pottery',
      createdAt: DateTime(2026, 11, 20),
    ),
    HobbiesGalleryItem(
      id: 'mock-hob-02',
      title: 'Macro Orchid Bloom',
      caption: 'First bloom after two seasons of care.',
      hobbyTag: 'Gardening',
      createdAt: DateTime(2026, 11, 21),
    ),
    HobbiesGalleryItem(
      id: 'mock-hob-03',
      title: 'Handmade Leather Journal',
      caption: 'Vegetable-tanned leather binding with saddle stitch.',
      hobbyTag: 'Crafts',
      createdAt: DateTime(2026, 11, 22),
    ),
    HobbiesGalleryItem(
      id: 'mock-hob-04',
      title: 'Sourdough Country Loaf',
      caption: '80% hydration with open crumb texture.',
      hobbyTag: 'Baking',
      createdAt: DateTime(2026, 11, 23),
    ),
  ];
}

/// Reusable Hobbies Media Gallery screen implementing checkpoint M3-CP-02A.
///
/// Features:
/// - Reuses [AndrilHobbiesScaffold] with approved Hobbies branding and decorative wave header.
/// - Enforces [HobbiesTheme.lightTheme] and approved [HobbiesColors].
/// - Displays branded screen title, explanatory subtitle, and feature disclaimer banner.
/// - Provides metrics counters (Total Media | Visible Media).
/// - Includes a visible but disabled upload entry point indicating backend integration is pending.
/// - Presents responsive grid layout, loading, empty, denied-access, and error states.
/// - Touch-friendly interactive item callbacks and retry controls.
/// - Responsive across compact (320x568) and standard viewports with dynamic text scaling.
/// Filter categories supported by [HobbiesGalleryScreen].
enum HobbiesGalleryFilterTab { all, photos, videos }

class HobbiesGalleryScreen extends StatefulWidget {
  /// Unique screen identifier matching project tracking specification.
  static const String screenId = 'M3-HOB-01-GALLERY-01';

  /// Standard screen title.
  static const String defaultTitle = 'My Hobbies media';

  /// Standard explanatory subtitle.
  static const String defaultSubtitle =
      'Manage and showcase your hobby photos and creative media.';

  /// Mandatory business disclaimer text.
  static const String disclaimerText =
      'This screen is for general Hobbies photos and media. Photo Portfolios are not part of this feature.';

  /// Notice displayed on the upload entry point.
  static const String uploadUnavailableNotice =
      'Upload integration is not yet available.';

  /// Title displayed in the app bar.
  final String title;

  /// Explanatory subtitle displayed below the screen header.
  final String subtitle;

  /// Current presentation status of the gallery.
  final HobbiesGalleryStatus status;

  /// Media items to display when [status] is [HobbiesGalleryStatus.populated].
  final List<HobbiesGalleryItem> items;

  /// Callback invoked when the user taps the retry button in an error state.
  final VoidCallback? onRetry;

  /// Optional callback invoked when the user taps the upload action.
  final VoidCallback? onUploadPressed;

  /// Optional callback invoked when the user taps a gallery thumbnail card.
  final void Function(HobbiesGalleryItem item)? onItemTapped;
  final Widget Function(BuildContext, HobbiesGalleryItem)? mediaPreviewBuilder;

  /// Optional callbacks for authorized item selection actions.
  final void Function(HobbiesGalleryItem item)? onSetCoverPressed;
  final void Function(HobbiesGalleryItem item)? onEditTitlePressed;
  final void Function(HobbiesGalleryItem item)? onDeleteItemPressed;

  /// Custom error message to display when [status] is [HobbiesGalleryStatus.error].
  final String? errorMessage;

  /// Custom denied message to display when [status] is [HobbiesGalleryStatus.denied].
  final String? deniedMessage;

  /// Whether the upload button is enabled (defaults to false for presentation checkpoint).
  final bool isUploadEnabled;

  /// Whether the upload action is authorized to execute in the current presentation state.
  ///
  /// Enforces fail-closed privacy rules: when the gallery is in [HobbiesGalleryStatus.denied],
  /// [HobbiesGalleryStatus.loading], or [HobbiesGalleryStatus.error], the upload action
  /// cannot be invoked even if [isUploadEnabled] is true.
  bool get canUpload =>
      isUploadEnabled &&
      (status == HobbiesGalleryStatus.populated ||
          status == HobbiesGalleryStatus.empty);

  /// Whether the gallery metrics card is authorized to be displayed.
  ///
  /// Enforces fail-closed privacy rules: only [HobbiesGalleryStatus.populated] and
  /// [HobbiesGalleryStatus.empty] states are authorized to display Gallery metrics.
  /// Denied, loading, and error states must never expose private metrics or item counts.
  bool get showMetrics =>
      status == HobbiesGalleryStatus.populated ||
      status == HobbiesGalleryStatus.empty;

  /// Creates a [HobbiesGalleryScreen].
  const HobbiesGalleryScreen({
    super.key,
    this.title = defaultTitle,
    this.subtitle = defaultSubtitle,
    this.status = HobbiesGalleryStatus.empty,
    this.items = const <HobbiesGalleryItem>[],
    this.onRetry,
    this.onUploadPressed,
    this.onItemTapped,
    this.mediaPreviewBuilder,
    this.onSetCoverPressed,
    this.onEditTitlePressed,
    this.onDeleteItemPressed,
    this.errorMessage,
    this.deniedMessage,
    this.isUploadEnabled = false,
  });

  @override
  State<HobbiesGalleryScreen> createState() => _HobbiesGalleryScreenState();
}

class _HobbiesGalleryScreenState extends State<HobbiesGalleryScreen> {
  HobbiesGalleryFilterTab _selectedFilter = HobbiesGalleryFilterTab.all;
  HobbiesGalleryItem? _selectedItem;

  List<HobbiesGalleryItem> get _filteredItems {
    switch (_selectedFilter) {
      case HobbiesGalleryFilterTab.all:
        return widget.items;
      case HobbiesGalleryFilterTab.photos:
        return widget.items
            .where((i) => i.mediaType == HobbiesGalleryMediaType.photo)
            .toList(growable: false);
      case HobbiesGalleryFilterTab.videos:
        return widget.items
            .where((i) => i.mediaType == HobbiesGalleryMediaType.video)
            .toList(growable: false);
    }
  }

  @override
  void didUpdateWidget(HobbiesGalleryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status != HobbiesGalleryStatus.populated) {
      _selectedItem = null;
    } else if (_selectedItem != null &&
        !widget.items.any((i) => i.id == _selectedItem!.id)) {
      _selectedItem = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasSelectedBar =
        widget.status == HobbiesGalleryStatus.populated &&
        _selectedItem != null &&
        (widget.onSetCoverPressed != null ||
            widget.onEditTitlePressed != null ||
            widget.onDeleteItemPressed != null);

    return AndrilHobbiesScaffold(
      title: widget.title,
      showWave: true,
      bottomNavigationBar: hasSelectedBar ? _buildSelectionActionBar() : null,
      body: CustomScrollView(
        key: const Key('hobbies_gallery_scroll_view'),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: <Widget>[
          // Header section: Subtitle, Disclaimer Banner, Metrics, and Upload Entry
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const SizedBox(height: 8.0),

                  // Explanatory Subtitle
                  Text(
                    widget.subtitle,
                    style: HobbiesTypography.secondaryText.copyWith(
                      color: HobbiesTheme.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 10.0),

                  // Feature Disclaimer Banner (Excludes Photo Portfolios)
                  _buildDisclaimerBanner(context),

                  const SizedBox(height: 12.0),

                  // Metrics Summary & Add Media Action Row
                  _buildMetricsAndUploadRow(context),

                  if (widget.status ==
                      HobbiesGalleryStatus.populated) ...<Widget>[
                    const SizedBox(height: 12.0),
                    _buildMediaFilterTabs(),
                  ],

                  const SizedBox(height: 14.0),
                ],
              ),
            ),
          ),

          // Main Content Area: Responsive Grid or Dedicated Status States
          ..._buildStatusSlivers(context),

          // Bottom safe padding
          const SliverToBoxAdapter(child: SizedBox(height: 24.0)),
        ],
      ),
    );
  }

  Widget _buildMediaFilterTabs() {
    final int allCount = widget.items.length;
    final int photoCount = widget.items
        .where((i) => i.mediaType == HobbiesGalleryMediaType.photo)
        .length;
    final int videoCount = widget.items
        .where((i) => i.mediaType == HobbiesGalleryMediaType.video)
        .length;

    return Wrap(
      key: const Key('hobbies_gallery_filter_tabs'),
      spacing: 8.0,
      runSpacing: 6.0,
      children: <Widget>[
        _buildFilterPill(
          key: const Key('hobbies_gallery_filter_all'),
          label: 'All ($allCount)',
          tab: HobbiesGalleryFilterTab.all,
        ),
        _buildFilterPill(
          key: const Key('hobbies_gallery_filter_photos'),
          label: 'Photos ($photoCount)',
          tab: HobbiesGalleryFilterTab.photos,
        ),
        _buildFilterPill(
          key: const Key('hobbies_gallery_filter_videos'),
          label: 'Videos ($videoCount)',
          tab: HobbiesGalleryFilterTab.videos,
        ),
      ],
    );
  }

  Widget _buildFilterPill({
    required Key key,
    required String label,
    required HobbiesGalleryFilterTab tab,
  }) {
    final bool selected = _selectedFilter == tab;
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _selectedFilter = tab),
      selectedColor: const Color(0xFF0F766E),
      backgroundColor: const Color(0xFFF1F5F9),
      labelStyle: TextStyle(
        fontSize: 12.0,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        color: selected ? Colors.white : HobbiesTheme.textDark,
      ),
    );
  }

  Widget _buildSelectionActionBar() {
    final HobbiesGalleryItem item = _selectedItem!;
    return SafeArea(
      top: false,
      child: Container(
        key: const Key('hobbies_gallery_selection_bar'),
        margin: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 12.0),
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.0),
          border: Border.all(color: const Color(0xFF10B981), width: 1.5),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 14.0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18.0),
                  onPressed: () => setState(() => _selectedItem = null),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                if (widget.onSetCoverPressed != null)
                  TextButton.icon(
                    key: const Key('hobbies_gallery_action_cover'),
                    onPressed: () => widget.onSetCoverPressed!(item),
                    icon: const Icon(Icons.star_outline_rounded, size: 18.0),
                    label: const Text('Cover'),
                  ),
                if (widget.onEditTitlePressed != null)
                  TextButton.icon(
                    key: const Key('hobbies_gallery_action_edit'),
                    onPressed: () => widget.onEditTitlePressed!(item),
                    icon: const Icon(Icons.edit_outlined, size: 18.0),
                    label: const Text('Edit'),
                  ),
                if (widget.onDeleteItemPressed != null)
                  TextButton.icon(
                    key: const Key('hobbies_gallery_action_delete'),
                    onPressed: () => widget.onDeleteItemPressed!(item),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18.0,
                      color: HobbiesTheme.errorColor,
                    ),
                    label: const Text(
                      'Delete',
                      style: TextStyle(color: HobbiesTheme.errorColor),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the mandatory feature disclaimer notice.
  Widget _buildDisclaimerBanner(BuildContext context) {
    return Container(
      key: const Key('gallery_disclaimer_banner'),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: HobbiesTheme.cardSurface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: const Color(0xFFA7F3D0), // Soft mint border
          width: 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.info_outline_rounded,
            color: Color(0xFF0D9488), // Teal-600
            size: 20.0,
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: Text(
              HobbiesGalleryScreen.disclaimerText,
              style: HobbiesTypography.caption.copyWith(
                color: HobbiesTheme.textDark,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the dual metric cards and upload action row with responsive adaptation
  /// and fail-closed privacy protections.
  Widget _buildMetricsAndUploadRow(BuildContext context) {
    // Fail-closed metric counts: Empty state strictly displays zero metrics even if
    // stale items are supplied. Denied, loading, and error states do not show metrics.
    final int totalCount = widget.status == HobbiesGalleryStatus.populated
        ? widget.items.length
        : 0;
    final int visibleCount = widget.status == HobbiesGalleryStatus.populated
        ? widget.items
              .where(
                (i) => i.visibility == HobbiesGalleryMediaVisibility.visible,
              )
              .length
        : 0;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool isCompact = constraints.maxWidth < 420;

        final Widget uploadButton = Tooltip(
          message: HobbiesGalleryScreen.uploadUnavailableNotice,
          child: SizedBox(
            width: (isCompact || !widget.showMetrics) ? double.infinity : null,
            child: ElevatedButton.icon(
              key: const Key('gallery_upload_button'),
              onPressed: widget.canUpload ? widget.onUploadPressed : null,
              icon: const Icon(Icons.cloud_upload_outlined, size: 18.0),
              label: const Text('Add Media'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 12.0,
                ),
              ),
            ),
          ),
        );

        if (!widget.showMetrics) {
          return uploadButton;
        }

        final Widget metricsCard = Container(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
          decoration: BoxDecoration(
            color: HobbiesTheme.cardSurface,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(color: const Color(0xFFD1FAE5), width: 1.0),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '$totalCount',
                      style: HobbiesTypography.sectionTitle.copyWith(
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                    Text(
                      'Total Media',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HobbiesTypography.caption.copyWith(
                        color: HobbiesTheme.textSecondary,
                        fontSize: 11.0,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 24.0,
                width: 1.0,
                color: const Color(0xFFD1FAE5),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '$visibleCount',
                      style: HobbiesTypography.sectionTitle.copyWith(
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                    Text(
                      'Visible Media',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HobbiesTypography.caption.copyWith(
                        color: HobbiesTheme.textSecondary,
                        fontSize: 11.0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        if (isCompact) {
          return Column(
            children: <Widget>[
              metricsCard,
              const SizedBox(height: 8.0),
              uploadButton,
            ],
          );
        }

        return Row(
          children: <Widget>[
            Expanded(child: metricsCard),
            const SizedBox(width: 10.0),
            uploadButton,
          ],
        );
      },
    );
  }

  /// Dispatches the appropriate sliver widgets based on the active [widget.status].
  List<Widget> _buildStatusSlivers(BuildContext context) {
    switch (widget.status) {
      case HobbiesGalleryStatus.loading:
        return <Widget>[
          const SliverFillRemaining(
            hasScrollBody: false,
            child: _GalleryLoadingState(),
          ),
        ];

      case HobbiesGalleryStatus.empty:
        return <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: _GalleryEmptyState(
              onAddMedia: widget.canUpload ? widget.onUploadPressed : null,
            ),
          ),
        ];

      case HobbiesGalleryStatus.denied:
        return <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: _GalleryDeniedState(message: widget.deniedMessage),
          ),
        ];

      case HobbiesGalleryStatus.error:
        return <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: _GalleryErrorState(
              message: widget.errorMessage,
              onRetry: widget.onRetry,
            ),
          ),
        ];

      case HobbiesGalleryStatus.populated:
        final List<HobbiesGalleryItem> visibleList = _filteredItems;
        return <Widget>[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent:
                    220 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
                crossAxisSpacing: 12.0,
                mainAxisSpacing: 12.0,
                childAspectRatio: 0.85,
              ),
              delegate: SliverChildBuilderDelegate((
                BuildContext context,
                int index,
              ) {
                final HobbiesGalleryItem item = visibleList[index];
                final bool isSelected = _selectedItem?.id == item.id;
                return _GalleryGridCard(
                  item: item,
                  preview: widget.mediaPreviewBuilder?.call(context, item),
                  isSelected: isSelected,
                  onTap: () {
                    setState(() => _selectedItem = item);
                    widget.onItemTapped?.call(item);
                  },
                );
              }, childCount: visibleList.length),
            ),
          ),
        ];
    }
  }
}

/// Individual media card rendered inside the populated gallery grid.
class _GalleryGridCard extends StatelessWidget {
  final HobbiesGalleryItem item;
  final bool isSelected;
  final VoidCallback? onTap;
  final Widget? preview;

  const _GalleryGridCard({
    required this.item,
    this.isSelected = false,
    this.onTap,
    this.preview,
  });

  @override
  Widget build(BuildContext context) {
    final bool isVideo = item.mediaType == HobbiesGalleryMediaType.video;
    return Semantics(
      label: 'Hobbies media item: ${item.title}',
      button: onTap != null,
      child: Material(
        color: HobbiesTheme.cardSurface,
        borderRadius: BorderRadius.circular(14.0),
        elevation: 0.0,
        child: InkWell(
          key: Key('gallery_item_${item.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(14.0),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF10B981)
                    : const Color(0xFFE2E8F0),
                width: isSelected ? 2.5 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Thumbnail container
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1F5F9), // Slate-100 placeholder
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(13.0),
                      ),
                    ),
                    child: Stack(
                      children: <Widget>[
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(13.0),
                            ),
                            child:
                                preview ??
                                HobbiesGalleryMediaPreview(
                                  mediaUrl: item.mediaUrl,
                                  title: item.title,
                                  isVideo: isVideo,
                                ),
                          ),
                        ),
                        if (item.hobbyTag != null)
                          Positioned(
                            top: 8.0,
                            left: 8.0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6.0,
                                vertical: 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: HobbiesColors.background,
                                borderRadius: BorderRadius.circular(6.0),
                                border: Border.all(
                                  color: HobbiesColors.primary.withAlpha(80),
                                  width: 0.5,
                                ),
                              ),
                              child: Text(
                                item.hobbyTag!,
                                style: HobbiesTypography.caption.copyWith(
                                  color: HobbiesTheme.textDark,
                                  fontSize: 10.0,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        if (item.visibility !=
                            HobbiesGalleryMediaVisibility.visible)
                          Positioned(
                            top: 8.0,
                            right: 8.0,
                            child: Icon(
                              item.visibility ==
                                      HobbiesGalleryMediaVisibility.privateOnly
                                  ? Icons.lock_outline_rounded
                                  : Icons.hourglass_top_rounded,
                              size: 16.0,
                              color: HobbiesTheme.textSecondary,
                            ),
                          ),
                        if (isVideo && item.durationLabel != null)
                          Positioned(
                            bottom: 6.0,
                            right: 8.0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6.0,
                                vertical: 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(6.0),
                              ),
                              child: Text(
                                item.durationLabel!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.0,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // Content label section
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HobbiesTypography.buttonLabel.copyWith(
                          color: HobbiesTheme.textDark,
                          fontSize: 13.0,
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        item.caption ?? 'Hobbies moment',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HobbiesTypography.caption.copyWith(
                          color: HobbiesTheme.textSecondary,
                          fontSize: 11.0,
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
    );
  }
}

/// Loading state widget presenting accessible progress indication.
class _GalleryLoadingState extends StatelessWidget {
  const _GalleryLoadingState();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading gallery items',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 48.0, horizontal: 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  HobbiesColors.primary,
                ),
              ),
              const SizedBox(height: 16.0),
              Text(
                'Loading media gallery...',
                style: HobbiesTypography.secondaryText.copyWith(
                  color: HobbiesTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empty state widget displaying clear guidance when zero media exists.
class _GalleryEmptyState extends StatelessWidget {
  final VoidCallback? onAddMedia;

  const _GalleryEmptyState({this.onAddMedia});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Empty gallery: No hobby moments yet',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 88.0,
                height: 88.0,
                decoration: BoxDecoration(
                  color: HobbiesColors.primary.withAlpha(25),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: HobbiesColors.primary.withAlpha(60),
                    width: 2.0,
                  ),
                ),
                child: const Icon(
                  Icons.photo_library_outlined,
                  size: 42.0,
                  color: HobbiesColors.primary,
                ),
              ),
              const SizedBox(height: 18.0),
              Text(
                'No Hobby Moments Yet',
                style: HobbiesTypography.sectionTitle.copyWith(
                  color: HobbiesTheme.textDark,
                  fontSize: 18.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                'Capture and showcase your hobby milestones, projects, and creative activities in your personal gallery.',
                textAlign: TextAlign.center,
                style: HobbiesTypography.bodyText.copyWith(
                  color: HobbiesTheme.textSecondary,
                  fontSize: 13.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20.0),
              ElevatedButton.icon(
                key: const Key('gallery_empty_add_button'),
                onPressed: onAddMedia,
                icon: const Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 18.0,
                ),
                label: const Text('Add First Moment'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Denied-access state widget when permission is unauthorized.
class _GalleryDeniedState extends StatelessWidget {
  final String? message;

  const _GalleryDeniedState({this.message});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Access Denied: Permission required to view gallery',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 76.0,
                height: 76.0,
                decoration: BoxDecoration(
                  color: HobbiesTheme.errorColor.withAlpha(25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  size: 38.0,
                  color: HobbiesTheme.errorColor,
                ),
              ),
              const SizedBox(height: 16.0),
              Text(
                'Access Denied',
                style: HobbiesTypography.sectionTitle.copyWith(
                  color: HobbiesTheme.textDark,
                  fontSize: 18.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                message ??
                    'You do not have permission to view or manage this media gallery.',
                textAlign: TextAlign.center,
                style: HobbiesTypography.bodyText.copyWith(
                  color: HobbiesTheme.textSecondary,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Error presentation widget with a retry callback.
class _GalleryErrorState extends StatelessWidget {
  final String? message;
  final VoidCallback? onRetry;

  const _GalleryErrorState({this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Gallery error: Unable to load media',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 40.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 76.0,
                height: 76.0,
                decoration: BoxDecoration(
                  color: HobbiesTheme.errorColor.withAlpha(25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cloud_off_outlined,
                  size: 38.0,
                  color: HobbiesTheme.errorColor,
                ),
              ),
              const SizedBox(height: 16.0),
              Text(
                'Unable to Load Media',
                style: HobbiesTypography.sectionTitle.copyWith(
                  color: HobbiesTheme.textDark,
                  fontSize: 18.0,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                message ??
                    'An unexpected error occurred while loading your gallery media.',
                textAlign: TextAlign.center,
                style: HobbiesTypography.bodyText.copyWith(
                  color: HobbiesTheme.textSecondary,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 20.0),
              ElevatedButton.icon(
                key: const Key('gallery_retry_button'),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18.0),
                label: const Text('Retry Loading'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
