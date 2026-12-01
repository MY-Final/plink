import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/ledger_space_model.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common/app_bottom_sheet.dart';

/// Unified bottom sheet for switching between isolated LedgerSpaces,
/// uploading per-space cover images, configuring savings goals, or creating new spaces.
Future<void> showSpaceSwitcherSheet(
  BuildContext context,
  LedgerController controller,
) {
  return showAppBottomSheet<void>(
    context: context,
    title: '账本空间与封面',
    trailing: IconButton(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(LucideIcons.x, size: 20),
    ),
    wrapInScrollView: false,
    maxHeightFactor: 0.82,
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
  final ValueNotifier<String?> _newCoverPath = ValueNotifier<String?>(null);
  final ValueNotifier<Color> _newColor =
      ValueNotifier<Color>(AppSeedTheme.sageGreen.seedColor);

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _budgetController =
      TextEditingController(text: '5000');
  final TextEditingController _goalController = TextEditingController();

  @override
  void dispose() {
    _isCreating.dispose();
    _newType.dispose();
    _newCoverPath.dispose();
    _newColor.dispose();
    _nameController.dispose();
    _budgetController.dispose();
    _goalController.dispose();
    super.dispose();
  }

  Future<String?> _pickCoverImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      return picked?.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _openSpaceAppearanceEditor(LedgerSpace space) async {
    final nameCtrl = TextEditingController(text: space.name);
    final goalCtrl = TextEditingController(
      text: space.savingsGoal != null && space.savingsGoal! > 0
          ? space.savingsGoal!.toStringAsFixed(0)
          : '',
    );
    final colorNotifier = ValueNotifier<Color>(space.color);
    final coverNotifier = ValueNotifier<String?>(space.coverImagePath);

    await showAppBottomSheet<void>(
      context: context,
      title: '空间封面与心愿目标',
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      maxHeightFactor: 0.8,
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: '空间名称',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: goalCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: '心愿攒钱 / 资金池目标（可选）',
                  hintText: '留空则不显示攒钱目标',
                  prefixText: '¥ ',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '专属空间主题色（切换空间自动换肤防误记）',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<Color>(
                valueListenable: colorNotifier,
                builder: (context, selectedColor, _) {
                  return Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: AppSeedTheme.values.map((preset) {
                      final isSelected =
                          preset.seedColor.toARGB32() ==
                              selectedColor.toARGB32();
                      return InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          colorNotifier.value = preset.seedColor;
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: preset.seedColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected
                                  ? preset.seedColor
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: preset.seedColor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const SizedBox(width: 12, height: 12),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  preset.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w500
                                        : FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  );
                },
              ),
              const SizedBox(height: 14),
              Text(
                '空间专属封面图',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<String?>(
                valueListenable: coverNotifier,
                builder: (context, path, _) {
                  final hasCover = path != null &&
                      path.isNotEmpty &&
                      (kIsWeb || File(path).existsSync());
                  return Row(
                    children: [
                      if (hasCover) ...[
                        DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            image: DecorationImage(
                              image: kIsWeb
                                  ? NetworkImage(path) as ImageProvider
                                  : FileImage(File(path)),
                              fit: BoxFit.cover,
                            ),
                          ),
                          child: const SizedBox(width: 64, height: 42),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await _pickCoverImage();
                            if (picked != null) coverNotifier.value = picked;
                          },
                          icon: const Icon(LucideIcons.imagePlus, size: 16),
                          label: Text(hasCover ? '更换封面图' : '从相册上传封面'),
                        ),
                      ),
                      if (hasCover) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: () => coverNotifier.value = null,
                          tooltip: '移除封面',
                          icon: Icon(
                            LucideIcons.trash2,
                            size: 18,
                            color: colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  final goalVal = double.tryParse(goalCtrl.text.trim());
                  widget.controller.updateSpaceAppearance(
                    name: nameCtrl.text,
                    colorValue: colorNotifier.value.toARGB32(),
                    coverImagePath: coverNotifier.value,
                    clearCoverImage: coverNotifier.value == null,
                    savingsGoal: (goalVal != null && goalVal > 0)
                        ? goalVal
                        : null,
                    clearSavingsGoal: goalVal == null || goalVal <= 0,
                  );
                  Navigator.of(sheetContext).pop();
                },
                child: const Text('保存空间装扮'),
              ),
            ],
          ),
        );
      },
    );

    nameCtrl.dispose();
    goalCtrl.dispose();
    colorNotifier.dispose();
    coverNotifier.dispose();
  }

  void _submitNewSpace() {
    HapticFeedback.selectionClick();
    final budget = double.tryParse(_budgetController.text.trim()) ?? 5000;
    final goal = double.tryParse(_goalController.text.trim());
    widget.controller.createSpace(
      name: _nameController.text.trim(),
      type: _newType.value,
      monthlyBudget: budget,
      colorValue: _newColor.value.toARGB32(),
      coverImagePath: _newCoverPath.value,
      savingsGoal: (goal != null && goal > 0) ? goal : null,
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
                const SizedBox(height: 8),
                ValueListenableBuilder<LedgerSpaceType>(
                  valueListenable: _newType,
                  builder: (context, selectedType, _) {
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: LedgerSpaceType.values.map((t) {
                        return ChoiceChip(
                          avatar: Icon(t.icon, size: 15),
                          label: Text(t.label),
                          selected: t == selectedType,
                          onSelected: (_) => _newType.value = t,
                        );
                      }).toList(growable: false),
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: '空间名称',
                    hintText: '例如：恋爱小荷包、云南旅游基金',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _budgetController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: '月度预算',
                          prefixText: '¥ ',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _goalController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: '攒钱目标(可选)',
                          prefixText: '¥ ',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<String?>(
                  valueListenable: _newCoverPath,
                  builder: (context, coverPath, _) {
                    return OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await _pickCoverImage();
                        if (picked != null) _newCoverPath.value = picked;
                      },
                      icon: const Icon(LucideIcons.imagePlus, size: 16),
                      label: Text(coverPath != null ? '已选封面图（点击更换）' : '上传空间封面图（可选）'),
                    );
                  },
                ),
                const SizedBox(height: 14),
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
                      final hasCover = space.coverImagePath != null &&
                          space.coverImagePath!.isNotEmpty &&
                          (kIsWeb || File(space.coverImagePath!).existsSync());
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
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: space.color.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(14),
                                      image: hasCover
                                          ? DecorationImage(
                                              image: kIsWeb
                                                  ? NetworkImage(
                                                          space.coverImagePath!)
                                                      as ImageProvider
                                                  : FileImage(File(
                                                      space.coverImagePath!)),
                                              fit: BoxFit.cover,
                                            )
                                          : null,
                                    ),
                                    child: SizedBox(
                                      width: 46,
                                      height: 46,
                                      child: hasCover
                                          ? null
                                          : Icon(
                                              space.type.icon,
                                              size: 20,
                                              color: space.color,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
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
                                          space.savingsGoal != null
                                              ? '${space.type.label} · 目标 ¥${LedgerFormatters.formatAmount(space.savingsGoal!, includeDecimals: false)}'
                                              : '${space.type.label} · 预算 ¥${LedgerFormatters.formatAmount(space.monthlyBudget, includeDecimals: false)}',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: colorScheme.onSurfaceVariant,
                                          ).merge(AppTheme.tabularStyle),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected &&
                                      widget.controller.activeRole
                                          .canManageAccountsAndBudget)
                                    IconButton(
                                      onPressed: () =>
                                          _openSpaceAppearanceEditor(space),
                                      tooltip: '编辑空间封面与目标',
                                      visualDensity: VisualDensity.compact,
                                      icon: Icon(
                                        LucideIcons.imagePlus,
                                        size: 17,
                                        color: colorScheme.primary,
                                      ),
                                    )
                                  else if (isSelected)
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
