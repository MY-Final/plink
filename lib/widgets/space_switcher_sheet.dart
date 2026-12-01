import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/ledger_space_model.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import 'common/app_bottom_sheet.dart';

/// Unified bottom sheet for switching between isolated LedgerSpaces or creating a new space.
Future<void> showSpaceSwitcherSheet(
  BuildContext context,
  LedgerController controller,
) {
  return showAppBottomSheet<void>(
    context: context,
    title: '切换账本空间',
    trailing: IconButton(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(LucideIcons.x, size: 20),
    ),
    wrapInScrollView: false,
    maxHeightFactor: 0.78,
    builder: (sheetContext) => _SpaceSwitcherContent(
      controller: controller,
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

class _SpaceSwitcherContent extends StatefulWidget {
  const _SpaceSwitcherContent({
    required this.controller,
    required this.onClose,
  });

  final LedgerController controller;
  final VoidCallback onClose;

  @override
  State<_SpaceSwitcherContent> createState() => _SpaceSwitcherContentState();
}

class _SpaceSwitcherContentState extends State<_SpaceSwitcherContent> {
  final ValueNotifier<bool> _isCreating = ValueNotifier<bool>(false);
  final ValueNotifier<LedgerSpaceType> _newType =
      ValueNotifier<LedgerSpaceType>(LedgerSpaceType.personal);
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _budgetController =
      TextEditingController(text: '5000');

  @override
  void dispose() {
    _isCreating.dispose();
    _newType.dispose();
    _nameController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _submitNewSpace() {
    HapticFeedback.selectionClick();
    final budget = double.tryParse(_budgetController.text.trim()) ?? 5000;
    final type = _newType.value;
    const palette = <LedgerSpaceType, int>{
      LedgerSpaceType.personal: 0xFF3E6846,
      LedgerSpaceType.family: 0xFF00639B,
      LedgerSpaceType.company: 0xFF284EA7,
      LedgerSpaceType.groupPool: 0xFF9E421B,
    };
    widget.controller.createSpace(
      name: _nameController.text.trim(),
      type: type,
      monthlyBudget: budget,
      colorValue: palette[type] ?? 0xFF3E6846,
    );
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ValueListenableBuilder<bool>(
      valueListenable: _isCreating,
      builder: (context, creating, _) {
        if (creating) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '选择空间类型',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder<LedgerSpaceType>(
                  valueListenable: _newType,
                  builder: (context, selectedType, _) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: LedgerSpaceType.values.map((t) {
                        final selected = t == selectedType;
                        return ChoiceChip(
                          avatar: Icon(t.icon, size: 16),
                          label: Text(t.label),
                          selected: selected,
                          onSelected: (_) => _newType.value = t,
                        );
                      }).toList(growable: false),
                    );
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: '空间名称',
                    hintText: '例如：个人日常、创业工作室',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _budgetController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: '月度预算',
                    prefixText: '¥ ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _isCreating.value = false,
                        child: const Text('返回列表'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _submitNewSpace,
                        child: const Text('创建并进入'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        return ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final spaces = widget.controller.spaces;
            final activeId = widget.controller.activeSpace.id;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    itemCount: spaces.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final space = spaces[index];
                      final isSelected = space.id == activeId;
                      return Material(
                        color: isSelected
                            ? colorScheme.secondaryContainer
                                .withValues(alpha: 0.55)
                            : colorScheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.controller.switchSpace(space.id);
                            widget.onClose();
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.outlineVariant
                                        .withValues(alpha: 0.45),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: space.color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: Icon(
                                        space.type.icon,
                                        size: 20,
                                        color: space.color,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          space.name,
                                          style: TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w500,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${space.type.label} · 预算 ¥${space.monthlyBudget.toStringAsFixed(0)}',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: colorScheme.onSurfaceVariant,
                                          ).merge(AppTheme.tabularStyle),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(
                                      LucideIcons.check,
                                      size: 18,
                                      color: colorScheme.primary,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () => _isCreating.value = true,
                      icon: const Icon(LucideIcons.plus, size: 17),
                      label: const Text('新建账本空间'),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
