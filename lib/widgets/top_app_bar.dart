import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/time_dimension.dart';
import '../state/ledger_controller.dart';
import 'common/app_bottom_sheet.dart';
import 'space_switcher_sheet.dart';

/// Streamlined top bar with LedgerSpace switcher capsule, current role badge,
/// period capsule navigation, global search, and Material You theme palette trigger.
class LedgerTopBar extends StatelessWidget {
  const LedgerTopBar({
    super.key,
    required this.controller,
    required this.onOpenSearch,
    this.onOpenPalette,
  });

  final LedgerController controller;
  final VoidCallback onOpenSearch;
  final VoidCallback? onOpenPalette;

  Future<void> _showMonthPicker(BuildContext context) async {
    int year = controller.selectedMonth.year;
    final currentMonth = controller.selectedMonth.month;
    final selected = await showAppBottomSheet<DateTime>(
      context: context,
      title: '选择月份',
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        final yearNotifier = ValueNotifier<int>(year);
        return ValueListenableBuilder<int>(
          valueListenable: yearNotifier,
          builder: (context, selectedYear, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () => yearNotifier.value = selectedYear - 1,
                        icon: const Icon(LucideIcons.chevronLeft, size: 18),
                      ),
                      Text(
                        '$selectedYear年',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      IconButton(
                        onPressed: () => yearNotifier.value = selectedYear + 1,
                        icon: const Icon(LucideIcons.chevronRight, size: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.9,
                    ),
                    itemCount: 12,
                    itemBuilder: (context, index) {
                      final month = index + 1;
                      final isSelected = selectedYear ==
                              controller.selectedMonth.year &&
                          month == currentMonth;
                      return Material(
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(sheetContext)
                                .pop(DateTime(selectedYear, month, 1));
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Center(
                            child: Text(
                              '$month月',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: isSelected
                                    ? colorScheme.onPrimary
                                    : colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (selected != null) {
      controller.setSelectedMonth(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 6),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final space = controller.activeSpace;
          final role = controller.activeRole;
          final member = controller.activeMember;
          final isMonth = controller.timeDimension == TimeDimension.month;

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Material(
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(22),
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          showSpaceSwitcherSheet(context, controller);
                        },
                        borderRadius: BorderRadius.circular(22),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 7, 10, 7),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  space.type.icon,
                                  size: 15,
                                  color: space.color,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    space.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: member.avatarColor
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    child: Text(
                                      '${member.nickname}·${role.name}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: member.avatarColor,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  LucideIcons.chevronDown,
                                  size: 14,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: onOpenSearch,
                    tooltip: '全局搜索账单',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      LucideIcons.search,
                      size: 20,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (onOpenPalette != null)
                    IconButton(
                      onPressed: onOpenPalette,
                      tooltip: '个性装扮与主题色',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        LucideIcons.palette,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(alpha: 0.35),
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
                            size: 15,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          visualDensity: VisualDensity.compact,
                          tooltip: '上一周期',
                        ),
                        InkWell(
                          onTap:
                              isMonth ? () => _showMonthPicker(context) : null,
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 5,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  controller.activePeriodLabel,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                if (isMonth) ...[
                                  const SizedBox(width: 3),
                                  Icon(
                                    LucideIcons.chevronDown,
                                    size: 13,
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
                            size: 15,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          visualDensity: VisualDensity.compact,
                          tooltip: '下一周期',
                        ),
                      ],
                    ),
                  ),
                  if (!controller.isCurrentPeriod) ...[
                    const SizedBox(width: 8),
                    ActionChip(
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
                  ],
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
