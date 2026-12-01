import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Supported top-level collaboration & isolation space archetypes.
enum LedgerSpaceType {
  personal,
  family,
  company,
  groupPool;

  String get label {
    switch (this) {
      case LedgerSpaceType.personal:
        return '个人空间';
      case LedgerSpaceType.family:
        return '大家庭空间';
      case LedgerSpaceType.company:
        return '公司/团队财务';
      case LedgerSpaceType.groupPool:
        return '集体/活动公费';
    }
  }

  IconData get icon {
    switch (this) {
      case LedgerSpaceType.personal:
        return LucideIcons.user;
      case LedgerSpaceType.family:
        return LucideIcons.home;
      case LedgerSpaceType.company:
        return LucideIcons.briefcase;
      case LedgerSpaceType.groupPool:
        return LucideIcons.users;
    }
  }
}

/// Top-level isolated ledger space binding accounts, categories, budgets, members, and transactions.
class LedgerSpace {
  const LedgerSpace({
    required this.id,
    required this.name,
    required this.type,
    required this.monthlyBudget,
    required this.colorValue,
    required this.createdAt,
    this.coverImagePath,
    this.savingsGoal,
  });

  final String id;
  final String name;
  final LedgerSpaceType type;
  final double monthlyBudget;
  final int colorValue;
  final DateTime createdAt;
  final String? coverImagePath;
  final double? savingsGoal;

  Color get color => Color(colorValue);

  LedgerSpace copyWith({
    String? id,
    String? name,
    LedgerSpaceType? type,
    double? monthlyBudget,
    int? colorValue,
    DateTime? createdAt,
    String? coverImagePath,
    bool clearCoverImage = false,
    double? savingsGoal,
    bool clearSavingsGoal = false,
  }) {
    return LedgerSpace(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      colorValue: colorValue ?? this.colorValue,
      createdAt: createdAt ?? this.createdAt,
      coverImagePath:
          clearCoverImage ? null : (coverImagePath ?? this.coverImagePath),
      savingsGoal: clearSavingsGoal ? null : (savingsGoal ?? this.savingsGoal),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'type': type.name,
        'monthlyBudget': monthlyBudget,
        'colorValue': colorValue,
        'createdAt': createdAt.toIso8601String(),
        'coverImagePath': coverImagePath,
        'savingsGoal': savingsGoal,
      };

  factory LedgerSpace.fromJson(Map<String, dynamic> json) {
    return LedgerSpace(
      id: json['id'] as String,
      name: json['name'] as String,
      type: LedgerSpaceType.values.byName(json['type'] as String),
      monthlyBudget: (json['monthlyBudget'] as num).toDouble(),
      colorValue: json['colorValue'] as int? ?? 0xFF3E6846,
      createdAt: DateTime.parse(json['createdAt'] as String),
      coverImagePath: json['coverImagePath'] as String?,
      savingsGoal: (json['savingsGoal'] as num?)?.toDouble(),
    );
  }
}

/// Dynamic, extensible role template decoupled from identity names, backed by 9 atomic boolean permissions.
class MemberRoleConfig {
  const MemberRoleConfig({
    required this.id,
    required this.ledgerId,
    required this.name,
    required this.description,
    required this.canViewAllTransactions,
    required this.canViewTotalAssets,
    required this.canCreateTransaction,
    required this.canEditOwnTransaction,
    required this.canEditAllTransactions,
    required this.canTransfer,
    required this.canManageAccountsAndBudget,
    required this.canManageMembers,
    required this.isElderFriendlyMode,
  });

  final String id;
  final String ledgerId;
  final String name;
  final String description;
  final bool canViewAllTransactions;
  final bool canViewTotalAssets;
  final bool canCreateTransaction;
  final bool canEditOwnTransaction;
  final bool canEditAllTransactions;
  final bool canTransfer;
  final bool canManageAccountsAndBudget;
  final bool canManageMembers;
  final bool isElderFriendlyMode;

  /// Concise permission tags for UI chips.
  List<String> get activeCapabilityLabels {
    final labels = <String>[];
    if (isElderFriendlyMode) labels.add('长辈关怀');
    labels.add(canViewAllTransactions ? '看全账本' : '仅看本人');
    labels.add(canViewTotalAssets ? '看总资产' : '资产脱敏');
    if (canCreateTransaction) labels.add('可记账');
    if (canEditAllTransactions) {
      labels.add('可改全员');
    } else if (canEditOwnTransaction) {
      labels.add('仅改本人');
    } else {
      labels.add('防篡改');
    }
    if (canTransfer) labels.add('可转账');
    if (canManageAccountsAndBudget) labels.add('管账户预算');
    if (canManageMembers) labels.add('管成员权限');
    return labels;
  }

  MemberRoleConfig copyWith({
    String? id,
    String? ledgerId,
    String? name,
    String? description,
    bool? canViewAllTransactions,
    bool? canViewTotalAssets,
    bool? canCreateTransaction,
    bool? canEditOwnTransaction,
    bool? canEditAllTransactions,
    bool? canTransfer,
    bool? canManageAccountsAndBudget,
    bool? canManageMembers,
    bool? isElderFriendlyMode,
  }) {
    return MemberRoleConfig(
      id: id ?? this.id,
      ledgerId: ledgerId ?? this.ledgerId,
      name: name ?? this.name,
      description: description ?? this.description,
      canViewAllTransactions:
          canViewAllTransactions ?? this.canViewAllTransactions,
      canViewTotalAssets: canViewTotalAssets ?? this.canViewTotalAssets,
      canCreateTransaction: canCreateTransaction ?? this.canCreateTransaction,
      canEditOwnTransaction:
          canEditOwnTransaction ?? this.canEditOwnTransaction,
      canEditAllTransactions:
          canEditAllTransactions ?? this.canEditAllTransactions,
      canTransfer: canTransfer ?? this.canTransfer,
      canManageAccountsAndBudget:
          canManageAccountsAndBudget ?? this.canManageAccountsAndBudget,
      canManageMembers: canManageMembers ?? this.canManageMembers,
      isElderFriendlyMode: isElderFriendlyMode ?? this.isElderFriendlyMode,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'ledgerId': ledgerId,
        'name': name,
        'description': description,
        'canViewAllTransactions': canViewAllTransactions,
        'canViewTotalAssets': canViewTotalAssets,
        'canCreateTransaction': canCreateTransaction,
        'canEditOwnTransaction': canEditOwnTransaction,
        'canEditAllTransactions': canEditAllTransactions,
        'canTransfer': canTransfer,
        'canManageAccountsAndBudget': canManageAccountsAndBudget,
        'canManageMembers': canManageMembers,
        'isElderFriendlyMode': isElderFriendlyMode,
      };

  factory MemberRoleConfig.fromJson(Map<String, dynamic> json) {
    return MemberRoleConfig(
      id: json['id'] as String,
      ledgerId: json['ledgerId'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      canViewAllTransactions: json['canViewAllTransactions'] as bool? ?? true,
      canViewTotalAssets: json['canViewTotalAssets'] as bool? ?? true,
      canCreateTransaction: json['canCreateTransaction'] as bool? ?? true,
      canEditOwnTransaction: json['canEditOwnTransaction'] as bool? ?? true,
      canEditAllTransactions: json['canEditAllTransactions'] as bool? ?? false,
      canTransfer: json['canTransfer'] as bool? ?? false,
      canManageAccountsAndBudget:
          json['canManageAccountsAndBudget'] as bool? ?? false,
      canManageMembers: json['canManageMembers'] as bool? ?? false,
      isElderFriendlyMode: json['isElderFriendlyMode'] as bool? ?? false,
    );
  }
}

/// Space member binding a user identity to a role template, authorized account IDs, and optional spend limit.
class LedgerMember {
  const LedgerMember({
    required this.id,
    required this.ledgerId,
    required this.nickname,
    required this.roleConfigId,
    required this.avatarColorValue,
    required this.allowedAccountIds,
    this.monthlySpendLimit,
  });

  final String id;
  final String ledgerId;
  final String nickname;
  final String roleConfigId;
  final int avatarColorValue;
  final List<String> allowedAccountIds;
  final double? monthlySpendLimit;

  Color get avatarColor => Color(avatarColorValue);

  LedgerMember copyWith({
    String? id,
    String? ledgerId,
    String? nickname,
    String? roleConfigId,
    int? avatarColorValue,
    List<String>? allowedAccountIds,
    double? monthlySpendLimit,
    bool clearMonthlySpendLimit = false,
  }) {
    return LedgerMember(
      id: id ?? this.id,
      ledgerId: ledgerId ?? this.ledgerId,
      nickname: nickname ?? this.nickname,
      roleConfigId: roleConfigId ?? this.roleConfigId,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
      allowedAccountIds: allowedAccountIds ?? this.allowedAccountIds,
      monthlySpendLimit: clearMonthlySpendLimit
          ? null
          : (monthlySpendLimit ?? this.monthlySpendLimit),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'ledgerId': ledgerId,
        'nickname': nickname,
        'roleConfigId': roleConfigId,
        'avatarColorValue': avatarColorValue,
        'allowedAccountIds': allowedAccountIds,
        'monthlySpendLimit': monthlySpendLimit,
      };

  factory LedgerMember.fromJson(Map<String, dynamic> json) {
    return LedgerMember(
      id: json['id'] as String,
      ledgerId: json['ledgerId'] as String,
      nickname: json['nickname'] as String,
      roleConfigId: json['roleConfigId'] as String,
      avatarColorValue: json['avatarColorValue'] as int? ?? 0xFF3E6846,
      allowedAccountIds: (json['allowedAccountIds'] as List<dynamic>? ?? [])
          .map((e) => e as String)
          .toList(),
      monthlySpendLimit: (json['monthlySpendLimit'] as num?)?.toDouble(),
    );
  }
}
