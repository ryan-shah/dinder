import 'package:dinder/features/session/session_screen.dart';
import 'package:dinder/features/start/dead_end_screen.dart';
import 'package:dinder/features/start/home_screen.dart';
import 'package:dinder/features/start/host_setup_screen.dart';
import 'package:dinder/features/start/join_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

abstract final class AppRoutes {
  static const String home = '/';
  static const String host = '/host';
  static const String join = '/join';

  /// Everything from the lobby to the match list. The session's state picks what shows.
  static String session(String id) => '/session/$id';
  static String sessionSettings(String id) => '/session/$id/settings';
}

/// Web keeps Flutter's default hash URLs, so invites look like `/#/join/CODE`.
/// GitHub Pages can't serve deep paths.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  final GoRouter router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        builder: (BuildContext context, GoRouterState state) =>
            const HomeScreen(),
        routes: <RouteBase>[
          GoRoute(
            path: 'host',
            builder: (BuildContext context, GoRouterState state) =>
                const HostSetupScreen(),
          ),
          GoRoute(
            path: 'join',
            builder: (BuildContext context, GoRouterState state) =>
                const JoinScreen(),
          ),
          GoRoute(
            path: 'join/:code',
            builder: (BuildContext context, GoRouterState state) =>
                JoinScreen(code: state.pathParameters['code']),
          ),
          GoRoute(
            path: 'session/:id',
            builder: (BuildContext context, GoRouterState state) =>
                SessionScreen(
                  key: ValueKey<String>(state.pathParameters['id']!),
                  id: state.pathParameters['id']!,
                ),
            routes: <RouteBase>[
              GoRoute(
                path: 'settings',
                builder: (BuildContext context, GoRouterState state) =>
                    HostSetupScreen(sessionId: state.pathParameters['id']),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (BuildContext context, GoRouterState state) =>
        const DeadEndScreen(
          title: 'Page not found',
          message: 'That link doesn’t go anywhere.',
        ),
  );
  ref.onDispose(router.dispose);
  return router;
});
