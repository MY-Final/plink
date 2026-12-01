import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/transaction_type.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import 'common/m3_segmented_switch.dart';
import 'custom_category_dialog.dart';

/// Bottom sheet for viewing, creating, and deleting custom expense/income categories.
Future<void> showCategoryManagerSheet(
  BuildContext context,
  LedgerController controller,
) {
  final colorScheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<void>(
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
    backgroundColor: colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => _CategoryManagerSheetContent(controller: controller),
  );
}

class _CategoryManagerSheetContent extends StatefulWidget {
  const _CategoryManagerSheetContent({required this.controller});

  final LedgerController controller;

  @override
  State<_CategoryManagerSheetContent> createState() =>
      _CategoryManagerSheetContentState();
}

class _CategoryManagerSheetContentState
    extends State<_CategoryManagerSheetContent> {
  final ValueNotifier<TransactionType> _typeNotifier =
      ValueNotifier<TransactionType>(TransactionType.expense);

  @override
  void dispose() {
    _typeNotifier.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    await showCustomCategorySheet(
      context: context,
      controller: widget.controller,
      initialType: _typeNotifier.value,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 540),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const SizedBox(width: 36, height: 4),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text(
                    '分类管理',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  FilledButton.tonalIcon(
                    onPressed: _addCategory,
                    style: FilledButton.styleFrom(
                      elevation: 0,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: const Text('新建分类'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder<TransactionType>(
                valueListenable: _typeNotifier,
                builder: (context, type, _) {
                  return M3SegmentedSwitch<TransactionType>(
                    segments: const [
                      ButtonSegment<TransactionType>(
                        value: TransactionType.expense,
                        label: Text('支出分类'),
                      ),
                      ButtonSegment<TransactionType>(
                        value: TransactionType.income,
                        label: Text('收入分类'),
                      ),
                    ],
                    selected: type,
                    onChanged: (next) => _typeNotifier.value = next,
                  );
                },
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListenableBuilder(
                  listenable: Listenable.merge(<Listenable>[
                    widget.controller,
                    _typeNotifier,
                  ]),
                  builder: (context, _) {
                    final list = _typeNotifier.value == TransactionType.expense
                        ? widget.controller.expenseCategories
                        : widget.controller.incomeCategories;
                    return ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final category = list[index];
                        return DecoratedBox(
                          decoration:
                              AppTheme.cardDecoration(colorScheme, radius: 16),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: category.containerColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: SizedBox(
                                    width: 38,
                                    height: 38,
                                    child: Icon(
                                      category.icon,
                                      size: 18,
                                      color: category.iconColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    category.name,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (category.isCustom)
                                  IconButton(
                                    onPressed: () async {
                                      HapticFeedback.selectionClick();
                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        barrierColor:
                                            Colors.black.withValues(alpha: 0.45),
                                        builder: (dialogContext) => AlertDialog(
                                          elevation: 0,
                                          title: const Text('删除自定义分类'),
                                          content: Text(
                                            '确定删除「${category.name}」吗？该分类下的历史账单将保留但显示为默认图标。',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(dialogContext)
                                                      .pop(false),
                                              child: const Text('取消'),
                                            ),
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    colorScheme.error,
                                                foregroundColor:
                                                    colorScheme.onError,
                                              ),
                                              onPressed: () =>
                                                  Navigator.of(dialogContext)
                                                      .pop(true),
                                              child: const Text('删除'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirmed == true) {
                                        widget.controller
                                            .deleteCustomCategory(category.id);
                                      }
                                    },
                                    tooltip: '删除自定义分类',
                                    icon: Icon(
                                      LucideIcons.trash2,
                                      size: 18,
                                      color: colorScheme.error,
                                    ),
                                  )
                                else
                                  Text(
                                    '系统默认',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
