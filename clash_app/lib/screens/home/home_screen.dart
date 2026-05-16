import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/widgets/base_list.dart';
import 'package:clash_app/screens/home/widgets/th_carousel.dart';
import 'package:clash_app/screens/home/widgets/type_filter_section.dart';
import 'package:clash_app/screens/home/widgets/village_switch.dart';

/// The main Browse / Home screen.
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
          _BrowseAppBar(innerBoxIsScrolled: innerBoxIsScrolled),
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

// ---------------------------------------------------------------------------
// App bar + sort menu — small enough to stay in this file
// ---------------------------------------------------------------------------

class _BrowseAppBar extends StatelessWidget {
  const _BrowseAppBar({required this.innerBoxIsScrolled});

  final bool innerBoxIsScrolled;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      title: const Text(
        'Clash Base',
        style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      ),
      floating: true,
      snap: true,
      forceElevated: innerBoxIsScrolled,
      actions: [
        _SortMenu(),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _SortMenu extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();

    final options = [
      (SortOption.newest, 'Newest', Icons.schedule_rounded),
      (SortOption.mostUpvoted, 'Most Upvoted', Icons.arrow_upward_rounded),
      (SortOption.mostSaved, 'Most Saved', Icons.bookmark_rounded),
    ];

    return PopupMenuButton<SortOption>(
      initialValue: baseState.sortBy,
      onSelected: baseState.setSortOption,
      icon: const Icon(Icons.sort_rounded),
      tooltip: 'Sort',
      itemBuilder: (_) => options
          .map(
            (o) => PopupMenuItem(
              value: o.$1,
              child: Row(
                children: [
                  Icon(o.$3, size: 18),
                  const SizedBox(width: 8),
                  Text(o.$2),
                  if (baseState.sortBy == o.$1) ...[
                    const Spacer(),
                    Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}