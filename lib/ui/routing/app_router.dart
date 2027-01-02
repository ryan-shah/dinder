import 'package:dinder/features/home/home_screen.dart';
import 'package:dinder/features/placeholder/placeholder_screen.dart';
import 'package:dinder/ui/widgets/ground_scaffold.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

abstract final class AppRoutes {
  static const String home = '/';
  static const String host = '/host';
  static const String join = '/join';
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
                const PlaceholderScreen(
                  ground: Ground.host,
                  title: 'Host a session',
                ),
          ),
          GoRoute(
            path: 'join',
            builder: (BuildContext context, GoRouterState state) =>
                const PlaceholderScreen(
                  ground: Ground.guest,
                  title: 'Join a session',
                ),
            routes: <RouteBase>[
              GoRoute(
                path: ':code',
                builder: (BuildContext context, GoRouterState state) =>
                    PlaceholderScreen(
                      ground: Ground.guest,
                      title: 'Join ${state.pathParameters['code']}',
                    ),
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (BuildContext context, GoRouterState state) =>
        const PlaceholderScreen(
          ground: Ground.shared,
          title: 'Page not found',
          message: 'That link doesn’t go anywhere.',
        ),
  );
  ref.onDispose(router.dispose);
  return router;
});
