import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/account_model.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import 'app_bottom_sheet.dart';

/// Unified account selection bottom sheet displaying icon, name, subtitle, and tabular balance,
/// with account-level RBAC locking for unauthorized accounts.
Future<AccountModel?> showAccountPickerSheet({
  required BuildContext context,
  required List<AccountModel> accounts,
  required String selectedAccountId,
  String title = '选择账户',
  String? disabledAccountId,
  Set<String>? allowedAccountIds,
  bool hideUnauthorizedBalance = false,
}) {
  return showAppBottomSheet<AccountModel>(
    context: context,
    title: title,
    trailing: IconButton(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(LucideIcons.x, size: 20),
    ),
    wrapInScrollView: false,
    maxHeightFactor: 0.65,
    builder: (sheetContext) {
      final colorScheme = Theme.of(sheetContext).colorScheme;
      return ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        itemCount: accounts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final account = accounts[index];
          final isSelected = account.id == selectedAccountId;
          final isSameSide = account.id == disabledAccountId;
          final isUnauthorized = allowedAccountIds != null &&
              !allowedAccountIds.contains(account.id);
          final isDisabled = isSameSide || isUnauthorized;
          final isNegative = account.balance < 0;

          return Material(
            color: isSelected
                ? colorScheme.secondaryContainer.withValues(alpha: 0.55)
                : colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: isDisabled
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      Navigator.of(sheetContext).pop(account);
                    },
              borderRadius: BorderRadius.circular(18),
              child: Opacity(
                opacity: isDisabled ? 0.45 : 1.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.outlineVariant.withValues(alpha: 0.45),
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
                            color: account.containerColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              account.icon,
                              size: 18,
                              color: account.iconColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                account.name,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isUnauthorized
                                    ? '当前角色无权访问此账户'
                                    : isSameSide
                                        ? '不可与另一侧账户相同'
                                        : account.subtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isUnauthorized)
                          Icon(
                            LucideIcons.lock,
                            size: 16,
                            color: colorScheme.onSurfaceVariant,
                          )
                        else
                          Text(
                            hideUnauthorizedBalance
                                ? '****'
                                : '${isNegative ? '-' : ''}¥${LedgerFormatters.formatAmount(account.balance)}',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w500,
                              color: isNegative
                                  ? colorScheme.error
                                  : colorScheme.onSurface,
                            ).merge(AppTheme.tabularStyle),
                          ),
                        if (isSelected) ...[
                          const SizedBox(width: 8),
                          Icon(
                            LucideIcons.check,
                            size: 16,
                            color: colorScheme.primary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
