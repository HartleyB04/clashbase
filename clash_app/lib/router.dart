import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'models/base.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/base_detail/base_detail_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/saved/saved_screen.dart';
import 'screens/splash/splash_screen.dart';
import 'screens/submit_base/submit_base_screen.dart';
import 'state/auth_state.dart';
import 'widgets/main_scaffold.dart';

/// Route name constants — use these instead of raw strings.
class AppRoutes {
  AppRoutes._();

  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const submit = '/submit';
  static const saved = '/saved';
  static const profile = '/profile';
  static const baseDetail = '/base/:id';
  static const editBase = '/base/:id/edit';
  static const publicProfile = '/user/:uid';
}

class AppRouter {
  AppRouter._();

  /// Creates the [GoRouter] instance with auth-based redirects.
  /// [authState] is used as both the redirect source and the refresh listenable,
  /// keeping Firebase Auth as a single source of truth via [AuthState].
  static GoRouter createRouter(AuthState authState) {
    return GoRouter(
      initialLocation: AppRoutes.splash,
      redirect: (context, state) {
        final isAuth = authState.isAuthenticated;
        final loc = state.matchedLocation;
        final isGoingToAuth = loc == AppRoutes.login || loc == AppRoutes.register;
        final isOnSplash = loc == AppRoutes.splash;

        // Splash handles its own navigation — don't redirect away from it.
        if (isOnSplash) return null;
        if (!isAuth && !isGoingToAuth) return AppRoutes.login;
        if (isAuth && isGoingToAuth) return AppRoutes.home;
        return null;
      },
      refreshListenable: authState,
      routes: [
        // Splash and auth — fade in
        GoRoute(path: AppRoutes.splash,   pageBuilder: (_, s) => _fade(const SplashScreen(), s)),
        GoRoute(path: AppRoutes.login,    pageBuilder: (_, s) => _fade(const LoginScreen(), s)),
        GoRoute(path: AppRoutes.register, pageBuilder: (_, s) => _fade(const RegisterScreen(), s)),

        // Push screens — slide from right
        GoRoute(path: AppRoutes.baseDetail,    pageBuilder: (_, s) => _slideRight(BaseDetailScreen(baseId: s.pathParameters['id']!), s)),
        GoRoute(path: AppRoutes.editBase,      pageBuilder: (_, s) => _slideRight(SubmitBaseScreen(existingBase: s.extra as Base?), s)),
        GoRoute(path: AppRoutes.publicProfile, pageBuilder: (_, s) => _slideRight(ProfileScreen(viewUid: s.pathParameters['uid']), s)),

        // Shell (bottom nav tabs) — fade
        ShellRoute(
          builder: (context, state, child) => MainScaffold(child: child),
          routes: [
            GoRoute(path: AppRoutes.home,    pageBuilder: (_, s) => _fade(const HomeScreen(), s)),
            GoRoute(path: AppRoutes.submit,  pageBuilder: (_, s) => _fade(const SubmitBaseScreen(), s)),
            GoRoute(path: AppRoutes.saved,   pageBuilder: (_, s) => _fade(const SavedScreen(), s)),
            GoRoute(path: AppRoutes.profile, pageBuilder: (_, s) => _fade(const ProfileScreen(), s)),
          ],
        ),
      ],
    );
  }

  /// Slide from right — used for push/detail screens.
  static CustomTransitionPage<void> _slideRight(Widget child, GoRouterState state) {
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }

  /// Fade — used for splash, auth, and tab switches.
  static CustomTransitionPage<void> _fade(Widget child, GoRouterState state) {
    return CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 200),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeIn),
          child: child,
        );
      },
    );
  }
}
