import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/utils/constants.dart';
import 'package:clash_app/widgets/base_action_buttons.dart';
import 'package:clash_app/widgets/th_badge.dart';

class BaseDetailScreen extends StatefulWidget {
  const BaseDetailScreen({super.key, required this.baseId});

  final String baseId;

  @override
  State<BaseDetailScreen> createState() => _BaseDetailScreenState();
}

class _BaseDetailScreenState extends State<BaseDetailScreen> {
  Base? _base;
  bool _loading = true;
  bool _notFound = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final baseState = context.read<BaseState>();
    final base = await baseState.fetchBase(widget.baseId);
    if (!mounted) return;
    setState(() {
      _base = base;
      _loading = false;
      _notFound = base == null;
    });
  }

  Future<void> _confirmDelete(Base base) async {
    final baseState = context.read<BaseState>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete base?'),
        content: const Text(
          'This will permanently remove the listing. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final error = await baseState.deleteBase(base.baseId);
    if (!mounted) return;

    if (error != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColours.error),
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
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_notFound || _base == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Base not found')),
        body: const Center(child: Text('This base no longer exists.')),
      );
    }

    // Prefer the live version from BaseState (updated by toggleUpvote/toggleSave
    // and by the Firestore stream after an edit). Fall back to the loaded snapshot.
    final baseState = context.watch<BaseState>();
    final base = baseState.getBase(widget.baseId) ?? _base!;

    final uid = context.watch<AuthState>().currentUser?.uid;
    final isAuthor = uid != null && uid == base.authorId;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _DetailAppBar(
            base: base,
            isAuthor: isAuthor,
            onEdit: () {
              // Await the push so we can force a reload when the user returns,
              // picking up any edits that landed in Firestore.
              context.push('/base/${base.baseId}/edit', extra: base).then((_) {
                if (mounted) _load();
              });
            },
            onDelete: () => _confirmDelete(base),
          ),
          SliverToBoxAdapter(
            child: _DetailBody(base: base),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// App bar with expandable image header
// ---------------------------------------------------------------------------

class _DetailAppBar extends StatelessWidget {
  const _DetailAppBar({
    required this.base,
    required this.isAuthor,
    required this.onEdit,
    required this.onDelete,
  });

  final Base base;
  final bool isAuthor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  void _showAuthorSheet(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            _SheetOption(
              icon: Icons.edit_outlined,
              label: 'Edit listing',
              onTap: () { Navigator.pop(context); onEdit(); },
            ),
            const SizedBox(height: 8),
            _SheetOption(
              icon: Icons.delete_outline,
              label: 'Delete listing',
              color: colorScheme.error,
              onTap: () { Navigator.pop(context); onDelete(); },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: Colors.white,
      foregroundColor: AppColours.primary,
      flexibleSpace: FlexibleSpaceBar(
        background: Builder(
          builder: (context) {
            final topPad =
                MediaQuery.of(context).padding.top + kToolbarHeight;
            return Container(
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(12, topPad, 12, 0),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12),
                      ),
                      child: CachedNetworkImage(
                        imageUrl: base.imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => Container(
                          color: Theme.of(context).colorScheme.errorContainer,
                          child: const Icon(
                              Icons.broken_image_rounded, size: 48),
                        ),
                      ),
                    ),
                  ),
                  // TH badge pinned to bottom-left of the image area
                  Positioned(
                    bottom: 10,
                    left: 10,
                    child: ThBadge(level: base.townHallLevel, isBuilder: base.villageType == VillageType.builder),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        if (isAuthor)
          IconButton(
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () => _showAuthorSheet(context),
          ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _SheetOption extends StatelessWidget {
  const _SheetOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveColor = color ?? colorScheme.onSurface;
    return Material(
      color: color != null
          ? color!.withValues(alpha: 0.07)
          : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(icon, size: 20, color: effectiveColor),
              const SizedBox(width: 14),
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: effectiveColor,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Scrollable body
// ---------------------------------------------------------------------------

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Type + village pills + action buttons
          Row(
            children: [
              _TypePill(label: base.baseType.label),
              const SizedBox(width: 8),
              _TypePill(
                label: base.villageType.label,
                color: Theme.of(context).colorScheme.tertiaryContainer,
                textColor: Theme.of(context).colorScheme.onTertiaryContainer,
              ),
              const Spacer(),
              UpvoteButton(base: base),
              const SizedBox(width: 4),
              SaveButton(base: base),
            ],
          ),
          const SizedBox(height: 12),

          // Title
          Text(
            base.title,
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),

          // Description
          if (base.description != null && base.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              base.description!,
              style: textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.7),
              ),
            ),
          ],

          // Tags
          if (base.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: base.tags
                  .map(
                    (tag) => Chip(
                      label: Text(tag),
                      labelStyle: textTheme.labelSmall,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  )
                  .toList(),
            ),
          ],

          // Clan Castle (home village only)
          if (base.villageType == VillageType.home &&
              base.clanCastle != null &&
              base.clanCastle!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.castle_outlined, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Clan Castle', style: textTheme.labelMedium),
                      const SizedBox(height: 2),
                      Text(base.clanCastle!, style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),

          // Author row
          _AuthorRow(base: base),

          const SizedBox(height: 8),
          const Divider(),
          const SizedBox(height: 12),

          // Action bar
          _ActionBar(base: base),
        ],
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({required this.label, this.color, this.textColor});

  final String label;
  final Color? color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: textColor ??
                  Theme.of(context).colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _AuthorRow extends StatelessWidget {
  const _AuthorRow({required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    final initial =
        base.authorName.isNotEmpty ? base.authorName[0].toUpperCase() : '?';

    return InkWell(
      onTap: () => context.push('/user/${base.authorId}'),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColours.primary,
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    base.authorName,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'View profile',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColours.accent,
                        ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 44,
      child: FilledButton.icon(
        onPressed: () async {
          final uri = Uri.tryParse(base.copyLink);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } else if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not open link.')),
            );
          }
        },
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFE8710A),
          foregroundColor: Colors.white,
        ),
        icon: const Icon(Icons.open_in_browser_rounded, size: 16),
        label: const Text('Open in Clash'),
      ),
    );
  }
}
