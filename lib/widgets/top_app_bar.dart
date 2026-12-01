import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/time_dimension.dart';
import '../state/ledger_controller.dart';

/// Streamlined top bar with period capsule navigation (supporting day/week/month/quarter/year)
/// and a global fuzzy search trigger (palette icon removed to keep settings clean).
class LedgerTopBar extends StatelessWidget {
  const LedgerTopBar({
    super.key,
    required this.controller,
    required this.onOpenSearch,
  });

  final LedgerController controller;
  final VoidCallback onOpenSearch;

  Future<void> _showMonthPicker(BuildContext context) async {
    final selected = await showDialog<DateTime>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (context) => _MonthPickerDialog(
        initialMonth: controller.selectedMonth,
      ),
    );
    if (selected != null) {
      controller.setSelectedMonth(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final isMonth = controller.timeDimension == TimeDimension.month;
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        controller.shiftPeriod(-1);
                      },
                      icon: Icon(
                        LucideIcons.chevronLeft,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: '上一周期',
                    ),
                    InkWell(
                      onTap: isMonth ? () => _showMonthPicker(context) : null,
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              controller.activePeriodLabel,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w500,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            if (isMonth) ...[
                              const SizedBox(width: 4),
                              Icon(
                                LucideIcons.chevronDown,
                                size: 15,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        controller.shiftPeriod(1);
                      },
                      icon: Icon(
                        LucideIcons.chevronRight,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      visualDensity: VisualDensity.compact,
                      tooltip: '下一周期',
                    ),
                  ],
                ),
              );
            },
          ),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              if (controller.isCurrentPeriod) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ActionChip(
                  label: const Text('回本期'),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    controller.resetToCurrentPeriod();
                  },
                  backgroundColor: colorScheme.secondaryContainer,
                  side: BorderSide.none,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onSecondaryContainer,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              );
            },
          ),
          const Spacer(),
          IconButton(
            onPressed: onOpenSearch,
            tooltip: '全局搜索账单',
            icon: Icon(
              LucideIcons.search,
              size: 21,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthPickerDialog extends StatefulWidget {
  const _MonthPickerDialog({required this.initialMonth});

  final DateTime initialMonth;

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late final ValueNotifier<int> _yearNotifier;

  @override
  void initState() {
    super.initState();
    _yearNotifier = ValueNotifier<int>(widget.initialMonth.year);
  }

  @override
  void dispose() {
    _yearNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AlertDialog(
      elevation: 0,
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => _yearNotifier.value--,
            icon: const Icon(LucideIcons.chevronLeft, size: 20),
          ),
          ValueListenableBuilder<int>(
            valueListenable: _yearNotifier,
            builder: (context, year, _) {
              return Text(
                '$year年',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
              );
            },
          ),
          IconButton(
            onPressed: () => _yearNotifier.value++,
            icon: const Icon(LucideIcons.chevronRight, size: 20),
          ),
        ],
      ),
      content: SizedBox(
        width: 280,
        child: ValueListenableBuilder<int>(
          valueListenable: _yearNotifier,
          builder: (context, year, _) {
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.0,
              ),
              itemCount: 12,
              itemBuilder: (context, index) {
                final month = index + 1;
                final isSelected = year == widget.initialMonth.year &&
                    month == widget.initialMonth.month;
                return FilledButton.tonal(
                  onPressed: () =>
                      Navigator.of(context).pop(DateTime(year, month)),
                  style: FilledButton.styleFrom(
                    elevation: 0,
                    backgroundColor: isSelected
                        ? colorScheme.primary
                        : colorScheme.surfaceContainerHigh,
                    foregroundColor: isSelected
                        ? colorScheme.onPrimary
                        : colorScheme.onSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  child: Text(
                    '$month月',
                    style: TextStyle(
                      fontWeight:
                          isSelected ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
