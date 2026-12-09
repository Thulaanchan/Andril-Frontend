import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';

/// Segmented tab selector for Hobbies Clubs: Discover Clubs vs My Clubs.
///
/// Uses nullable counts ([discoverCount], [myClubsCount]) so unavailable tabs
/// never fabricate a zero count visually or in accessibility labels.
class HobbiesClubsTabSelector extends StatelessWidget {
  final int selectedIndex;
  final int? discoverCount;
  final int? myClubsCount;
  final ValueChanged<int> onTabSelected;

  const HobbiesClubsTabSelector({
    super.key,
    required this.selectedIndex,
    this.discoverCount,
    this.myClubsCount,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('hobbies_clubs_tab_selector'),
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(14.0),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _buildTabItem(
              key: const Key('hobbies_clubs_tab_discover'),
              label: 'Discover Clubs',
              count: discoverCount,
              isSelected: selectedIndex == 0,
              onTap: () => onTabSelected(0),
            ),
          ),
          Expanded(
            child: _buildTabItem(
              key: const Key('hobbies_clubs_tab_my_clubs'),
              label: 'My Clubs',
              count: myClubsCount,
              isSelected: selectedIndex == 1,
              onTap: () => onTabSelected(1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem({
    required Key key,
    required String label,
    required int? count,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final String countLabel =
        count != null ? '$count clubs' : 'data unavailable';

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label, $countLabel',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44.0),
        child: InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(10.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 6.0),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF064E3B) : Colors.transparent,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.0,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color:
                          isSelected ? Colors.white : HobbiesTheme.textSecondary,
                    ),
                  ),
                ),
                if (count != null && count > 0) ...[
                  const SizedBox(width: 5.0),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5.0, vertical: 1.0),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.25)
                          : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10.0,
                        fontWeight: FontWeight.w800,
                        color:
                            isSelected ? Colors.white : HobbiesTheme.textDark,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
