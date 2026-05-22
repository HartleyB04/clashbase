import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/utils/constants.dart';

/// Shown when a signed-in user has not yet verified their email address.
/// Lets them resend the verification email and check once they have clicked
/// the link.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _checking = false;
  bool _resending = false;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  String get _email =>
      FirebaseAuth.instance.currentUser?.email ?? 'your email address';

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  /// Reloads the Firebase user and navigates home if now verified.
  Future<void> _checkVerification() async {
    setState(() => _checking = true);
    final authState = context.read<AuthState>();
    final verified = await authState.reloadForVerification();
    if (!mounted) return;
    setState(() => _checking = false);

    if (!verified) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
              'Email not verified yet. Check your inbox and tap the link.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
    // GoRouter's refreshListenable fires automatically when verified —
    // no manual navigation needed.
  }

  /// Sends a fresh verification email with a 60-second resend cooldown.
  Future<void> _resend() async {
    setState(() => _resending = true);
    await context.read<AuthState>().sendVerificationEmail();
    if (!mounted) return;
    setState(() {
      _resending = false;
      _resendCooldown = 60;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Verification email sent.'),
        behavior: SnackBarBehavior.floating,
      ),
    );

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _resendCooldown--);
      if (_resendCooldown <= 0) t.cancel();
    });
  }

  Future<void> _signOut() async {
    await context.read<AuthState>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColours.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Icon
                Center(
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColours.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.mark_email_unread_outlined,
                      color: AppColours.gold,
                      size: 40,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Title
                Text(
                  'Verify your email',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColours.primary,
                  ),
                ),
                const SizedBox(height: 12),

                // Body
                Text(
                  'We sent a verification link to',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _email,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColours.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Open the email and tap the link, then come back and tap the button below.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 32),

                // I've verified button
                ElevatedButton.icon(
                  onPressed: _checking ? null : _checkVerification,
                  icon: _checking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(_checking ? 'Checking...' : "I've verified my email"),
                ),
                const SizedBox(height: 12),

                // Resend button
                OutlinedButton.icon(
                  onPressed: (_resending || _resendCooldown > 0) ? null : _resend,
                  icon: _resending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_outlined),
                  label: Text(
                    _resendCooldown > 0
                        ? 'Resend in ${_resendCooldown}s'
                        : 'Resend verification email',
                  ),
                ),
                const SizedBox(height: 24),

                // Sign out link
                Center(
                  child: GestureDetector(
                    onTap: _signOut,
                    child: Text(
                      'Sign out',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
