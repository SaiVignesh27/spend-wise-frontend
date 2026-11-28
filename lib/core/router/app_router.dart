import 'package:flutter/foundation.dart';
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
      GoRoute(
        path: '/loading',
        builder: (context, state) => const AppLoadingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const HomeScreen(initialIndex: 0),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    authRefresh.dispose();
  });
  return router;
});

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
