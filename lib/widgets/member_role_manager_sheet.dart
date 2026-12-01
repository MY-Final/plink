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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: '角色名称',
              hintText: '例如：财务审核员、实习生、长辈关怀',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _descController,
            decoration: const InputDecoration(
              labelText: '职责说明',
              hintText: '一句话描述该角色的边界',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<MemberRoleConfig>(
            valueListenable: _draft,
            builder: (context, r, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PermissionSwitchTile(
                    title: '查看全账本流水',
                    subtitle: '关闭后仅可查看本人记录的账单',
                    value: r.canViewAllTransactions,
                    onChanged: (v) =>
                        _draft.value = r.copyWith(canViewAllTransactions: v),
                  ),
                  _PermissionSwitchTile(
                    title: '查看全局总资产与预算',
                    subtitle: '关闭后总资产、总收入与预算均脱敏为 ****',
                    value: r.canViewTotalAssets,
                    onChanged: (v) =>
                        _draft.value = r.copyWith(canViewTotalAssets: v),
                  ),
                  _PermissionSwitchTile(
                    title: '允许新增记账',
                    subtitle: '控制首页「记一笔」能力',
                    value: r.canCreateTransaction,
                    onChanged: (v) =>
                        _draft.value = r.copyWith(canCreateTransaction: v),
                  ),
                  _PermissionSwitchTile(
                    title: '修改/删除本人账单',
                    subtitle: '允许修正自己提交的记录',
                    value: r.canEditOwnTransaction,
                    onChanged: (v) =>
                        _draft.value = r.copyWith(canEditOwnTransaction: v),
                  ),
                  _PermissionSwitchTile(
                    title: '修改/删除他人账单',
                    subtitle: '防篡改控制（建议仅管理员/财务主管开启）',
                    value: r.canEditAllTransactions,
                    onChanged: (v) =>
                        _draft.value = r.copyWith(canEditAllTransactions: v),
                  ),
                  _PermissionSwitchTile(
                    title: '允许账户间内部转账',
                    subtitle: '控制「记一笔 → 转账」功能',
                    value: r.canTransfer,
                    onChanged: (v) => _draft.value = r.copyWith(canTransfer: v),
                  ),
                  _PermissionSwitchTile(
                    title: '管理账户与月度预算',
                    subtitle: '允许新增/编辑资金账户与修改月预算',
                    value: r.canManageAccountsAndBudget,
                    onChanged: (v) => _draft.value =
                        r.copyWith(canManageAccountsAndBudget: v),
                  ),
                  _PermissionSwitchTile(
                    title: '管理成员与角色权限',
                    subtitle: '允许邀请成员、分配角色与账户授权',
                    value: r.canManageMembers,
                    onChanged: (v) =>
                        _draft.value = r.copyWith(canManageMembers: v),
                  ),
                  _PermissionSwitchTile(
                    title: '长辈关怀防误触模式',
                    subtitle: '隐藏编辑删除入口并放大金额与流水字号',
                    value: r.isElderFriendlyMode,
                    onChanged: (v) =>
                        _draft.value = r.copyWith(isElderFriendlyMode: v),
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

class _PermissionSwitchTile extends StatelessWidget {
  const _PermissionSwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: Text(
        title,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      value: value,
      onChanged: onChanged,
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
  late final ValueNotifier<String> _roleId;
  late final ValueNotifier<List<String>> _allowedAccountIds;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.nickname ?? '');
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
    _roleId.dispose();
    _allowedAccountIds.dispose();
    super.dispose();
  }

  void _save() {
    final nickname = _nameController.text.trim();
    if (nickname.isEmpty) return;
    final e = widget.existing;
    widget.controller.saveMember(
      LedgerMember(
        id: e?.id ?? 'mem_${DateTime.now().microsecondsSinceEpoch}',
        ledgerId: widget.controller.activeSpace.id,
        nickname: nickname,
        roleConfigId: _roleId.value,
        avatarColorValue: e?.avatarColorValue ?? 0xFF00639B,
        allowedAccountIds: _allowedAccountIds.value,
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
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: '成员昵称',
              hintText: '例如：表姐、实习会计',
              border: OutlineInputBorder(),
            ),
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
          Text(
            '账户级访问授权（勾选可见/可操作账户）',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          ValueListenableBuilder<List<String>>(
            valueListenable: _allowedAccountIds,
            builder: (context, allowedIds, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: accounts.map((acc) {
                  final checked = allowedIds.contains(acc.id);
                  return CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: checked,
                    title: Text(
                      acc.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      acc.subtitle,
                      style: const TextStyle(fontSize: 12),
                    ),
                    onChanged: (v) {
                      final next = List<String>.from(allowedIds);
                      if (v == true) {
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
