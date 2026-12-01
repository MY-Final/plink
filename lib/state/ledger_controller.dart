import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/ledger_space_model.dart';
import '../models/time_dimension.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Top-level Isolate entry point for decoding large backup JSON strings.
Map<String, dynamic> _decodeBackupPayload(String raw) {
  return jsonDecode(raw) as Map<String, dynamic>;
}

/// Grouping model for daily transaction cards on the Bills tab.
class TransactionGroup {
  const TransactionGroup({
    required this.date,
    required this.label,
    required this.transactions,
    required this.totalExpense,
    required this.totalIncome,
  });

  final DateTime date;
  final String label;
  final List<TransactionModel> transactions;
  final double totalExpense;
  final double totalIncome;

  double get netAmount => totalIncome - totalExpense;
}

/// Category breakdown item for the Statistics Donut chart and progress bars.
class CategoryStatItem {
  const CategoryStatItem({
    required this.category,
    required this.amount,
    required this.ratio,
    required this.count,
  });

  final CategoryModel category;
  final double amount;
  final double ratio;
  final int count;
}

/// Member contribution breakdown item for shared-space Statistics.
class MemberStatItem {
  const MemberStatItem({
    required this.creatorId,
    required this.creatorName,
    required this.roleName,
    required this.avatarColor,
    required this.amount,
    required this.ratio,
    required this.count,
  });

  final String creatorId;
  final String creatorName;
  final String roleName;
  final Color avatarColor;
  final double amount;
  final double ratio;
  final int count;
}

/// AA equal-split settlement item for group pool spaces.
class AaSettlementItem {
  const AaSettlementItem({
    required this.memberId,
    required this.nickname,
    required this.roleName,
    required this.avatarColor,
    required this.paidAmount,
    required this.fairShare,
    required this.netBalance,
  });

  final String memberId;
  final String nickname;
  final String roleName;
  final Color avatarColor;
  final double paidAmount;
  final double fairShare;

  /// Positive means should receive back; negative means owes to pool.
  final double netBalance;
}

/// Central reactive state controller supporting multi-space isolation, dynamic role templates,
/// 9-flag atomic permission matrix, account-level isolation, and high-frequency ValueNotifiers.
class LedgerController extends ChangeNotifier {
  LedgerController({
    DateTime? referenceDate,
    this.enablePersistence = true,
  }) : _referenceDate = referenceDate ?? DateTime.now() {
    _selectedMonth = DateTime(_referenceDate.year, _referenceDate.month, 1);
    _initDemoData();
  }

  static const String _storageKey = 'plink_enterprise_state_v1';
  static const String transferCategoryId = 'cat_transfer';

  final bool enablePersistence;
  final DateTime _referenceDate;

  DateTime get now => _referenceDate;

  // High-frequency isolated notifiers
  final ValueNotifier<Color> seedColorNotifier =
      ValueNotifier<Color>(AppSeedTheme.sageGreen.seedColor);
  final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.system);
  final ValueNotifier<String?> wallpaperPathNotifier =
      ValueNotifier<String?>(null);
  final ValueNotifier<double> wallpaperOpacityNotifier =
      ValueNotifier<double>(0.16);
  final ValueNotifier<bool> isLoadingNotifier = ValueNotifier<bool>(false);

  int _lastLoadDurationMs = 0;
  int get lastLoadDurationMs => _lastLoadDurationMs;
  bool get isLoading => isLoadingNotifier.value;

  // Core multi-space collections
  List<LedgerSpace> _spaces = <LedgerSpace>[];
  List<MemberRoleConfig> _roles = <MemberRoleConfig>[];
  List<LedgerMember> _members = <LedgerMember>[];
  List<CategoryModel> _categories = <CategoryModel>[];
  List<AccountModel> _accounts = <AccountModel>[];
  List<TransactionModel> _transactions = <TransactionModel>[];

  late String _activeSpaceId;
  late String _activeMemberId;

  // View & Filter state
  late DateTime _selectedMonth;
  TimeDimension _timeDimension = TimeDimension.month;
  int _billingStartDay = 1;
  String? _selectedCategoryId;
  bool _privacyMode = false;

  // Profile & Lock state
  UserGender _gender = UserGender.secret;
  String? _avatarPath;

  // Security Lock
  AppLockType _lockType = AppLockType.none;
  String _lockSecret = '';
  bool _isLocked = false;

  // Memoized per-period caches invalidated by _dataVersion
  int _dataVersion = 0;
  int _cachedPeriodVersion = -1;
  List<TransactionModel> _cachedPeriodTransactions = const <TransactionModel>[];
  int _cachedGroupedVersion = -1;
  List<TransactionGroup> _cachedGroupedTransactions = const <TransactionGroup>[];
  final Map<TransactionType, ({int version, List<CategoryStatItem> items})>
      _cachedBreakdown =
      <TransactionType, ({int version, List<CategoryStatItem> items})>{};
  final Map<TransactionType, ({int version, List<MemberStatItem> items})>
      _cachedMemberBreakdown =
      <TransactionType, ({int version, List<MemberStatItem> items})>{};

  void _invalidateMemoCache() {
    _dataVersion++;
  }

  // ---- Basic Getters ----
  Color get seedColor => seedColorNotifier.value;
  ThemeMode get themeMode => themeModeNotifier.value;
  String? get wallpaperPath => wallpaperPathNotifier.value;
  double get wallpaperOpacity => wallpaperOpacityNotifier.value;

  DateTime get selectedMonth => _selectedMonth;
  TimeDimension get timeDimension => _timeDimension;
  int get billingStartDay => _billingStartDay;
  String? get selectedCategoryId => _selectedCategoryId;
  bool get privacyMode => _privacyMode;
  AppLockType get lockType => _lockType;
  bool get isLockEnabled => _lockType != AppLockType.none;
  bool get isLocked => _isLocked;

  // ---- Space, Member, & Role Getters ----
  List<LedgerSpace> get spaces => List.unmodifiable(_spaces);

  LedgerSpace get activeSpace => _spaces.firstWhere(
        (s) => s.id == _activeSpaceId,
        orElse: () => _spaces.first,
      );

  List<MemberRoleConfig> get activeSpaceRoles => _roles
      .where((r) => r.ledgerId == activeSpace.id)
      .toList(growable: false);

  List<LedgerMember> get activeSpaceMembers => _members
      .where((m) => m.ledgerId == activeSpace.id)
      .toList(growable: false);

  LedgerMember get activeMember {
    final spaceMembers = activeSpaceMembers;
    return spaceMembers.firstWhere(
      (m) => m.id == _activeMemberId,
      orElse: () => spaceMembers.first,
    );
  }

  MemberRoleConfig get activeRole => roleById(activeMember.roleConfigId);

  MemberRoleConfig roleById(String roleId) {
    return _roles.firstWhere(
      (r) => r.id == roleId,
      orElse: () => activeSpaceRoles.first,
    );
  }

  double get monthlyBudget => activeSpace.monthlyBudget;
  String get nickname => activeMember.nickname;
  UserGender get gender => _gender;
  String? get avatarPath => _avatarPath;

  String get seedColorLabel {
    final argb = seedColorNotifier.value.toARGB32();
    for (final preset in AppSeedTheme.values) {
      if (preset.seedColor.toARGB32() == argb) return preset.name;
    }
    return '自定义色相';
  }

  int get totalRecordedDays => totalTrackedDays;
  int get totalTransactionCount => totalSpaceTransactionsCount;
  int get totalCategoryCount => categories.length;

  void updateProfile({
    String? nickname,
    UserGender? gender,
    String? avatarPath,
    bool clearAvatarPath = false,
  }) {
    if (nickname != null && nickname.trim().isNotEmpty) {
      final idx = _members.indexWhere((m) => m.id == activeMember.id);
      if (idx >= 0) {
        _members[idx] = _members[idx].copyWith(nickname: nickname.trim());
      }
    }
    if (gender != null) _gender = gender;
    if (clearAvatarPath) {
      _avatarPath = null;
    } else if (avatarPath != null) {
      _avatarPath = avatarPath;
    }
    notifyListeners();
    _persistToDisk();
  }

  // ---- Account & Category Getters (Space-isolated + Account-level RBAC) ----
  List<AccountModel> get activeSpaceAccounts => _accounts
      .where((a) => a.ledgerId == activeSpace.id)
      .toList(growable: false);

  List<AccountModel> get visibleAccounts {
    final allowed = activeMember.allowedAccountIds;
    return activeSpaceAccounts
        .where((a) => allowed.contains(a.id))
        .toList(growable: false);
  }

  /// Kept for compatibility in picker sheets that show locked accounts as disabled.
  List<AccountModel> get accounts => activeSpaceAccounts;

  bool isAccountAllowed(String accountId) {
    return activeMember.allowedAccountIds.contains(accountId);
  }

  List<CategoryModel> get categories => _categories
      .where((c) => c.ledgerId == activeSpace.id)
      .toList(growable: false);

  List<CategoryModel> get expenseCategories => _categories
      .where(
        (c) =>
            c.ledgerId == activeSpace.id &&
            c.type == TransactionType.expense &&
            c.id != transferCategoryId,
      )
      .toList(growable: false);

  List<CategoryModel> get incomeCategories => _categories
      .where(
        (c) =>
            c.ledgerId == activeSpace.id &&
            c.type == TransactionType.income &&
            c.id != transferCategoryId,
      )
      .toList(growable: false);

  CategoryModel categoryById(String id) {
    if (id == transferCategoryId) {
      return const CategoryModel(
        id: transferCategoryId,
        ledgerId: 'system',
        name: '内部转账',
        type: TransactionType.transfer,
        iconKey: 'arrowLeftRight',
        containerColorValue: 0xFFE6ECF2,
        iconColorValue: 0xFF3E5166,
      );
    }
    return _categories.firstWhere(
      (c) => c.id == id && c.ledgerId == activeSpace.id,
      orElse: () => _categories.firstWhere(
        (c) => c.id == id,
        orElse: () => expenseCategories.isNotEmpty
            ? expenseCategories.first
            : _categories.first,
      ),
    );
  }

  AccountModel accountById(String id) {
    return _accounts.firstWhere(
      (a) => a.id == id,
      orElse: () => activeSpaceAccounts.isNotEmpty
          ? activeSpaceAccounts.first
          : _accounts.first,
    );
  }

  // ---- Atomic Permission Checks ----
  bool canViewTransaction(TransactionModel tx) {
    if (tx.ledgerId != activeSpace.id) return false;
    final role = activeRole;
    if (role.canViewAllTransactions) return true;
    return tx.creatorId == activeMember.id;
  }

  bool canEditTransaction(TransactionModel tx) {
    if (tx.ledgerId != activeSpace.id) return false;
    final role = activeRole;
    if (role.isElderFriendlyMode) return false;
    if (role.canEditAllTransactions) return true;
    return role.canEditOwnTransaction && tx.creatorId == activeMember.id;
  }

  bool canDeleteTransaction(TransactionModel tx) => canEditTransaction(tx);

  // ---- Period Range & Labels ----
  ({DateTime start, DateTime end}) get activePeriodRange {
    final y = _selectedMonth.year;
    final m = _selectedMonth.month;
    final d = _selectedMonth.day;

    switch (_timeDimension) {
      case TimeDimension.day:
        final start = DateTime(y, m, d);
        return (start: start, end: start.add(const Duration(days: 1)));
      case TimeDimension.week:
        final weekdayOffset = _selectedMonth.weekday - 1;
        final start = DateTime(y, m, d - weekdayOffset);
        return (start: start, end: start.add(const Duration(days: 7)));
      case TimeDimension.month:
        if (_billingStartDay <= 1) {
          return (start: DateTime(y, m, 1), end: DateTime(y, m + 1, 1));
        }
        final start = DateTime(y, m, _billingStartDay);
        final end = DateTime(y, m + 1, _billingStartDay);
        return (start: start, end: end);
      case TimeDimension.quarter:
        final qStartMonth = ((m - 1) ~/ 3) * 3 + 1;
        return (
          start: DateTime(y, qStartMonth, 1),
          end: DateTime(y, qStartMonth + 3, 1),
        );
      case TimeDimension.year:
        return (start: DateTime(y, 1, 1), end: DateTime(y + 1, 1, 1));
    }
  }

  String get activePeriodLabel {
    switch (_timeDimension) {
      case TimeDimension.day:
        return '${_selectedMonth.month}月${_selectedMonth.day}日';
      case TimeDimension.week:
        final range = activePeriodRange;
        final endInc = range.end.subtract(const Duration(days: 1));
        return '${range.start.month}/${range.start.day}-${endInc.month}/${endInc.day}';
      case TimeDimension.month:
        if (_billingStartDay <= 1) {
          return '${_selectedMonth.year}年 ${_selectedMonth.month}月';
        }
        final range = activePeriodRange;
        final endInclusive = range.end.subtract(const Duration(days: 1));
        return '${range.start.month}/${range.start.day}-${endInclusive.month}/${endInclusive.day}';
      case TimeDimension.quarter:
        final q = ((_selectedMonth.month - 1) ~/ 3) + 1;
        return '${_selectedMonth.year}年 Q$q';
      case TimeDimension.year:
        return '${_selectedMonth.year}年';
    }
  }

  bool get isCurrentPeriod {
    final now = _referenceDate;
    final range = activePeriodRange;
    return !now.isBefore(range.start) && now.isBefore(range.end);
  }

  void resetToCurrentPeriod() {
    final target = DateTime(_referenceDate.year, _referenceDate.month, 1);
    if (_selectedMonth == target) return;
    _selectedMonth = target;
    _selectedCategoryId = null;
    _invalidateMemoCache();
    notifyListeners();
  }

  void setSelectedMonth(DateTime month) {
    final target = DateTime(month.year, month.month, 1);
    if (_selectedMonth == target) return;
    _selectedMonth = target;
    _selectedCategoryId = null;
    _invalidateMemoCache();
    notifyListeners();
  }

  // ---- Visible Transactions & Stats (Memoized) ----
  List<TransactionModel> get monthTransactions {
    if (_cachedPeriodVersion == _dataVersion) {
      return _cachedPeriodTransactions;
    }
    final range = activePeriodRange;
    final list = _transactions
        .where(
          (tx) =>
              canViewTransaction(tx) &&
              !tx.dateTime.isBefore(range.start) &&
              tx.dateTime.isBefore(range.end),
        )
        .toList(growable: false)
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    _cachedPeriodVersion = _dataVersion;
    _cachedPeriodTransactions = list;
    return list;
  }

  List<TransactionModel> get filteredTransactions {
    final list = monthTransactions;
    if (_selectedCategoryId == null) return list;
    return list
        .where((tx) => tx.categoryId == _selectedCategoryId)
        .toList(growable: false);
  }

  List<TransactionGroup> get groupedTransactions {
    if (_cachedGroupedVersion == _dataVersion) {
      return _cachedGroupedTransactions;
    }
    final list = filteredTransactions;
    final grouped = <DateTime, List<TransactionModel>>{};
    for (final tx in list) {
      final dayKey =
          DateTime(tx.dateTime.year, tx.dateTime.month, tx.dateTime.day);
      grouped.putIfAbsent(dayKey, () => <TransactionModel>[]).add(tx);
    }
    final sortedDays = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final result = sortedDays.map((day) {
      final txs = grouped[day]!;
      double expense = 0;
      double income = 0;
      for (final tx in txs) {
        if (tx.type == TransactionType.expense) expense += tx.amount;
        if (tx.type == TransactionType.income) income += tx.amount;
      }
      return TransactionGroup(
        date: day,
        label: LedgerFormatters.formatGroupDate(day, _referenceDate),
        transactions: txs,
        totalExpense: expense,
        totalIncome: income,
      );
    }).toList(growable: false);
    _cachedGroupedVersion = _dataVersion;
    _cachedGroupedTransactions = result;
    return result;
  }

  double get monthExpense => monthTransactions
      .where((tx) => tx.type == TransactionType.expense)
      .fold(0.0, (sum, tx) => sum + tx.amount);

  double get monthIncome => monthTransactions
      .where((tx) => tx.type == TransactionType.income)
      .fold(0.0, (sum, tx) => sum + tx.amount);

  double get monthBalance => monthIncome - monthExpense;

  int get monthTransactionCount => monthTransactions.length;

  double get totalNetWorth =>
      visibleAccounts.fold(0.0, (sum, acc) => sum + acc.balance);

  double get totalNetAssets => totalNetWorth;

  double get positiveAssets => visibleAccounts
      .where((a) => a.balance > 0)
      .fold(0.0, (sum, a) => sum + a.balance);

  double get liabilities => visibleAccounts
      .where((a) => a.balance < 0)
      .fold(0.0, (sum, a) => sum + a.balance.abs());

  double get budgetUsageRatio {
    if (monthlyBudget <= 0) return 0;
    return (monthExpense / monthlyBudget).clamp(0.0, 1.0);
  }

  double get remainingBudget => monthlyBudget - monthExpense;

  int get totalSpaceTransactionsCount => _transactions
      .where((tx) => canViewTransaction(tx))
      .length;

  int get totalTrackedDays {
    final days = <DateTime>{};
    for (final tx in _transactions) {
      if (canViewTransaction(tx)) {
        days.add(DateTime(tx.dateTime.year, tx.dateTime.month, tx.dateTime.day));
      }
    }
    return days.length;
  }

  List<CategoryStatItem> categoryBreakdown(TransactionType type) {
    final cached = _cachedBreakdown[type];
    if (cached != null && cached.version == _dataVersion) {
      return cached.items;
    }
    final entries =
        monthTransactions.where((tx) => tx.type == type).toList(growable: false);
    final total = entries.fold(0.0, (sum, tx) => sum + tx.amount);
    if (total <= 0) {
      _cachedBreakdown[type] =
          (version: _dataVersion, items: const <CategoryStatItem>[]);
      return const <CategoryStatItem>[];
    }

    final map = <String, ({double sum, int count})>{};
    for (final tx in entries) {
      final prev = map[tx.categoryId];
      map[tx.categoryId] = (
        sum: (prev?.sum ?? 0) + tx.amount,
        count: (prev?.count ?? 0) + 1,
      );
    }

    final items = map.entries
        .map(
          (entry) => CategoryStatItem(
            category: categoryById(entry.key),
            amount: entry.value.sum,
            ratio: entry.value.sum / total,
            count: entry.value.count,
          ),
        )
        .toList(growable: false)
      ..sort((a, b) => b.amount.compareTo(a.amount));
    _cachedBreakdown[type] = (version: _dataVersion, items: items);
    return items;
  }

  List<MemberStatItem> memberBreakdown(TransactionType type) {
    final cached = _cachedMemberBreakdown[type];
    if (cached != null && cached.version == _dataVersion) {
      return cached.items;
    }
    final entries =
        monthTransactions.where((tx) => tx.type == type).toList(growable: false);
    final total = entries.fold(0.0, (sum, tx) => sum + tx.amount);
    if (total <= 0) {
      _cachedMemberBreakdown[type] =
          (version: _dataVersion, items: const <MemberStatItem>[]);
      return const <MemberStatItem>[];
    }

    final map = <String,
        ({
          String name,
          String roleName,
          int colorValue,
          double sum,
          int count,
        })>{};
    for (final tx in entries) {
      final prev = map[tx.creatorId];
      map[tx.creatorId] = (
        name: tx.creatorName,
        roleName: tx.creatorRoleName,
        colorValue: tx.creatorAvatarColorValue,
        sum: (prev?.sum ?? 0) + tx.amount,
        count: (prev?.count ?? 0) + 1,
      );
    }

    final items = map.entries
        .map(
          (e) => MemberStatItem(
            creatorId: e.key,
            creatorName: e.value.name,
            roleName: e.value.roleName,
            avatarColor: Color(e.value.colorValue),
            amount: e.value.sum,
            ratio: e.value.sum / total,
            count: e.value.count,
          ),
        )
        .toList(growable: false)
      ..sort((a, b) => b.amount.compareTo(a.amount));
    _cachedMemberBreakdown[type] = (version: _dataVersion, items: items);
    return items;
  }

  List<TransactionModel> searchAllTransactions(String query) {
    final trimmed = query.trim().toLowerCase();
    final visible = _transactions
        .where((tx) => canViewTransaction(tx))
        .toList(growable: false)
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    if (trimmed.isEmpty) return visible;

    final tokens = trimmed
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList(growable: false);

    return visible.where((tx) {
      final catName = categoryById(tx.categoryId).name.toLowerCase();
      final accName = accountById(tx.accountId).name.toLowerCase();
      final toAccName = tx.toAccountId != null
          ? accountById(tx.toAccountId!).name.toLowerCase()
          : '';
      final amtStr = tx.amount.toStringAsFixed(2);
      final amtIntStr = tx.amount.toStringAsFixed(0);
      final haystack =
          '${tx.title.toLowerCase()} $catName $accName $toAccName ${tx.creatorName.toLowerCase()} ${tx.creatorRoleName.toLowerCase()} $amtStr $amtIntStr';
      return tokens.every((token) => haystack.contains(token));
    }).toList(growable: false);
  }

  List<String> quickNoteSuggestions(String categoryId) {
    final name = categoryById(categoryId).name;
    if (name.contains('餐饮')) {
      return const ['午餐', '晚餐', '冰美式', '买菜', '外卖'];
    }
    if (name.contains('交通')) {
      return const ['地铁通勤', '打车', '加油', '高速费'];
    }
    if (name.contains('办公')) {
      return const ['办公用品', '云服务', '差旅费', '打印'];
    }
    if (name.contains('购物')) {
      return const ['日用品', '超市采买', '快递'];
    }
    return const ['日常开销', '报销', '备忘'];
  }

  // ---- Space & Perspective Switching ----
  double get activeMemberMonthExpense => monthTransactions
      .where(
        (tx) =>
            tx.type == TransactionType.expense &&
            tx.creatorId == activeMember.id,
      )
      .fold(0.0, (sum, tx) => sum + tx.amount);

  List<AaSettlementItem> get aaSettlements {
    final members = activeSpaceMembers;
    if (members.isEmpty) return const <AaSettlementItem>[];
    final expenses = monthTransactions
        .where((tx) => tx.type == TransactionType.expense)
        .toList(growable: false);
    final total = expenses.fold(0.0, (sum, tx) => sum + tx.amount);
    final share = total / members.length;

    final paidByMember = <String, double>{};
    for (final tx in expenses) {
      paidByMember[tx.creatorId] =
          (paidByMember[tx.creatorId] ?? 0.0) + tx.amount;
    }

    return members.map((m) {
      final paid = paidByMember[m.id] ?? 0.0;
      return AaSettlementItem(
        memberId: m.id,
        nickname: m.nickname,
        roleName: roleById(m.roleConfigId).name,
        avatarColor: m.avatarColor,
        paidAmount: paid,
        fairShare: share,
        netBalance: paid - share,
      );
    }).toList(growable: false)
      ..sort((a, b) => b.netBalance.compareTo(a.netBalance));
  }

  String formatAaSettlementText() {
    final items = aaSettlements;
    final total = monthExpense;
    final share = items.isEmpty ? 0.0 : total / items.length;
    final buf = StringBuffer()
      ..writeln('【${activeSpace.name}】$activePeriodLabel AA 均摊结算单')
      ..writeln(
        '总支出 ¥${LedgerFormatters.formatAmount(total)} · ${items.length} 人人均 ¥${LedgerFormatters.formatAmount(share)}',
      );
    for (final item in items) {
      final status = item.netBalance >= 0.01
          ? '应收回 ¥${LedgerFormatters.formatAmount(item.netBalance)}'
          : item.netBalance <= -0.01
              ? '应补交 ¥${LedgerFormatters.formatAmount(item.netBalance.abs())}'
              : '已结清';
      buf.writeln(
        '• ${item.nickname}（垫付 ¥${LedgerFormatters.formatAmount(item.paidAmount)}）→ $status',
      );
    }
    return buf.toString().trim();
  }

  void _syncSpaceVisualTheme() {
    final space = activeSpace;
    seedColorNotifier.value = space.color;
    wallpaperPathNotifier.value = space.coverImagePath;
  }

  void switchSpace(String spaceId) {
    if (_activeSpaceId == spaceId) return;
    if (!_spaces.any((s) => s.id == spaceId)) return;
    _activeSpaceId = spaceId;
    final members = activeSpaceMembers;
    _activeMemberId = members.first.id;
    _selectedCategoryId = null;
    _syncSpaceVisualTheme();
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
  }

  void updateSpaceAppearance({
    String? name,
    int? colorValue,
    String? coverImagePath,
    bool clearCoverImage = false,
    double? savingsGoal,
    bool clearSavingsGoal = false,
  }) {
    final idx = _spaces.indexWhere((s) => s.id == activeSpace.id);
    if (idx < 0) return;
    _spaces[idx] = _spaces[idx].copyWith(
      name: (name != null && name.trim().isNotEmpty) ? name.trim() : null,
      colorValue: colorValue,
      coverImagePath: coverImagePath,
      clearCoverImage: clearCoverImage,
      savingsGoal: savingsGoal,
      clearSavingsGoal: clearSavingsGoal,
    );
    _syncSpaceVisualTheme();
    notifyListeners();
    _persistToDisk();
  }

  void switchPerspective(String memberId) {
    final member = activeSpaceMembers.where((m) => m.id == memberId).firstOrNull;
    if (member == null || _activeMemberId == memberId) return;
    _activeMemberId = memberId;
    _selectedCategoryId = null;
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
  }

  LedgerSpace createSpace({
    required String name,
    required LedgerSpaceType type,
    required double monthlyBudget,
    required int colorValue,
    String? coverImagePath,
    double? savingsGoal,
  }) {
    final spaceId = 'space_${DateTime.now().microsecondsSinceEpoch}';
    final space = LedgerSpace(
      id: spaceId,
      name: name.trim().isEmpty ? type.label : name.trim(),
      type: type,
      monthlyBudget: monthlyBudget <= 0 ? 5000 : monthlyBudget,
      colorValue: colorValue,
      createdAt: DateTime.now(),
      coverImagePath: coverImagePath,
      savingsGoal: (savingsGoal != null && savingsGoal > 0) ? savingsGoal : null,
    );
    _spaces.add(space);

    final adminRole = MemberRoleConfig(
      id: 'role_${spaceId}_admin',
      ledgerId: spaceId,
      name: '空间管理员',
      description: '拥有该空间全部管理与记账权限',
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
    _roles.add(adminRole);

    final defaultAcc = AccountModel(
      id: 'acc_${spaceId}_default',
      ledgerId: spaceId,
      name: '默认现金账户',
      subtitle: '日常收支',
      balance: 0,
      iconKey: 'wallet',
      containerColorValue: 0xFFDDF0FF,
      iconColorValue: 0xFF00639B,
    );
    _accounts.add(defaultAcc);

    final creator = LedgerMember(
      id: 'mem_${spaceId}_owner',
      ledgerId: spaceId,
      nickname: '我',
      roleConfigId: adminRole.id,
      avatarColorValue: colorValue,
      allowedAccountIds: <String>[defaultAcc.id],
    );
    _members.add(creator);

    _categories.addAll(_buildDefaultCategoriesForSpace(spaceId));

    _activeSpaceId = spaceId;
    _activeMemberId = creator.id;
    _selectedCategoryId = null;
    _syncSpaceVisualTheme();
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
    return space;
  }

  // ---- Dynamic Role & Member Governance ----
  MemberRoleConfig saveRoleConfig(MemberRoleConfig config) {
    final idx = _roles.indexWhere((r) => r.id == config.id);
    if (idx >= 0) {
      _roles[idx] = config;
    } else {
      _roles.add(config);
    }
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
    return config;
  }

  LedgerMember saveMember(LedgerMember member) {
    final idx = _members.indexWhere((m) => m.id == member.id);
    if (idx >= 0) {
      _members[idx] = member;
    } else {
      _members.add(member);
    }
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
    return member;
  }

  // ---- Period & Filter Actions ----
  void shiftPeriod(int delta) {
    switch (_timeDimension) {
      case TimeDimension.day:
        _selectedMonth = _selectedMonth.add(Duration(days: delta));
      case TimeDimension.week:
        _selectedMonth = _selectedMonth.add(Duration(days: delta * 7));
      case TimeDimension.month:
        _selectedMonth =
            DateTime(_selectedMonth.year, _selectedMonth.month + delta, 1);
      case TimeDimension.quarter:
        _selectedMonth =
            DateTime(_selectedMonth.year, _selectedMonth.month + delta * 3, 1);
      case TimeDimension.year:
        _selectedMonth =
            DateTime(_selectedMonth.year + delta, _selectedMonth.month, 1);
    }
    _selectedCategoryId = null;
    _invalidateMemoCache();
    notifyListeners();
  }

  void setTimeDimension(TimeDimension dimension) {
    if (_timeDimension == dimension) return;
    _timeDimension = dimension;
    _selectedCategoryId = null;
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
  }

  void setBillingStartDay(int day) {
    final clamped = day.clamp(1, 28);
    if (_billingStartDay == clamped) return;
    _billingStartDay = clamped;
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
  }

  void setSelectedCategory(String? categoryId) {
    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = null;
    } else {
      _selectedCategoryId = categoryId;
    }
    _invalidateMemoCache();
    notifyListeners();
  }

  void togglePrivacyMode() {
    _privacyMode = !_privacyMode;
    notifyListeners();
    _persistToDisk();
  }

  void setMonthlyBudget(double budget) {
    if (!activeRole.canManageAccountsAndBudget) return;
    if (budget <= 0) return;
    final idx = _spaces.indexWhere((s) => s.id == activeSpace.id);
    if (idx >= 0) {
      _spaces[idx] = _spaces[idx].copyWith(monthlyBudget: budget);
      notifyListeners();
      _persistToDisk();
    }
  }

  // ---- Theme & Wallpaper ----
  void setSeedColor(Color color, {bool persist = true}) {
    if (seedColorNotifier.value.toARGB32() == color.toARGB32()) return;
    seedColorNotifier.value = color;
    if (persist) _persistToDisk();
  }

  void commitSeedColor() => _persistToDisk();

  void setThemeMode(ThemeMode mode) {
    if (themeModeNotifier.value == mode) return;
    themeModeNotifier.value = mode;
    _persistToDisk();
  }

  void setWallpaperPath(String? path) {
    wallpaperPathNotifier.value = path;
    _persistToDisk();
  }

  void setWallpaperOpacity(double opacity, {bool persist = true}) {
    wallpaperOpacityNotifier.value = opacity.clamp(0.05, 0.45);
    if (persist) _persistToDisk();
  }

  void commitWallpaperOpacity() => _persistToDisk();

  // ---- Security Lock ----
  void enablePinLock(String pin) {
    _lockType = AppLockType.pin;
    _lockSecret = pin;
    _isLocked = false;
    notifyListeners();
    _persistToDisk();
  }

  void enablePatternLock(String pattern) {
    _lockType = AppLockType.pattern;
    _lockSecret = pattern;
    _isLocked = false;
    notifyListeners();
    _persistToDisk();
  }

  void enableBiometricLock() {
    _lockType = AppLockType.biometric;
    _lockSecret = '';
    _isLocked = false;
    notifyListeners();
    _persistToDisk();
  }

  void disableLock() {
    _lockType = AppLockType.none;
    _lockSecret = '';
    _isLocked = false;
    notifyListeners();
    _persistToDisk();
  }

  void lock() {
    if (_lockType == AppLockType.none || _isLocked) return;
    _isLocked = true;
    notifyListeners();
  }

  bool verifyLockSecret(String input) {
    if (_lockType == AppLockType.none) return true;
    if (input == _lockSecret) {
      _isLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  void unlock() {
    _isLocked = false;
    notifyListeners();
  }

  void unlockWithBiometrics() => unlock();

  // ---- Custom Category CRUD ----
  CategoryModel addCustomCategory({
    required String name,
    required TransactionType type,
    required String iconKey,
    CategoryColorSwatch? swatch,
    int? containerColorValue,
    int? iconColorValue,
  }) {
    final cColor =
        swatch?.containerColor.toARGB32() ?? containerColorValue ?? 0xFFE3F2DC;
    final iColor =
        swatch?.iconColor.toARGB32() ?? iconColorValue ?? 0xFF235224;
    final category = CategoryModel(
      id: 'cat_custom_${DateTime.now().microsecondsSinceEpoch}',
      ledgerId: activeSpace.id,
      name: name.trim(),
      type: type,
      iconKey: iconKey,
      containerColorValue: cColor,
      iconColorValue: iColor,
      isCustom: true,
    );
    _categories.add(category);
    notifyListeners();
    _persistToDisk();
    return category;
  }

  bool deleteCustomCategory(String id) {
    final idx = _categories.indexWhere(
      (c) => c.id == id && c.ledgerId == activeSpace.id && c.isCustom,
    );
    if (idx < 0) return false;
    _categories.removeAt(idx);
    if (_selectedCategoryId == id) _selectedCategoryId = null;
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
    return true;
  }

  // ---- Account CRUD ----
  AccountModel addAccount({
    required String name,
    required String subtitle,
    required double balance,
    required String iconKey,
    CategoryColorSwatch? swatch,
    int? containerColorValue,
    int? iconColorValue,
  }) {
    final cColor =
        swatch?.containerColor.toARGB32() ?? containerColorValue ?? 0xFFDDF0FF;
    final iColor =
        swatch?.iconColor.toARGB32() ?? iconColorValue ?? 0xFF00639B;
    final account = AccountModel(
      id: 'acc_${DateTime.now().microsecondsSinceEpoch}',
      ledgerId: activeSpace.id,
      name: name.trim(),
      subtitle: subtitle.trim().isEmpty ? '个人资产' : subtitle.trim(),
      balance: balance,
      iconKey: iconKey,
      containerColorValue: cColor,
      iconColorValue: iColor,
    );
    _accounts.add(account);

    // Grant access to the creator and any admin role members in the space
    for (int i = 0; i < _members.length; i++) {
      final m = _members[i];
      if (m.ledgerId != activeSpace.id) continue;
      final r = roleById(m.roleConfigId);
      if (m.id == activeMember.id || r.canManageAccountsAndBudget) {
        if (!m.allowedAccountIds.contains(account.id)) {
          _members[i] = m.copyWith(
            allowedAccountIds: <String>[...m.allowedAccountIds, account.id],
          );
        }
      }
    }

    notifyListeners();
    _persistToDisk();
    return account;
  }

  bool deleteAccount(String id) {
    if (activeSpaceAccounts.length <= 1) return false;
    final idx = _accounts.indexWhere((a) => a.id == id);
    if (idx < 0) return false;
    _accounts.removeAt(idx);
    for (int i = 0; i < _members.length; i++) {
      final m = _members[i];
      if (m.allowedAccountIds.contains(id)) {
        _members[i] = m.copyWith(
          allowedAccountIds:
              m.allowedAccountIds.where((aid) => aid != id).toList(),
        );
      }
    }
    notifyListeners();
    _persistToDisk();
    return true;
  }

  bool updateAccount(AccountModel updated) {
    final idx = _accounts.indexWhere((a) => a.id == updated.id);
    if (idx < 0) return false;
    _accounts[idx] = updated;
    notifyListeners();
    _persistToDisk();
    return true;
  }

  // ---- Transaction CRUD + Balance Sync ----
  void _applyBalanceDelta(TransactionModel tx, {required int multiplier}) {
    final fromIdx = _accounts.indexWhere((a) => a.id == tx.accountId);
    if (fromIdx < 0) return;

    switch (tx.type) {
      case TransactionType.expense:
        _accounts[fromIdx] = _accounts[fromIdx].copyWith(
          balance: _accounts[fromIdx].balance - tx.amount * multiplier,
        );
      case TransactionType.income:
        _accounts[fromIdx] = _accounts[fromIdx].copyWith(
          balance: _accounts[fromIdx].balance + tx.amount * multiplier,
        );
      case TransactionType.transfer:
        _accounts[fromIdx] = _accounts[fromIdx].copyWith(
          balance: _accounts[fromIdx].balance - tx.amount * multiplier,
        );
        if (tx.toAccountId != null) {
          final toIdx = _accounts.indexWhere((a) => a.id == tx.toAccountId);
          if (toIdx >= 0) {
            _accounts[toIdx] = _accounts[toIdx].copyWith(
              balance: _accounts[toIdx].balance + tx.amount * multiplier,
            );
          }
        }
    }
  }

  TransactionModel addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required String accountId,
    String? toAccountId,
    DateTime? dateTime,
  }) {
    final resolvedCategoryId =
        type == TransactionType.transfer ? transferCategoryId : categoryId;
    final cleanTitle = title.trim().isEmpty
        ? (type == TransactionType.transfer
            ? '${accountById(accountId).name} → ${accountById(toAccountId ?? accountId).name}'
            : categoryById(resolvedCategoryId).name)
        : title.trim();

    final tx = TransactionModel(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      ledgerId: activeSpace.id,
      title: cleanTitle,
      amount: amount,
      type: type,
      categoryId: resolvedCategoryId,
      accountId: accountId,
      toAccountId: type == TransactionType.transfer ? toAccountId : null,
      dateTime: dateTime ?? DateTime.now(),
      creatorId: activeMember.id,
      creatorName: activeMember.nickname,
      creatorRoleName: activeRole.name,
      creatorAvatarColorValue: activeMember.avatarColorValue,
    );

    _transactions.add(tx);
    _applyBalanceDelta(tx, multiplier: 1);
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
    return tx;
  }

  TransactionModel? updateTransaction(TransactionModel updated) {
    final idx = _transactions.indexWhere((t) => t.id == updated.id);
    if (idx < 0) return null;
    final oldTx = _transactions[idx];
    if (!canEditTransaction(oldTx)) return null;

    _applyBalanceDelta(oldTx, multiplier: -1);
    final resolvedCatId = updated.type == TransactionType.transfer
        ? transferCategoryId
        : updated.categoryId;
    final normalized = updated.copyWith(
      categoryId: resolvedCatId,
      title: updated.title.trim().isEmpty
          ? (updated.type == TransactionType.transfer
              ? '${accountById(updated.accountId).name} → ${accountById(updated.toAccountId ?? updated.accountId).name}'
              : categoryById(resolvedCatId).name)
          : updated.title.trim(),
    );
    _transactions[idx] = normalized;
    _applyBalanceDelta(normalized, multiplier: 1);
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
    return normalized;
  }

  TransactionModel? deleteTransaction(String id) {
    final idx = _transactions.indexWhere((tx) => tx.id == id);
    if (idx < 0) return null;
    final removed = _transactions[idx];
    if (!canDeleteTransaction(removed)) return null;

    _transactions.removeAt(idx);
    _applyBalanceDelta(removed, multiplier: -1);
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
    return removed;
  }

  void restoreTransaction(TransactionModel tx) {
    if (_transactions.any((e) => e.id == tx.id)) return;
    _transactions.add(tx);
    _applyBalanceDelta(tx, multiplier: 1);
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
  }

  // ---- Export CSV (Perspective-Aware) ----
  String exportCsv() {
    final buffer = StringBuffer()
      ..writeln('账本空间,时间,类型,分类,账户,转入账户,金额,记录人,角色,备注');
    final visible = _transactions
        .where((tx) => canViewTransaction(tx))
        .toList(growable: false)
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

    for (final tx in visible) {
      final cat = categoryById(tx.categoryId).name;
      final acc = accountById(tx.accountId).name;
      final toAcc =
          tx.toAccountId != null ? accountById(tx.toAccountId!).name : '';
      final timeStr =
          '${tx.dateTime.year}-${tx.dateTime.month.toString().padLeft(2, '0')}-${tx.dateTime.day.toString().padLeft(2, '0')} ${LedgerFormatters.formatTime(tx.dateTime)}';
      final escapedTitle = tx.title.replaceAll('"', '""');
      buffer.writeln(
        '"${activeSpace.name}",$timeStr,${tx.type.label},$cat,$acc,$toAcc,${tx.amount.toStringAsFixed(2)},${tx.creatorName},${tx.creatorRoleName},"$escapedTitle"',
      );
    }
    return buffer.toString();
  }

  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'version': 2,
      'activeSpaceId': _activeSpaceId,
      'activeMemberId': _activeMemberId,
      'billingStartDay': _billingStartDay,
      'timeDimension': _timeDimension.name,
      'privacyMode': _privacyMode,
      'seedColorValue': seedColorNotifier.value.toARGB32(),
      'themeMode': themeModeNotifier.value.name,
      'wallpaperPath': wallpaperPathNotifier.value,
      'wallpaperOpacity': wallpaperOpacityNotifier.value,
      'lockType': _lockType.name,
      'lockSecret': _lockSecret,
      'spaces': _spaces.map((e) => e.toJson()).toList(),
      'roles': _roles.map((e) => e.toJson()).toList(),
      'members': _members.map((e) => e.toJson()).toList(),
      'categories': _categories.map((e) => e.toJson()).toList(),
      'accounts': _accounts.map((e) => e.toJson()).toList(),
      'transactions': _transactions.map((e) => e.toJson()).toList(),
    });
  }

  // ---- Persistence & Stress Test ----
  Future<void> loadFromDisk() async {
    if (!enablePersistence) return;
    isLoadingNotifier.value = true;
    final sw = Stopwatch()..start();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return;

      final map = raw.length > 32768
          ? await compute(_decodeBackupPayload, raw)
          : jsonDecode(raw) as Map<String, dynamic>;
      _applyDecodedMap(map);
    } catch (_) {
      // Fall back to demo data if corrupted
    } finally {
      sw.stop();
      _lastLoadDurationMs = sw.elapsedMilliseconds;
      isLoadingNotifier.value = false;
      notifyListeners();
    }
  }

  bool importBackupJson(String raw) {
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (!_applyDecodedMap(map)) return false;
      notifyListeners();
      _persistToDisk();
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _applyDecodedMap(Map<String, dynamic> map) {
    final rawSpaces = map['spaces'];
    final rawRoles = map['roles'];
    final rawMembers = map['members'];
    final rawCategories = map['categories'];
    final rawAccounts = map['accounts'];
    final rawTransactions = map['transactions'];

    if (rawSpaces is! List ||
        rawRoles is! List ||
        rawMembers is! List ||
        rawCategories is! List ||
        rawAccounts is! List ||
        rawTransactions is! List) {
      return false;
    }

    final parsedSpaces = rawSpaces
        .map((e) => LedgerSpace.fromJson(e as Map<String, dynamic>))
        .toList();
    final parsedRoles = rawRoles
        .map((e) => MemberRoleConfig.fromJson(e as Map<String, dynamic>))
        .toList();
    final parsedMembers = rawMembers
        .map((e) => LedgerMember.fromJson(e as Map<String, dynamic>))
        .toList();
    final parsedCategories = rawCategories
        .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final parsedAccounts = rawAccounts
        .map((e) => AccountModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final parsedTransactions = rawTransactions
        .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();

    if (parsedSpaces.isEmpty || parsedRoles.isEmpty || parsedMembers.isEmpty) {
      return false;
    }

    _spaces = parsedSpaces;
    _roles = parsedRoles;
    _members = parsedMembers;
    _categories = parsedCategories;
    _accounts = parsedAccounts;
    _transactions = parsedTransactions;

    final savedSpaceId = map['activeSpaceId'] as String?;
    _activeSpaceId = _spaces.any((s) => s.id == savedSpaceId)
        ? savedSpaceId!
        : _spaces.first.id;
    final savedMemberId = map['activeMemberId'] as String?;
    _activeMemberId = activeSpaceMembers.any((m) => m.id == savedMemberId)
        ? savedMemberId!
        : activeSpaceMembers.first.id;

    final startDay = map['billingStartDay'];
    if (startDay is int) _billingStartDay = startDay.clamp(1, 28);

    final dimName = map['timeDimension'];
    if (dimName is String) {
      for (final d in TimeDimension.values) {
        if (d.name == dimName) {
          _timeDimension = d;
          break;
        }
      }
    }

    final privacy = map['privacyMode'];
    if (privacy is bool) _privacyMode = privacy;

    final seedColorValue = map['seedColorValue'];
    if (seedColorValue is int) seedColorNotifier.value = Color(seedColorValue);

    final modeName = map['themeMode'];
    if (modeName is String) {
      for (final mode in ThemeMode.values) {
        if (mode.name == modeName) {
          themeModeNotifier.value = mode;
          break;
        }
      }
    }

    final wpPath = map['wallpaperPath'];
    wallpaperPathNotifier.value = wpPath is String ? wpPath : null;

    final wpOpacity = map['wallpaperOpacity'];
    if (wpOpacity is num) {
      wallpaperOpacityNotifier.value = wpOpacity.toDouble().clamp(0.05, 0.45);
    }

    final lockName = map['lockType'];
    if (lockName is String) {
      for (final lt in AppLockType.values) {
        if (lt.name == lockName) {
          _lockType = lt;
          break;
        }
      }
    }
    _lockSecret = map['lockSecret'] as String? ?? '';
    _isLocked = _lockType != AppLockType.none;

    _invalidateMemoCache();
    return true;
  }

  Future<void> _persistToDisk() async {
    if (!enablePersistence) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, exportBackupJson());
    } catch (_) {
      // Ignore persistence failures
    }
  }

  void resetDemoData() {
    _selectedCategoryId = null;
    _initDemoData();
    notifyListeners();
    _persistToDisk();
  }

  void generateStressTestTransactions({int count = 1000}) {
    final rng = math.Random(42);
    final expCats = expenseCategories;
    final incCats = incomeCategories;
    final accs = activeSpaceAccounts;
    final members = activeSpaceMembers;
    if (expCats.isEmpty || accs.isEmpty || members.isEmpty) return;

    final now = _referenceDate;
    final sampleTitles = <String>[
      '瑞幸冰美式',
      '午餐便当',
      '地铁通勤',
      '盒马采买',
      '打车出行',
      '办公用品',
      '云服务续费',
      '差旅报销',
    ];

    final generated = List<TransactionModel>.generate(count, (i) {
      final isIncome = i % 10 == 0 && incCats.isNotEmpty;
      final cat = isIncome
          ? incCats[rng.nextInt(incCats.length)]
          : expCats[rng.nextInt(expCats.length)];
      final acc = accs[rng.nextInt(accs.length)];
      final mem = members[rng.nextInt(members.length)];
      final role = roleById(mem.roleConfigId);
      final dayOffset = rng.nextInt(90);
      final date = DateTime(
        now.year,
        now.month,
        now.day - dayOffset,
        8 + rng.nextInt(14),
        rng.nextInt(60),
      );
      return TransactionModel(
        id: 'stress_${now.microsecondsSinceEpoch}_$i',
        ledgerId: activeSpace.id,
        title: sampleTitles[rng.nextInt(sampleTitles.length)],
        amount: ((rng.nextDouble() * 180) + 6).roundToDouble(),
        type: isIncome ? TransactionType.income : TransactionType.expense,
        categoryId: cat.id,
        accountId: acc.id,
        dateTime: date,
        creatorId: mem.id,
        creatorName: mem.nickname,
        creatorRoleName: role.name,
        creatorAvatarColorValue: mem.avatarColorValue,
      );
    });

    _transactions.addAll(generated);
    _invalidateMemoCache();
    notifyListeners();
    _persistToDisk();
  }

  // ---- Built-in 3 Multi-Scenario Demo Spaces ----
  List<CategoryModel> _buildDefaultCategoriesForSpace(String spaceId) {
    return <CategoryModel>[
      CategoryModel(
        id: '${spaceId}_cat_food',
        ledgerId: spaceId,
        name: '餐饮',
        type: TransactionType.expense,
        iconKey: 'utensils',
        containerColorValue: 0xFFE3F2DC,
        iconColorValue: 0xFF235224,
      ),
      CategoryModel(
        id: '${spaceId}_cat_transport',
        ledgerId: spaceId,
        name: '交通',
        type: TransactionType.expense,
        iconKey: 'bus',
        containerColorValue: 0xFFDDF0FF,
        iconColorValue: 0xFF00639B,
      ),
      CategoryModel(
        id: '${spaceId}_cat_shopping',
        ledgerId: spaceId,
        name: '购物',
        type: TransactionType.expense,
        iconKey: 'shoppingBag',
        containerColorValue: 0xFFEFE4FF,
        iconColorValue: 0xFF5D3A9B,
      ),
      CategoryModel(
        id: '${spaceId}_cat_fun',
        ledgerId: spaceId,
        name: '娱乐',
        type: TransactionType.expense,
        iconKey: 'clapperboard',
        containerColorValue: 0xFFFFE5EE,
        iconColorValue: 0xFF9C2955,
      ),
      CategoryModel(
        id: '${spaceId}_cat_home',
        ledgerId: spaceId,
        name: '居家',
        type: TransactionType.expense,
        iconKey: 'home',
        containerColorValue: 0xFFE2F4EA,
        iconColorValue: 0xFF1B6E44,
      ),
      CategoryModel(
        id: '${spaceId}_cat_health',
        ledgerId: spaceId,
        name: '医疗',
        type: TransactionType.expense,
        iconKey: 'heartPulse',
        containerColorValue: 0xFFFFE7D9,
        iconColorValue: 0xFF9E421B,
      ),
      CategoryModel(
        id: '${spaceId}_cat_office',
        ledgerId: spaceId,
        name: '办公',
        type: TransactionType.expense,
        iconKey: 'briefcase',
        containerColorValue: 0xFFE5ECFF,
        iconColorValue: 0xFF284EA7,
      ),
      CategoryModel(
        id: '${spaceId}_cat_salary',
        ledgerId: spaceId,
        name: '薪资',
        type: TransactionType.income,
        iconKey: 'briefcase',
        containerColorValue: 0xFFE2F4EA,
        iconColorValue: 0xFF1B6E44,
      ),
      CategoryModel(
        id: '${spaceId}_cat_invest',
        ledgerId: spaceId,
        name: '回款',
        type: TransactionType.income,
        iconKey: 'trendingUp',
        containerColorValue: 0xFFFFF0C7,
        iconColorValue: 0xFF7A5600,
      ),
      CategoryModel(
        id: '${spaceId}_cat_gift',
        ledgerId: spaceId,
        name: '红包',
        type: TransactionType.income,
        iconKey: 'gift',
        containerColorValue: 0xFFFFE5EE,
        iconColorValue: 0xFF9C2955,
      ),
    ];
  }

  void _initDemoData() {
    final now = _referenceDate;
    final y = now.year;
    final m = now.month;
    final d = now.day;

    const famId = 'space_family';
    const comId = 'space_company';
    const poolId = 'space_pool';

    _spaces = <LedgerSpace>[
      LedgerSpace(
        id: famId,
        name: '温馨大家庭',
        type: LedgerSpaceType.family,
        monthlyBudget: 12000,
        colorValue: AppSeedTheme.sageGreen.seedColor.toARGB32(),
        createdAt: DateTime(y, m, 1),
      ),
      LedgerSpace(
        id: comId,
        name: '星辰科技财务账',
        type: LedgerSpaceType.company,
        monthlyBudget: 80000,
        colorValue: AppSeedTheme.seaSaltIndigo.seedColor.toARGB32(),
        createdAt: DateTime(y, m, 1),
      ),
      LedgerSpace(
        id: poolId,
        name: '川西自驾集体公费',
        type: LedgerSpaceType.groupPool,
        monthlyBudget: 15000,
        colorValue: AppSeedTheme.terracottaOrange.seedColor.toARGB32(),
        createdAt: DateTime(y, m, 1),
        savingsGoal: 15000,
      ),
    ];

    _roles = <MemberRoleConfig>[
      // 1. 温馨大家庭 Roles
      const MemberRoleConfig(
        id: 'role_fam_manager',
        ledgerId: famId,
        name: '家庭总管',
        description: '管理家庭预算、所有账户及成员权限',
        canViewAllTransactions: true,
        canViewTotalAssets: true,
        canCreateTransaction: true,
        canEditOwnTransaction: true,
        canEditAllTransactions: true,
        canTransfer: true,
        canManageAccountsAndBudget: true,
        canManageMembers: true,
        isElderFriendlyMode: false,
      ),
      const MemberRoleConfig(
        id: 'role_fam_parent',
        ledgerId: famId,
        name: '家长',
        description: '查看全账本与家庭资产，记录日常开销',
        canViewAllTransactions: true,
        canViewTotalAssets: true,
        canCreateTransaction: true,
        canEditOwnTransaction: true,
        canEditAllTransactions: false,
        canTransfer: true,
        canManageAccountsAndBudget: false,
        canManageMembers: false,
        isElderFriendlyMode: false,
      ),
      const MemberRoleConfig(
        id: 'role_fam_elder',
        ledgerId: famId,
        name: '长辈关怀',
        description: '只读大字防误触视图，清晰查看家庭流水',
        canViewAllTransactions: true,
        canViewTotalAssets: true,
        canCreateTransaction: false,
        canEditOwnTransaction: false,
        canEditAllTransactions: false,
        canTransfer: false,
        canManageAccountsAndBudget: false,
        canManageMembers: false,
        isElderFriendlyMode: true,
      ),
      const MemberRoleConfig(
        id: 'role_fam_kid',
        ledgerId: famId,
        name: '零花钱受限',
        description: '仅看与管理自己的零花钱账户及消费流水',
        canViewAllTransactions: false,
        canViewTotalAssets: false,
        canCreateTransaction: true,
        canEditOwnTransaction: true,
        canEditAllTransactions: false,
        canTransfer: false,
        canManageAccountsAndBudget: false,
        canManageMembers: false,
        isElderFriendlyMode: false,
      ),

      // 2. 星辰科技财务账 Roles
      const MemberRoleConfig(
        id: 'role_com_boss',
        ledgerId: comId,
        name: '企业主',
        description: '查看企业总资金与全部经营流水，掌控权限',
        canViewAllTransactions: true,
        canViewTotalAssets: true,
        canCreateTransaction: true,
        canEditOwnTransaction: true,
        canEditAllTransactions: true,
        canTransfer: true,
        canManageAccountsAndBudget: true,
        canManageMembers: true,
        isElderFriendlyMode: false,
      ),
      const MemberRoleConfig(
        id: 'role_com_cfo',
        ledgerId: comId,
        name: '财务主管',
        description: '审核与修正全员账目、管理公司预算与账户',
        canViewAllTransactions: true,
        canViewTotalAssets: true,
        canCreateTransaction: true,
        canEditOwnTransaction: true,
        canEditAllTransactions: true,
        canTransfer: true,
        canManageAccountsAndBudget: true,
        canManageMembers: false,
        isElderFriendlyMode: false,
      ),
      const MemberRoleConfig(
        id: 'role_com_cashier',
        ledgerId: comId,
        name: '出纳专员',
        description: '操作企业支付宝与备用金，不可篡改他人流水',
        canViewAllTransactions: true,
        canViewTotalAssets: true,
        canCreateTransaction: true,
        canEditOwnTransaction: true,
        canEditAllTransactions: false,
        canTransfer: true,
        canManageAccountsAndBudget: false,
        canManageMembers: false,
        isElderFriendlyMode: false,
      ),
      const MemberRoleConfig(
        id: 'role_com_staff',
        ledgerId: comId,
        name: '业务报销员',
        description: '仅看个人提交的报销流水，企业总资产脱敏',
        canViewAllTransactions: false,
        canViewTotalAssets: false,
        canCreateTransaction: true,
        canEditOwnTransaction: true,
        canEditAllTransactions: false,
        canTransfer: false,
        canManageAccountsAndBudget: false,
        canManageMembers: false,
        isElderFriendlyMode: false,
      ),

      // 3. 川西自驾集体公费 Roles
      const MemberRoleConfig(
        id: 'role_pool_owner',
        ledgerId: poolId,
        name: '活动发起人',
        description: '统筹行程公费预算、账户与成员管理',
        canViewAllTransactions: true,
        canViewTotalAssets: true,
        canCreateTransaction: true,
        canEditOwnTransaction: true,
        canEditAllTransactions: true,
        canTransfer: true,
        canManageAccountsAndBudget: true,
        canManageMembers: true,
        isElderFriendlyMode: false,
      ),
      const MemberRoleConfig(
        id: 'role_pool_cashier',
        ledgerId: poolId,
        name: '公费出纳',
        description: '管理公费专用微信与油费备用金，记录支出',
        canViewAllTransactions: true,
        canViewTotalAssets: true,
        canCreateTransaction: true,
        canEditOwnTransaction: true,
        canEditAllTransactions: true,
        canTransfer: true,
        canManageAccountsAndBudget: false,
        canManageMembers: false,
        isElderFriendlyMode: false,
      ),
      const MemberRoleConfig(
        id: 'role_pool_member',
        ledgerId: poolId,
        name: '同行成员',
        description: '透明查看全部AA公费流水并记录自己垫付',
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
    ];

    _accounts = <AccountModel>[
      // Family Accounts
      const AccountModel(
        id: 'acc_fam_wechat',
        ledgerId: famId,
        name: '家庭共有微信',
        subtitle: '日常买菜消费',
        balance: 3820.50,
        iconKey: 'wallet',
        containerColorValue: 0xFFE2F4EA,
        iconColorValue: 0xFF1B6E44,
      ),
      const AccountModel(
        id: 'acc_fam_alipay',
        ledgerId: famId,
        name: '家庭支付宝',
        subtitle: '水电与网购',
        balance: 6410.00,
        iconKey: 'smartphone',
        containerColorValue: 0xFFDDF0FF,
        iconColorValue: 0xFF00639B,
      ),
      const AccountModel(
        id: 'acc_fam_cmb',
        ledgerId: famId,
        name: '招商家庭储蓄卡',
        subtitle: '家庭备用金',
        balance: 48600.00,
        iconKey: 'landmark',
        containerColorValue: 0xFFFFE5EE,
        iconColorValue: 0xFF9C2955,
      ),
      const AccountModel(
        id: 'acc_fam_pocket',
        ledgerId: famId,
        name: '弟弟零花钱账户',
        subtitle: '每周定额零花',
        balance: 360.00,
        iconKey: 'piggyBank',
        containerColorValue: 0xFFFFF0C7,
        iconColorValue: 0xFF7A5600,
      ),

      // Company Accounts
      const AccountModel(
        id: 'acc_com_bank',
        ledgerId: comId,
        name: '对公基本户',
        subtitle: '招商银行企业户',
        balance: 428500.00,
        iconKey: 'landmark',
        containerColorValue: 0xFFE5ECFF,
        iconColorValue: 0xFF284EA7,
      ),
      const AccountModel(
        id: 'acc_com_alipay',
        ledgerId: comId,
        name: '企业支付宝',
        subtitle: '云服务与采购',
        balance: 35600.00,
        iconKey: 'smartphone',
        containerColorValue: 0xFFDDF0FF,
        iconColorValue: 0xFF00639B,
      ),
      const AccountModel(
        id: 'acc_com_petty',
        ledgerId: comId,
        name: '出纳备用金',
        subtitle: '日常行政报销',
        balance: 12400.00,
        iconKey: 'wallet',
        containerColorValue: 0xFFE2F4EA,
        iconColorValue: 0xFF1B6E44,
      ),
      const AccountModel(
        id: 'acc_com_reimburse',
        ledgerId: comId,
        name: '市场部报销卡',
        subtitle: '差旅与客户招待',
        balance: 5800.00,
        iconKey: 'creditCard',
        containerColorValue: 0xFFFFE7D9,
        iconColorValue: 0xFF9E421B,
      ),

      // Group Pool Accounts
      const AccountModel(
        id: 'acc_pool_wechat',
        ledgerId: poolId,
        name: 'AA公费专用微信',
        subtitle: '6人AA预存池',
        balance: 9600.00,
        iconKey: 'wallet',
        containerColorValue: 0xFFE2F4EA,
        iconColorValue: 0xFF1B6E44,
      ),
      const AccountModel(
        id: 'acc_pool_gas',
        ledgerId: poolId,
        name: '油费路费备用金',
        subtitle: '现金与ETC卡',
        balance: 2800.00,
        iconKey: 'car',
        containerColorValue: 0xFFFFF0C7,
        iconColorValue: 0xFF7A5600,
      ),
    ];

    _members = <LedgerMember>[
      // Family Members
      const LedgerMember(
        id: 'mem_mom',
        ledgerId: famId,
        nickname: '妈妈',
        roleConfigId: 'role_fam_manager',
        avatarColorValue: 0xFF3E6846,
        allowedAccountIds: <String>[
          'acc_fam_wechat',
          'acc_fam_alipay',
          'acc_fam_cmb',
          'acc_fam_pocket',
        ],
      ),
      const LedgerMember(
        id: 'mem_dad',
        ledgerId: famId,
        nickname: '爸爸',
        roleConfigId: 'role_fam_parent',
        avatarColorValue: 0xFF00639B,
        allowedAccountIds: <String>[
          'acc_fam_wechat',
          'acc_fam_alipay',
          'acc_fam_cmb',
        ],
      ),
      const LedgerMember(
        id: 'mem_grandpa',
        ledgerId: famId,
        nickname: '爷爷',
        roleConfigId: 'role_fam_elder',
        avatarColorValue: 0xFF7A5600,
        allowedAccountIds: <String>[
          'acc_fam_wechat',
          'acc_fam_cmb',
        ],
      ),
      const LedgerMember(
        id: 'mem_kid',
        ledgerId: famId,
        nickname: '弟弟',
        roleConfigId: 'role_fam_kid',
        avatarColorValue: 0xFF9C2955,
        allowedAccountIds: <String>['acc_fam_pocket'],
        monthlySpendLimit: 400,
      ),

      // Company Members
      const LedgerMember(
        id: 'mem_boss',
        ledgerId: comId,
        nickname: '张总',
        roleConfigId: 'role_com_boss',
        avatarColorValue: 0xFF284EA7,
        allowedAccountIds: <String>[
          'acc_com_bank',
          'acc_com_alipay',
          'acc_com_petty',
          'acc_com_reimburse',
        ],
      ),
      const LedgerMember(
        id: 'mem_cfo',
        ledgerId: comId,
        nickname: '李会计',
        roleConfigId: 'role_com_cfo',
        avatarColorValue: 0xFF5D3A9B,
        allowedAccountIds: <String>[
          'acc_com_bank',
          'acc_com_alipay',
          'acc_com_petty',
          'acc_com_reimburse',
        ],
      ),
      const LedgerMember(
        id: 'mem_cashier',
        ledgerId: comId,
        nickname: '小王',
        roleConfigId: 'role_com_cashier',
        avatarColorValue: 0xFF1B6E44,
        allowedAccountIds: <String>[
          'acc_com_alipay',
          'acc_com_petty',
        ],
      ),
      const LedgerMember(
        id: 'mem_staff',
        ledgerId: comId,
        nickname: '陈敏',
        roleConfigId: 'role_com_staff',
        avatarColorValue: 0xFF9E421B,
        allowedAccountIds: <String>['acc_com_reimburse'],
        monthlySpendLimit: 3000,
      ),

      // Group Pool Members
      const LedgerMember(
        id: 'mem_pool_owner',
        ledgerId: poolId,
        nickname: '阿凯',
        roleConfigId: 'role_pool_owner',
        avatarColorValue: 0xFF9E421B,
        allowedAccountIds: <String>['acc_pool_wechat', 'acc_pool_gas'],
      ),
      const LedgerMember(
        id: 'mem_pool_cashier',
        ledgerId: poolId,
        nickname: '林琳',
        roleConfigId: 'role_pool_cashier',
        avatarColorValue: 0xFF1B6E44,
        allowedAccountIds: <String>['acc_pool_wechat', 'acc_pool_gas'],
      ),
      const LedgerMember(
        id: 'mem_pool_member',
        ledgerId: poolId,
        nickname: '大宇',
        roleConfigId: 'role_pool_member',
        avatarColorValue: 0xFF00639B,
        allowedAccountIds: <String>['acc_pool_gas'],
      ),
    ];

    _categories = <CategoryModel>[
      ..._buildDefaultCategoriesForSpace(famId),
      ..._buildDefaultCategoriesForSpace(comId),
      ..._buildDefaultCategoriesForSpace(poolId),
    ];

    _transactions = <TransactionModel>[
      // Family Transactions
      TransactionModel(
        id: 'tx_fam_1',
        ledgerId: famId,
        title: '盒马鲜生买菜与水果',
        amount: 168.50,
        type: TransactionType.expense,
        categoryId: '${famId}_cat_food',
        accountId: 'acc_fam_wechat',
        dateTime: DateTime(y, m, d, 9, 20),
        creatorId: 'mem_mom',
        creatorName: '妈妈',
        creatorRoleName: '家庭总管',
        creatorAvatarColorValue: 0xFF3E6846,
      ),
      TransactionModel(
        id: 'tx_fam_2',
        ledgerId: famId,
        title: '加油与高速通行费',
        amount: 320.00,
        type: TransactionType.expense,
        categoryId: '${famId}_cat_transport',
        accountId: 'acc_fam_alipay',
        dateTime: DateTime(y, m, d, 11, 15),
        creatorId: 'mem_dad',
        creatorName: '爸爸',
        creatorRoleName: '家长',
        creatorAvatarColorValue: 0xFF00639B,
      ),
      TransactionModel(
        id: 'tx_fam_3',
        ledgerId: famId,
        title: '校园周边文具与冰沙',
        amount: 24.00,
        type: TransactionType.expense,
        categoryId: '${famId}_cat_shopping',
        accountId: 'acc_fam_pocket',
        dateTime: DateTime(y, m, d, 12, 40),
        creatorId: 'mem_kid',
        creatorName: '弟弟',
        creatorRoleName: '零花钱受限',
        creatorAvatarColorValue: 0xFF9C2955,
      ),
      TransactionModel(
        id: 'tx_fam_4',
        ledgerId: famId,
        title: '本月家庭物业与水电费',
        amount: 428.00,
        type: TransactionType.expense,
        categoryId: '${famId}_cat_home',
        accountId: 'acc_fam_alipay',
        dateTime: DateTime(y, m, d > 1 ? d - 1 : 1, 18, 30),
        creatorId: 'mem_mom',
        creatorName: '妈妈',
        creatorRoleName: '家庭总管',
        creatorAvatarColorValue: 0xFF3E6846,
      ),
      TransactionModel(
        id: 'tx_fam_5',
        ledgerId: famId,
        title: '家庭月度生活费入账',
        amount: 15000.00,
        type: TransactionType.income,
        categoryId: '${famId}_cat_salary',
        accountId: 'acc_fam_cmb',
        dateTime: DateTime(y, m, d > 2 ? d - 2 : 1, 10, 0),
        creatorId: 'mem_dad',
        creatorName: '爸爸',
        creatorRoleName: '家长',
        creatorAvatarColorValue: 0xFF00639B,
      ),

      // Company Transactions
      TransactionModel(
        id: 'tx_com_1',
        ledgerId: comId,
        title: '阿里云服务器集群月度续费',
        amount: 4860.00,
        type: TransactionType.expense,
        categoryId: '${comId}_cat_office',
        accountId: 'acc_com_alipay',
        dateTime: DateTime(y, m, d, 10, 15),
        creatorId: 'mem_cashier',
        creatorName: '小王',
        creatorRoleName: '出纳专员',
        creatorAvatarColorValue: 0xFF1B6E44,
      ),
      TransactionModel(
        id: 'tx_com_2',
        ledgerId: comId,
        title: '客户商务午宴招待',
        amount: 1280.00,
        type: TransactionType.expense,
        categoryId: '${comId}_cat_food',
        accountId: 'acc_com_reimburse',
        dateTime: DateTime(y, m, d, 13, 30),
        creatorId: 'mem_staff',
        creatorName: '陈敏',
        creatorRoleName: '业务报销员',
        creatorAvatarColorValue: 0xFF9E421B,
      ),
      TransactionModel(
        id: 'tx_com_3',
        ledgerId: comId,
        title: 'SaaS 客户年度订阅回款',
        amount: 68000.00,
        type: TransactionType.income,
        categoryId: '${comId}_cat_invest',
        accountId: 'acc_com_bank',
        dateTime: DateTime(y, m, d > 1 ? d - 1 : 1, 16, 0),
        creatorId: 'mem_cfo',
        creatorName: '李会计',
        creatorRoleName: '财务主管',
        creatorAvatarColorValue: 0xFF5D3A9B,
      ),

      // Group Pool Transactions
      TransactionModel(
        id: 'tx_pool_1',
        ledgerId: poolId,
        title: '新都桥精品民宿 3 间夜',
        amount: 1680.00,
        type: TransactionType.expense,
        categoryId: '${poolId}_cat_home',
        accountId: 'acc_pool_wechat',
        dateTime: DateTime(y, m, d, 14, 20),
        creatorId: 'mem_pool_cashier',
        creatorName: '林琳',
        creatorRoleName: '公费出纳',
        creatorAvatarColorValue: 0xFF1B6E44,
      ),
      TransactionModel(
        id: 'tx_pool_2',
        ledgerId: poolId,
        title: '雅康高速加油站加满 95#',
        amount: 460.00,
        type: TransactionType.expense,
        categoryId: '${poolId}_cat_transport',
        accountId: 'acc_pool_gas',
        dateTime: DateTime(y, m, d, 9, 45),
        creatorId: 'mem_pool_member',
        creatorName: '大宇',
        creatorRoleName: '同行成员',
        creatorAvatarColorValue: 0xFF00639B,
      ),
    ];

    _activeSpaceId = famId;
    _activeMemberId = 'mem_mom';
    _invalidateMemoCache();
  }

  @override
  void dispose() {
    seedColorNotifier.dispose();
    themeModeNotifier.dispose();
    wallpaperPathNotifier.dispose();
    wallpaperOpacityNotifier.dispose();
    isLoadingNotifier.dispose();
    super.dispose();
  }
}
