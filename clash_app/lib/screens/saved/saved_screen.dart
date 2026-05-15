import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/widgets/base_card.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final uid = context.read<AuthState>().currentUser?.uid;
    if (uid == null) return;
    await context.read<BaseState>().loadSavedBases(uid);
  }

  Future<void> _unsave(String baseId) async {
    final uid = context.read<AuthState>().currentUser?.uid;
    if (uid == null) return;
    await context.read<BaseState>().toggleSave(baseId, uid);
  }

  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();
    final savedBases = baseState.savedBases;
    final isLoading = baseState.savedBasesLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved'),
        centerTitle: false,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : savedBases.isEmpty
              ? _EmptyState(onBrowse: () => context.go('/home'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: savedBases.length,
                    itemBuilder: (context, index) {
                      final base = savedBases[index];
                      return Dismissible(
                        key: ValueKey(base.baseId),
                        direction: DismissDirection.endToStart,
                        background: _UnsaveBackground(),
                        confirmDismiss: (_) async {
                          await _unsave(base.baseId);
                          // BaseState removes it from _savedBases, which triggers
                          // a rebuild removing the item — no need to return true.
                          return false;
                        },
                        child: BaseCard(
                          base: base,
                          onTap: () => context.push('/base/${base.baseId}'),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty state
// ---------------------------------------------------------------------------

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bookmark_outline_rounded,
              size: 72,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No saved bases yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the bookmark icon on any base to save it here for quick access.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onBrowse,
              icon: const Icon(Icons.search_rounded),
              label: const Text('Browse bases'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Swipe-to-unsave background
// ---------------------------------------------------------------------------

class _UnsaveBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bookmark_remove_rounded,
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
          const SizedBox(height: 4),
          Text(
            'Unsave',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
