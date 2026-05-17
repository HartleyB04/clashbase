import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:clash_app/models/village_type.dart';
import 'package:clash_app/state/base_state.dart';
import 'package:clash_app/utils/constants.dart';

/// Horizontal scrolling carousel of TH/BH level selectors.
/// Starts from the highest level and scrolls down to TH1/BH1.
/// Tapping a level sets it as the active filter; tapping again deselects.
class ThCarousel extends StatefulWidget {
  const ThCarousel({super.key, required this.villageFilter});

  final VillageType villageFilter;

  @override
  State<ThCarousel> createState() => _ThCarouselState();
}

class _ThCarouselState extends State<ThCarousel> {
  static const int _builderMax = 10;
  late final ScrollController _scrollController;

  int get _maxLevel =>
      widget.villageFilter == VillageType.builder ? _builderMax : kMaxTownHall;

  /// Total items shown — rendered highest to lowest.
  int get _itemCount => _maxLevel - kMinTownHall + 1;

  /// Converts list index to TH level (index 0 = highest level).
  int _levelForIndex(int i) => _maxLevel - i;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final baseState = context.read<BaseState>();
      final offset = baseState.getCarouselScrollOffset(widget.villageFilter);
      if (offset > 0 && _scrollController.hasClients) {
        _scrollController.jumpTo(offset);
      }
      _scrollController.addListener(() {
        baseState.saveCarouselScrollOffset(widget.villageFilter, _scrollController.offset);
      });
    });
  }

  @override
  void didUpdateWidget(ThCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.villageFilter != oldWidget.villageFilter) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollController.hasClients) return;
        final offset = context
            .read<BaseState>()
            .getCarouselScrollOffset(widget.villageFilter);
        _scrollController.jumpTo(
          offset.clamp(0.0, _scrollController.position.maxScrollExtent),
        );
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseState = context.watch<BaseState>();
    final selected = baseState.selectedTownHall;

    return SizedBox(
      height: 90,
      child: ListView.builder(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        itemCount: _itemCount,
        itemBuilder: (context, i) {
          final level = _levelForIndex(i);
          final isSelected = selected == level;
          final isBuilder = widget.villageFilter == VillageType.builder;
          final thColor = townHallColour(level, isBuilder: isBuilder);

          return GestureDetector(
            key: ValueKey('${widget.villageFilter}-$level'),
            onTap: () =>
                baseState.setTownHallFilter(isSelected ? null : level),
            child: AnimatedScale(
              scale: isSelected ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: 64,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: isSelected
                    ? thColor.withValues(alpha: 0.15)
                    : Colors.transparent,
                border: Border.all(
                  color: isSelected ? thColor : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    isBuilder
                        ? 'assets/images/bh/bh$level.png'
                        : 'assets/images/th/th$level.png',
                    width: 48,
                    height: 48,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => _ThFallback(
                      level: level,
                      isSelected: isSelected,
                      isBuilder: isBuilder,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isBuilder ? 'BH$level' : 'TH$level',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? thColor
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
          );
        },
      ),
    );
  }
}

/// Fallback coloured circle shown when the TH asset image is missing.
class _ThFallback extends StatelessWidget {
  const _ThFallback({required this.level, required this.isSelected, required this.isBuilder});

  final int level;
  final bool isSelected;
  final bool isBuilder;

  @override
  Widget build(BuildContext context) {
    final color = townHallColour(level, isBuilder: isBuilder);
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
