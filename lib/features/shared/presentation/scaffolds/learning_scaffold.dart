import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/themes/learning/learning_colors.dart';
import '../../../../shared_core/settings/navigation/settings_navigation.dart';
import '../widgets/andril_module_app_bar.dart';

/// Top-level responsive scaffold and navigation shell for the ANDRIL Learning module.
///
/// Houses the official [AndrilModuleAppBar] top bar and the five-tab
/// [NavigationBar] bottom navigation shell. Supports integration with
/// [StatefulNavigationShell] from GoRouter as well as standalone test fixtures.
class LearningScaffold extends StatelessWidget {
  /// The stateful navigation shell driving branch navigation.
  final StatefulNavigationShell? navigationShell;

  /// Optional standalone child widget when used outside [StatefulNavigationShell].
  final Widget? child;

  /// Active tab index when [navigationShell] is null.
  final int currentIndex;

  /// Callback when a tab is selected when [navigationShell] is null.
  final ValueChanged<int>? onDestinationSelected;

  /// Optional top app bar. Defaults to [AndrilModuleAppBar].
  final PreferredSizeWidget? appBar;
  final bool roundedNavigation;

  /// Creates a [LearningScaffold].
  const LearningScaffold({
    super.key,
    this.navigationShell,
    this.child,
    this.currentIndex = 0,
    this.onDestinationSelected,
    this.appBar,
    this.roundedNavigation = false,
  });

  /// The five approved Learning module navigation destinations in strict order.
  static const List<NavigationDestination> destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Home',
      tooltip: 'Home',
    ),
    NavigationDestination(
      icon: Icon(Icons.school_outlined),
      selectedIcon: Icon(Icons.school),
      label: 'Classroom',
      tooltip: 'Classroom',
    ),
    NavigationDestination(
      icon: Icon(Icons.explore_outlined),
      selectedIcon: Icon(Icons.explore),
      label: 'Explore',
      tooltip: 'Explore',
    ),
    NavigationDestination(
      icon: Icon(Icons.chat_bubble_outline),
      selectedIcon: Icon(Icons.chat_bubble),
      label: 'Chat',
      tooltip: 'Chat',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: 'Profile',
      tooltip: 'Profile',
    ),
  ];

  void _handleDestinationSelected(int index) {
    if (navigationShell != null) {
      navigationShell!.goBranch(
        index,
        initialLocation: index == navigationShell!.currentIndex,
      );
    } else {
      onDestinationSelected?.call(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final int activeIndex = navigationShell?.currentIndex ?? currentIndex;
    final navigation = NavigationBar(
      selectedIndex: activeIndex,
      onDestinationSelected: _handleDestinationSelected,
      destinations: !roundedNavigation && MediaQuery.sizeOf(context).width < 360
          ? [
              destinations.first,
              const NavigationDestination(
                icon: Icon(Icons.school_outlined),
                selectedIcon: Icon(Icons.school),
                label: 'Class',
                tooltip: 'Classroom',
              ),
              ...destinations.skip(2),
            ]
          : destinations,
    );

    return Scaffold(
      backgroundColor: LearningColors.background,
      appBar: appBar ??
          AndrilModuleAppBar(
            onSettingsTap: () => SettingsNavigation.open(context),
          ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: navigationShell ?? child ?? const SizedBox.shrink(),
      ),
      bottomNavigationBar: roundedNavigation
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: NavigationBarTheme(
                      data: NavigationBarThemeData(
                        backgroundColor: LearningColors.cardSurface,
                        indicatorColor:
                            LearningColors.primary.withValues(alpha: 0.12),
                        iconTheme: WidgetStateProperty.resolveWith((states) =>
                            IconThemeData(
                                color: states.contains(WidgetState.selected)
                                    ? LearningColors.primary
                                    : LearningColors.secondaryText)),
                        labelTextStyle: WidgetStateProperty.resolveWith(
                            (states) => TextStyle(
                                fontSize: 10,
                                fontWeight:
                                    states.contains(WidgetState.selected)
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                color: states.contains(WidgetState.selected)
                                    ? LearningColors.primary
                                    : LearningColors.secondaryText)),
                      ),
                      child: navigation,
                    )),
              ))
          : navigation,

    );
  }
}
