import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/utils/constants.dart';
import 'package:clash_app/widgets/th_badge.dart';

/// A card representing a single [Base] layout.
///
/// Displays the base image, title, TH badge, type pill, village tag,
/// upvote / save counts, author name, and relative timestamp.
///
/// Upvote and save are wired to [BaseState] with the optimistic-update
/// pattern already implemented there. Pass [onTap] to navigate to the
/// detail screen.
///
/// Set [compact] to true for shorter images in profile / saved lists.
class BaseCard extends StatelessWidget {
  const BaseCard({
    super.key,
    required this.base,
    this.onTap,
    this.compact = false,
  });

  final Base base;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BaseImage(imageUrl: base.imageUrl, compact: compact),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Row(
                children: [
                  ThBadge(level: base.townHallLevel),
                  const SizedBox(width: 6),
                  _TypePill(baseType: base.baseType),
                  const SizedBox(width: 6),
                  _VillageTag(villageType: base.villageType),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                base.title,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (base.description != null && base.description!.isNotEmpty)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: Text(
                  base.description!,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
              child: Row(
                children: [
                  _UpvoteButton(base: base),
                  const SizedBox(width: 4),
                  _SaveButton(base: base),
                  const Spacer(),
                  _AuthorTimestamp(base: base),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Private sub-widgets
// ---------------------------------------------------------------------------

class _BaseImage extends StatelessWidget {
  const _BaseImage({required this.imageUrl, required this.compact});

  final String imageUrl;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final height = compact ? 130.0 : 180.0;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        placeholder: (_, _) => Shimmer.fromColors(
          baseColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          highlightColor:
              Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          child: Container(color: Colors.white),
        ),
        errorWidget: (_, _, _) => Container(
          color: Theme.of(context).colorScheme.errorContainer,
          child: const Icon(Icons.broken_image_rounded, size: 40),
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({required this.baseType});

  final BaseType baseType;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        baseType.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _VillageTag extends StatelessWidget {
  const _VillageTag({required this.villageType});

  final VillageType villageType;

  @override
  Widget build(BuildContext context) {
    final isBuilder = villageType == VillageType.builder;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isBuilder
            ? Colors.amber.shade100
            : Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isBuilder ? 'Builder' : 'Home',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isBuilder
                  ? Colors.amber.shade900
                  : Theme.of(context).colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

/// Upvote button wired to [BaseState.toggleUpvote].
///
/// Reads uid from [AuthState.currentUser] — button is inert when logged out.
class _UpvoteButton extends StatelessWidget {
  const _UpvoteButton({required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();
    final uid = context.watch<AuthState>().currentUser?.uid;
    final isUpvoted = baseState.isUpvoted(base.baseId);

    return _CountButton(
      icon: isUpvoted
          ? Icons.arrow_upward_rounded
          : Icons.arrow_upward_outlined,
      count: base.upvoteCount,
      active: isUpvoted,
      activeColor: AppColours.gold, // reuse gold from existing palette
      onTap: uid == null
          ? null
          // BaseState.toggleUpvote(baseId, userId) — matches actual signature
          : () => baseState.toggleUpvote(base.baseId, uid),
    );
  }
}

/// Save button wired to [BaseState.toggleSave].
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();
    final uid = context.watch<AuthState>().currentUser?.uid;
    final isSaved = baseState.isSaved(base.baseId);

    return _CountButton(
      icon: isSaved
          ? Icons.bookmark_rounded
          : Icons.bookmark_outline_rounded,
      count: base.saveCount,
      active: isSaved,
      activeColor: AppColours.accent, // reuse accent blue from existing palette
      onTap: uid == null
          ? null
          : () => baseState.toggleSave(base.baseId, uid),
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

class _AuthorTimestamp extends StatelessWidget {
  const _AuthorTimestamp({required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    final subtleColor =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45);
    return Text(
      '${base.authorName} · ${timeago.format(base.createdAt)}',
      style: Theme.of(context)
          .textTheme
          .labelSmall
          ?.copyWith(color: subtleColor),
      overflow: TextOverflow.ellipsis,
    );
  }
}