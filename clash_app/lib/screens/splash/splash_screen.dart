import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/utils/constants.dart';

/// Shown on first launch while Firebase Auth resolves.
/// Transitions to home or login once auth state is known.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();

    // Wait for the auth state to settle (Firebase fires almost immediately),
    // then let GoRouter's redirect handle where to go.
    WidgetsBinding.instance.addPostFrameCallback((_) => _navigate());
  }

  Future<void> _navigate() async {
    final authState = context.read<AuthState>();

    // Wait for both: minimum splash time AND auth fully resolved.
    // Whichever takes longer wins — no more login flash for returning users.
    final authReady = Completer<void>();
    void listener() {
      if (!authState.isInitializing && !authReady.isCompleted) {
        authReady.complete();
      }
    }
    if (!authState.isInitializing) {
      authReady.complete();
    } else {
      authState.addListener(listener);
    }

    await Future.wait([
      Future.delayed(const Duration(milliseconds: 1200)),
      authReady.future,
    ]);

    authState.removeListener(listener);
    if (!mounted) return;

    if (authState.isAuthenticated) {
      context.go('/home');
    } else {
      context.go('/login');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColours.primary,
      body: FadeTransition(
        opacity: _fadeIn,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/logo.png',
                width: 120,
                height: 120,
              ),
              const SizedBox(height: 24),
              const Text(
                'Clash Base',
                style: TextStyle(
                  color: AppColours.gold,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
