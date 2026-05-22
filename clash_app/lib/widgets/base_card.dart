import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'package:clash_app/models/base.dart';
import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/utils/constants.dart';
import 'package:clash_app/widgets/base_action_buttons.dart';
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

    final thColor = townHallColour(base.townHallLevel, isBuilder: base.villageType == VillageType.builder);

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: thColor.withValues(alpha: 0.55), width: 1.5),
      ),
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
                  ThBadge(level: base.townHallLevel, isBuilder: base.villageType == VillageType.builder),
                  const SizedBox(width: 6),
                  _TypePill(baseType: base.baseType),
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
                  UpvoteButton(base: base),
                  const SizedBox(width: 4),
                  SaveButton(base: base),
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

class _AuthorTimestamp extends StatelessWidget {
  const _AuthorTimestamp({required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    final subtleColor =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45);
    return Text(
      '${base.authorName} · ${timeago.format(base.createdAt, allowFromNow: true)}',
      style: Theme.of(context)
          .textTheme
          .labelSmall
          ?.copyWith(color: subtleColor),
      overflow: TextOverflow.ellipsis,
    );
  }
}