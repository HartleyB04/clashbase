import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:clash_app/models/base.dart';
import 'package:clash_app/screens/auth/login_screen.dart';
import 'package:clash_app/screens/auth/register_screen.dart';
import 'package:clash_app/screens/base_detail/base_detail_screen.dart';
import 'package:clash_app/screens/home/home_screen.dart';
import 'package:clash_app/screens/profile/profile_screen.dart';
import 'package:clash_app/screens/saved/saved_screen.dart';
import 'package:clash_app/screens/submit_base/submit_base_screen.dart';
import 'package:clash_app/widgets/main_scaffold.dart';

/// Route name constants — use these instead of raw strings.
class AppRoutes {
  AppRoutes._();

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

  static GoRouter createRouter(BuildContext context) {
    return GoRouter(
      initialLocation: AppRoutes.home,
      redirect: (context, state) {
        final user = FirebaseAuth.instance.currentUser;
        final isAuth = user != null;
        final isGoingToAuth =
            state.matchedLocation == AppRoutes.login ||
            state.matchedLocation == AppRoutes.register;

        if (!isAuth && !isGoingToAuth) return AppRoutes.login;
        if (isAuth && isGoingToAuth) return AppRoutes.home;
        return null;
      },
      refreshListenable: GoRouterRefreshStream(
        FirebaseAuth.instance.authStateChanges(),
      ),
      routes: [
        GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
        GoRoute(
          path: AppRoutes.register,
          builder: (_, _) => const RegisterScreen(),
        ),
        // Base detail — outside ShellRoute so no bottom nav bar.
        GoRoute(
          path: AppRoutes.baseDetail,
          builder: (_, state) =>
              BaseDetailScreen(baseId: state.pathParameters['id']!),
        ),
        // Edit base — passes Base object via extra.
        GoRoute(
          path: AppRoutes.editBase,
          builder: (_, state) {
            final base = state.extra as Base;
            return SubmitBaseScreen(existingBase: base);
          },
        ),
        // Public profile stub.
        GoRoute(
          path: AppRoutes.publicProfile,
          builder: (_, state) => Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: Center(child: Text('User: ${state.pathParameters['uid']}')),
          ),
        ),
        // Shell routes — show bottom nav bar.
        ShellRoute(
          builder: (context, state, child) => MainScaffold(child: child),
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (_, _) => const HomeScreen(),
            ),
            GoRoute(
              path: AppRoutes.submit,
              builder: (_, _) => const SubmitBaseScreen(),
            ),
            GoRoute(
              path: AppRoutes.saved,
              builder: (_, _) => const SavedScreen(),
            ),
            GoRoute(
              path: AppRoutes.profile,
              builder: (_, _) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    );
  }
}

/// Makes GoRouter react to a stream (used for Firebase Auth state changes).
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final dynamic _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
