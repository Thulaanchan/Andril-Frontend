import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';

/// Accessible search and filter bar for Hobbies People Discovery.
///
/// Implements search input with clear trigger and separate filter action
/// button featuring an active badge indicator matching prototype styling.
class HobbiesDiscoverySearchBar extends StatelessWidget {
  /// Controller for the search input.
  final TextEditingController controller;

  /// Callback when the clear search button is pressed.
  final VoidCallback onClear;

  /// Callback when the filter action button is pressed.
  final VoidCallback onFilterTap;

  /// Number of active filters to display in the badge indicator.
  final int activeFiltersCount;

  /// Callback invoked as search input text changes.
  final ValueChanged<String>? onChanged;

  /// Placeholder hint text.
  final String hintText;

  /// Creates a [HobbiesDiscoverySearchBar].
  const HobbiesDiscoverySearchBar({
    super.key,
    required this.controller,
    required this.onClear,
    required this.onFilterTap,
    this.activeFiltersCount = 0,
    this.onChanged,
    this.hintText = 'Search by name or location',
  });

  @override
  Widget build(BuildContext context) {
    final bool hasSearchText = controller.text.isNotEmpty;

    return Row(
      children: [
        // Search Input Box
        Expanded(
          child: Container(
            height: 48.0,
            decoration: BoxDecoration(
              color: HobbiesTheme.cardSurface,
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 1.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0A0F2530),
                  blurRadius: 8.0,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                const SizedBox(width: 12.0),
                const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF0F766E),
                  size: 22.0,
                ),
                const SizedBox(width: 8.0),
                Expanded(
                  child: TextField(
                    key: const Key('hobbies_discovery_search_input'),
                    controller: controller,
                    onChanged: onChanged,
                    style: const TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w500,
                      color: HobbiesTheme.textDark,
                    ),
                    decoration: InputDecoration(
                      hintText: hintText,
                      hintStyle: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        color: HobbiesTheme.textSecondary,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (hasSearchText)
                  Semantics(
                    label: 'Clear search',
                    button: true,
                    child: IconButton(
                      key: const Key('hobbies_discovery_search_clear_button'),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18.0,
                        color: HobbiesTheme.textSecondary,
                      ),
                      onPressed: onClear,
                      splashRadius: 20.0,
                    ),
                  ),
                const SizedBox(width: 4.0),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10.0),

        // Filter Action Button with Badge
        Semantics(
          label: activeFiltersCount > 0
              ? 'Filter search, $activeFiltersCount active filters'
              : 'Filter search',
          button: true,
          child: InkWell(
            key: const Key('hobbies_discovery_filter_button'),
            onTap: onFilterTap,
            borderRadius: BorderRadius.circular(14.0),
            child: Container(
              width: 48.0,
              height: 48.0,
              decoration: BoxDecoration(
                color: activeFiltersCount > 0
                    ? HobbiesColors.primary
                    : HobbiesTheme.cardSurface,
                borderRadius: BorderRadius.circular(14.0),
                border: Border.all(
                  color: activeFiltersCount > 0
                      ? HobbiesColors.primary
                      : const Color(0xFFCBD5E1),
                  width: 1.0,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A0F2530),
                    blurRadius: 8.0,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    color: activeFiltersCount > 0
                        ? Colors.white
                        : const Color(0xFF0F766E),
                    size: 22.0,
                  ),
                  if (activeFiltersCount > 0)
                    Positioned(
                      top: 6.0,
                      right: 6.0,
                      child: Container(
                        padding: const EdgeInsets.all(3.0),
                        decoration: const BoxDecoration(
                          color: Color(0xFF0F2530),
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16.0,
                          minHeight: 16.0,
                        ),
                        child: Text(
                          '$activeFiltersCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.0,
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
