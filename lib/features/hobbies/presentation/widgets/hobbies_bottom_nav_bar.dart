import 'package:flutter/material.dart';

import '../../../../app/themes/hobbies/hobbies_theme.dart';

/// Type-safe enum identifying the 5 distinct navigation destinations within
/// the ANDRIL Hobbies module.
///
/// Hobbies destinations represent in-module views, not independent product
/// modules.
enum HobbiesNavTab {
  /// Primary Hobbies feed and dashboard.
  home(
    label: 'Home',
    activeIcon: Icons.home_rounded,
    inactiveIcon: Icons.home_rounded,
    semanticKeyString: 'hobbies_nav_tab_home',
  ),

  /// Hobbies clubs and community groups (in-scope M3 frontend / M5 backend).
  clubs(
    label: 'Clubs',
    activeIcon: Icons.groups_rounded,
    inactiveIcon: Icons.groups_outlined,
    semanticKeyString: 'hobbies_nav_tab_clubs',
  ),

  /// Hobbies discovery and exploration.
  explore(
    label: 'Explore',
    activeIcon: Icons.explore_rounded,
    inactiveIcon: Icons.explore_outlined,
    semanticKeyString: 'hobbies_nav_tab_explore',
  ),

  /// Hobbies module-scoped chat and messaging (owned by M4).
  chat(
    label: 'Chat',
    activeIcon: Icons.chat_bubble_rounded,
    inactiveIcon: Icons.chat_bubble_outline_rounded,
    semanticKeyString: 'hobbies_nav_tab_chat',
  ),

  /// Hobbies profile and module preferences (owned by M2).
  profile(
    label: 'Profile',
    activeIcon: Icons.person_rounded,
    inactiveIcon: Icons.person_outline_rounded,
    semanticKeyString: 'hobbies_nav_tab_profile',
  );

  const HobbiesNavTab({
    required this.label,
    required this.activeIcon,
    required this.inactiveIcon,
    required this.semanticKeyString,
  });

  /// The human-readable label displayed beneath or beside the icon.
  final String label;

  /// Material icon rendered when the tab is currently selected.
  final IconData activeIcon;

  /// Material icon rendered when the tab is unselected.
  final IconData inactiveIcon;

  /// Unique stable widget key string for testing and accessibility inspection.
  final String semanticKeyString;

  /// Key representation for finder lookups.
  Key get key => Key(semanticKeyString);
}

/// Stateless, reusable bottom navigation capsule for the ANDRIL Hobbies module.
///
/// Inspired by the floating capsule design from the Hobbies visual reference,
/// providing:
/// - Floating white surface container with 26dp rounded corners and 1dp soft emerald border.
/// - Dual elevation shadows (ambient upward diffusion and low-frequency downward depth).
/// - Exact 5 module-scoped navigation destinations: [HobbiesNavTab.values].
/// - Type-safe, caller-owned selection state and nullable callbacks.
/// - Distinct visual states for:
///   1. Selected tab (dark emerald `#064E3B`, tinted background `#064E3B` with 8% alpha,
///      26dp indicator line).
///   2. Enabled unselected tab (high-contrast teal `#155E75`, transparent background).
///   3. Disabled/unavailable tab (muted grey `#94A3B8`, non-interactive, no callbacks).
/// - Accessible minimum 48dp touch-target layout sizing for all interactive elements.
/// - Unconstrained, naturally expanding vertical layout to accommodate enlarged text scaling
///   (1.0x to 2.0x) without clipping essential labels or forcing artificial text reduction.
/// - Module-scoped and privacy-safe: never accepts or retains user media, credentials,
///   or session tokens.
class HobbiesBottomNavBar extends StatelessWidget {
  /// The currently selected navigation destination.
  final HobbiesNavTab currentTab;

  /// Callback invoked when an available, non-selected tab is tapped.
  ///
  /// Reselecting [currentTab] or tapping an unavailable tab will NOT invoke this callback.
  final ValueChanged<HobbiesNavTab>? onTabSelected;

  /// Optional UI handoff for an already selected tab; default behavior is unchanged.
  final ValueChanged<HobbiesNavTab>? onTabReselected;

  /// Set of tabs that are currently enabled and interactive.
  ///
  /// Defaults to `{HobbiesNavTab.home}` representing the verified baseline where Home
  /// is the only activated destination. Tabs not included in this set are presented as
  /// disabled and will not emit tap events.
  final Set<HobbiesNavTab> availableTabs;

  /// Master component widget key.
  static const Key rootKey = Key('hobbies_bottom_nav_bar');

  // --- Approved Color Tokens & Verified WCAG Contrast Pairings ---
  // Background card surface: #FFFFFF
  // 1. Selected dark emerald: #064E3B -> 9.72:1 contrast on white (exceeds WCAG AAA 7:1)
  //    Tinted background: #064E3B at 0.08 alpha over #FFFFFF (~#EBF6F1) -> 8.50:1 contrast
  // 2. Enabled unselected cyan/teal: #155E75 -> 7.27:1 contrast on white (exceeds WCAG AAA 7:1)
  //    (Also exceeds 5.64:1 under quadratic approximation)
  // 3. Disabled muted grey: #94A3B8 -> 2.56:1 contrast on white (standard disabled UI indicator)
  // 4. Soft emerald border: #D1FAE5
  static const Color _selectedEmerald = Color(0xFF064E3B);
  static const Color _enabledTeal = Color(0xFF155E75);
  static const Color _disabledGrey = Color(0xFF94A3B8);
  static const Color _borderColor = Color(0xFFD1FAE5);
  static const double _itemHorizontalPadding = 4;
  static const double _minTarget = 48;
  static const TextStyle _labelStyle = TextStyle(
    fontSize: 11,
    letterSpacing: 0.1,
  );

  /// Creates a [HobbiesBottomNavBar].
  const HobbiesBottomNavBar({
    super.key = rootKey,
    this.currentTab = HobbiesNavTab.home,
    this.onTabSelected,
    this.onTabReselected,
    this.availableTabs = const <HobbiesNavTab>{HobbiesNavTab.home},
  });

  @override
  Widget build(BuildContext context) {
    // Floating capsule layout with nominal 16dp horizontal margins and 10dp bottom spacing.
    // Safe area handling should be respected when bottom system insets are present.
    final double bottomInset = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 10.0 + bottomInset),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HobbiesTheme.cardSurface,
          borderRadius: BorderRadius.circular(26.0),
          border: Border.all(color: _borderColor, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 18.0,
              offset: const Offset(0.0, 6.0),
              spreadRadius: 1.0,
            ),
            BoxShadow(
              color: const Color(0xFF006D77).withValues(alpha: 0.04),
              blurRadius: 8.0,
              offset: const Offset(0.0, -2.0),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final equalWidth = width / HobbiesNavTab.values.length;
              final painter = TextPainter(
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
                locale: Localizations.maybeLocaleOf(context),
              );
              // Reserve the bold label width in every tab so selection does
              // not change which tabs fit on a row.
              final style = DefaultTextStyle.of(context).style.merge(
                    _labelStyle.copyWith(fontWeight: FontWeight.w700),
                  );
              final tabWidths = <double>[];
              try {
                for (final tab in HobbiesNavTab.values) {
                  painter.text = TextSpan(text: tab.label, style: style);
                  painter.layout();
                  tabWidths.add((painter.width.ceilToDouble() +
                          2 * _itemHorizontalPadding)
                      .clamp(
                          _minTarget, width < _minTarget ? _minTarget : width));
                }
              } finally {
                painter.dispose();
              }
              final fitsOneRow = tabWidths.every((size) => size <= equalWidth);

              return Wrap(
                alignment: WrapAlignment.center,
                children: List.generate(HobbiesNavTab.values.length, (index) {
                  final tab = HobbiesNavTab.values[index];
                  final enabled = availableTabs.contains(tab);
                  return SizedBox(
                    width: fitsOneRow ? equalWidth : tabWidths[index],
                    child: _NavBarItem(
                      tab: tab,
                      isSelected: tab == currentTab,
                      isEnabled: enabled,
                      onTap: () {
                        if (tab == currentTab) {
                          onTabReselected?.call(tab);
                        } else {
                          onTabSelected?.call(tab);
                        }
                      },
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Internal item component rendering an individual navigation tab destination.
class _NavBarItem extends StatelessWidget {
  final HobbiesNavTab tab;
  final bool isSelected;
  final bool isEnabled;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.tab,
    required this.isSelected,
    required this.isEnabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Determine active foreground color based on state
    final Color foregroundColor;
    if (isSelected) {
      foregroundColor = HobbiesBottomNavBar._selectedEmerald;
    } else if (isEnabled) {
      foregroundColor = HobbiesBottomNavBar._enabledTeal;
    } else {
      foregroundColor = HobbiesBottomNavBar._disabledGrey;
    }

    // Determine background tint
    final Color backgroundColor = isSelected
        ? HobbiesBottomNavBar._selectedEmerald.withValues(alpha: 0.08)
        : Colors.transparent;

    final IconData icon = isSelected ? tab.activeIcon : tab.inactiveIcon;

    final String semanticLabel =
        isEnabled ? '${tab.label} tab' : '${tab.label} tab, unavailable';

    return Semantics(
      key: tab.key,
      button: isEnabled,
      enabled: isEnabled,
      selected: isSelected,
      label: semanticLabel,
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        borderRadius: BorderRadius.circular(22.0),
        splashColor: isEnabled
            ? HobbiesBottomNavBar._enabledTeal.withValues(alpha: 0.12)
            : Colors.transparent,
        highlightColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: 48.0,
            minHeight: 48.0,
          ),
          child: Center(
            widthFactor: 1.0,
            heightFactor: 1.0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(
                  horizontal: HobbiesBottomNavBar._itemHorizontalPadding,
                  vertical: 4.0),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: ExcludeSemantics(
                // Exclude internal children from semantics so the outer Semantics container
                // announces a clean, consolidated label without duplicate announcements.
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      icon,
                      color: foregroundColor,
                      size: 22.0,
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      tab.label,
                      style: HobbiesBottomNavBar._labelStyle.copyWith(
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: foregroundColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2.5),
                    // Indicator bar: colored for selected, transparent for unselected
                    // to reserve identical vertical layout space and prevent geometry jitter.
                    Container(
                      width: 26.0,
                      height: 2.5,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? HobbiesBottomNavBar._selectedEmerald
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(2.0),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
