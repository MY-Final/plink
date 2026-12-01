import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/category_model.dart';
import '../models/transaction_type.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import 'common/app_bottom_sheet.dart';
import 'common/icon_color_picker.dart';

/// Opens a keyboard-safe AppBottomSheet for creating a custom category
/// with live badge preview, 16 M3 swatches (2x8 grid), and searchable Lucide icons.
Future<CategoryModel?> showCustomCategorySheet({
  required BuildContext context,
  required LedgerController controller,
  required TransactionType initialType,
}) {
  return showModalBottomSheet<CategoryModel>(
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
    builder: (_) => _CustomCategorySheetContent(
      controller: controller,
      initialType: initialType,
    ),
  );
}

class _CustomCategorySheetContent extends StatefulWidget {
  const _CustomCategorySheetContent({
    required this.controller,
    required this.initialType,
  });

  final LedgerController controller;
  final TransactionType initialType;

  @override
  State<_CustomCategorySheetContent> createState() =>
      _CustomCategorySheetContentState();
}

class _CustomCategorySheetContentState
    extends State<_CustomCategorySheetContent> {
  final TextEditingController _nameController = TextEditingController();

  final ValueNotifier<CategoryColorSwatch> _selectedSwatch =
      ValueNotifier<CategoryColorSwatch>(AppTheme.categorySwatches.first);
  final ValueNotifier<String> _selectedIconKey = ValueNotifier<String>('coffee');
  final ValueNotifier<String?> _errorText = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _nameController.dispose();
    _selectedSwatch.dispose();
    _selectedIconKey.dispose();
    _errorText.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _errorText.value = '请输入分类名称';
      return;
    }
    final created = widget.controller.addCustomCategory(
      name: name,
      type: widget.initialType,
      iconKey: _selectedIconKey.value,
      swatch: _selectedSwatch.value,
    );
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AppBottomSheet(
      title: '新建自定义${widget.initialType.label}分类',
      maxHeightFactor: 0.90,
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
        visualDensity: VisualDensity.compact,
      ),
      trailing: FilledButton(
        onPressed: _save,
        style: FilledButton.styleFrom(
          elevation: 0,
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Text(
          '保存分类',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ListenableBuilder(
                  listenable: Listenable.merge(<Listenable>[
                    _selectedSwatch,
                    _selectedIconKey,
                  ]),
                  builder: (context, _) {
                    final swatch = _selectedSwatch.value;
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        color: swatch.containerColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: swatch.iconColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: SizedBox(
                        width: 54,
                        height: 54,
                        child: Icon(
                          LucideIconRegistry.resolve(_selectedIconKey.value),
                          size: 24,
                          color: swatch.iconColor,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: ValueListenableBuilder<String?>(
                    valueListenable: _errorText,
                    builder: (context, errorText, _) {
                      return TextField(
                        controller: _nameController,
                        maxLength: 8,
                        onChanged: (_) {
                          if (_errorText.value != null) {
                            _errorText.value = null;
                          }
                        },
                        decoration: InputDecoration(
                          labelText: '分类名称',
                          hintText: '如：咖啡、宠物、旅行',
                          errorText: errorText,
                          counterText: '',
                          filled: true,
                          fillColor: colorScheme.surfaceContainerLowest,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            IconColorPicker(
              selectedIconKey: _selectedIconKey,
              selectedSwatch: _selectedSwatch,
              gridHeight: 196,
            ),
          ],
        ),
      ),
    );
  }
}
