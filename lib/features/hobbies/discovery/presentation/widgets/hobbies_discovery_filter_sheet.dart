import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import '../../domain/entities/hobbies_discovery_filter.dart';

/// Modal bottom sheet allowing users to filter Hobbies creator discovery
/// by interest taxonomy categories, coarse location, and verification status.
class HobbiesDiscoveryFilterSheet extends StatefulWidget {
  /// Current active filter criteria.
  final HobbiesDiscoveryFilter initialFilter;

  /// Callback when user applies new filter criteria.
  final ValueChanged<HobbiesDiscoveryFilter> onApply;

  /// Available taxonomy category tags.
  final List<String> availableTags;

  /// Available coarse city locations.
  final List<String> availableCities;
  final bool supportsLocation;
  final bool supportsVerification;

  /// Creates a [HobbiesDiscoveryFilterSheet].
  const HobbiesDiscoveryFilterSheet({
    super.key,
    required this.initialFilter,
    required this.onApply,
    this.supportsLocation = true,
    this.supportsVerification = true,
    this.availableTags = const <String>[
      'Photography',
      'Hiking',
      'Cycling',
      'Pottery',
      'Cooking',
      'Gaming',
      'Reading',
      'Painting',
      'Gardening',
      'Chess',
    ],
    this.availableCities = const <String>[
      'Colombo',
      'Kandy',
      'Galle',
      'Jaffna',
      'Negombo',
      'Remote',
    ],
  });

  /// Displays the filter bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required HobbiesDiscoveryFilter initialFilter,
    required ValueChanged<HobbiesDiscoveryFilter> onApply,
    bool supportsLocation = true,
    bool supportsVerification = true,
    List<String>? availableTags,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => HobbiesDiscoveryFilterSheet(
        initialFilter: initialFilter,
        onApply: onApply,
        supportsLocation: supportsLocation,
        supportsVerification: supportsVerification,
        availableTags:
            availableTags ??
            const [
              'Photography',
              'Hiking',
              'Cycling',
              'Pottery',
              'Cooking',
              'Gaming',
              'Reading',
              'Painting',
              'Gardening',
              'Chess',
            ],
      ),
    );
  }

  @override
  State<HobbiesDiscoveryFilterSheet> createState() =>
      _HobbiesDiscoveryFilterSheetState();
}

class _HobbiesDiscoveryFilterSheetState
    extends State<HobbiesDiscoveryFilterSheet> {
  late List<String> _selectedTags;
  String? _selectedCity;
  late bool _onlyVerified;

  @override
  void initState() {
    super.initState();
    _selectedTags = List<String>.from(widget.initialFilter.selectedTags);
    _selectedCity = widget.initialFilter.selectedCity;
    _onlyVerified = widget.initialFilter.onlyVerified;
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  void _reset() {
    setState(() {
      _selectedTags.clear();
      _selectedCity = null;
      _onlyVerified = false;
    });
  }

  void _apply() {
    final updated = widget.initialFilter.copyWith(
      selectedTags: _selectedTags,
      selectedCity: widget.supportsLocation ? _selectedCity : null,
      clearCity: !widget.supportsLocation || _selectedCity == null,
      onlyVerified: widget.supportsVerification && _onlyVerified,
    );
    widget.onApply(updated);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: HobbiesTheme.cardSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      padding: EdgeInsets.only(
        top: 16.0,
        left: 20.0,
        right: 20.0,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24.0,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Handle
            Center(
              child: Container(
                width: 38.0,
                height: 4.0,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2.0),
                ),
              ),
            ),
            const SizedBox(height: 16.0),

            // Header Row: Title & Reset Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Filter Creators',
                    style: TextStyle(
                      fontSize: 18.0,
                      fontWeight: FontWeight.w800,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('hobbies_filter_reset_button'),
                  onPressed: _reset,
                  child: const Text(
                    'Reset',
                    style: TextStyle(
                      color: Color(0xFFDC2626),
                      fontWeight: FontWeight.w600,
                      fontSize: 13.0,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),

            // Section 1: Hobby Categories / Taxonomy Tags
            const Text(
              'Hobby Categories',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 8.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: widget.availableTags.map((String tag) {
                final bool isSelected = _selectedTags.contains(tag);
                return FilterChip(
                  key: Key('hobbies_filter_chip_$tag'),
                  label: Text(tag),
                  selected: isSelected,
                  onSelected: (_) => _toggleTag(tag),
                  selectedColor: HobbiesColors.primary,
                  checkmarkColor: HobbiesTheme.textDark,
                  backgroundColor: const Color(0xFFF1F5F9),
                  labelStyle: TextStyle(
                    color: HobbiesTheme.textDark,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 12.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.0),
                    side: BorderSide(
                      color: isSelected
                          ? HobbiesColors.primary
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18.0),

            if (widget.supportsLocation) ...[
              // Section 2: Coarse City Location
              const Text(
                'Location (City)',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 8.0),
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: widget.availableCities.map((String city) {
                  final bool isSelected = _selectedCity == city;
                  return ChoiceChip(
                    key: Key('hobbies_city_chip_$city'),
                    label: Text(city),
                    selected: isSelected,
                    onSelected: (bool selected) {
                      setState(() {
                        _selectedCity = selected ? city : null;
                      });
                    },
                    selectedColor: const Color(0xFF0F766E),
                    backgroundColor: const Color(0xFFF1F5F9),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : HobbiesTheme.textDark,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      fontSize: 12.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20.0),
                      side: BorderSide(
                        color: isSelected
                            ? const Color(0xFF0F766E)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18.0),
            ],
            if (widget.supportsVerification) ...[
              // Section 3: Verified Accounts Toggle
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Verified Creators Only',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    key: const Key('hobbies_filter_verified_switch'),
                    value: _onlyVerified,
                    activeTrackColor: HobbiesColors.primary,
                    onChanged: (bool value) =>
                        setState(() => _onlyVerified = value),
                  ),
                ],
              ),
              const SizedBox(height: 24.0),
            ],
            if (!widget.supportsLocation || !widget.supportsVerification)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Text(
                  'Only available interest filters are shown. Language, location and verification filters are unavailable here.',
                ),
              ),
            // Apply Button
            SizedBox(
              width: double.infinity,
              height: 48.0,
              child: ElevatedButton(
                key: const Key('hobbies_filter_apply_button'),
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: HobbiesColors.primary,
                  foregroundColor: HobbiesTheme.textDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Apply Filters',
                  style: TextStyle(fontSize: 15.0, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
