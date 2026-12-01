import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Unified Material 3 modal bottom sheet shell with 28dp rounded top corners,
/// drag handle, optional title bar, and automatic keyboard/safe-area inset handling.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  String? title,
  Widget? leading,
  Widget? trailing,
  Color? backgroundColor,
  bool wrapInScrollView = true,
  double? maxHeightFactor,
  required WidgetBuilder builder,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    elevation: 0,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 230),
      reverseDuration: Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    ),
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return AppBottomSheet(
        title: title,
        leading: leading,
        trailing: trailing,
        backgroundColor: backgroundColor ?? colorScheme.surface,
        wrapInScrollView: wrapInScrollView,
        maxHeightFactor: maxHeightFactor,
        child: builder(sheetContext),
      );
    },
  );
}

class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    this.title,
    this.leading,
    this.trailing,
    this.backgroundColor,
    this.wrapInScrollView = true,
    this.maxHeightFactor,
    required this.child,
  });

  final String? title;
  final Widget? leading;
  final Widget? trailing;
  final Color? backgroundColor;
  final bool wrapInScrollView;
  final double? maxHeightFactor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final maxH = maxHeightFactor != null
        ? MediaQuery.sizeOf(context).height * maxHeightFactor!
        : null;

    final hasHeader = title != null || leading != null || trailing != null;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsetsBottom),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: maxH ?? double.infinity,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: backgroundColor ?? colorScheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const SizedBox(width: 36, height: 4),
                ),
                if (hasHeader)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 12, 6),
                    child: Row(
                      children: [
                        ?leading,
                        if (title != null)
                          Expanded(
                            child: Text(
                              title!,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        ?trailing,
                      ],
                    ),
                  ),
                if (wrapInScrollView)
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(
                        bottom: math.max(16.0, safeBottom),
                      ),
                      child: child,
                    ),
                  )
                else
                  Flexible(
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: math.max(12.0, safeBottom),
                      ),
                      child: child,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
