import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/models/base.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/utils/constants.dart';

/// Upvote button wired to [BaseState.toggleUpvote].
/// Button is inert when the user is not signed in.
class UpvoteButton extends StatelessWidget {
  const UpvoteButton({super.key, required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();
    final uid = context.watch<AuthState>().currentUser?.uid;
    final isUpvoted = baseState.isUpvoted(base.baseId);

    return _CountButton(
      icon: isUpvoted ? Icons.arrow_upward_rounded : Icons.arrow_upward_outlined,
      count: base.upvoteCount,
      active: isUpvoted,
      activeColor: AppColours.gold,
      onTap: uid == null ? null : () => baseState.toggleUpvote(base.baseId, uid),
    );
  }
}

/// Save button wired to [BaseState.toggleSave].
/// Button is inert when the user is not signed in.
class SaveButton extends StatelessWidget {
  const SaveButton({super.key, required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();
    final uid = context.watch<AuthState>().currentUser?.uid;
    final isSaved = baseState.isSaved(base.baseId);

    return _CountButton(
      icon: isSaved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
      count: base.saveCount,
      active: isSaved,
      activeColor: AppColours.accent,
      onTap: uid == null ? null : () => baseState.toggleSave(base.baseId, uid),
    );
  }
}

class _CountButton extends StatelessWidget {
  const _CountButton({
    required this.icon,
    required this.count,
    required this.active,
    required this.activeColor,
    this.onTap,
  });

  final IconData icon;
  final int count;
  final bool active;
  final Color activeColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = active
        ? activeColor
        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 3),
            Text(
              '$count',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
