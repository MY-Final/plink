import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../state/ledger_controller.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/common/app_bottom_sheet.dart';
import '../widgets/global_search_sheet.dart';
import '../widgets/security_lock_sheet.dart';
import '../widgets/theme_picker_sheet.dart';
import '../widgets/top_app_bar.dart';
import 'accounts_page.dart';
import 'bills_page.dart';
import 'profile_page.dart';
import 'stats_page.dart';

/// Main Material 3 NavigationBar shell with lock gate, custom wallpaper layer,
/// contextual per-tab headers, and global search without forcing tab jumps.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
  });

  final LedgerController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final ValueNotifier<int> _currentIndex = ValueNotifier<int>(0);
  final ValueNotifier<bool> _isBackgroundShielded = ValueNotifier<bool>(false);
  final ScrollController _billsScrollController = ScrollController();
  final ScrollController _statsScrollController = ScrollController();
  late final List<Widget> _pages;
  bool _wasPaused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pages = <Widget>[
      BillsPage(
        controller: widget.controller,
        scrollController: _billsScrollController,
        onEditBudget: _showBudgetDialog,
        onEditTransaction: (tx) =>
            _openAddTransactionSheet(editingTransaction: tx),
        onRepeatTransaction: (tx) =>
            _openAddTransactionSheet(repeatFrom: tx),
      ),
      StatsPage(
        controller: widget.controller,
        scrollController: _statsScrollController,
        onEditTransaction: (tx) =>
            _openAddTransactionSheet(editingTransaction: tx),
      ),
      AccountsPage(
        controller: widget.controller,
        onStartTransfer: () =>
            _openAddTransactionSheet(initialType: TransactionType.transfer),
      ),
      ProfilePage(
        controller: widget.controller,
        onEditBudget: _showBudgetDialog,
      ),
    ];
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _wasPaused = true;
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (widget.controller.privacyMode || widget.controller.isLockEnabled) {
        _isBackgroundShielded.value = true;
      }
      return;
    }
    if (state == AppLifecycleState.resumed) {
      _isBackgroundShielded.value = false;
      if (_wasPaused && widget.controller.isLockEnabled) {
        widget.controller.lock();
      }
      _wasPaused = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _currentIndex.dispose();
    _isBackgroundShielded.dispose();
    _billsScrollController.dispose();
    _statsScrollController.dispose();
    super.dispose();
  }

  void _onDestinationSelected(int next) {
    if (next == _currentIndex.value) {
      HapticFeedback.selectionClick();
      if (next == 0 && _billsScrollController.hasClients) {
        _billsScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      } else if (next == 1 && _statsScrollController.hasClients) {
        _statsScrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    _currentIndex.value = next;
  }

  Future<void> _openAddTransactionSheet({
    TransactionModel? editingTransaction,
    TransactionModel? repeatFrom,
    TransactionType? initialType,
  }) async {
    HapticFeedback.selectionClick();
    final saved = await showModalBottomSheet<TransactionModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      elevation: 0,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 230),
        reverseDuration: Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      ),
      backgroundColor: Colors.transparent,
      builder: (context) => AddTransactionSheet(
        controller: widget.controller,
        editingTransaction: editingTransaction,
        repeatFrom: repeatFrom,
        initialType: initialType,
      ),
    );
    if (saved != null && mounted) {
      final category = widget.controller.categoryById(saved.categoryId);
      final actionLabel = editingTransaction != null ? '已更新' : '已记录';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '$actionLabel ${category.name}「${saved.title}」¥${saved.amount.toStringAsFixed(2)}',
            ),
          ),
        );
    }
  }

  Future<void> _openGlobalSearch() async {
    await showGlobalSearchSheet(
      context: context,
      controller: widget.controller,
      onEditTransaction: (tx) =>
          _openAddTransactionSheet(editingTransaction: tx),
    );
  }

  Future<void> _showBudgetDialog() async {
    if (!widget.controller.activeRole.canManageAccountsAndBudget) return;
    final textController = TextEditingController(
      text: widget.controller.monthlyBudget.toStringAsFixed(0),
    );
    final result = await showAppBottomSheet<double>(
      context: context,
      title: '设置月度预算',
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: textController,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  prefixText: '¥ ',
                  hintText: '输入月度预算金额',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('取消'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        final val =
                            double.tryParse(textController.text.trim());
                        if (val != null && val > 0) {
                          Navigator.of(sheetContext).pop(val);
                        }
                      },
                      child: const Text('保存预算'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    textController.dispose();
    if (result != null) {
      widget.controller.setMonthlyBudget(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          if (widget.controller.isLocked) {
            return AppLockOverlay(controller: widget.controller);
          }

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              if (widget.controller.selectedCategoryId != null) {
                widget.controller.setSelectedCategory(null);
                return;
              }
              if (_currentIndex.value != 0) {
                _currentIndex.value = 0;
                return;
              }
              SystemNavigator.pop();
            },
            child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: colorScheme.surface),
            ),
            ListenableBuilder(
              listenable: Listenable.merge(<Listenable>[
                widget.controller.wallpaperPathNotifier,
                widget.controller.wallpaperOpacityNotifier,
              ]),
              builder: (context, _) {
                final wpPath = widget.controller.wallpaperPath;
                if (wpPath == null ||
                    wpPath.isEmpty ||
                    (!kIsWeb && !File(wpPath).existsSync())) {
                  return const SizedBox.shrink();
                }
                return Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: widget.controller.wallpaperOpacity,
                      child: kIsWeb
                          ? Image.network(wpPath, fit: BoxFit.cover)
                          : Image.file(File(wpPath), fit: BoxFit.cover),
                    ),
                  ),
                );
              },
            ),
            Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    ValueListenableBuilder<int>(
                      valueListenable: _currentIndex,
                      builder: (context, index, _) {
                        if (index == 0 || index == 1) {
                          return LedgerTopBar(
                            controller: widget.controller,
                            onOpenSearch: _openGlobalSearch,
                            onOpenPalette: () => showAppearanceSheet(
                              context,
                              widget.controller,
                            ),
                          );
                        }
                        final title = index == 2 ? '账户与资产' : '我的';
                        return _SimplePageHeader(title: title);
                      },
                    ),
                    Expanded(
                      child: ValueListenableBuilder<int>(
                        valueListenable: _currentIndex,
                        builder: (context, index, _) {
                          return IndexedStack(
                            index: index,
                            children: _pages,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              floatingActionButton: ValueListenableBuilder<int>(
                valueListenable: _currentIndex,
                builder: (context, index, _) {
                  final role = widget.controller.activeRole;
                  if (index != 0 ||
                      !role.canCreateTransaction ||
                      role.isElderFriendlyMode) {
                    return const SizedBox.shrink();
                  }
                  return FloatingActionButton.extended(
                    onPressed: _openAddTransactionSheet,
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    elevation: 0,
                    highlightElevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text(
                      '记一笔',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  );
                },
              ),
              bottomNavigationBar: ValueListenableBuilder<int>(
                valueListenable: _currentIndex,
                builder: (context, index, _) {
                  return NavigationBar(
                    elevation: 0,
                    selectedIndex: index,
                    onDestinationSelected: _onDestinationSelected,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.receipt_long_outlined),
                        selectedIcon: Icon(Icons.receipt_long),
                        label: '账单',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.pie_chart_outline),
                        selectedIcon: Icon(Icons.pie_chart),
                        label: '统计',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.account_balance_wallet_outlined),
                        selectedIcon: Icon(Icons.account_balance_wallet),
                        label: '账户',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.person_outline),
                        selectedIcon: Icon(Icons.person),
                        label: '我的',
                      ),
                    ],
                  );
                },
              ),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _isBackgroundShielded,
              builder: (context, shielded, _) {
                if (!shielded) return const SizedBox.shrink();
                return Positioned.fill(
                  child: ColoredBox(
                    color: colorScheme.surface,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            size: 40,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Plink',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '隐私保护已开启',
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        );
      },
      ),
    );
  }
}

class _SimplePageHeader extends StatelessWidget {
  const _SimplePageHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
