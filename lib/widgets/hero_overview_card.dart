import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Material You Hero card showing monthly expense, budget progress, income, and balance.
/// Uses DecoratedBox + LinearProgressIndicator.borderRadius without ClipRRect saveLayer overhead.
class HeroOverviewCard extends StatelessWidget {
  const HeroOverviewCard({
    super.key,
    required this.controller,
    this.onBudgetTap,
  });

  final LedgerController controller;
  final VoidCallback? onBudgetTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final role = controller.activeRole;
    final privacy = controller.privacyMode;
    final maskAssets = privacy || !role.canViewTotalAssets;
    final canEditBudget = role.canManageAccountsAndBudget;
    final isElder = role.isElderFriendlyMode;
    final expense = controller.monthExpense;
    final income = controller.monthIncome;
    final balance = controller.monthBalance;
    final budget = controller.monthlyBudget;
    final ratio = controller.budgetUsageRatio;
    final clampedProgress = ratio.clamp(0.0, 1.0);
    final isOverBudget = ratio > 1.0;
    final isNearBudget = !isOverBudget && ratio >= 0.8;
    final overAmount = expense - budget;
    final memberLimit = controller.activeMember.monthlySpendLimit;
    final memberSpent = controller.activeMemberMonthExpense;
    final savingsGoal = controller.activeSpace.savingsGoal;
    final currentPoolBalance = controller.totalNetWorth;

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.primaryContainer,
              colorScheme.secondaryContainer.withValues(alpha: 0.92),
            ],
          ),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: CustomPaint(
          painter: _HeroAccentPainter(
            accentColor: colorScheme.primary.withValues(alpha: 0.08),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      role.canViewAllTransactions ? '本月总支出' : '我的本月支出',
                      style: TextStyle(
                        fontSize: isElder ? 15 : 13,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onPrimaryContainer
                            .withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: controller.togglePrivacyMode,
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          privacy ? LucideIcons.eyeOff : LucideIcons.eye,
                          size: 16,
                          color: colorScheme.onPrimaryContainer
                              .withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                    const Spacer(),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLowest
                            .withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        child: Text(
                          '共 ${controller.monthTransactionCount} 笔',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ).merge(AppTheme.tabularStyle),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '¥',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: expense),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      builder: (context, animatedExpense, _) {
                        return Text(
                          privacy
                              ? '****'
                              : LedgerFormatters.formatAmount(animatedExpense),
                          style: TextStyle(
                            fontSize: isElder ? 42 : 37,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.5,
                            color: colorScheme.onPrimaryContainer,
                          ).merge(AppTheme.tabularStyle),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: canEditBudget ? onBudgetTap : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            maskAssets
                                ? '月度预算 ¥****'
                                : '月度预算 ¥${LedgerFormatters.formatAmount(budget, includeDecimals: false)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: colorScheme.onPrimaryContainer
                                  .withValues(alpha: 0.8),
                            ).merge(AppTheme.tabularStyle),
                          ),
                          Text(
                            maskAssets
                                ? '权限脱敏'
                                : isOverBudget
                                    ? '已超支 ¥${LedgerFormatters.formatAmount(overAmount)}'
                                    : '已用 ${(ratio * 100).toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: isOverBudget && !maskAssets
                                  ? colorScheme.error
                                  : isNearBudget && !maskAssets
                                      ? const Color(0xFFB06000)
                                      : colorScheme.onPrimaryContainer
                                          .withValues(alpha: 0.85),
                            ).merge(AppTheme.tabularStyle),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: maskAssets ? 0.0 : clampedProgress,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(8),
                        backgroundColor: colorScheme.surfaceContainerLowest
                            .withValues(alpha: 0.55),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isOverBudget
                              ? colorScheme.error
                              : isNearBudget
                                  ? const Color(0xFFD97706)
                                  : colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryMiniCapsule(
                        label: '本月收入',
                        amountText: LedgerFormatters.formatCurrency(
                          income,
                          privacyMode: maskAssets,
                        ),
                        icon: LucideIcons.arrowDownLeft,
                        iconBg: const Color(0xFFD3F5E3),
                        iconColor: const Color(0xFF146C2E),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryMiniCapsule(
                        label: '本月结余',
                        amountText: LedgerFormatters.formatCurrency(
                          balance,
                          privacyMode: maskAssets,
                        ),
                        icon: LucideIcons.wallet,
                        iconBg: colorScheme.primaryContainer,
                        iconColor: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                if (memberLimit != null && memberLimit > 0) ...[
                  const SizedBox(height: 12),
                  _InlineGoalBar(
                    icon: LucideIcons.gauge,
                    title: '我的本月额度',
                    current: memberSpent,
                    target: memberLimit,
                    privacyMode: privacy,
                    isLimitBar: true,
                  ),
                ],
                if (savingsGoal != null &&
                    savingsGoal > 0 &&
                    role.canViewTotalAssets) ...[
                  const SizedBox(height: 12),
                  _InlineGoalBar(
                    icon: LucideIcons.sparkles,
                    title: '心愿 / 资金池目标',
                    current: currentPoolBalance,
                    target: savingsGoal,
                    privacyMode: privacy,
                    isLimitBar: false,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineGoalBar extends StatelessWidget {
  const _InlineGoalBar({
    required this.icon,
    required this.title,
    required this.current,
    required this.target,
    required this.privacyMode,
    required this.isLimitBar,
  });

  final IconData icon;
  final String title;
  final double current;
  final double target;
  final bool privacyMode;
  final bool isLimitBar;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final ratio = target <= 0 ? 0.0 : (current / target);
    final isOver = isLimitBar && ratio > 1.0;
    final isReached = !isLimitBar && ratio >= 1.0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 14,
                  color: isOver
                      ? colorScheme.error
                      : colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onSurface,
                  ),
                ),
                const Spacer(),
                Text(
                  privacyMode
                      ? '¥**** / ¥****'
                      : '¥${LedgerFormatters.formatAmount(current, includeDecimals: false)} / ¥${LedgerFormatters.formatAmount(target, includeDecimals: false)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isOver
                        ? colorScheme.error
                        : isReached
                            ? const Color(0xFF146C2E)
                            : colorScheme.onSurfaceVariant,
                  ).merge(AppTheme.tabularStyle),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: privacyMode ? 0.0 : ratio.clamp(0.0, 1.0),
              minHeight: 5,
              borderRadius: BorderRadius.circular(5),
              backgroundColor: colorScheme.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                isOver
                    ? colorScheme.error
                    : isReached
                        ? const Color(0xFF146C2E)
                        : colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroAccentPainter extends CustomPainter {
  const _HeroAccentPainter({required this.accentColor});

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(28),
    );
    canvas.save();
    canvas.clipRRect(rrect);
    final paint = Paint()..color = accentColor;
    canvas.drawCircle(Offset(36, size.height - 22), 70, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeroAccentPainter oldDelegate) {
    return oldDelegate.accentColor != accentColor;
  }
}

class _SummaryMiniCapsule extends StatelessWidget {
  const _SummaryMiniCapsule({
    required this.label,
    required this.amountText,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });

  final String label;
  final String amountText;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    amountText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ).merge(AppTheme.tabularStyle),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: 34,
                height: 34,
                child: Icon(icon, size: 17, color: iconColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
