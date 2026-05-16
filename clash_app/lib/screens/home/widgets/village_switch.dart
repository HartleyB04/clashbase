import 'package:flutter/material.dart';
import 'package:clash_app/models/village_type.dart';

/// Animated segmented toggle between Home Village and Builder Base.
/// Visually matches Flutter's SegmentedButton but with a liquid sliding
/// pill animation — the leading edge moves first and the trailing edge follows.
class VillageSwitch extends StatefulWidget {
  const VillageSwitch({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final VillageType selected;
  final ValueChanged<VillageType> onChanged;

  @override
  State<VillageSwitch> createState() => _VillageSwitchState();
}

class _VillageSwitchState extends State<VillageSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _rightFraction;
  late final Animation<double> _leftFraction;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
      value: widget.selected == VillageType.builder ? 1.0 : 0.0,
    );
    _rightFraction = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.5, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 55,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 45),
    ]).animate(_controller);

    _leftFraction = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 45),
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 0.5)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 55,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(VillageSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != oldWidget.selected) {
      widget.selected == VillageType.builder
          ? _controller.forward()
          : _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final totalWidth = constraints.maxWidth;

              return GestureDetector(
                onTap: () => widget.onChanged(
                  widget.selected == VillageType.home
                      ? VillageType.builder
                      : VillageType.home,
                ),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final pillLeft = _leftFraction.value * totalWidth;
                    final pillRight = _rightFraction.value * totalWidth;

                    return Container(
                      height: 40,
                      decoration: BoxDecoration(
                        border: Border.all(color: colorScheme.outline),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(19),
                        child: Stack(
                          children: [
                            // Sliding pill — clipped by parent so no border radius needed
                            Positioned(
                              left: pillLeft,
                              top: 0,
                              bottom: 0,
                              width: pillRight - pillLeft,
                              child: ColoredBox(
                                color: colorScheme.secondaryContainer,
                              ),
                            ),
                            // Segment labels sit on top
                            SizedBox.expand(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  _Segment(
                                    label: 'Home Village',
                                    icon: Icons.home_rounded,
                                    selected: widget.selected == VillageType.home,
                                  ),
                                  _Segment(
                                    label: 'Builder Base',
                                    icon: Icons.construction_rounded,
                                    selected:
                                        widget.selected == VillageType.builder,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.icon,
    required this.selected,
  });

  final String label;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = selected
        ? colorScheme.onSecondaryContainer
        : colorScheme.onSurface.withValues(alpha: 0.7);

    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
