import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Shows a one-handed Material 3 bottom sheet hosting a localized Chinese CupertinoDatePicker wheel.
Future<DateTime?> showWheelDatePickerSheet({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime maxDate,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  final normalizedMax = DateTime(maxDate.year, maxDate.month, maxDate.day);
  final normalizedInitial =
      DateTime(initialDate.year, initialDate.month, initialDate.day);
  final clampedInitial = normalizedInitial.isAfter(normalizedMax)
      ? normalizedMax
      : normalizedInitial;

  return showModalBottomSheet<DateTime>(
    context: context,
    elevation: 0,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 230),
      reverseDuration: Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    ),
    backgroundColor: colorScheme.surfaceContainerHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => _WheelDatePickerContent(
      initialDate: clampedInitial,
      maxDate: normalizedMax,
    ),
  );
}

class _WheelDatePickerContent extends StatefulWidget {
  const _WheelDatePickerContent({
    required this.initialDate,
    required this.maxDate,
  });

  final DateTime initialDate;
  final DateTime maxDate;

  @override
  State<_WheelDatePickerContent> createState() =>
      _WheelDatePickerContentState();
}

class _WheelDatePickerContentState extends State<_WheelDatePickerContent> {
  late final ValueNotifier<DateTime> _pendingDate;

  @override
  void initState() {
    super.initState();
    _pendingDate = ValueNotifier<DateTime>(widget.initialDate);
  }

  @override
  void dispose() {
    _pendingDate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: 300,
        child: Column(
          children: [
            const SizedBox(height: 10),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const SizedBox(width: 36, height: 4),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      '取消',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: ValueListenableBuilder<DateTime>(
                        valueListenable: _pendingDate,
                        builder: (context, date, _) {
                          return Text(
                            LedgerFormatters.formatFullDateWithWeekday(date),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurface,
                            ).merge(AppTheme.tabularStyle),
                          );
                        },
                      ),
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).pop(_pendingDate.value);
                    },
                    style: FilledButton.styleFrom(
                      elevation: 0,
                      visualDensity: VisualDensity.compact,
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      '确定',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              thickness: 0.6,
              color: colorScheme.outlineVariant.withValues(alpha: 0.35),
            ),
            Expanded(
              child: Localizations.override(
                context: context,
                locale: const Locale('zh', 'CN'),
                child: CupertinoTheme(
                  data: CupertinoThemeData(
                    brightness: brightness,
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w400,
                        color: colorScheme.onSurface,
                      ).merge(AppTheme.tabularStyle),
                    ),
                  ),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: widget.initialDate,
                    minimumDate: DateTime(2020, 1, 1),
                    maximumDate: widget.maxDate,
                    onDateTimeChanged: (nextDate) {
                      HapticFeedback.selectionClick();
                      _pendingDate.value = nextDate;
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
