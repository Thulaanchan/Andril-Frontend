import 'package:flutter/material.dart';

/// Segmented tab selector for the Hobbies Connections Screen (CF-05).
///
/// Features three distinct relationship views:
/// - Index 0: Connected peers
/// - Index 1: Received / incoming requests
/// - Index 2: Sent / outgoing requests
///
/// Adheres to ANDRIL accessibility standards with minimum 48dp touch targets
/// and WCAG AA contrast compliance.
class HobbiesConnectionsTabSelector extends StatelessWidget {
  /// Currently selected tab index (0 = Connected, 1 = Received, 2 = Sent).
  final int selectedIndex;

  /// Callback when user selects a tab destination.
  final ValueChanged<int> onTabChanged;

  /// Total count of established connections, or null if unavailable.
  final int? connectedCount;

  /// Total count of pending received requests, or null if unavailable.
  final int? receivedCount;

  /// Total count of pending sent requests, or null if unavailable.
  final int? sentCount;

  static const Color _selectedBg = Color(0xFF064E3B);
  static const Color _unselectedText = Color(0xFF475569);
  static const Color _badgeBgUnselected = Color(0xFFE6FAF4);
  static const Color _borderColor = Color(0xFFE2E8F0);

  const HobbiesConnectionsTabSelector({
    super.key,
    required this.selectedIndex,
    required this.onTabChanged,
    this.connectedCount,
    this.receivedCount,
    this.sentCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6.0,
            offset: const Offset(0.0, 2.0),
          ),
        ],
      ),
      padding: const EdgeInsets.all(4.0),
      child: Row(
        children: <Widget>[
          Expanded(child: _buildTab(0, 'Connected', connectedCount)),
          const SizedBox(width: 4.0),
          Expanded(child: _buildTab(1, 'Received', receivedCount)),
          const SizedBox(width: 4.0),
          Expanded(child: _buildTab(2, 'Sent', sentCount)),
        ],
      ),
    );
  }

  Widget _buildTab(int index, String label, int? count) {
    final bool isSelected = selectedIndex == index;
    final String countLabel = count != null ? '$count items' : 'data unavailable';

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label connections tab, $countLabel',
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48.0),
        child: InkWell(
          key: Key('hobbies_connections_tab_$index'),
          onTap: () => onTabChanged(index),
          borderRadius: BorderRadius.circular(12.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 10.0),
            decoration: BoxDecoration(
              color: isSelected ? _selectedBg : Colors.transparent,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? Colors.white : _unselectedText,
                    ),
                  ),
                ),
                if (count != null && count > 0) ...[
                  const SizedBox(width: 4.0),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.25)
                          : _badgeBgUnselected,
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? Colors.white : _selectedBg,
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
