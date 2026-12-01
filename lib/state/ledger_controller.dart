import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/account_model.dart';
import '../models/category_model.dart';
import '../models/time_dimension.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../theme/app_theme.dart';

/// Daily grouped transactions with net daily cashflow (transfers excluded from net P&L).
class TransactionGroup {
  const TransactionGroup({
    required this.date,
    required this.transactions,
    required this.netAmount,
  });

  final DateTime date;
  final List<TransactionModel> transactions;
  final double netAmount;
}

/// Aggregated spending or income data for a single category in the active period.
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

Map<String, dynamic> _decodeBackupPayload(String raw) {
  return jsonDecode(raw) as Map<String, dynamic>;
}

/// Central reactive store with local JSON persistence, full transaction CRUD,
/// custom billing cycles, time dimensions, global fuzzy search, wallpaper, profile, and app lock.
class LedgerController extends ChangeNotifier {
  LedgerController({
    DateTime? referenceDate,
    this.enablePersistence = true,
  }) : _now = referenceDate ?? DateTime.now() {
    _anchorDate = DateTime(_now.year, _now.month, _now.day);
    _initDefaults();
  }

  static const String _storageKey = 'plink_ledger_v2_state';
  static const String transferCategoryId = 'cat_transfer';

  static const CategoryModel transferCategory = CategoryModel(
    id: transferCategoryId,
    name: '账户转账',
    type: TransactionType.transfer,
    iconKey: 'arrowLeftRight',
    containerColorValue: 0xFFE0E5F9,
    iconColorValue: 0xFF3949AB,
  );

  static const Map<String, List<String>> _defaultNoteSuggestions =
      <String, List<String>>{
    'cat_food': <String>['午餐', '晚餐', '冰美式', '外卖', '奶茶'],
    'cat_transport': <String>['地铁通勤', '打车', '公交', '加油', '停车费'],
    'cat_shopping': <String>['日用品', '超市采购', '网购', '服饰'],
    'cat_entertainment': <String>['电影', '游戏充值', '聚会', '会员续费'],
    'cat_home': <String>['房租', '水电燃气', '宽带', '物业费'],
    'cat_health': <String>['买药', '体检', '挂号', '健身'],
    'cat_salary': <String>['月度薪资', '绩效奖金', '年终奖'],
    'cat_invest': <String>['基金收益', '理财分红', '利息收入'],
    'cat_parttime': <String>['副业收入', '设计外包', '稿费'],
    'cat_gift': <String>['红包', '礼金', '报销入账'],
  };

  final DateTime _now;
  final bool enablePersistence;

  final ValueNotifier<bool> isLoadingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<Color> seedColorNotifier =
      ValueNotifier<Color>(AppSeedTheme.seaSaltIndigo.seedColor);
  final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.light);
  final ValueNotifier<bool> privacyModeNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String?> wallpaperPathNotifier =
      ValueNotifier<String?>(null);
  final ValueNotifier<double> wallpaperOpacityNotifier =
      ValueNotifier<double>(0.22);

  late DateTime _anchorDate;
  TimeDimension _timeDimension = TimeDimension.month;
  int _billingStartDay = 1;
  String? _selectedCategoryId;
  double _monthlyBudget = 3000.0;

  // Profile
  String _nickname = '极简记账玩家';
  UserGender _gender = UserGender.secret;
  String? _avatarPath;

  // Security Lock (disabled by default)
  AppLockType _lockType = AppLockType.none;
  String? _lockSecret;
  bool _isLocked = false;

  late List<CategoryModel> _categories;
  late List<AccountModel> _accounts;
  late List<TransactionModel> _transactions;

  // Memoization cache keyed by _dataVersion + period/filter signature
  int _dataVersion = 0;
  String? _cachedPeriodKey;
  List<TransactionModel>? _cachedPeriodTransactions;
  String? _cachedGroupKey;
  List<TransactionGroup>? _cachedGroupedTransactions;
  String? _cachedBreakdownKey;
  final Map<TransactionType, List<CategoryStatItem>> _cachedBreakdowns =
      <TransactionType, List<CategoryStatItem>>{};
  int _lastLoadDurationMs = 0;

  bool get isLoading => isLoadingNotifier.value;
  int get lastLoadDurationMs => _lastLoadDurationMs;
  DateTime get now => _now;
  Color get seedColor => seedColorNotifier.value;
  String get seedColorLabel => AppTheme.seedThemeName(seedColorNotifier.value);
  ThemeMode get themeMode => themeModeNotifier.value;
  bool get privacyMode => privacyModeNotifier.value;
  String? get wallpaperPath => wallpaperPathNotifier.value;
  double get wallpaperOpacity => wallpaperOpacityNotifier.value;

  DateTime get selectedMonth => DateTime(_anchorDate.year, _anchorDate.month);
  DateTime get anchorDate => _anchorDate;
  TimeDimension get timeDimension => _timeDimension;
  int get billingStartDay => _billingStartDay;
  String? get selectedCategoryId => _selectedCategoryId;
  double get monthlyBudget => _monthlyBudget;

  String get nickname => _nickname;
  UserGender get gender => _gender;
  String? get avatarPath => _avatarPath;

  AppLockType get lockType => _lockType;
  bool get isLockEnabled => _lockType != AppLockType.none;
  bool get isLocked => _isLocked;

  List<CategoryModel> get categories => List.unmodifiable(_categories);
  List<CategoryModel> get expenseCategories => _categories
      .where((c) => c.type == TransactionType.expense)
      .toList(growable: false);
  List<CategoryModel> get incomeCategories => _categories
      .where((c) => c.type == TransactionType.income)
      .toList(growable: false);

  List<AccountModel> get accounts => List.unmodifiable(_accounts);

  double get totalNetAssets =>
      _accounts.fold(0.0, (sum, account) => sum + account.balance);

  double get positiveAssets => _accounts
      .where((a) => a.balance >= 0)
      .fold(0.0, (sum, a) => sum + a.balance);

  double get liabilities => _accounts
      .where((a) => a.balance < 0)
      .fold(0.0, (sum, a) => sum + a.balance.abs());

  /// Global cumulative metrics for the Profile dashboard.
  int get totalTransactionCount => _transactions.length;

  int get totalRecordedDays {
    final days = <String>{};
    for (final tx in _transactions) {
      days.add('${tx.dateTime.year}-${tx.dateTime.month}-${tx.dateTime.day}');
    }
    return days.length;
  }

  int get totalCategoryCount => _categories.length;

  void _invalidateMemoCache() {
    _dataVersion++;
    _cachedPeriodKey = null;
    _cachedPeriodTransactions = null;
    _cachedGroupKey = null;
    _cachedGroupedTransactions = null;
    _cachedBreakdownKey = null;
    _cachedBreakdowns.clear();
  }

  @override
  void dispose() {
    isLoadingNotifier.dispose();
    seedColorNotifier.dispose();
    themeModeNotifier.dispose();
    privacyModeNotifier.dispose();
    wallpaperPathNotifier.dispose();
    wallpaperOpacityNotifier.dispose();
    super.dispose();
  }

  Future<void> loadFromDisk() async {
    if (!enablePersistence) return;
    isLoadingNotifier.value = true;
    final stopwatch = Stopwatch()..start();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = raw.length > 32768
            ? await compute(_decodeBackupPayload, raw)
            : _decodeBackupPayload(raw);
        _applyBackupMap(decoded);
        if (_lockType != AppLockType.none) {
          _isLocked = true;
        }
        _invalidateMemoCache();
      }
    } catch (_) {
      // Keep defaults if persisted JSON is unavailable or corrupted.
    } finally {
      stopwatch.stop();
      _lastLoadDurationMs = stopwatch.elapsedMilliseconds;
      isLoadingNotifier.value = false;
      notifyListeners();
    }
  }

  Future<void> _saveToDisk() async {
    if (!enablePersistence) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, exportBackupJson());
    } catch (_) {
      // Non-fatal persistence error.
    }
  }

  void _scheduleSave() {
    if (!enablePersistence) return;
    unawaited(_saveToDisk());
  }

  String exportBackupJson() {
    final payload = <String, dynamic>{
      'version': 3,
      'exportedAt': DateTime.now().toIso8601String(),
      'seedColorValue': seedColor.toARGB32(),
      'themeMode': themeMode.name,
      'privacyMode': privacyMode,
      'wallpaperPath': wallpaperPath,
      'wallpaperOpacity': wallpaperOpacity,
      'timeDimension': _timeDimension.name,
      'billingStartDay': _billingStartDay,
      'monthlyBudget': _monthlyBudget,
      'nickname': _nickname,
      'gender': _gender.name,
      'avatarPath': _avatarPath,
      'lockType': _lockType.name,
      'lockSecret': _lockSecret,
      'categories': _categories.map((c) => c.toJson()).toList(),
      'accounts': _accounts.map((a) => a.toJson()).toList(),
      'transactions': _transactions.map((t) => t.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  bool importBackupJson(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is! Map<String, dynamic>) return false;
      final ok = _applyBackupMap(decoded);
      if (!ok) return false;
      _invalidateMemoCache();
      notifyListeners();
      _scheduleSave();
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _applyBackupMap(Map<String, dynamic> map) {
    final rawCategories = map['categories'];
    final rawAccounts = map['accounts'];
    final rawTransactions = map['transactions'];
    if (rawCategories is! List ||
        rawAccounts is! List ||
        rawTransactions is! List) {
      return false;
    }

    final parsedCategories = rawCategories
        .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final parsedAccounts = rawAccounts
        .map((e) => AccountModel.fromJson(e as Map<String, dynamic>))
        .toList();
    final parsedTransactions = rawTransactions
        .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();

    if (parsedCategories.isEmpty || parsedAccounts.isEmpty) {
      return false;
    }

    _categories = parsedCategories;
    _accounts = parsedAccounts;
    _transactions = parsedTransactions;

    final budget = map['monthlyBudget'];
    if (budget is num && budget > 0) {
      _monthlyBudget = budget.toDouble();
    }

    final seedColorValue = map['seedColorValue'];
    if (seedColorValue is int) {
      seedColorNotifier.value = Color(seedColorValue);
    }

    final modeName = map['themeMode'];
    if (modeName is String) {
      for (final mode in ThemeMode.values) {
        if (mode.name == modeName) {
          themeModeNotifier.value = mode;
          break;
        }
      }
    }

    final privacy = map['privacyMode'];
    if (privacy is bool) {
      privacyModeNotifier.value = privacy;
    }

    final wp = map['wallpaperPath'];
    wallpaperPathNotifier.value = wp is String && wp.isNotEmpty ? wp : null;

    final wpOpacity = map['wallpaperOpacity'];
    if (wpOpacity is num) {
      wallpaperOpacityNotifier.value = wpOpacity.toDouble().clamp(0.05, 0.65);
    }

    final dimName = map['timeDimension'];
    if (dimName is String) {
      for (final dim in TimeDimension.values) {
        if (dim.name == dimName) {
          _timeDimension = dim;
          break;
        }
      }
    }

    final startDay = map['billingStartDay'];
    if (startDay is int && startDay >= 1 && startDay <= 28) {
      _billingStartDay = startDay;
    }

    final nick = map['nickname'];
    if (nick is String && nick.trim().isNotEmpty) {
      _nickname = nick.trim();
    }

    final genderName = map['gender'];
    if (genderName is String) {
      for (final g in UserGender.values) {
        if (g.name == genderName) {
          _gender = g;
          break;
        }
      }
    }

    final avatar = map['avatarPath'];
    _avatarPath = avatar is String && avatar.isNotEmpty ? avatar : null;

    final lockName = map['lockType'];
    if (lockName is String) {
      for (final l in AppLockType.values) {
        if (l.name == lockName) {
          _lockType = l;
          break;
        }
      }
    }
    final secret = map['lockSecret'];
    _lockSecret = secret is String ? secret : null;

    return true;
  }

  void _initDefaults() {
    _categories = <CategoryModel>[
      const CategoryModel(
        id: 'cat_food',
        name: '餐饮',
        type: TransactionType.expense,
        iconKey: 'utensils',
        containerColorValue: 0xFFFFF0C7,
        iconColorValue: 0xFFB06000,
      ),
      const CategoryModel(
        id: 'cat_transport',
        name: '交通',
        type: TransactionType.expense,
        iconKey: 'bus',
        containerColorValue: 0xFFDDF0FF,
        iconColorValue: 0xFF00639B,
      ),
      const CategoryModel(
        id: 'cat_shopping',
        name: '购物',
        type: TransactionType.expense,
        iconKey: 'shoppingBag',
        containerColorValue: 0xFFEDE2FF,
        iconColorValue: 0xFF6833C6,
      ),
      const CategoryModel(
        id: 'cat_entertainment',
        name: '娱乐',
        type: TransactionType.expense,
        iconKey: 'clapperboard',
        containerColorValue: 0xFFFFE2E8,
        iconColorValue: 0xFFC2185B,
      ),
      const CategoryModel(
        id: 'cat_home',
        name: '居家',
        type: TransactionType.expense,
        iconKey: 'home',
        containerColorValue: 0xFFD3F5E3,
        iconColorValue: 0xFF146C2E,
      ),
      const CategoryModel(
        id: 'cat_health',
        name: '医疗',
        type: TransactionType.expense,
        iconKey: 'heartPulse',
        containerColorValue: 0xFFFFE6D6,
        iconColorValue: 0xFFC04A00,
      ),
      const CategoryModel(
        id: 'cat_salary',
        name: '工资',
        type: TransactionType.income,
        iconKey: 'briefcase',
        containerColorValue: 0xFFD3F5E3,
        iconColorValue: 0xFF146C2E,
      ),
      const CategoryModel(
        id: 'cat_invest',
        name: '理财',
        type: TransactionType.income,
        iconKey: 'trendingUp',
        containerColorValue: 0xFFDDF0FF,
        iconColorValue: 0xFF00639B,
      ),
      const CategoryModel(
        id: 'cat_parttime',
        name: '兼职',
        type: TransactionType.income,
        iconKey: 'coins',
        containerColorValue: 0xFFFFF0C7,
        iconColorValue: 0xFFB06000,
      ),
      const CategoryModel(
        id: 'cat_gift',
        name: '礼金',
        type: TransactionType.income,
        iconKey: 'gift',
        containerColorValue: 0xFFFFE2E8,
        iconColorValue: 0xFFC2185B,
      ),
    ];

    _accounts = <AccountModel>[
      const AccountModel(
        id: 'acc_wechat',
        name: '微信零钱',
        subtitle: '默认日常消费账户',
        balance: 3420.50,
        iconKey: 'wallet',
        containerColorValue: 0xFFD3F5E3,
        iconColorValue: 0xFF146C2E,
      ),
      const AccountModel(
        id: 'acc_alipay',
        name: '支付宝',
        subtitle: '余额与日常支付',
        balance: 1860.00,
        iconKey: 'smartphone',
        containerColorValue: 0xFFD5F3F5,
        iconColorValue: 0xFF006A70,
      ),
      const AccountModel(
        id: 'acc_cmb',
        name: '招商银行储蓄卡',
        subtitle: '尾号 8842 · 工资卡',
        balance: 45500.00,
        iconKey: 'landmark',
        containerColorValue: 0xFFDDF0FF,
        iconColorValue: 0xFF00639B,
      ),
    ];

    final today = DateTime(_now.year, _now.month, _now.day);
    final secondaryDay =
        today.day > 1 ? today.subtract(const Duration(days: 1)) : today;

    _transactions = <TransactionModel>[
      TransactionModel(
        id: 'tx_1',
        title: '午餐 · 轻食与冰美式',
        amount: 60.00,
        type: TransactionType.expense,
        categoryId: 'cat_food',
        accountId: 'acc_wechat',
        dateTime: DateTime(today.year, today.month, today.day, 12, 30),
      ),
      TransactionModel(
        id: 'tx_2',
        title: '地铁通勤',
        amount: 6.00,
        type: TransactionType.expense,
        categoryId: 'cat_transport',
        accountId: 'acc_alipay',
        dateTime: DateTime(today.year, today.month, today.day, 8, 42),
      ),
      TransactionModel(
        id: 'tx_3',
        title: '居家好物采购',
        amount: 86.00,
        type: TransactionType.expense,
        categoryId: 'cat_shopping',
        accountId: 'acc_wechat',
        dateTime: DateTime(
          secondaryDay.year,
          secondaryDay.month,
          secondaryDay.day,
          20,
          15,
        ),
      ),
      TransactionModel(
        id: 'tx_4',
        title: '影院观影',
        amount: 45.00,
        type: TransactionType.expense,
        categoryId: 'cat_entertainment',
        accountId: 'acc_alipay',
        dateTime: DateTime(
          secondaryDay.year,
          secondaryDay.month,
          secondaryDay.day,
          19,
          10,
        ),
      ),
      TransactionModel(
        id: 'tx_5',
        title: '${_now.month}月薪资入账',
        amount: 9800.00,
        type: TransactionType.income,
        categoryId: 'cat_salary',
        accountId: 'acc_cmb',
        dateTime: DateTime(
          secondaryDay.year,
          secondaryDay.month,
          secondaryDay.day,
          10,
          0,
        ),
      ),
    ];
  }

  CategoryModel categoryById(String id) {
    if (id == transferCategoryId) return transferCategory;
    return _categories.firstWhere(
      (c) => c.id == id,
      orElse: () => _categories.first,
    );
  }

  AccountModel accountById(String id) {
    return _accounts.firstWhere(
      (a) => a.id == id,
      orElse: () => _accounts.first,
    );
  }

  List<String> quickNoteSuggestions(String categoryId) {
    final recent = <String>[];
    for (final tx in _transactions) {
      if (tx.categoryId == categoryId &&
          tx.title.isNotEmpty &&
          !recent.contains(tx.title)) {
        recent.add(tx.title);
        if (recent.length >= 3) break;
      }
    }
    final defaults = _defaultNoteSuggestions[categoryId] ?? const <String>[];
    for (final item in defaults) {
      if (!recent.contains(item)) {
        recent.add(item);
      }
      if (recent.length >= 6) break;
    }
    return recent;
  }

  /// Active period [start, end] determined by [_timeDimension] and [_billingStartDay].
  DateTimeRange get activePeriodRange {
    final y = _anchorDate.year;
    final m = _anchorDate.month;
    final d = _anchorDate.day;

    switch (_timeDimension) {
      case TimeDimension.day:
        final start = DateTime(y, m, d);
        final end = DateTime(y, m, d + 1).subtract(const Duration(microseconds: 1));
        return DateTimeRange(start: start, end: end);
      case TimeDimension.week:
        final monday = DateTime(y, m, d - (_anchorDate.weekday - 1));
        final end = monday
            .add(const Duration(days: 7))
            .subtract(const Duration(microseconds: 1));
        return DateTimeRange(start: monday, end: end);
      case TimeDimension.month:
        final start = DateTime(y, m, _billingStartDay);
        final nextStart = DateTime(y, m + 1, _billingStartDay);
        return DateTimeRange(
          start: start,
          end: nextStart.subtract(const Duration(microseconds: 1)),
        );
      case TimeDimension.quarter:
        final qStartMonth = ((m - 1) ~/ 3) * 3 + 1;
        final start = DateTime(y, qStartMonth, 1);
        final nextStart = DateTime(y, qStartMonth + 3, 1);
        return DateTimeRange(
          start: start,
          end: nextStart.subtract(const Duration(microseconds: 1)),
        );
      case TimeDimension.year:
        final start = DateTime(y, 1, 1);
        final nextStart = DateTime(y + 1, 1, 1);
        return DateTimeRange(
          start: start,
          end: nextStart.subtract(const Duration(microseconds: 1)),
        );
    }
  }

  String get activePeriodLabel {
    final range = activePeriodRange;
    switch (_timeDimension) {
      case TimeDimension.day:
        final today = DateTime(_now.year, _now.month, _now.day);
        final diff = today.difference(DateTime(range.start.year, range.start.month, range.start.day)).inDays;
        if (diff == 0) return '今天';
        if (diff == 1) return '昨天';
        return '${range.start.month}月${range.start.day}日';
      case TimeDimension.week:
        return '${range.start.month}/${range.start.day}-${range.end.month}/${range.end.day}';
      case TimeDimension.month:
        if (_billingStartDay == 1) {
          return '${_anchorDate.year}年 ${_anchorDate.month}月';
        }
        return '${range.start.month}/${range.start.day}-${range.end.month}/${range.end.day}';
      case TimeDimension.quarter:
        final q = ((_anchorDate.month - 1) ~/ 3) + 1;
        return '${_anchorDate.year}年 Q$q';
      case TimeDimension.year:
        return '${_anchorDate.year}年';
    }
  }

  List<TransactionModel> get monthTransactions {
    final range = activePeriodRange;
    final key =
        '$_dataVersion:${range.start.microsecondsSinceEpoch}:${range.end.microsecondsSinceEpoch}';
    if (_cachedPeriodKey == key && _cachedPeriodTransactions != null) {
      return _cachedPeriodTransactions!;
    }
    final list = _transactions
        .where((tx) =>
            !tx.dateTime.isBefore(range.start) &&
            !tx.dateTime.isAfter(range.end))
        .toList();
    list.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    _cachedPeriodKey = key;
    _cachedPeriodTransactions = List.unmodifiable(list);
    return _cachedPeriodTransactions!;
  }

  bool get isCurrentPeriod {
    final range = activePeriodRange;
    final today = DateTime(_now.year, _now.month, _now.day, 12, 0);
    return !today.isBefore(range.start) && !today.isAfter(range.end);
  }

  void resetToCurrentPeriod() {
    _anchorDate = DateTime(_now.year, _now.month, _now.day);
    notifyListeners();
  }

  List<TransactionModel> get filteredTransactions {
    return monthTransactions.where((tx) {
      if (_selectedCategoryId != null && tx.categoryId != _selectedCategoryId) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  /// True global fuzzy search across ALL historical transactions (all dates & months).
  List<TransactionModel> searchAllTransactions(String query) {
    final trimmed = query.trim().toLowerCase();
    final all = List<TransactionModel>.from(_transactions)
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    if (trimmed.isEmpty) return all;

    final tokens =
        trimmed.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    return all.where((tx) {
      final category = categoryById(tx.categoryId);
      final account = accountById(tx.accountId);
      final toAccount =
          tx.toAccountId != null ? accountById(tx.toAccountId!) : null;
      final haystack = [
        tx.title,
        category.name,
        account.name,
        ?toAccount?.name,
        tx.amount.toStringAsFixed(2),
        '${tx.dateTime.year}-${tx.dateTime.month}-${tx.dateTime.day}',
      ].join(' ').toLowerCase();

      return tokens.every((token) => _fuzzyContains(haystack, token));
    }).toList(growable: false);
  }

  static bool _fuzzyContains(String text, String pattern) {
    if (text.contains(pattern)) return true;
    int pIndex = 0;
    for (int i = 0; i < text.length && pIndex < pattern.length; i++) {
      if (text.codeUnitAt(i) == pattern.codeUnitAt(pIndex)) {
        pIndex++;
      }
    }
    return pIndex == pattern.length;
  }

  List<TransactionGroup> get groupedTransactions {
    final range = activePeriodRange;
    final key =
        '$_dataVersion:${range.start.microsecondsSinceEpoch}:$_selectedCategoryId';
    if (_cachedGroupKey == key && _cachedGroupedTransactions != null) {
      return _cachedGroupedTransactions!;
    }
    final Map<DateTime, List<TransactionModel>> map = {};
    for (final tx in filteredTransactions) {
      final dayKey =
          DateTime(tx.dateTime.year, tx.dateTime.month, tx.dateTime.day);
      map.putIfAbsent(dayKey, () => <TransactionModel>[]).add(tx);
    }

    final sortedKeys = map.keys.toList()..sort((a, b) => b.compareTo(a));
    final result = sortedKeys.map((day) {
      final items = map[day]!;
      double net = 0.0;
      for (final item in items) {
        if (item.type == TransactionType.income) {
          net += item.amount;
        } else if (item.type == TransactionType.expense) {
          net -= item.amount;
        }
      }
      return TransactionGroup(
        date: day,
        transactions: items,
        netAmount: net,
      );
    }).toList(growable: false);
    _cachedGroupKey = key;
    _cachedGroupedTransactions = result;
    return result;
  }

  double get monthExpense {
    return monthTransactions
        .where((tx) => tx.type == TransactionType.expense)
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  double get monthIncome {
    return monthTransactions
        .where((tx) => tx.type == TransactionType.income)
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  double get monthBalance => monthIncome - monthExpense;

  int get monthTransactionCount => monthTransactions.length;

  double get budgetUsageRatio =>
      _monthlyBudget <= 0 ? 0.0 : monthExpense / _monthlyBudget;

  List<CategoryStatItem> categoryBreakdown(TransactionType type) {
    final range = activePeriodRange;
    final key =
        '$_dataVersion:${range.start.microsecondsSinceEpoch}:${range.end.microsecondsSinceEpoch}';
    if (_cachedBreakdownKey != key) {
      _cachedBreakdownKey = key;
      _cachedBreakdowns.clear();
    }
    final cached = _cachedBreakdowns[type];
    if (cached != null) return cached;

    final matching =
        monthTransactions.where((tx) => tx.type == type).toList();
    final total = matching.fold(0.0, (sum, tx) => sum + tx.amount);
    if (total <= 0) {
      _cachedBreakdowns[type] = const [];
      return const [];
    }

    final Map<String, double> totalsByCategory = {};
    final Map<String, int> countsByCategory = {};
    for (final tx in matching) {
      totalsByCategory.update(
        tx.categoryId,
        (value) => value + tx.amount,
        ifAbsent: () => tx.amount,
      );
      countsByCategory.update(
        tx.categoryId,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }

    final items = totalsByCategory.entries.map((entry) {
      return CategoryStatItem(
        category: categoryById(entry.key),
        amount: entry.value,
        ratio: entry.value / total,
        count: countsByCategory[entry.key] ?? 1,
      );
    }).toList();

    items.sort((a, b) => b.amount.compareTo(a.amount));
    final frozen = List<CategoryStatItem>.unmodifiable(items);
    _cachedBreakdowns[type] = frozen;
    return frozen;
  }

  List<CategoryStatItem> get expenseCategoryBreakdown =>
      categoryBreakdown(TransactionType.expense);

  void shiftPeriod(int delta) {
    switch (_timeDimension) {
      case TimeDimension.day:
        _anchorDate = _anchorDate.add(Duration(days: delta));
      case TimeDimension.week:
        _anchorDate = _anchorDate.add(Duration(days: delta * 7));
      case TimeDimension.month:
        _anchorDate = DateTime(_anchorDate.year, _anchorDate.month + delta, 1);
      case TimeDimension.quarter:
        _anchorDate =
            DateTime(_anchorDate.year, _anchorDate.month + delta * 3, 1);
      case TimeDimension.year:
        _anchorDate = DateTime(_anchorDate.year + delta, 1, 1);
    }
    notifyListeners();
  }

  void setSelectedMonth(DateTime month) {
    _anchorDate = DateTime(month.year, month.month, 1);
    notifyListeners();
  }

  void setTimeDimension(TimeDimension dimension) {
    if (_timeDimension == dimension) return;
    _timeDimension = dimension;
    _anchorDate = DateTime(_now.year, _now.month, _now.day);
    notifyListeners();
    _scheduleSave();
  }

  void setBillingStartDay(int day) {
    final clamped = day.clamp(1, 28);
    if (_billingStartDay == clamped) return;
    _billingStartDay = clamped;
    notifyListeners();
    _scheduleSave();
  }

  void cycleSeedTheme() {
    seedColorNotifier.value =
        AppSeedTheme.nextPresetColor(seedColorNotifier.value);
    notifyListeners();
    _scheduleSave();
  }

  void setSeedColor(Color color, {bool persist = true}) {
    if (seedColorNotifier.value.toARGB32() == color.toARGB32()) return;
    seedColorNotifier.value = color;
    if (persist) {
      notifyListeners();
      _scheduleSave();
    }
  }

  void commitSeedColor() {
    notifyListeners();
    _scheduleSave();
  }

  void setThemeMode(ThemeMode mode) {
    if (themeModeNotifier.value == mode) return;
    themeModeNotifier.value = mode;
    notifyListeners();
    _scheduleSave();
  }

  void setWallpaperPath(String? path) {
    wallpaperPathNotifier.value = path;
    notifyListeners();
    _scheduleSave();
  }

  void setWallpaperOpacity(double opacity, {bool persist = true}) {
    final clamped = opacity.clamp(0.05, 0.65);
    wallpaperOpacityNotifier.value = clamped;
    if (persist) {
      notifyListeners();
      _scheduleSave();
    }
  }

  void commitWallpaperOpacity() {
    notifyListeners();
    _scheduleSave();
  }

  void togglePrivacyMode() {
    privacyModeNotifier.value = !privacyModeNotifier.value;
    notifyListeners();
    _scheduleSave();
  }

  void setSelectedCategory(String? categoryId) {
    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = null;
    } else {
      _selectedCategoryId = categoryId;
    }
    notifyListeners();
  }

  void setMonthlyBudget(double budget) {
    if (budget <= 0) return;
    _monthlyBudget = budget;
    notifyListeners();
    _scheduleSave();
  }

  void updateProfile({
    String? nickname,
    UserGender? gender,
    String? avatarPath,
    bool clearAvatarPath = false,
  }) {
    if (nickname != null && nickname.trim().isNotEmpty) {
      _nickname = nickname.trim();
    }
    if (gender != null) {
      _gender = gender;
    }
    if (clearAvatarPath) {
      _avatarPath = null;
    } else if (avatarPath != null) {
      _avatarPath = avatarPath;
    }
    notifyListeners();
    _scheduleSave();
  }

  void enablePinLock(String pin) {
    _lockType = AppLockType.pin;
    _lockSecret = pin;
    _isLocked = false;
    notifyListeners();
    _scheduleSave();
  }

  void enablePatternLock(String pattern) {
    _lockType = AppLockType.pattern;
    _lockSecret = pattern;
    _isLocked = false;
    notifyListeners();
    _scheduleSave();
  }

  void enableBiometricLock() {
    _lockType = AppLockType.biometric;
    _lockSecret = null;
    _isLocked = false;
    notifyListeners();
    _scheduleSave();
  }

  void disableLock() {
    _lockType = AppLockType.none;
    _lockSecret = null;
    _isLocked = false;
    notifyListeners();
    _scheduleSave();
  }

  bool verifyLockSecret(String input) {
    if (_lockSecret == null) return false;
    final ok = _lockSecret == input;
    if (ok) {
      _isLocked = false;
      notifyListeners();
    }
    return ok;
  }

  void lock() {
    if (_lockType == AppLockType.none || _isLocked) return;
    _isLocked = true;
    notifyListeners();
  }

  void unlock() {
    if (!_isLocked) return;
    _isLocked = false;
    notifyListeners();
  }

  CategoryModel addCustomCategory({
    required String name,
    required TransactionType type,
    required String iconKey,
    required CategoryColorSwatch swatch,
  }) {
    final category = CategoryModel(
      id: 'cat_custom_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      type: type,
      iconKey: iconKey,
      containerColorValue: swatch.containerColor.toARGB32(),
      iconColorValue: swatch.iconColor.toARGB32(),
      isCustom: true,
    );
    _categories = <CategoryModel>[..._categories, category];
    _invalidateMemoCache();
    notifyListeners();
    _scheduleSave();
    return category;
  }

  bool deleteCustomCategory(String categoryId) {
    final index = _categories.indexWhere((c) => c.id == categoryId);
    if (index == -1) return false;
    final target = _categories[index];
    if (!target.isCustom) return false;

    final fallback = _categories.firstWhere(
      (c) => c.type == target.type && c.id != categoryId,
      orElse: () => _categories.first,
    );

    _categories = List<CategoryModel>.from(_categories)..removeAt(index);
    _transactions = _transactions.map((tx) {
      if (tx.categoryId == categoryId) {
        return tx.copyWith(categoryId: fallback.id);
      }
      return tx;
    }).toList(growable: false);

    if (_selectedCategoryId == categoryId) {
      _selectedCategoryId = null;
    }

    _invalidateMemoCache();
    notifyListeners();
    _scheduleSave();
    return true;
  }

  AccountModel addAccount({
    required String name,
    required String subtitle,
    required double balance,
    required String iconKey,
    required CategoryColorSwatch swatch,
  }) {
    final account = AccountModel(
      id: 'acc_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      subtitle: subtitle.trim().isEmpty ? '自定义账户' : subtitle.trim(),
      balance: balance,
      iconKey: iconKey,
      containerColorValue: swatch.containerColor.toARGB32(),
      iconColorValue: swatch.iconColor.toARGB32(),
    );
    _accounts = <AccountModel>[..._accounts, account];
    notifyListeners();
    _scheduleSave();
    return account;
  }

  void updateAccount(AccountModel updated) {
    _accounts = _accounts
        .map((acc) => acc.id == updated.id ? updated : acc)
        .toList(growable: false);
    notifyListeners();
    _scheduleSave();
  }

  bool deleteAccount(String accountId) {
    if (_accounts.length <= 1) return false;
    final exists = _accounts.any((a) => a.id == accountId);
    if (!exists) return false;

    final fallbackId = _accounts.firstWhere((a) => a.id != accountId).id;
    _accounts = _accounts.where((a) => a.id != accountId).toList(growable: false);
    _transactions = _transactions.map((tx) {
      final nextAccountId =
          tx.accountId == accountId ? fallbackId : tx.accountId;
      final nextToAccountId =
          tx.toAccountId == accountId ? fallbackId : tx.toAccountId;
      return tx.copyWith(
        accountId: nextAccountId,
        toAccountId: nextToAccountId,
      );
    }).toList(growable: false);

    notifyListeners();
    _scheduleSave();
    return true;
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
    final resolvedTitle = _resolveTitle(
      title: title,
      type: type,
      categoryId: resolvedCategoryId,
      accountId: accountId,
      toAccountId: toAccountId,
    );

    final tx = TransactionModel(
      id: 'tx_${DateTime.now().microsecondsSinceEpoch}',
      title: resolvedTitle,
      amount: amount,
      type: type,
      categoryId: resolvedCategoryId,
      accountId: accountId,
      toAccountId: type == TransactionType.transfer ? toAccountId : null,
      dateTime: dateTime ?? DateTime.now(),
    );

    _transactions = <TransactionModel>[tx, ..._transactions];
    _applyTransactionEffect(tx, sign: 1);
    _anchorDate = DateTime(tx.dateTime.year, tx.dateTime.month, tx.dateTime.day);
    _invalidateMemoCache();
    notifyListeners();
    _scheduleSave();
    return tx;
  }

  TransactionModel? updateTransaction(TransactionModel updated) {
    final index = _transactions.indexWhere((tx) => tx.id == updated.id);
    if (index == -1) return null;

    final oldTx = _transactions[index];
    _applyTransactionEffect(oldTx, sign: -1);

    final resolvedCategoryId = updated.type == TransactionType.transfer
        ? transferCategoryId
        : updated.categoryId;
    final normalized = updated.copyWith(
      categoryId: resolvedCategoryId,
      toAccountId:
          updated.type == TransactionType.transfer ? updated.toAccountId : null,
      clearToAccountId: updated.type != TransactionType.transfer,
      title: _resolveTitle(
        title: updated.title,
        type: updated.type,
        categoryId: resolvedCategoryId,
        accountId: updated.accountId,
        toAccountId: updated.toAccountId,
      ),
    );

    final nextList = List<TransactionModel>.from(_transactions);
    nextList[index] = normalized;
    _transactions = nextList;
    _applyTransactionEffect(normalized, sign: 1);
    _anchorDate = DateTime(
      normalized.dateTime.year,
      normalized.dateTime.month,
      normalized.dateTime.day,
    );
    _invalidateMemoCache();
    notifyListeners();
    _scheduleSave();
    return normalized;
  }

  TransactionModel? deleteTransaction(String id) {
    final index = _transactions.indexWhere((tx) => tx.id == id);
    if (index == -1) return null;
    final removed = _transactions[index];
    _transactions = List<TransactionModel>.from(_transactions)..removeAt(index);
    _applyTransactionEffect(removed, sign: -1);
    _invalidateMemoCache();
    notifyListeners();
    _scheduleSave();
    return removed;
  }

  void restoreTransaction(TransactionModel tx) {
    if (_transactions.any((item) => item.id == tx.id)) return;
    _transactions = <TransactionModel>[tx, ..._transactions];
    _applyTransactionEffect(tx, sign: 1);
    _invalidateMemoCache();
    notifyListeners();
    _scheduleSave();
  }

  String _resolveTitle({
    required String title,
    required TransactionType type,
    required String categoryId,
    required String accountId,
    String? toAccountId,
  }) {
    final trimmed = title.trim();
    if (trimmed.isNotEmpty) return trimmed;
    if (type == TransactionType.transfer) {
      final fromName = accountById(accountId).name;
      final toName =
          toAccountId != null ? accountById(toAccountId).name : '目标账户';
      return '$fromName → $toName';
    }
    return categoryById(categoryId).name;
  }

  void _applyTransactionEffect(TransactionModel tx, {required int sign}) {
    switch (tx.type) {
      case TransactionType.expense:
        _applyAccountDelta(tx.accountId, -tx.amount * sign);
      case TransactionType.income:
        _applyAccountDelta(tx.accountId, tx.amount * sign);
      case TransactionType.transfer:
        _applyAccountDelta(tx.accountId, -tx.amount * sign);
        if (tx.toAccountId != null && tx.toAccountId != tx.accountId) {
          _applyAccountDelta(tx.toAccountId!, tx.amount * sign);
        }
    }
  }

  void _applyAccountDelta(String accountId, double delta) {
    _accounts = _accounts.map((acc) {
      if (acc.id != accountId) return acc;
      return acc.copyWith(balance: acc.balance + delta);
    }).toList(growable: false);
  }

  void resetDemoData() {
    _anchorDate = DateTime(_now.year, _now.month, _now.day);
    _selectedCategoryId = null;
    _monthlyBudget = 3000.0;
    _initDefaults();
    _invalidateMemoCache();
    notifyListeners();
    _scheduleSave();
  }

  /// Generates [count] realistic transactions across recent months for 120fps & search stress testing.
  void generateStressTestTransactions({int count = 1000}) {
    final rng = math.Random(42);
    final expCats = expenseCategories;
    final incCats = incomeCategories;
    final accs = _accounts;
    final generated = <TransactionModel>[];

    for (int i = 0; i < count; i++) {
      final isIncome = i % 14 == 0;
      final type = isIncome ? TransactionType.income : TransactionType.expense;
      final cat = isIncome
          ? incCats[rng.nextInt(incCats.length)]
          : expCats[rng.nextInt(expCats.length)];
      final acc = accs[rng.nextInt(accs.length)];
      final daysAgo = rng.nextInt(365);
      final dt = _now.subtract(
        Duration(
          days: daysAgo,
          hours: rng.nextInt(14),
          minutes: rng.nextInt(60),
        ),
      );
      final amount = isIncome
          ? (800 + rng.nextInt(5000)).toDouble()
          : (6 + rng.nextInt(260) + rng.nextDouble()).clamp(1.0, 999.0);
      final notes = _defaultNoteSuggestions[cat.id] ?? <String>[cat.name];
      final note = notes[rng.nextInt(notes.length)];

      generated.add(
        TransactionModel(
          id: 'tx_stress_${DateTime.now().microsecondsSinceEpoch}_$i',
          title: '$note #${i + 1}',
          amount: double.parse(amount.toStringAsFixed(2)),
          type: type,
          categoryId: cat.id,
          accountId: acc.id,
          dateTime: dt,
        ),
      );
    }

    _transactions = <TransactionModel>[...generated, ..._transactions];
    _invalidateMemoCache();
    notifyListeners();
    _scheduleSave();
  }
}
