import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/models/base_type.dart';
import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/router.dart';
import 'package:clash_app/state/auth_state.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/utils/constants.dart';
import 'package:clash_app/widgets/base_card.dart';

/// The main Browse / Home screen.
///
/// - Starts the real-time Firestore stream via [BaseState.startListening].
/// - Loads user interaction state (upvoted/saved sets) via
///   [BaseState.loadUserInteractions].
/// - Renders a filter bar: TH level chips ([kMinTownHall]–[kMaxTownHall]),
///   a collapsible [BaseType] chip row, and a village [SegmentedButton].
/// - Sort via [SortOption] popup menu.
/// - Reads [BaseState.bases] (already filtered + sorted by [BaseState])
///   and renders [BaseCard]s.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showTypeFilters = false;
  VillageType _villageFilter = VillageType.home;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final baseState = context.read<BaseState>();
      final uid = context.read<AuthState>().currentUser?.uid;
      baseState.startListening();
      if (uid != null) baseState.loadUserInteractions(uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          _BrowseAppBar(innerBoxIsScrolled: innerBoxIsScrolled),
          SliverToBoxAdapter(
            child: _VillageSwitch(
              selected: _villageFilter,
              onChanged: (v) => setState(() => _villageFilter = v),
            ),
          ),
          SliverToBoxAdapter(
            child: _ThCarousel(villageFilter: _villageFilter),
          ),
          SliverToBoxAdapter(
            child: _TypeFilterSection(
              visible: _showTypeFilters,
              onToggle: () =>
                  setState(() => _showTypeFilters = !_showTypeFilters),
            ),
          ),
        ],
        body: _BaseList(villageFilter: _villageFilter),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// App bar
// ---------------------------------------------------------------------------

class _BrowseAppBar extends StatelessWidget {
  const _BrowseAppBar({required this.innerBoxIsScrolled});

  final bool innerBoxIsScrolled;

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      title: const Text(
        'ClashBase',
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
      (SortOption.newest,      'Newest',       Icons.schedule_rounded),
      (SortOption.mostUpvoted, 'Most Upvoted', Icons.arrow_upward_rounded),
      (SortOption.mostSaved,   'Most Saved',   Icons.bookmark_rounded),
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

// ---------------------------------------------------------------------------
// Village switch — Home / Builder only
// ---------------------------------------------------------------------------

class _VillageSwitch extends StatelessWidget {
  const _VillageSwitch({
    required this.selected,
    required this.onChanged,
  });

  final VillageType selected;
  final ValueChanged<VillageType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: SegmentedButton<VillageType>(
        style: SegmentedButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        segments: const [
          ButtonSegment(
            value: VillageType.home,
            label: Text('Home Village'),
            icon: Icon(Icons.home_rounded, size: 16),
          ),
          ButtonSegment(
            value: VillageType.builder,
            label: Text('Builder Base'),
            icon: Icon(Icons.construction_rounded, size: 16),
          ),
        ],
        selected: {selected},
        onSelectionChanged: (s) => onChanged(s.first),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// TH image carousel
// ---------------------------------------------------------------------------

/// Horizontal scrolling carousel of TH images.
/// Tapping a TH selects it as the filter; tapping again deselects.
/// The range shown adjusts based on [villageFilter]:
///   Home Village  → TH3–18
///   Builder Base  → TH3–10
class _ThCarousel extends StatefulWidget {
  const _ThCarousel({required this.villageFilter});

  final VillageType villageFilter;

  @override
  State<_ThCarousel> createState() => _ThCarouselState();
}

class _ThCarouselState extends State<_ThCarousel> {
  static const int _builderMax = 10;

  int get _maxLevel =>
      widget.villageFilter == VillageType.builder ? _builderMax : kMaxTownHall;

  @override
  void didUpdateWidget(_ThCarousel old) {
    super.didUpdateWidget(old);
    // If village switched to Builder and a Home-only level was selected, clear.
    if (widget.villageFilter == VillageType.builder) {
      final selected = context.read<BaseState>().selectedTownHall;
      if (selected != null && selected > _builderMax) {
        context.read<BaseState>().setTownHallFilter(null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();
    final selected = baseState.selectedTownHall;

    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        itemCount: _maxLevel - kMinTownHall + 1,
        itemBuilder: (context, i) {
          final level = kMinTownHall + i;
          final isSelected = selected == level;

          return GestureDetector(
            onTap: () => baseState.setTownHallFilter(isSelected ? null : level),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: 64,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: isSelected
                    ? townHallColour(level).withValues(alpha: 0.15)
                    : Colors.transparent,
                border: Border.all(
                  color: isSelected
                      ? townHallColour(level)
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                      widget.villageFilter == VillageType.builder
                        ? 'assets/images/bh/bh$level.png'
                        : 'assets/images/th/th$level.png',
                    width: 48,
                    height: 48,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => _ThFallback(
                      level: level,
                      isSelected: isSelected,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.villageFilter == VillageType.builder
                    ? 'BH$level'
                    : 'TH$level',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? townHallColour(level)
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Shown when the asset image is missing — coloured circle with TH number.
class _ThFallback extends StatelessWidget {
  const _ThFallback({required this.level, required this.isSelected});

  final int level;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final color = townHallColour(level);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: isSelected ? 0.9 : 0.3),
      ),
      alignment: Alignment.center,
      child: Text(
        '$level',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: isSelected ? Colors.white : color,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Type filter (collapsible)
// ---------------------------------------------------------------------------

class _TypeFilterSection extends StatelessWidget {
  const _TypeFilterSection({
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
          child: Row(
            children: [
              TextButton.icon(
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
                ),
              ),
              // Clear type chip
              if (baseState.selectedType != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: ActionChip(
                    label: Text('Clear: ${baseState.selectedType!.label}'),
                    onPressed: () => baseState.setTypeFilter(null),
                    visualDensity: VisualDensity.compact,
                    labelStyle: const TextStyle(fontSize: 11),
                  ),
                ),
            ],
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: _TypeChipRow(),
          crossFadeState:
              visible ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
      ],
    );
  }
}

class _TypeChipRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();

    // Use actual BaseType values: war, cwl, ranked, farming, fun
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        children: BaseType.values
            .map(
              (type) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: FilterChip(
                  label: Text(type.label),
                  // Use actual getter: selectedType
                  selected: baseState.selectedType == type,
                  visualDensity: VisualDensity.compact,
                  labelStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => baseState.setTypeFilter(
                    baseState.selectedType == type ? null : type,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Base list
// ---------------------------------------------------------------------------

/// Renders [BaseState.bases] (already filtered + sorted by [BaseState]),
/// with an additional local village filter passed down from [_HomeScreenState].
class _BaseList extends StatelessWidget {
  const _BaseList({required this.villageFilter});

  final VillageType villageFilter;

  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();

    if (baseState.isLoading) {
      return const _ShimmerList();
    }

    if (baseState.errorMessage != null) {
      return _ErrorState(
        message: baseState.errorMessage!,
        onRetry: () => baseState.startListening(),
      );
    }

    final bases = baseState.bases
        .where((b) => b.villageType == villageFilter)
        .toList();

    if (bases.isEmpty) {
      return const _EmptyState();
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: bases.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final base = bases[i];
        return BaseCard(
          base: base,
          onTap: () => context.push('/base/${base.baseId}'),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Shimmer loading list
// ---------------------------------------------------------------------------

class _ShimmerList extends StatelessWidget {
  const _ShimmerList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: 5,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => const _ShimmerCard(),
    );
  }
}

class _ShimmerCard extends StatelessWidget {
  const _ShimmerCard();

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerHighest;
    final highlight = Theme.of(context).colorScheme.surface;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ShimmerBox(height: 180, color: base, highlight: highlight),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Row(children: [
              _ShimmerBox(height: 22, width: 40, color: base, highlight: highlight),
              const SizedBox(width: 6),
              _ShimmerBox(height: 22, width: 52, color: base, highlight: highlight),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _ShimmerBox(height: 16, width: 200, color: base, highlight: highlight),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: _ShimmerBox(height: 12, width: 140, color: base, highlight: highlight),
          ),
        ],
      ),
    );
  }
}

class _ShimmerBox extends StatefulWidget {
  const _ShimmerBox({
    required this.height,
    required this.color,
    required this.highlight,
    this.width,
  });

  final double height;
  final double? width;
  final Color color;
  final Color highlight;

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Color?> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = ColorTween(begin: widget.color, end: widget.highlight).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, _) => Container(
        height: widget.height,
        width: widget.width ?? double.infinity,
        decoration: BoxDecoration(
          color: _anim.value,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty state
// ---------------------------------------------------------------------------

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 72,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.25),
            ),
            const SizedBox(height: 16),
            Text(
              'No bases found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your filters, or be the first to\n'
              'submit a base for this Town Hall level!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.55),
                  ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.go(AppRoutes.submit),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Submit a Base'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Error state
// ---------------------------------------------------------------------------

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 64,
              color: Theme.of(context).colorScheme.error.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              "Couldn't load bases",
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.55),
                  ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}