import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/models/base.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/utils/constants.dart';

/// Row of action buttons: copy link, upvote, save.
class BaseActionBar extends StatelessWidget {
  const BaseActionBar({super.key, required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthState>().currentUser?.uid;
    final baseState = context.watch<BaseState>();
    final isUpvoted = baseState.isUpvoted(base.baseId);
    final isSaved = baseState.isSaved(base.baseId);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.grey.shade200),
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          // Copy link — primary action.
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _copyLink(context),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy Link'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColours.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Upvote button.
          _ActionButton(
            icon: isUpvoted
                ? Icons.arrow_upward_rounded
                : Icons.arrow_upward_outlined,
            label: '${base.upvoteCount}',
            active: isUpvoted,
            activeColor: AppColours.gold,
            onTap: uid == null
                ? null
                : () => baseState.toggleUpvote(base.baseId, uid),
          ),
          const SizedBox(width: 8),
          // Save button.
          _ActionButton(
            icon: isSaved
                ? Icons.bookmark_rounded
                : Icons.bookmark_outline_rounded,
            label: '${base.saveCount}',
            active: isSaved,
            activeColor: AppColours.accent,
            onTap: uid == null
                ? null
                : () => baseState.toggleSave(base.baseId, uid),
          ),
        ],
      ),
    );
  }

  Future<void> _copyLink(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: base.copyLink));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Base link copied to clipboard!'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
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
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? activeColor.withValues(alpha: 0.5)
                : Colors.grey.shade300,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}