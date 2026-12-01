import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Unified Material 3 SegmentedButton capsule shared across Quick Add, Stats, Category Manager, and Theme Picker.
class M3SegmentedSwitch<T> extends StatelessWidget {
  const M3SegmentedSwitch({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<ButtonSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<T>(
      segments: segments,
      selected: <T>{selected},
      onSelectionChanged: (next) {
        HapticFeedback.selectionClick();
        onChanged(next.first);
      },
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
