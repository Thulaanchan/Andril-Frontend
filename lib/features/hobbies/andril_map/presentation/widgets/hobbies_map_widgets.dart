import 'package:flutter/material.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../data/mapbox/hobbies_mapbox_config.dart';
import '../../domain/entities/hobbies_map_attraction.dart';

/// Top floating search bar and map/list toggle for Andril Map (HOB-02 / H28).
class HobbiesMapSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool isListView;
  final VoidCallback onToggleView;

  const HobbiesMapSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.isListView,
    required this.onToggleView,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16.0),
      elevation: 2.0,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
        child: Row(
          children: <Widget>[
            const Icon(Icons.search_rounded, color: HobbiesTheme.textSecondary),
            const SizedBox(width: 8.0),
            Expanded(
              child: TextField(
                key: const Key('hobbies_map_search_field'),
                controller: controller,
                onChanged: onChanged,
                decoration: const InputDecoration(
                  hintText: 'Search attractions or places...',
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            if (controller.text.isNotEmpty)
              IconButton(
                key: const Key('hobbies_map_clear_search_btn'),
                icon: const Icon(Icons.close_rounded, size: 18.0),
                tooltip: 'Clear search',
                onPressed: onClear,
              ),
            IconButton(
              key: const Key('hobbies_map_view_toggle_btn'),
              icon: Icon(
                isListView ? Icons.map_outlined : Icons.view_list_rounded,
                color: const Color(0xFF064E3B),
              ),
              tooltip:
                  isListView ? 'Switch to map view' : 'Switch to list view',
              onPressed: onToggleView,
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal category filter chips for Andril Map (HOB-02).
class HobbiesMapCategoryChips extends StatelessWidget {
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onSelectCategory;

  const HobbiesMapCategoryChips({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onSelectCategory,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40.0,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8.0),
        itemBuilder: (BuildContext context, int index) {
          final String category = categories[index];
          final bool selected = category == selectedCategory;
          return ChoiceChip(
            key: Key('hobbies_map_category_$category'),
            label: Text(category),
            selected: selected,
            onSelected: (_) => onSelectCategory(category),
            selectedColor: const Color(0xFF064E3B),
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              fontSize: 12.0,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.white : HobbiesTheme.textDark,
            ),
          );
        },
      ),
    );
  }
}

/// Sliding bottom place card summarizing an attraction on Andril Map (H28).
class HobbiesMapPlaceCard extends StatelessWidget {
  final HobbiesMapAttraction attraction;
  final VoidCallback onViewDetails;
  final VoidCallback? onDismiss;

  const HobbiesMapPlaceCard({
    super.key,
    required this.attraction,
    required this.onViewDetails,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final String? distLabel = attraction.distanceMeters != null
        ? '${attraction.distanceMeters!.round()}m away'
        : null;
    final bool inRange = attraction.isWithin100mProximity;

    return Card(
      key: Key('hobbies_map_place_card_${attraction.id}'),
      margin: const EdgeInsets.symmetric(horizontal: 16.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18.0),
        side: const BorderSide(color: Color(0xFFD1FAE5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 3.0,
                  ),
                  decoration: BoxDecoration(
                    color: HobbiesColors.background,
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Text(
                    attraction.category,
                    style: const TextStyle(
                      fontSize: 11.0,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF064E3B),
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                if (distLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 3.0,
                    ),
                    decoration: BoxDecoration(
                      color: inRange
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Text(
                      inRange ? '$distLabel • In 100m Range' : distLabel,
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w700,
                        color: inRange
                            ? const Color(0xFF064E3B)
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ),
                const Spacer(),
                if (onDismiss != null)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18.0),
                    tooltip: 'Close place card',
                    onPressed: onDismiss,
                  ),
              ],
            ),
            const SizedBox(height: 6.0),
            Text(
              attraction.name,
              style: const TextStyle(
                fontSize: 16.0,
                fontWeight: FontWeight.w800,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              attraction.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 10.0),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: Key('hobbies_map_place_details_btn_${attraction.id}'),
                onPressed: onViewDetails,
                child: Text(
                  attraction.isFirstExplorerRewardAvailable
                      ? 'View Details (+15 FP Possible on Approval)'
                      : 'View Details (+5 FP on Approval)',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive fallback vector-grid map surface rendered safely when live
/// Mapbox vector tiles are unconfigured or unverified on the current target.
class HobbiesFallbackMapSurface extends StatelessWidget {
  final HobbiesMapboxConfig config;
  final List<HobbiesMapAttraction> attractions;
  final HobbiesMapAttraction? selectedAttraction;
  final ValueChanged<HobbiesMapAttraction> onSelectAttraction;

  const HobbiesFallbackMapSurface({
    super.key,
    required this.config,
    required this.attractions,
    required this.selectedAttraction,
    required this.onSelectAttraction,
  });

  @override
  Widget build(BuildContext context) {
    final HobbiesMapboxRuntimeStatus status = config.initialRuntimeStatus;
    return Container(
      key: const Key('hobbies_map_fallback_surface'),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFECFDF5), Color(0xFFD1FAE5)],
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: CustomPaint(painter: _MapGridPainter())),
          // Status Banner
          Positioned(
            top: 118.0,
            left: 16.0,
            right: 16.0,
            child: Container(
              key: const Key('hobbies_map_provider_status_banner'),
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 8.0,
              ),
              decoration: BoxDecoration(
                color: status == HobbiesMapboxRuntimeStatus.blocked
                    ? const Color(0xFFFEF2F2)
                    : Colors.white.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(
                  color: status == HobbiesMapboxRuntimeStatus.blocked
                      ? const Color(0xFFFECACA)
                      : const Color(0xFFA7F3D0),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    status == HobbiesMapboxRuntimeStatus.blocked
                        ? Icons.gpp_bad_outlined
                        : Icons.layers_outlined,
                    size: 16.0,
                    color: status == HobbiesMapboxRuntimeStatus.blocked
                        ? HobbiesTheme.errorColor
                        : const Color(0xFF064E3B),
                  ),
                  const SizedBox(width: 8.0),
                  Expanded(
                    child: Text(
                      status == HobbiesMapboxRuntimeStatus.blocked
                          ? 'Map is unavailable right now.'
                          : status == HobbiesMapboxRuntimeStatus.mockFallback
                              ? 'Map preview. Live places are not available yet.'
                              : 'Live places are being checked.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: status == HobbiesMapboxRuntimeStatus.blocked
                            ? HobbiesTheme.errorColor
                            : HobbiesTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Attraction Marker Pins positioned deterministically inside viewport
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return Stack(
                children: attractions.asMap().entries.map((entry) {
                  final int idx = entry.key;
                  final HobbiesMapAttraction attr = entry.value;
                  final bool isSelected = selectedAttraction?.id == attr.id;
                  final double dxFactor = 0.18 + ((idx * 0.27) % 0.64);
                  final double dyFactor = 0.40 + ((idx * 0.18) % 0.32);

                  return Positioned(
                    left: constraints.maxWidth * dxFactor,
                    top: constraints.maxHeight * dyFactor,
                    child: Semantics(
                      button: true,
                      label: 'Map marker: ${attr.name}',
                      child: GestureDetector(
                        key: Key('hobbies_map_marker_${attr.id}'),
                        onTap: () => onSelectAttraction(attr),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.all(8.0),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF064E3B)
                                    : HobbiesColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.0,
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: 0.18,
                                    ),
                                    blurRadius: 6.0,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                attr.isFirstExplorerRewardAvailable
                                    ? Icons.star_rounded
                                    : Icons.location_on_rounded,
                                size: isSelected ? 22.0 : 18.0,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2.0),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6.0,
                                vertical: 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6.0),
                              ),
                              child: Text(
                                attr.name,
                                style: const TextStyle(
                                  fontSize: 10.0,
                                  fontWeight: FontWeight.w700,
                                  color: HobbiesTheme.textDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..color = const Color(0xFF064E3B).withValues(alpha: 0.08)
      ..strokeWidth = 1.0;

    const double step = 36.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
