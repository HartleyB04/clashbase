import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/state/base_state.dart';

/// Collapsible row of base type filter chips (multi-select).
class TypeFilterSection extends StatelessWidget {
  const TypeFilterSection({
    super.key,
    required this.visible,
    required this.onToggle,
  });

  final bool visible;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextButton.icon(
            onPressed: onToggle,
            icon: Icon(
              visible
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 18,
            ),
            label: Text(
              visible ? 'Hide types' : 'Filter by type',
              style: const TextStyle(fontSize: 13),
            ),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              overlayColor: Colors.transparent,
            ),
          ),
        ),
        if (visible)
          SizedBox(
            height: 44,
            child: Theme(
              data: Theme.of(context).copyWith(splashFactory: NoSplash.splashFactory),
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                children: BaseType.values
                    .map(
                      (type) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(type.label),
                          selected: baseState.selectedTypes.contains(type),
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          labelStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => baseState.toggleTypeFilter(type),
                          side: BorderSide(
                            color: baseState.selectedTypes.contains(type)
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outline,
                            width: 1,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
      ],
    );
  }
}
