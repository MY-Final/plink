import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../state/ledger_controller.dart';

/// Horizontal scrollable category filter chips synced with custom expense categories.
class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.controller,
  });

  final LedgerController controller;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final expenseCategories = controller.expenseCategories;
    final selectedId = controller.selectedCategoryId;

    return RepaintBoundary(
      child: SizedBox(
        height: 44,
        child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: expenseCategories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            final isSelected = selectedId == null;
            return FilterChip(
              selected: isSelected,
              showCheckmark: true,
              checkmarkColor: colorScheme.onSecondaryContainer,
              avatar: isSelected
                  ? null
                  : Icon(
                      LucideIcons.layoutGrid,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
              label: const Text('全部'),
              onSelected: (_) => controller.setSelectedCategory(null),
              selectedColor: colorScheme.secondaryContainer,
              backgroundColor: colorScheme.surfaceContainerLowest,
              side: BorderSide(
                color: isSelected
                    ? Colors.transparent
                    : colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              labelStyle: TextStyle(
                fontSize: 13.5,
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                color: isSelected
                    ? colorScheme.onSecondaryContainer
                    : colorScheme.onSurface,
              ),
            );
          }

          final category = expenseCategories[index - 1];
          final isSelected = selectedId == category.id;
          return FilterChip(
            selected: isSelected,
            showCheckmark: true,
            checkmarkColor: colorScheme.onSecondaryContainer,
            avatar: isSelected
                ? null
                : Icon(
                    category.icon,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
            label: Text(category.name),
            onSelected: (_) => controller.setSelectedCategory(category.id),
            selectedColor: colorScheme.secondaryContainer,
            backgroundColor: colorScheme.surfaceContainerLowest,
            side: BorderSide(
              color: isSelected
                  ? Colors.transparent
                  : colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            labelStyle: TextStyle(
              fontSize: 13.5,
              fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
              color: isSelected
                  ? colorScheme.onSecondaryContainer
                  : colorScheme.onSurface,
            ),
          );
        },
      ),
      ),
    );
  }
}
