import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/models/app_user.dart';
import 'package:clash_app/models/base.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/utils/constants.dart';
import 'package:clash_app/widgets/base_card.dart';

class ProfileScreen extends StatefulWidget {
  /// [viewUid] is set when viewing another user's public profile.
  /// When null, the signed-in user's own profile is shown.
  const ProfileScreen({super.key, this.viewUid});

  final String? viewUid;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  AppUser? _profileUser;
  bool _loadingUser = true;

  bool get _isOwnProfile => widget.viewUid == null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final authState = context.read<AuthState>();
    final baseState = context.read<BaseState>();

    AppUser? user;
    if (_isOwnProfile) {
      user = authState.currentUser;
    } else {
      user = await authState.fetchUser(widget.viewUid!);
    }

    if (!mounted) return;
    setState(() {
      _profileUser = user;
      _loadingUser = false;
    });

    if (user != null) {
      await baseState.loadUserBases(user.uid);
    }
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need to sign back in to access your account.'),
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
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      // ignore: use_build_context_synchronously
      context.read<AuthState>().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingUser) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_profileUser == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const Center(child: Text('User not found.')),
      );
    }

    final user = _profileUser!;
    final baseState = context.watch<BaseState>();

    final basesLoaded = !baseState.userBasesLoading;
    final liveBaseCount =
        basesLoaded ? baseState.userBases.length : null;
    final liveTotalUpvotes = basesLoaded
        ? baseState.userBases.fold(0, (sum, b) => sum + b.upvoteCount)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isOwnProfile ? 'Profile' : "${user.username}'s Profile",
        ),
        centerTitle: false,
        actions: [
          if (_isOwnProfile)
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Sign out',
              onPressed: () => _confirmSignOut(context),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _ProfileHeader(
                user: user,
                isOwnProfile: _isOwnProfile,
                liveBaseCount: liveBaseCount,
                liveTotalUpvotes: liveTotalUpvotes,
              ),
            ),
            _BasesSection(
              isOwnProfile: _isOwnProfile,
              displayName: user.displayName,
              bases: baseState.userBases,
              isLoading: baseState.userBasesLoading,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header — avatar, name, stats
// ---------------------------------------------------------------------------

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.user,
    required this.isOwnProfile,
    required this.liveBaseCount,
    required this.liveTotalUpvotes,
  });

  final AppUser user;
  final bool isOwnProfile;
  // null while bases are still loading — shows '--' placeholder.
  final int? liveBaseCount;
  final int? liveTotalUpvotes;

  String _formatJoined(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final initial =
        user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?';
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: AppColours.primary,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      user.displayName,
                      style: textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Joined ${_formatJoined(user.createdAt)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (user.bio != null && user.bio!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(user.bio!, style: textTheme.bodyMedium),
          ],

          const SizedBox(height: 20),

          Row(
            children: [
              _StatChip(
                icon: Icons.layers_rounded,
                label: liveBaseCount != null ? '$liveBaseCount' : '--',
                sublabel: 'Bases',
              ),
              const SizedBox(width: 12),
              _StatChip(
                icon: Icons.arrow_upward_rounded,
                label:
                    liveTotalUpvotes != null ? '$liveTotalUpvotes' : '--',
                sublabel: 'Upvotes',
                color: AppColours.gold,
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    required this.sublabel,
    this.color,
  });

  final IconData icon;
  final String label;
  final String sublabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? AppColours.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: chipColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: chipColor),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: chipColor,
                    ),
              ),
              Text(
                sublabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.55),
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bases section (sliver)
// ---------------------------------------------------------------------------

class _BasesSection extends StatelessWidget {
  const _BasesSection({
    required this.isOwnProfile,
    required this.displayName,
    required this.bases,
    required this.isLoading,
  });

  final bool isOwnProfile;
  final String displayName;
  final List<Base> bases;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (bases.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.layers_outlined,
                  size: 56,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  isOwnProfile
                      ? "You haven't submitted any bases yet"
                      : "$displayName hasn't submitted any bases yet",
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.55),
                      ),
                ),
                if (isOwnProfile) ...[
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => context.go('/submit'),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Submit a base'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return SliverList.builder(
      itemCount: bases.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text(
              isOwnProfile ? 'My Bases' : 'Bases',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          );
        }
        if (index == bases.length + 1) {
          return const SizedBox(height: 40);
        }
        final base = bases[index - 1];
        return BaseCard(
          base: base,
          onTap: () => context.push('/base/${base.baseId}'),
        );
      },
    );
  }
}
