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
        GoRoute(path: AppRoutes.splash,   builder: (_, _) => const SplashScreen()),
        GoRoute(path: AppRoutes.login,    builder: (_, _) => const LoginScreen()),
        GoRoute(path: AppRoutes.register, builder: (_, _) => const RegisterScreen()),
        GoRoute(path: AppRoutes.baseDetail, builder: (_, state) => BaseDetailScreen(baseId: state.pathParameters['id']!),),
        GoRoute(path: AppRoutes.editBase, builder: (_, state) => SubmitBaseScreen(existingBase: state.extra as Base?,),),
        GoRoute(path: AppRoutes.publicProfile, builder: (_, state) => ProfileScreen(viewUid: state.pathParameters['uid'],),),
        ShellRoute(
          builder: (context, state, child) => MainScaffold(child: child),
          routes: [
            GoRoute(path: AppRoutes.home,    builder: (_, _) => const HomeScreen()),
            GoRoute(path: AppRoutes.submit,  builder: (_, _) => const SubmitBaseScreen()),
            GoRoute(path: AppRoutes.saved,   builder: (_, _) => const SavedScreen()),
            GoRoute(path: AppRoutes.profile, builder: (_, _) => const ProfileScreen()),
          ],
        ),
      ],
    );
  }
}

