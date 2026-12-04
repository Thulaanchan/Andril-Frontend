import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/app/router/routes/social/social_routes.dart';
import 'package:andril_mobile/features/shared/presentation/scaffolds/learning_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:andril_mobile/features/social/home/widgets/social_prototype_navigation.dart';
import '../../domain/module_config.dart';
import '../../../notifications/domain/notification_request_context.dart';
import '../../../notifications/presentation/screens/notifications_unavailable_screen.dart';

/// Uses existing module routes only. Route guards remain owned by their routers.
class GroupChatNavigation extends StatelessWidget {
  const GroupChatNavigation(
      {super.key, required this.module, required this.onSelected});
  final AndrilModuleConfig module;
  final ValueChanged<int> onSelected;
  static String? destination(AndrilModuleType module, int index) {
    if (index < 0 || index > 4) return null;
    return switch (module) {
      AndrilModuleType.learning => [
          '/learning/home',
          '/learning/classrooms',
          '/learning/discovery',
          '/learning/chat',
          '/learning/profile'
        ][index],
      AndrilModuleType.hobbies => [
          HobbiesRoutes.home,
          HobbiesRoutes.clubs,
          HobbiesRoutes.peopleDiscovery,
          HobbiesRoutes.chat,
          HobbiesRoutes.profile
        ][index],
      // Dating Chat is an authorized handoff, not a registered named route.
      AndrilModuleType.social => [
          SocialRoutes.home,
          SocialRoutes.zones,
          SocialRoutes.discovery,
          null,
          SocialRoutes.myProfile
        ][index],
    };
  }

  static bool _sameRouter(GoRouter router, AndrilModuleType module) =>
      router.routerDelegate.currentConfiguration.uri.path
          .startsWith('/${module.name}/');
  static void openExisting(
      BuildContext context, AndrilModuleType module, int index) {
    final path = destination(module, index);
    final router = GoRouter.maybeOf(context);
    if (path != null && router != null && _sameRouter(router, module)) {
      router.go(path);
      return;
    }
    if (path != null &&
        module == AndrilModuleType.social &&
        (ModalRoute.of(context)?.settings.name?.startsWith('/social/') ??
            false)) {
      Navigator.of(context).pushReplacementNamed(path);
      return;
    }
    Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Navigation unavailable')),
            body: const Center(
                key: Key('group_navigation_unavailable'),
                child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                        'This destination requires the existing authenticated module navigation composition.',
                        textAlign: TextAlign.center))))));
  }

  static void notifications(BuildContext context, AndrilModuleType module) {
    final router = GoRouter.maybeOf(context);
    if (module != AndrilModuleType.social &&
        router != null &&
        _sameRouter(router, module)) {
      router.push(module == AndrilModuleType.learning
          ? '/learning/notifications'
          : HobbiesRoutes.notifications);
      return;
    }
    Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => NotificationsUnavailableScreen(
            module: NotificationModule.values[module.index])));
  }

  @override
  Widget build(BuildContext context) => switch (module.type) {
        AndrilModuleType.learning => SafeArea(
            top: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: NavigationBarTheme(
                        data: NavigationBarThemeData(
                            backgroundColor: Colors.white,
                            indicatorColor:
                                module.theme.primary.withValues(alpha: .12),
                            iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
                                color: states.contains(WidgetState.selected)
                                    ? module.theme.primary
                                    : module.theme.ink.withValues(alpha: .6))),
                            labelTextStyle: WidgetStateProperty.resolveWith(
                                (states) => TextStyle(
                                    fontSize: 10,
                                    fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
                                    color: states.contains(WidgetState.selected) ? module.theme.primary : module.theme.ink.withValues(alpha: .6)))),
                        child: NavigationBar(selectedIndex: 1, onDestinationSelected: onSelected, destinations: LearningScaffold.destinations))))),
        AndrilModuleType.hobbies => HobbiesBottomNavBar(
            currentTab: HobbiesNavTab.clubs,
            availableTabs: HobbiesNavTab.values.toSet(),
            onTabSelected: (tab) =>
                onSelected(HobbiesNavTab.values.indexOf(tab)),
            onTabReselected: (tab) =>
                onSelected(HobbiesNavTab.values.indexOf(tab))),
        AndrilModuleType.social =>
          SocialPrototypeNavigation(currentIndex: 1, onTap: onSelected),
      };
}
