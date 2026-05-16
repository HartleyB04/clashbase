import 'package:flutter/material.dart';
import 'package:clash_app/models/village_type.dart';

/// Segmented toggle between Home Village and Builder Base.
class VillageSwitch extends StatelessWidget {
  const VillageSwitch({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final VillageType selected;
  final ValueChanged<VillageType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Center(child: SegmentedButton<VillageType>(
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
        showSelectedIcon: false,
        selected: {selected},
        onSelectionChanged: (s) => onChanged(s.first),
      )),
    );
  }
}