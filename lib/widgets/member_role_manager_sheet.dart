import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/ledger_space_model.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import 'common/app_bottom_sheet.dart';
import 'common/m3_segmented_switch.dart';

/// Quick perspective switcher sheet allowing instant testing of any member's RBAC UI.
Future<void> showPerspectiveSwitcherSheet(
  BuildContext context,
  LedgerController controller,
) {
  return showAppBottomSheet<void>(
    context: context,
    title: '切换体验视角',
    trailing: IconButton(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(LucideIcons.x, size: 20),
    ),
    wrapInScrollView: false,
    maxHeightFactor: 0.72,
    builder: (sheetContext) {
      final colorScheme = Theme.of(sheetContext).colorScheme;
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final members = controller.activeSpaceMembers;
          final activeId = controller.activeMember.id;
          return ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            itemCount: members.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final member = members[index];
              final role = controller.roleById(member.roleConfigId);
              final isSelected = member.id == activeId;
              return Material(
                color: isSelected
                    ? colorScheme.secondaryContainer.withValues(alpha: 0.55)
                    : colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.switchPerspective(member.id);
                    Navigator.of(sheetContext).pop();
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
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: member.avatarColor,
                              shape: BoxShape.circle,
                            ),
                            child: SizedBox(
                              width: 42,
                              height: 42,
                              child: Center(
                                child: Text(
                                  member.nickname.characters.first,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      member.nickname,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w500,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: member.avatarColor
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        child: Text(
                                          role.name,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: member.avatarColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${role.description} · 授权 ${member.allowedAccountIds.length} 个账户',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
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
          );
        },
      );
    },
  );
}

/// Governance center for managing space members, account-level isolation,
/// and dynamic custom role templates with 9 atomic boolean permissions.
Future<void> showMemberRoleCenterSheet(
  BuildContext context,
  LedgerController controller,
) {
  return showAppBottomSheet<void>(
    context: context,
    title: '成员与角色权限中心',
    trailing: IconButton(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(LucideIcons.x, size: 20),
    ),
    wrapInScrollView: false,
    maxHeightFactor: 0.86,
    builder: (sheetContext) => _MemberRoleCenterContent(
      controller: controller,
    ),
  );
}

class _MemberRoleCenterContent extends StatefulWidget {
  const _MemberRoleCenterContent({required this.controller});

  final LedgerController controller;

  @override
  State<_MemberRoleCenterContent> createState() =>
      _MemberRoleCenterContentState();
}

class _MemberRoleCenterContentState extends State<_MemberRoleCenterContent> {
  final ValueNotifier<int> _tab = ValueNotifier<int>(0);

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _openRoleEditor({MemberRoleConfig? existing}) async {
    if (!widget.controller.activeRole.canManageMembers) return;
    await showAppBottomSheet<void>(
      context: context,
      title: existing == null ? '新建自定义角色' : '编辑角色「${existing.name}」',
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      maxHeightFactor: 0.88,
      builder: (sheetContext) => _RoleEditorForm(
        controller: widget.controller,
        existing: existing,
        onSaved: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }

  Future<void> _openMemberEditor({LedgerMember? existing}) async {
    if (!widget.controller.activeRole.canManageMembers) return;
    await showAppBottomSheet<void>(
      context: context,
      title: existing == null ? '邀请/新增成员' : '配置「${existing.nickname}」权限',
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      maxHeightFactor: 0.85,
      builder: (sheetContext) => _MemberEditorForm(
        controller: widget.controller,
        existing: existing,
        onSaved: () => Navigator.of(sheetContext).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[widget.controller, _tab]),
      builder: (context, _) {
        final tab = _tab.value;
        final canManage = widget.controller.activeRole.canManageMembers;
        final members = widget.controller.activeSpaceMembers;
        final roles = widget.controller.activeSpaceRoles;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: M3SegmentedSwitch<int>(
                      segments: const [
                        ButtonSegment<int>(value: 0, label: Text('空间成员')),
                        ButtonSegment<int>(value: 1, label: Text('角色权限模板')),
                      ],
                      selected: tab,
                      onChanged: (next) => _tab.value = next,
                    ),
                  ),
                ],
              ),
            ),
            if (!canManage)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.shieldAlert,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '当前角色「${widget.controller.activeRole.name}」仅可查看，不可修改成员或角色模板',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: tab == 0
                  ? ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      itemCount: members.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final member = members[index];
                        final role =
                            widget.controller.roleById(member.roleConfigId);
                        return DecoratedBox(
                          decoration:
                              AppTheme.cardDecoration(colorScheme, radius: 18),
                          child: InkWell(
                            onTap: canManage
                                ? () => _openMemberEditor(existing: member)
                                : null,
                            borderRadius: BorderRadius.circular(18),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: member.avatarColor,
                                      shape: BoxShape.circle,
                                    ),
                                    child: SizedBox(
                                      width: 40,
                                      height: 40,
                                      child: Center(
                                        child: Text(
                                          member.nickname.characters.first,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.white,
                                          ),
                                        ),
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
                                          '${member.nickname} · ${role.name}',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w500,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '可访问 ${member.allowedAccountIds.length} 个资金账户',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (canManage)
                                    Icon(
                                      LucideIcons.slidersHorizontal,
                                      size: 16,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      itemCount: roles.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final role = roles[index];
                        return DecoratedBox(
                          decoration:
                              AppTheme.cardDecoration(colorScheme, radius: 18),
                          child: InkWell(
                            onTap: canManage
                                ? () => _openRoleEditor(existing: role)
                                : null,
                            borderRadius: BorderRadius.circular(18),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        role.name,
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w500,
                                          color: colorScheme.onSurface,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (canManage)
                                        Icon(
                                          LucideIcons.pencil,
                                          size: 15,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                    ],
                                  ),
                                  if (role.description.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      role.description,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: role.activeCapabilityLabels
                                        .map(
                                          (label) => DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: colorScheme
                                                  .surfaceContainerHigh,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              child: Text(
                                                label,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ),
                                        )
                                        .toList(growable: false),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (canManage)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: tab == 0
                        ? () => _openMemberEditor()
                        : () => _openRoleEditor(),
                    icon: const Icon(LucideIcons.plus, size: 17),
                    label: Text(tab == 0 ? '新增空间成员' : '新建自定义角色'),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RoleEditorForm extends StatefulWidget {
  const _RoleEditorForm({
    required this.controller,
    required this.existing,
    required this.onSaved,
  });

  final LedgerController controller;
  final MemberRoleConfig? existing;
  final VoidCallback onSaved;

  @override
  State<_RoleEditorForm> createState() => _RoleEditorFormState();
}

class _RoleEditorFormState extends State<_RoleEditorForm> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  late final ValueNotifier<MemberRoleConfig> _draft;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _descController = TextEditingController(text: e?.description ?? '');
    _draft = ValueNotifier<MemberRoleConfig>(
      e ??
          MemberRoleConfig(
            id: 'role_${DateTime.now().microsecondsSinceEpoch}',
            ledgerId: widget.controller.activeSpace.id,
            name: '',
            description: '',
            canViewAllTransactions: true,
            canViewTotalAssets: true,
            canCreateTransaction: true,
            canEditOwnTransaction: true,
            canEditAllTransactions: false,
            canTransfer: false,
            canManageAccountsAndBudget: false,
            canManageMembers: false,
            isElderFriendlyMode: false,
          ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _draft.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    widget.controller.saveRoleConfig(
      _draft.value.copyWith(
        name: name,
        description: _descController.text.trim(),
      ),
    );
    widget.onSaved();
  }

  void _applyPreset(String presetKey) {
    HapticFeedback.selectionClick();
    final r = _draft.value;
    switch (presetKey) {
      case 'admin':
        _draft.value = r.copyWith(
          canViewAllTransactions: true,
          canViewTotalAssets: true,
          canCreateTransaction: true,
          canEditOwnTransaction: true,
          canEditAllTransactions: true,
          canTransfer: true,
          canManageAccountsAndBudget: true,
          canManageMembers: true,
          isElderFriendlyMode: false,
        );
      case 'standard':
        _draft.value = r.copyWith(
          canViewAllTransactions: true,
          canViewTotalAssets: true,
          canCreateTransaction: true,
          canEditOwnTransaction: true,
          canEditAllTransactions: false,
          canTransfer: true,
          canManageAccountsAndBudget: false,
          canManageMembers: false,
          isElderFriendlyMode: false,
        );
      case 'elder':
        _draft.value = r.copyWith(
          canViewAllTransactions: true,
          canViewTotalAssets: true,
          canCreateTransaction: false,
          canEditOwnTransaction: false,
          canEditAllTransactions: false,
          canTransfer: false,
          canManageAccountsAndBudget: false,
          canManageMembers: false,
          isElderFriendlyMode: true,
        );
      case 'restricted':
        _draft.value = r.copyWith(
          canViewAllTransactions: false,
          canViewTotalAssets: false,
          canCreateTransaction: true,
          canEditOwnTransaction: true,
          canEditAllTransactions: false,
          canTransfer: false,
          canManageAccountsAndBudget: false,
          canManageMembers: false,
          isElderFriendlyMode: false,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 5,
                child: TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: '角色名称',
                    hintText: '如：出纳',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 6,
                child: TextField(
                  controller: _descController,
                  decoration: const InputDecoration(
                    labelText: '简短备注',
                    hintText: '如：防篡改',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '快捷套用',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _PresetPill(
                        label: '全权',
                        onTap: () => _applyPreset('admin'),
                      ),
                      const SizedBox(width: 6),
                      _PresetPill(
                        label: '标准记账',
                        onTap: () => _applyPreset('standard'),
                      ),
                      const SizedBox(width: 6),
                      _PresetPill(
                        label: '只读长辈',
                        onTap: () => _applyPreset('elder'),
                      ),
                      const SizedBox(width: 6),
                      _PresetPill(
                        label: '仅看本人',
                        onTap: () => _applyPreset('restricted'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<MemberRoleConfig>(
            valueListenable: _draft,
            builder: (context, r, _) {
              final tiles = <({
                IconData icon,
                String label,
                bool active,
                VoidCallback onTap,
              })>[
                (
                  icon: LucideIcons.eye,
                  label: '看全账本',
                  active: r.canViewAllTransactions,
                  onTap: () => _draft.value = r.copyWith(
                    canViewAllTransactions: !r.canViewAllTransactions,
                  ),
                ),
                (
                  icon: LucideIcons.wallet,
                  label: '看总资产',
                  active: r.canViewTotalAssets,
                  onTap: () => _draft.value = r.copyWith(
                    canViewTotalAssets: !r.canViewTotalAssets,
                  ),
                ),
                (
                  icon: LucideIcons.heartHandshake,
                  label: '长辈大字',
                  active: r.isElderFriendlyMode,
                  onTap: () => _draft.value = r.copyWith(
                    isElderFriendlyMode: !r.isElderFriendlyMode,
                  ),
                ),
                (
                  icon: LucideIcons.plusCircle,
                  label: '新增记账',
                  active: r.canCreateTransaction,
                  onTap: () => _draft.value = r.copyWith(
                    canCreateTransaction: !r.canCreateTransaction,
                  ),
                ),
                (
                  icon: LucideIcons.pencil,
                  label: '改删本人',
                  active: r.canEditOwnTransaction,
                  onTap: () => _draft.value = r.copyWith(
                    canEditOwnTransaction: !r.canEditOwnTransaction,
                  ),
                ),
                (
                  icon: LucideIcons.shieldCheck,
                  label: '改删他人',
                  active: r.canEditAllTransactions,
                  onTap: () => _draft.value = r.copyWith(
                    canEditAllTransactions: !r.canEditAllTransactions,
                  ),
                ),
                (
                  icon: LucideIcons.arrowLeftRight,
                  label: '内部转账',
                  active: r.canTransfer,
                  onTap: () => _draft.value = r.copyWith(
                    canTransfer: !r.canTransfer,
                  ),
                ),
                (
                  icon: LucideIcons.piggyBank,
                  label: '账户预算',
                  active: r.canManageAccountsAndBudget,
                  onTap: () => _draft.value = r.copyWith(
                    canManageAccountsAndBudget: !r.canManageAccountsAndBudget,
                  ),
                ),
                (
                  icon: LucideIcons.users,
                  label: '成员权限',
                  active: r.canManageMembers,
                  onTap: () => _draft.value = r.copyWith(
                    canManageMembers: !r.canManageMembers,
                  ),
                ),
              ];

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.25,
                    ),
                    itemCount: tiles.length,
                    itemBuilder: (context, index) {
                      final item = tiles[index];
                      return _PermissionMatrixCell(
                        icon: item.icon,
                        label: item.label,
                        active: item.active,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          item.onTap();
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Text(
                    r.activeCapabilityLabels.join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _save,
            child: const Text('保存角色模板'),
          ),
        ],
      ),
    );
  }
}

class _PresetPill extends StatelessWidget {
  const _PresetPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _PermissionMatrixCell extends StatelessWidget {
  const _PermissionMatrixCell({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fg =
        active ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant;
    return Material(
      color: active
          ? colorScheme.primaryContainer.withValues(alpha: 0.72)
          : colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active
                  ? colorScheme.primary.withValues(alpha: 0.75)
                  : colorScheme.outlineVariant.withValues(alpha: 0.35),
              width: active ? 1.3 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w500 : FontWeight.w400,
                      color: active
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MemberEditorForm extends StatefulWidget {
  const _MemberEditorForm({
    required this.controller,
    required this.existing,
    required this.onSaved,
  });

  final LedgerController controller;
  final LedgerMember? existing;
  final VoidCallback onSaved;

  @override
  State<_MemberEditorForm> createState() => _MemberEditorFormState();
}

class _MemberEditorFormState extends State<_MemberEditorForm> {
  late final TextEditingController _nameController;
  late final TextEditingController _limitController;
  late final ValueNotifier<String> _roleId;
  late final ValueNotifier<List<String>> _allowedAccountIds;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.nickname ?? '');
    _limitController = TextEditingController(
      text: e?.monthlySpendLimit != null && e!.monthlySpendLimit! > 0
          ? e.monthlySpendLimit!.toStringAsFixed(0)
          : '',
    );
    _roleId = ValueNotifier<String>(
      e?.roleConfigId ?? widget.controller.activeSpaceRoles.first.id,
    );
    _allowedAccountIds = ValueNotifier<List<String>>(
      e?.allowedAccountIds ??
          widget.controller.activeSpaceAccounts
              .take(1)
              .map((a) => a.id)
              .toList(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _limitController.dispose();
    _roleId.dispose();
    _allowedAccountIds.dispose();
    super.dispose();
  }

  void _save() {
    final nickname = _nameController.text.trim();
    if (nickname.isEmpty) return;
    final e = widget.existing;
    final limitVal = double.tryParse(_limitController.text.trim());
    widget.controller.saveMember(
      LedgerMember(
        id: e?.id ?? 'mem_${DateTime.now().microsecondsSinceEpoch}',
        ledgerId: widget.controller.activeSpace.id,
        nickname: nickname,
        roleConfigId: _roleId.value,
        avatarColorValue: e?.avatarColorValue ?? 0xFF00639B,
        allowedAccountIds: _allowedAccountIds.value,
        monthlySpendLimit:
            (limitVal != null && limitVal > 0) ? limitVal : null,
      ),
    );
    widget.onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final roles = widget.controller.activeSpaceRoles;
    final accounts = widget.controller.activeSpaceAccounts;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 5,
                child: TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: '成员昵称',
                    hintText: '如：弟弟',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 6,
                child: TextField(
                  controller: _limitController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: '月度限额(可选)',
                    hintText: '不限留空',
                    prefixText: '¥ ',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '分配角色模板',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<String>(
            valueListenable: _roleId,
            builder: (context, selectedRoleId, _) {
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: roles.map((r) {
                  return ChoiceChip(
                    label: Text(r.name),
                    selected: r.id == selectedRoleId,
                    onSelected: (_) => _roleId.value = r.id,
                  );
                }).toList(growable: false),
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                '授权可见账户',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  final all = accounts.map((a) => a.id).toList();
                  _allowedAccountIds.value =
                      _allowedAccountIds.value.length == all.length
                          ? <String>[]
                          : all;
                },
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('全选 / 清空', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ValueListenableBuilder<List<String>>(
            valueListenable: _allowedAccountIds,
            builder: (context, allowedIds, _) {
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: accounts.map((acc) {
                  final checked = allowedIds.contains(acc.id);
                  return FilterChip(
                    avatar: Icon(acc.icon, size: 15),
                    label: Text(acc.name),
                    selected: checked,
                    onSelected: (v) {
                      HapticFeedback.selectionClick();
                      final next = List<String>.from(allowedIds);
                      if (v) {
                        if (!next.contains(acc.id)) next.add(acc.id);
                      } else {
                        next.remove(acc.id);
                      }
                      _allowedAccountIds.value = next;
                    },
                  );
                }).toList(growable: false),
              );
            },
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _save,
            child: const Text('保存成员配置'),
          ),
        ],
      ),
    );
  }
}
