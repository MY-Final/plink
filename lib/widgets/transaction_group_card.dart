import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common/app_bottom_sheet.dart';
import 'common/transaction_tile.dart';

/// Daily grouped card wrapped in RepaintBoundary reusing TransactionTile for each entry.
class TransactionGroupCard extends StatelessWidget {
  const TransactionGroupCard({
    super.key,
    required this.group,
    required this.controller,
    required this.onEditTransaction,
    required this.onDeleteTransaction,
    this.onRepeatTransaction,
  });

  final TransactionGroup group;
  final LedgerController controller;
  final ValueChanged<TransactionModel> onEditTransaction;
  final ValueChanged<TransactionModel> onDeleteTransaction;
  final ValueChanged<TransactionModel>? onRepeatTransaction;

  Future<void> _showTransactionActions(
    BuildContext context,
    TransactionModel transaction,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;
    final category = controller.categoryById(transaction.categoryId);
    final account = controller.accountById(transaction.accountId);
    final toAccount = transaction.toAccountId != null
        ? controller.accountById(transaction.toAccountId!)
        : null;
    final isIncome = transaction.type == TransactionType.income;
    final isTransfer = transaction.type == TransactionType.transfer;
    final sign = isTransfer ? '' : (isIncome ? '+' : '-');
    final subtitle = isTransfer && toAccount != null
        ? '${account.name} → ${toAccount.name} · ${LedgerFormatters.formatTime(transaction.dateTime)}'
        : '${category.name} · ${account.name} · ${LedgerFormatters.formatTime(transaction.dateTime)}';

    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: category.containerColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        category.icon,
                        size: 22,
                        color: category.iconColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.title,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    controller.privacyMode
                        ? '****'
                        : '$sign¥${LedgerFormatters.formatAmount(transaction.amount)}',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w500,
                      color: isIncome
                          ? const Color(0xFF146C2E)
                          : isTransfer
                              ? colorScheme.tertiary
                              : colorScheme.onSurface,
                    ).merge(AppTheme.tabularStyle),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: transaction.creatorAvatarColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Text(
                        '记录人：${transaction.creatorBadgeLabel}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (controller.canEditTransaction(transaction))
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          onEditTransaction(transaction);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: colorScheme.secondaryContainer,
                          foregroundColor: colorScheme.onSecondaryContainer,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(LucideIcons.pencil, size: 17),
                        label: const Text(
                          '编辑账单',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          onDeleteTransaction(transaction);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: colorScheme.errorContainer,
                          foregroundColor: colorScheme.onErrorContainer,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(LucideIcons.trash2, size: 17),
                        label: const Text(
                          '删除这笔账单',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ],
                )
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.shieldCheck,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            controller.activeRole.isElderFriendlyMode
                                ? '长辈关怀只读模式：防误触已隐藏编辑与删除'
                                : '当前角色「${controller.activeRole.name}」无权修改或删除该笔流水',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateLabel = group.label;
    final netPrefix = group.netAmount > 0 ? '+' : '';
    final netText = controller.privacyMode
        ? '¥****'
        : '$netPrefix${LedgerFormatters.formatCurrency(group.netAmount)}';

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: AppTheme.cardDecoration(colorScheme, radius: 24),
        child: Column(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow.withValues(alpha: 0.72),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(23),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Text(
                      dateLabel,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      netText,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: group.netAmount > 0
                            ? const Color(0xFF146C2E)
                            : colorScheme.onSurfaceVariant,
                      ).merge(AppTheme.tabularStyle),
                    ),
                  ],
                ),
              ),
            ),
            for (int i = 0; i < group.transactions.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(
                    height: 1,
                    thickness: 0.6,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                  ),
                ),
              TransactionTile(
                transaction: group.transactions[i],
                controller: controller,
                onTap: () =>
                    _showTransactionActions(context, group.transactions[i]),
                onDelete: () => onDeleteTransaction(group.transactions[i]),
                onRepeat: onRepeatTransaction != null
                    ? () => onRepeatTransaction!(group.transactions[i])
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
