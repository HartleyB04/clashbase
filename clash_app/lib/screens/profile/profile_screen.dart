import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/utils/constants.dart';

class ProfileScreen extends StatelessWidget {
  /// When [viewUid] is provided, shows the public profile for that user.
  /// When null, shows the signed-in user's own profile.
  const ProfileScreen({super.key, this.viewUid});

  final String? viewUid;

  bool get _isOwnProfile => viewUid == null;

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthState>().currentUser;

    // Public profile stub — full implementation in feat/profile
    if (!_isOwnProfile) {
      return Scaffold(
        appBar: AppBar(title: const Text('Player Profile')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_outline, size: 64),
              const SizedBox(height: 16),
              Text(
                'Public profile coming soon',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                viewUid!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              currentUser?.username ?? 'No user',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(currentUser?.uid ?? ''),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: ElevatedButton.icon(
                onPressed: () => context.read<AuthState>().signOut(),
                icon: const Icon(Icons.logout),
                label: const Text('Sign out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColours.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}