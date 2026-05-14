import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/utils/constants.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              user?.username ?? 'No user',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(user?.uid ?? ''),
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