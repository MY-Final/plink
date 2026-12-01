import 'package:flutter/material.dart';

/// Lightweight 120fps Material 3 breathing skeleton placeholder (zero ShaderMask/saveLayer).
class LedgerSkeleton extends StatefulWidget {
  const LedgerSkeleton({
    super.key,
    this.isStats = false,
  });

  final bool isStats;

  @override
  State<LedgerSkeleton> createState() => _LedgerSkeletonState();
}

class _LedgerSkeletonState extends State<LedgerSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final baseColor = colorScheme.surfaceContainerLow;
    final highlightColor = colorScheme.surfaceContainerHighest;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, _) {
        final tone =
            Color.lerp(baseColor, highlightColor, _pulseController.value)!;
        if (widget.isStats) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
            children: [
              _SkeletonBlock(height: 380, radius: 24, color: tone),
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
          children: [
            _SkeletonBlock(height: 210, radius: 28, color: tone),
            const SizedBox(height: 16),
            Row(
              children: [
                _SkeletonBlock(width: 72, height: 36, radius: 14, color: tone),
                const SizedBox(width: 8),
                _SkeletonBlock(width: 72, height: 36, radius: 14, color: tone),
                const SizedBox(width: 8),
                _SkeletonBlock(width: 72, height: 36, radius: 14, color: tone),
              ],
            ),
            const SizedBox(height: 18),
            _SkeletonBlock(height: 170, radius: 24, color: tone),
            const SizedBox(height: 12),
            _SkeletonBlock(height: 120, radius: 24, color: tone),
          ],
        );
      },
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    this.width = double.infinity,
    required this.height,
    required this.radius,
    required this.color,
  });

  final double width;
  final double height;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: SizedBox(width: width, height: height),
    );
  }
}
