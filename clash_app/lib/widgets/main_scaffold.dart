import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:clash_app/screens/submit_base/submit_base_screen.dart';

/// Persistent bottom navigation shell wrapping the main app tabs.
class MainScaffold extends StatelessWidget {
  final Widget child;
  const MainScaffold({super.key, required this.child});

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/submit'))  return 1;
    if (location.startsWith('/saved'))   return 2;
    if (location.startsWith('/profile')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: Theme(
        data: Theme.of(context).copyWith(splashFactory: NoSplash.splashFactory),
        child: BottomNavigationBar(
        currentIndex: _selectedIndex(context),
        onTap: (i) async {
          final current = _selectedIndex(context);
          if (current == 1 && i != 1 && SubmitBaseScreen.dirtyNotifier.value) {
            final discard = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Discard changes?'),
                content: const Text('You have unsaved changes. Leaving this page will lose your progress.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Keep editing'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(ctx).colorScheme.error,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Discard'),
                  ),
                ],
              ),
            );
            if (discard != true) return;
          }
          if (!context.mounted) return;
          // ignore: use_build_context_synchronously
          switch (i) {
            case 0: context.go('/home');
            case 1: context.go('/submit');
            case 2: context.go('/saved');
            case 3: context.go('/profile');
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined),    activeIcon: Icon(Icons.home),      label: 'Browse'),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), activeIcon: Icon(Icons.add_circle), label: 'Submit'),
          BottomNavigationBarItem(icon: Icon(Icons.bookmark_outline), activeIcon: Icon(Icons.bookmark),  label: 'Saved'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline),   activeIcon: Icon(Icons.person),    label: 'Profile'),
        ],
        ),
      ),
    );
  }
}