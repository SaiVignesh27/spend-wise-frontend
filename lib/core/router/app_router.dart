import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/authentication/app_loading_screen.dart';
import '../../features/authentication/auth_provider.dart';
import '../../features/authentication/login_screen.dart';
import '../../features/authentication/signup_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/notifications/notifications_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRefresh = _AuthRouterRefresh(ref);
  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: authRefresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      if (auth.isLoading) {
        return state.matchedLocation == '/loading' ? null : '/loading';
      }
      final atPublicPage = state.matchedLocation == '/login' ||
          state.matchedLocation == '/signup';
      final atLoading = state.matchedLocation == '/loading';
      if (!auth.isAuthenticated) return atPublicPage ? null : '/login';
      if (atPublicPage || atLoading) return '/';
      if (state.matchedLocation == '/admin' && auth.user?['role'] != 'ADMIN') {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/loading', pageBuilder: (c, s) => _page(s, const AppLoadingScreen())),
      GoRoute(path: '/login', pageBuilder: (c, s) => _page(s, const LoginScreen())),
      GoRoute(path: '/signup', pageBuilder: (c, s) => _page(s, const SignUpScreen())),
      GoRoute(path: '/', pageBuilder: (c, s) => _page(s, const HomeScreen())),
      GoRoute(path: '/admin', pageBuilder: (c, s) => _page(s, const HomeScreen(initialIndex: 0))),
      GoRoute(path: '/notifications', pageBuilder: (c, s) => _page(s, const NotificationsScreen())),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    authRefresh.dispose();
  });
  return router;
});

/// Every route shares one motion: the page fades in while rising 4% of its height.
CustomTransitionPage<void> _page(GoRouterState state, Widget child) => CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    );

class _AuthRouterRefresh extends ChangeNotifier {
  _AuthRouterRefresh(Ref ref) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (previous?.isLoading != next.isLoading ||
          previous?.isAuthenticated != next.isAuthenticated ||
          previous?.user?['role'] != next.user?['role']) {
        notifyListeners();
      }
    });
  }
}
