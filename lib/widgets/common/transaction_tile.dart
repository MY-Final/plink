import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/transaction_model.dart';
import '../../models/transaction_type.dart';
import '../../state/ledger_controller.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';

/// Unified single transaction row shared across Home Bills, Search results, and Stats drill-down sheets.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.controller,
    required this.onTap,
    this.onDelete,
    this.onRepeat,
    this.showFullDate = false,
  });

  final TransactionModel transaction;
  final LedgerController controller;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onRepeat;
  final bool showFullDate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final category = controller.categoryById(transaction.categoryId);
    final account = controller.accountById(transaction.accountId);
    final toAccount = transaction.toAccountId != null
        ? controller.accountById(transaction.toAccountId!)
        : null;
    final isIncome = transaction.type == TransactionType.income;
    final isTransfer = transaction.type == TransactionType.transfer;
    final sign = isTransfer ? '' : (isIncome ? '+' : '-');
    final amountText = controller.privacyMode
        ? '****'
        : '$sign${LedgerFormatters.formatAmount(transaction.amount)}';

    final isElder = controller.activeRole.isElderFriendlyMode;
    final canDelete =
        onDelete != null && controller.canDeleteTransaction(transaction);
    final canRepeat =
        onRepeat != null && !isElder && controller.activeRole.canCreateTransaction;

    final timePart = showFullDate
        ? '${LedgerFormatters.formatGroupDate(transaction.dateTime, controller.now)} ${LedgerFormatters.formatTime(transaction.dateTime)}'
        : LedgerFormatters.formatTime(transaction.dateTime);
    final subtitleText = isTransfer && toAccount != null
        ? '${account.name} → ${toAccount.name} · $timePart · ${transaction.creatorBadgeLabel}'
        : '${category.name} · $timePart · ${transaction.creatorBadgeLabel}';
    final accountTag = isTransfer ? '账户转账' : account.name;

    final row = InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: isElder ? 17 : 14,
        ),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: category.containerColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox(
                width: isElder ? 48 : 44,
                height: isElder ? 48 : 44,
                child: Icon(
                  category.icon,
                  size: isElder ? 22 : 20,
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isElder ? 17 : 15.5,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: transaction.creatorAvatarColor,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox(width: 6, height: 6),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          subtitleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: isElder ? 13.5 : 12.5,
                            fontWeight: FontWeight.w400,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amountText,
                  style: TextStyle(
                    fontSize: isElder ? 18 : 16,
                    fontWeight: FontWeight.w500,
                    color: isIncome
                        ? const Color(0xFF146C2E)
                        : isTransfer
                            ? colorScheme.tertiary
                            : colorScheme.onSurface,
                  ).merge(AppTheme.tabularStyle),
                ),
                const SizedBox(height: 3),
                Text(
                  accountTag,
                  style: TextStyle(
                    fontSize: isElder ? 12.5 : 11.5,
                    fontWeight: FontWeight.w400,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (!canDelete && !canRepeat) return row;

    final direction = (canDelete && canRepeat)
        ? DismissDirection.horizontal
        : canRepeat
            ? DismissDirection.startToEnd
            : DismissDirection.endToStart;

    final repeatBg = DecoratedBox(
      decoration: BoxDecoration(color: colorScheme.primaryContainer),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 22),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.repeat,
                size: 18,
                color: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 6),
              Text(
                '再记一笔',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final deleteBg = DecoratedBox(
      decoration: BoxDecoration(color: colorScheme.errorContainer),
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: 22),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.trash2,
                size: 18,
                color: colorScheme.onErrorContainer,
              ),
              const SizedBox(width: 6),
              Text(
                '删除',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onErrorContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Dismissible(
      key: ValueKey<String>(transaction.id),
      direction: direction,
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          HapticFeedback.lightImpact();
          onRepeat?.call();
          return false;
        }
        return canDelete;
      },
      onDismissed: (_) => onDelete?.call(),
      background: canRepeat ? repeatBg : deleteBg,
      secondaryBackground: (canRepeat && canDelete) ? deleteBg : null,
      child: row,
    );
  }
}
