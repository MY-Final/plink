import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/category_model.dart';
import '../../theme/app_theme.dart';

/// Unified Morandi/Material You color swatch + Lucide icon grid picker.
/// Isolated with ValueNotifiers so searching and tapping icons never rebuilds parent forms.
class IconColorPicker extends StatefulWidget {
  const IconColorPicker({
    super.key,
    required this.selectedIconKey,
    required this.selectedSwatch,
    this.iconOptions = LucideIconRegistry.pickerOptions,
    this.showSearch = true,
    this.gridHeight = 168,
    this.crossAxisCount = 5,
  });

  final ValueNotifier<String> selectedIconKey;
  final ValueNotifier<CategoryColorSwatch> selectedSwatch;
  final List<LucideIconOption> iconOptions;
  final bool showSearch;
  final double gridHeight;
  final int crossAxisCount;

  @override
  State<IconColorPicker> createState() => _IconColorPickerState();
}

class _IconColorPickerState extends State<IconColorPicker> {
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _query = ValueNotifier<String>('');

  @override
  void dispose() {
    _searchController.dispose();
    _query.dispose();
    super.dispose();
  }

  List<LucideIconOption> _filterOptions(String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return widget.iconOptions;
    return widget.iconOptions
        .where((option) =>
            option.label.toLowerCase().contains(trimmed) ||
            option.key.toLowerCase().contains(trimmed) ||
            option.keywords.toLowerCase().contains(trimmed))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '色彩容器',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 8,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: AppTheme.categorySwatches.length,
          itemBuilder: (context, index) {
            final swatch = AppTheme.categorySwatches[index];
            return ValueListenableBuilder<CategoryColorSwatch>(
              valueListenable: widget.selectedSwatch,
              builder: (context, activeSwatch, _) {
                final isSelected = swatch == activeSwatch;
                return Tooltip(
                  message: swatch.name,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.selectedSwatch.value = swatch;
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: swatch.containerColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? swatch.iconColor
                              : colorScheme.outlineVariant
                                  .withValues(alpha: 0.4),
                          width: isSelected ? 2.2 : 1,
                        ),
                      ),
                      child: Center(
                        child: isSelected
                            ? Icon(
                                LucideIcons.check,
                                size: 15,
                                color: swatch.iconColor,
                              )
                            : DecoratedBox(
                                decoration: BoxDecoration(
                                  color: swatch.iconColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const SizedBox(width: 11, height: 11),
                              ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: 14),
        Text(
          'Lucide 图标库',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        if (widget.showSearch) ...[
          const SizedBox(height: 8),
          ValueListenableBuilder<String>(
            valueListenable: _query,
            builder: (context, query, _) {
              return TextField(
                controller: _searchController,
                onChanged: (val) => _query.value = val,
                decoration: InputDecoration(
                  hintText: '搜索图标关键词（如：咖啡、猫、飞机）',
                  prefixIcon: const Icon(LucideIcons.search, size: 17),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            _query.value = '';
                          },
                          icon: const Icon(LucideIcons.x, size: 16),
                        )
                      : null,
                  isDense: true,
                  filled: true,
                  fillColor: colorScheme.surfaceContainerLowest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 10),
        SizedBox(
          height: widget.gridHeight,
          child: ValueListenableBuilder<String>(
            valueListenable: _query,
            builder: (context, query, _) {
              final filteredIcons = _filterOptions(query);
              if (filteredIcons.isEmpty) {
                return Center(
                  child: Text(
                    '没有匹配的图标',
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                );
              }
              return GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: widget.crossAxisCount,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: filteredIcons.length,
                itemBuilder: (context, index) {
                  final option = filteredIcons[index];
                  return ListenableBuilder(
                    listenable: Listenable.merge(<Listenable>[
                      widget.selectedIconKey,
                      widget.selectedSwatch,
                    ]),
                    builder: (context, _) {
                      final isSelected =
                          option.key == widget.selectedIconKey.value;
                      final swatch = widget.selectedSwatch.value;
                      return Tooltip(
                        message: option.label,
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.selectedIconKey.value = option.key;
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? swatch.containerColor
                                  : colorScheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? swatch.iconColor
                                    : colorScheme.outlineVariant
                                        .withValues(alpha: 0.4),
                                width: isSelected ? 1.8 : 1,
                              ),
                            ),
                            child: Icon(
                              LucideIconRegistry.resolve(option.key),
                              size: 20,
                              color: isSelected
                                  ? swatch.iconColor
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
