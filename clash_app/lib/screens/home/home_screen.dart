import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/widgets/base_list.dart';
import 'package:clash_app/screens/home/widgets/th_carousel.dart';
import 'package:clash_app/screens/home/widgets/type_filter_section.dart';
import 'package:clash_app/screens/home/widgets/village_switch.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showTypeFilters = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BaseState>().startListening();
    });
  }

  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();
    final villageFilter = baseState.selectedVillage ?? VillageType.home;

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            title: const Text(
              'Clash Base',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5),
            ),
            pinned: true,
            forceElevated: innerBoxIsScrolled,
            actions: [
              _SortMenu(),
              const SizedBox(width: 8),
            ],
          ),
          SliverToBoxAdapter(
            child: VillageSwitch(
              selected: villageFilter,
              onChanged: (v) => baseState.setVillageFilter(v),
            ),
          ),
          SliverToBoxAdapter(
            child: ThCarousel(villageFilter: villageFilter),
          ),
          SliverToBoxAdapter(
            child: TypeFilterSection(
              visible: _showTypeFilters,
              onToggle: () =>
                  setState(() => _showTypeFilters = !_showTypeFilters),
            ),
          ),
        ],
        body: const BaseList(),
      ),
    );
  }
}

class _SortMenu extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();

    return IconButton(
      icon: const Icon(Icons.sort_rounded),
      tooltip: 'Sort',
      onPressed: () => showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (_) => _SortSheet(
          current: baseState.sortBy,
          onSelect: (opt) {
            baseState.setSortOption(opt);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }
}

class _SortSheet extends StatelessWidget {
  const _SortSheet({required this.current, required this.onSelect});

  final SortOption current;
  final ValueChanged<SortOption> onSelect;

  static const _options = [
    (SortOption.newest, 'Newest', Icons.schedule_rounded, 'Latest submissions first'),
    (SortOption.mostUpvoted, 'Most Upvoted', Icons.arrow_upward_rounded, 'Highest community rating'),
    (SortOption.mostSaved, 'Most Saved', Icons.bookmark_rounded, 'Most bookmarked bases'),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20, 12, 20, MediaQuery.of(context).padding.bottom + 20,
      ),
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
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Sort by',
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),
          ..._options.map((o) {
            final isSelected = current == o.$1;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: isSelected
                    ? colorScheme.primary.withValues(alpha: 0.08)
                    : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onSelect(o.$1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colorScheme.primary.withValues(alpha: 0.15)
                                : colorScheme.onSurface.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            o.$3,
                            size: 20,
                            color: isSelected
                                ? colorScheme.primary
                                : colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.$2,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isSelected ? colorScheme.primary : null,
                                ),
                              ),
                              Text(
                                o.$4,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurface.withValues(alpha: 0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Icon(Icons.check_circle_rounded,
                              size: 20, color: colorScheme.primary),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
