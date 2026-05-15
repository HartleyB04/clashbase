import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import 'package:clash_app/models/base.dart';
import 'package:clash_app/widgets/th_badge.dart';

/// Full-width image header with overlaid TH badge and type pill.
class BaseDetailHeader extends StatelessWidget {
  const BaseDetailHeader({super.key, required this.base});

  final Base base;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _buildImage(context),
        Positioned(
          bottom: 12,
          left: 12,
          child: Row(
            children: [
              ThBadge(level: base.townHallLevel, size: BadgeSize.large),
              const SizedBox(width: 8),
              _TypePill(label: base.baseType.label),
              const SizedBox(width: 8),
              _TypePill(label: base.villageType.label),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImage(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: CachedNetworkImage(
        imageUrl: base.imageUrl,
        fit: BoxFit.cover,
        placeholder: (_, _) => Shimmer.fromColors(
          baseColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          highlightColor: Theme.of(context).colorScheme.surface,
          child: Container(color: Colors.white),
        ),
        errorWidget: (_, _, _) => Container(
          color: Theme.of(context).colorScheme.errorContainer,
          child: const Icon(Icons.broken_image_rounded, size: 48),
        ),
      ),
    );
  }
}

class _TypePill extends StatelessWidget {
  const _TypePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}