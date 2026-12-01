import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/time_dimension.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/category_manager_sheet.dart';
import '../widgets/common/app_bottom_sheet.dart';
import '../widgets/data_backup_dialog.dart';
import '../widgets/member_role_manager_sheet.dart';
import '../widgets/permission_manager_sheet.dart';
import '../widgets/profile_editor_sheet.dart';
import '../widgets/security_lock_sheet.dart';
import '../widgets/space_switcher_sheet.dart';
import '../widgets/theme_picker_sheet.dart';

/// Minimalist Profile & Settings tab with editable account card and concise settings rows.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.controller,
    required this.onEditBudget,
  });

  final LedgerController controller;
  final VoidCallback onEditBudget;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _resetDemo(BuildContext context) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (dialogContext) => AlertDialog(
        elevation: 0,
        title: const Text('重置演示数据'),
        content: const Text('确定重置为初始演示账单吗？当前本地记录与自定义设置将被覆盖。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('确定重置'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    widget.controller.resetDemoData();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('已重置演示账单数据')),
      );
  }

  Future<void> _openDeveloperPanel() async {
    HapticFeedback.mediumImpact();
    await showAppBottomSheet<void>(
      context: context,
      title: 'DX 性能压测面板',
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        return ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final txCount = widget.controller.searchAllTransactions('').length;
            final jsonKb =
                (widget.controller.exportBackupJson().length / 1024)
                    .toStringAsFixed(1);
            final loadMs = widget.controller.lastLoadDurationMs;

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DecoratedBox(
                    decoration: AppTheme.cardDecoration(
                      colorScheme,
                      radius: 18,
                      backgroundColor: colorScheme.surfaceContainerLow,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _DevMetricRow(label: '当前账单总数', value: '$txCount 笔'),
                          const SizedBox(height: 10),
                          _DevMetricRow(label: 'JSON 体积', value: '$jsonKb KB'),
                          const SizedBox(height: 10),
                          _DevMetricRow(label: '最近磁盘加载耗时', value: '$loadMs ms'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      widget.controller
                          .generateStressTestTransactions(count: 1000);
                      ScaffoldMessenger.of(this.context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('已注入 1,000 条模拟账单用于性能测试'),
                          ),
                        );
                    },
                    icon: const Icon(LucideIcons.zap, size: 17),
                    label: const Text('生成 1,000 条模拟账单'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pickBillingStartDay() async {
    await showAppBottomSheet<void>(
      context: context,
      title: '每月起始日',
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      maxHeightFactor: 0.55,
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        final currentDay = widget.controller.billingStartDay;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: 28,
            itemBuilder: (context, index) {
              final day = index + 1;
              final selected = day == currentDay;
              return Material(
                color: selected
                    ? colorScheme.primary
                    : colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.controller.setBillingStartDay(day);
                    Navigator.of(sheetContext).pop();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Center(
                    child: Text(
                      '$day',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            selected ? FontWeight.w500 : FontWeight.w400,
                        color: selected
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                      ).merge(AppTheme.tabularStyle),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _pickTimeDimension() async {
    await showAppBottomSheet<void>(
      context: context,
      title: '默认收支周期',
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        final current = widget.controller.timeDimension;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final dim in TimeDimension.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: dim == current
                        ? colorScheme.secondaryContainer.withValues(alpha: 0.55)
                        : colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.controller.setTimeDimension(dim);
                        Navigator.of(sheetContext).pop();
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Text(
                              '按${dim.label}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: dim == current
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            const Spacer(),
                            if (dim == current)
                              Icon(
                                LucideIcons.check,
                                size: 17,
                                color: colorScheme.primary,
                              ),
                          ],
                        ),
                      ),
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
    super.build(context);
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final avatarPath = widget.controller.avatarPath;
        final hasAvatar = avatarPath != null &&
            avatarPath.isNotEmpty &&
            (kIsWeb || File(avatarPath).existsSync());

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
          children: [
            RepaintBoundary(
              child: Material(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(26),
                child: InkWell(
                  onTap: () =>
                      showProfileEditorSheet(context, widget.controller),
                  onLongPress: _openDeveloperPanel,
                  borderRadius: BorderRadius.circular(26),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color:
                            colorScheme.outlineVariant.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: colorScheme.primary,
                                  shape: BoxShape.circle,
                                  image: hasAvatar
                                      ? DecorationImage(
                                          image: kIsWeb
                                              ? NetworkImage(avatarPath)
                                                  as ImageProvider
                                              : FileImage(File(avatarPath)),
                                          fit: BoxFit.cover,
                                        )
                                      : null,
                                ),
                                child: SizedBox(
                                  width: 54,
                                  height: 54,
                                  child: hasAvatar
                                      ? null
                                      : Center(
                                          child: Text(
                                            widget.controller.nickname.isNotEmpty
                                                ? widget.controller.nickname
                                                    .characters.first
                                                : 'M',
                                            style: TextStyle(
                                              fontSize: 19,
                                              fontWeight: FontWeight.w500,
                                              color: colorScheme.onPrimary,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.controller.nickname,
                                      style: TextStyle(
                                        fontSize: 17.5,
                                        fontWeight: FontWeight.w500,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${widget.controller.activeSpace.name} · ${widget.controller.activeRole.name}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w400,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                LucideIcons.chevronRight,
                                size: 18,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: colorScheme.outlineVariant
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _DashboardStatItem(
                                      value:
                                          '${widget.controller.totalRecordedDays}',
                                      label: '记账天数',
                                    ),
                                  ),
                                  SizedBox(
                                    height: 28,
                                    child: VerticalDivider(
                                      width: 1,
                                      color: colorScheme.outlineVariant
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  Expanded(
                                    child: _DashboardStatItem(
                                      value:
                                          '${widget.controller.totalTransactionCount}',
                                      label: '总笔数',
                                    ),
                                  ),
                                  SizedBox(
                                    height: 28,
                                    child: VerticalDivider(
                                      width: 1,
                                      color: colorScheme.outlineVariant
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  Expanded(
                                    child: _DashboardStatItem(
                                      value:
                                          '${widget.controller.visibleAccounts.length}',
                                      label: '管理账户数',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            RepaintBoundary(
              child: DecoratedBox(
                decoration: AppTheme.cardDecoration(colorScheme, radius: 24),
                child: Column(
                  children: [
                    _SettingsTile(
                      icon: LucideIcons.repeat,
                      iconColor: colorScheme.primary,
                      title: '切换体验视角',
                      trailingText:
                          '${widget.controller.activeMember.nickname} (${widget.controller.activeRole.name})',
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      onTap: () => showPerspectiveSwitcherSheet(
                        context,
                        widget.controller,
                      ),
                    ),
                    _tileDivider(colorScheme),
                    _SettingsTile(
                      icon: LucideIcons.users,
                      iconColor: colorScheme.secondary,
                      title: '成员与自定义角色管理',
                      trailingText:
                          '${widget.controller.activeSpaceMembers.length} 人',
                      onTap: () => showMemberRoleCenterSheet(
                        context,
                        widget.controller,
                      ),
                    ),
                    _tileDivider(colorScheme),
                    _SettingsTile(
                      icon: LucideIcons.layers,
                      iconColor: colorScheme.tertiary,
                      title: '切换账本空间',
                      trailingText: widget.controller.activeSpace.name,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(24),
                      ),
                      onTap: () =>
                          showSpaceSwitcherSheet(context, widget.controller),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            RepaintBoundary(
              child: DecoratedBox(
                decoration: AppTheme.cardDecoration(colorScheme, radius: 24),
                child: Column(
                  children: [
                    _SettingsTile(
                      icon: LucideIcons.palette,
                      iconColor: colorScheme.primary,
                      title: '个性装扮',
                      trailingText: widget.controller.seedColorLabel,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                      onTap: () =>
                          showAppearanceSheet(context, widget.controller),
                    ),
                    _tileDivider(colorScheme),
                    _SettingsTile(
                      icon: LucideIcons.calendar,
                      iconColor: colorScheme.primary,
                      title: '账单起始日',
                      trailingText: '每月 ${widget.controller.billingStartDay} 日',
                      onTap: _pickBillingStartDay,
                    ),
                    _tileDivider(colorScheme),
                    _SettingsTile(
                      icon: LucideIcons.clock,
                      iconColor: colorScheme.secondary,
                      title: '默认周期',
                      trailingText:
                          '按${widget.controller.timeDimension.label}',
                      onTap: _pickTimeDimension,
                    ),
                    _tileDivider(colorScheme),
                    _SettingsTile(
                      icon: LucideIcons.piggyBank,
                      iconColor: colorScheme.tertiary,
                      title: '月度预算',
                      trailingText: widget.controller.activeRole.canViewTotalAssets
                          ? '¥${LedgerFormatters.formatAmount(widget.controller.monthlyBudget, includeDecimals: false)}'
                          : '****',
                      onTap: widget
                              .controller.activeRole.canManageAccountsAndBudget
                          ? widget.onEditBudget
                          : () {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text('当前角色无权修改空间月度预算'),
                                  ),
                                );
                            },
                    ),
                    _tileDivider(colorScheme),
                    _SettingsTile(
                      icon: LucideIcons.layers,
                      iconColor: colorScheme.primary,
                      title: '分类管理',
                      trailingText: '${widget.controller.totalCategoryCount} 个',
                      onTap: () => showCategoryManagerSheet(
                        context,
                        widget.controller,
                      ),
                    ),
                    _tileDivider(colorScheme),
                    _SettingsTile(
                      icon: LucideIcons.slidersHorizontal,
                      iconColor: colorScheme.secondary,
                      title: '安全解锁',
                      trailingText: widget.controller.lockType.label,
                      onTap: () =>
                          showSecurityLockSheet(context, widget.controller),
                    ),
                    _tileDivider(colorScheme),
                    _SettingsTile(
                      icon: LucideIcons.shieldCheck,
                      iconColor: colorScheme.primary,
                      title: '系统权限管理',
                      onTap: () => showPermissionManagerSheet(context),
                    ),
                    _tileDivider(colorScheme),
                    _SettingsTile(
                      icon: LucideIcons.download,
                      iconColor: colorScheme.secondary,
                      title: '备份恢复',
                      trailingText: 'JSON',
                      onTap: () =>
                          showDataBackupDialog(context, widget.controller),
                    ),
                    _tileDivider(colorScheme),
                    _SettingsTile(
                      icon: LucideIcons.rotateCcw,
                      iconColor: colorScheme.error,
                      title: '重置数据',
                      titleColor: colorScheme.error,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(24),
                      ),
                      onTap: () => _resetDemo(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _tileDivider(ColorScheme colorScheme) {
    return Divider(
      height: 1,
      thickness: 0.6,
      indent: 18,
      endIndent: 18,
      color: colorScheme.outlineVariant.withValues(alpha: 0.35),
    );
  }
}

class _DashboardStatItem extends StatelessWidget {
  const _DashboardStatItem({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurface,
          ).merge(AppTheme.tabularStyle),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w400,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.titleColor,
    this.trailingText,
    this.borderRadius,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final Color? titleColor;
  final String? trailingText;
  final BorderRadius? borderRadius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Icon(icon, size: 19, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  color: titleColor ?? colorScheme.onSurface,
                ),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                  color: colorScheme.onSurfaceVariant,
                ).merge(AppTheme.tabularStyle),
              ),
              const SizedBox(width: 6),
            ],
            Icon(
              LucideIcons.chevronRight,
              size: 17,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _DevMetricRow extends StatelessWidget {
  const _DevMetricRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurface,
          ).merge(AppTheme.tabularStyle),
        ),
      ],
    );
  }
}
