import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/models/base.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/screens/base_detail/widgets/base_action_bar.dart';
import 'package:clash_app/screens/base_detail/widgets/base_detail_header.dart';
import 'package:clash_app/screens/base_detail/widgets/base_info_section.dart';

/// Full detail view for a single base.
///
/// Fetches the base from Firestore by [baseId] on load.
/// Shows edit/delete options in the app bar only to the author.
/// Delete requires confirmation via [AlertDialog].
class BaseDetailScreen extends StatefulWidget {
  const BaseDetailScreen({super.key, required this.baseId});

  final String baseId;

  @override
  State<BaseDetailScreen> createState() => _BaseDetailScreenState();
}

class _BaseDetailScreenState extends State<BaseDetailScreen> {
  Base? _base;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBase();
  }

  Future<void> _loadBase() async {
    final base = await context.read<BaseState>().getBase(widget.baseId);
    if (!mounted) return;
    setState(() {
      _base = base;
      _error = base == null ? 'Base not found.' : null;
      _isLoading = false;
    });
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete base?'),
        content: const Text(
          'This will permanently delete your base. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final baseState = context.read<BaseState>();
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final error = await baseState.deleteBase(widget.baseId);
    if (!mounted) return;

    if (error != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
      return;
    }

    messenger.showSnackBar(
      const SnackBar(content: Text('Base deleted.')),
    );
    router.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _base == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded, size: 64),
              const SizedBox(height: 16),
              Text(_error ?? 'Something went wrong.'),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => context.go('/home'),
                child: const Text('Go back'),
              ),
            ],
          ),
        ),
      );
    }

    final base = _base!;
    final uid = context.watch<AuthState>().currentUser?.uid;
    final isAuthor = uid == base.authorId;

    return Scaffold(
      appBar: AppBar(
        title: Text(base.title),
        leading: BackButton(onPressed: () => context.pop()),
        actions: [
          if (isAuthor)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  context.push(
                    '/base/${base.baseId}/edit',
                    extra: base,
                  );
                } else if (value == 'delete') {
                  _confirmDelete(context);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline_rounded,
                          size: 18, color: Colors.red),
                      SizedBox(width: 10),
                      Text('Delete',
                          style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BaseDetailHeader(base: base),
            BaseActionBar(base: base),
            BaseInfoSection(base: base),
          ],
        ),
      ),
    );
  }
}