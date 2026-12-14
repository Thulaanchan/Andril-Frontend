import 'package:andril_mobile/app/router/learning_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Activated implements LearningAccessPolicy {
  const _Activated();
  @override
  bool get isAuthenticated => true;
  @override
  bool get isLearningActivated => true;
}

void main() {
  test('learning home shortcut paths resolve to registered routes', () {
    final router = createLearningRouter(
      accessPolicy: const _Activated(),
      initialLocation: '/learning/home',
    );
    final paths = <String>[
      '/learning/circles',
      '/learning/pacts',
      '/learning/growth',
      '/learning/diary',
      '/learning/xp',
      '/learning/growth/mentorship',
      '/learning/cv-maker',
      '/learning/portfolio-maker',
      '/learning/discovery',
      '/learning/connections',
      '/learning/skill-exchange',
      '/learning/classrooms',
      '/learning/profile/editor',
      '/learning/ai/study-planner',
    ];
    final registered = <String>{};
    void walk(List<RouteBase> routes, String prefix) {
      for (final route in routes) {
        if (route is GoRoute) {
          final full = route.path.startsWith('/')
              ? route.path
              : '$prefix/${route.path}'.replaceAll('//', '/');
          registered.add(full);
          if (route.routes.isNotEmpty) {
            walk(route.routes, full);
          }
        } else if (route is StatefulShellRoute) {
          for (final branch in route.branches) {
            walk(branch.routes, prefix);
          }
        }
      }
    }
    walk(router.configuration.routes, '');
    for (final path in paths) {
      expect(
        registered.any((r) => r == path || path.startsWith('$r/')),
        isTrue,
        reason: 'Missing route for $path',
      );
    }
    router.dispose();
  });
}