import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/account_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common/account_picker_sheet.dart';
import 'common/m3_segmented_switch.dart';
import 'custom_category_dialog.dart';
import 'wheel_date_picker_sheet.dart';

/// Full interactive bookkeeping ModalBottomSheet supporting create, edit, backdating,
/// quick note suggestions, and inter-account transfers—isolated with ValueNotifiers for 120fps.
class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({
    super.key,
    required this.controller,
    this.editingTransaction,
    this.repeatFrom,
    this.initialType,
  });

  final LedgerController controller;
  final TransactionModel? editingTransaction;
  final TransactionModel? repeatFrom;
  final TransactionType? initialType;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  late final TextEditingController _remarkController;
  final FocusNode _remarkFocusNode = FocusNode();

  late final ValueNotifier<TransactionType> _transactionType;
  late final ValueNotifier<String> _amountString;
  final ValueNotifier<String?> _amountError = ValueNotifier<String?>(null);
  final ValueNotifier<bool> _isRemarkFocused = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _continuousMode = ValueNotifier<bool>(false);
  final ValueNotifier<int> _continuousSavedCount = ValueNotifier<int>(0);
  late final ValueNotifier<String> _selectedCategoryId;
  late final ValueNotifier<String> _selectedAccountId;
  late final ValueNotifier<String> _toAccountId;
  late final ValueNotifier<DateTime> _selectedDateTime;

  bool get _isEditing => widget.editingTransaction != null;

  void _onRemarkFocusChanged() {
    _isRemarkFocused.value = _remarkFocusNode.hasFocus;
  }

  @override
  void initState() {
    super.initState();
    _remarkFocusNode.addListener(_onRemarkFocusChanged);
    final editing = widget.editingTransaction;
    final template = editing ?? widget.repeatFrom;
    final accounts = widget.controller.visibleAccounts.isNotEmpty
        ? widget.controller.visibleAccounts
        : widget.controller.accounts;

    final startType =
        template?.type ?? widget.initialType ?? TransactionType.expense;
    _transactionType = ValueNotifier<TransactionType>(startType);

    _remarkController = TextEditingController(text: template?.title ?? '');

    if (editing != null) {
      final raw = editing.amount.toStringAsFixed(2);
      _amountString = ValueNotifier<String>(
        raw.endsWith('.00') ? raw.substring(0, raw.length - 3) : raw,
      );
    } else {
      _amountString = ValueNotifier<String>('0');
    }

    final defaultCategoryId = startType == TransactionType.income
        ? widget.controller.incomeCategories.first.id
        : widget.controller.expenseCategories.first.id;
    _selectedCategoryId = ValueNotifier<String>(
      template != null && template.type != TransactionType.transfer
          ? template.categoryId
          : defaultCategoryId,
    );

    final firstAccId = accounts.first.id;
    final secondAccId = accounts.length > 1 ? accounts[1].id : firstAccId;
    _selectedAccountId =
        ValueNotifier<String>(template?.accountId ?? firstAccId);
    _toAccountId = ValueNotifier<String>(
      template?.toAccountId ??
          (template?.accountId == secondAccId ? firstAccId : secondAccId),
    );

    if (editing != null) {
      _selectedDateTime = ValueNotifier<DateTime>(editing.dateTime);
    } else {
      final now = DateTime.now();
      final activeMonth = widget.controller.selectedMonth;
      final defaultDate = (activeMonth.year == now.year &&
              activeMonth.month == now.month)
          ? now
          : DateTime(
              activeMonth.year,
              activeMonth.month,
              1,
              now.hour,
              now.minute,
            );
      _selectedDateTime = ValueNotifier<DateTime>(defaultDate);
    }
  }

  @override
  void dispose() {
    _remarkFocusNode.removeListener(_onRemarkFocusChanged);
    _remarkController.dispose();
    _remarkFocusNode.dispose();
    _transactionType.dispose();
    _amountString.dispose();
    _amountError.dispose();
    _isRemarkFocused.dispose();
    _continuousMode.dispose();
    _continuousSavedCount.dispose();
    _selectedCategoryId.dispose();
    _selectedAccountId.dispose();
    _toAccountId.dispose();
    _selectedDateTime.dispose();
    super.dispose();
  }

  void _onTypeChanged(TransactionType nextType) {
    if (_transactionType.value == nextType) return;
    HapticFeedback.selectionClick();
    _amountError.value = null;
    _transactionType.value = nextType;
    if (nextType == TransactionType.expense) {
      _selectedCategoryId.value = widget.controller.expenseCategories.first.id;
    } else if (nextType == TransactionType.income) {
      _selectedCategoryId.value = widget.controller.incomeCategories.first.id;
    } else {
      final accounts = widget.controller.accounts;
      if (accounts.length > 1 &&
          _selectedAccountId.value == _toAccountId.value) {
        _toAccountId.value =
            accounts.firstWhere((a) => a.id != _selectedAccountId.value).id;
      }
    }
  }

  void _swapTransferAccounts() {
    HapticFeedback.selectionClick();
    final from = _selectedAccountId.value;
    final to = _toAccountId.value;
    _selectedAccountId.value = to;
    _toAccountId.value = from;
  }

  Future<void> _pickDate() async {
    _remarkFocusNode.unfocus();
    final current = _selectedDateTime.value;
    final picked = await showWheelDatePickerSheet(
      context: context,
      initialDate: current,
      maxDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      _selectedDateTime.value = DateTime(
        picked.year,
        picked.month,
        picked.day,
        current.hour,
        current.minute,
      );
    }
  }

  Future<void> _pickTime() async {
    _remarkFocusNode.unfocus();
    final current = _selectedDateTime.value;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked != null && mounted) {
      _selectedDateTime.value = DateTime(
        current.year,
        current.month,
        current.day,
        picked.hour,
        picked.minute,
      );
    }
  }

  void _handleKeyTap(String key) {
    HapticFeedback.selectionClick();
    if (_remarkFocusNode.hasFocus) {
      _remarkFocusNode.unfocus();
    }
    if (_amountError.value != null) {
      _amountError.value = null;
    }

    final current = _amountString.value;
    if (key == 'clear') {
      if (current != '0') _amountString.value = '0';
      return;
    }
    if (key == 'backspace') {
      _amountString.value =
          current.length <= 1 ? '0' : current.substring(0, current.length - 1);
      return;
    }
    if (key == '.') {
      if (!current.contains('.')) {
        _amountString.value = '$current.';
      }
      return;
    }
    if (key == '00') {
      if (current == '0') return;
      if (current.contains('.')) {
        final decimals = current.split('.')[1];
        if (decimals.length >= 2) return;
        if (decimals.length == 1) {
          _amountString.value = '${current}0';
          return;
        }
      }
      if (current.length < 9) {
        _amountString.value = '${current}00';
      }
      return;
    }

    // Digit 0-9
    if (current.contains('.')) {
      final decimals = current.split('.')[1];
      if (decimals.length >= 2) return;
    }
    if (current == '0') {
      _amountString.value = key;
    } else if (current.length < 10) {
      _amountString.value = '$current$key';
    }
  }

  Future<void> _openCustomCategoryDialog() async {
    _remarkFocusNode.unfocus();
    final created = await showCustomCategorySheet(
      context: context,
      controller: widget.controller,
      initialType: _transactionType.value == TransactionType.income
          ? TransactionType.income
          : TransactionType.expense,
    );
    if (created != null && mounted) {
      _selectedCategoryId.value = created.id;
    }
  }

  void _submit() {
    HapticFeedback.selectionClick();
    final parsed = double.tryParse(_amountString.value) ?? 0.0;
    if (parsed <= 0) {
      _amountError.value = '请输入有效金额';
      return;
    }

    final type = _transactionType.value;
    if (type == TransactionType.transfer) {
      if (widget.controller.accounts.length < 2) {
        _amountError.value = '请至少保留 2 个账户后再转账';
        return;
      }
      if (_selectedAccountId.value == _toAccountId.value) {
        _amountError.value = '转出与转入账户不能相同';
        return;
      }
    }

    final editing = widget.editingTransaction;
    TransactionModel? saved;
    if (editing != null) {
      saved = widget.controller.updateTransaction(
        editing.copyWith(
          title: _remarkController.text,
          amount: parsed,
          type: type,
          categoryId: type == TransactionType.transfer
              ? LedgerController.transferCategoryId
              : _selectedCategoryId.value,
          accountId: _selectedAccountId.value,
          toAccountId:
              type == TransactionType.transfer ? _toAccountId.value : null,
          clearToAccountId: type != TransactionType.transfer,
          dateTime: _selectedDateTime.value,
        ),
      );
    } else {
      saved = widget.controller.addTransaction(
        title: _remarkController.text,
        amount: parsed,
        type: type,
        categoryId: _selectedCategoryId.value,
        accountId: _selectedAccountId.value,
        toAccountId:
            type == TransactionType.transfer ? _toAccountId.value : null,
        dateTime: _selectedDateTime.value,
      );
      if (_continuousMode.value) {
        HapticFeedback.mediumImpact();
        _continuousSavedCount.value = _continuousSavedCount.value + 1;
        _amountString.value = '0';
        _amountError.value = null;
        _remarkController.clear();
        return;
      }
    }

    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final allAccounts = widget.controller.accounts;
    final visibleAccounts = widget.controller.visibleAccounts;
    final canTransfer = widget.controller.activeRole.canTransfer;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const SizedBox(width: 36, height: 4),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                    child: Row(
                      children: [
                        _isEditing
                            ? SizedBox(
                                width: 48,
                                child: Text(
                                  '编辑',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              )
                            : ValueListenableBuilder<bool>(
                                valueListenable: _continuousMode,
                                builder: (context, continuous, _) {
                                  return ValueListenableBuilder<int>(
                                    valueListenable: _continuousSavedCount,
                                    builder: (context, count, _) {
                                      return InkWell(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          _continuousMode.value = !continuous;
                                        },
                                        borderRadius: BorderRadius.circular(14),
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: continuous
                                                ? colorScheme.primaryContainer
                                                : colorScheme
                                                    .surfaceContainerHigh,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 6,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  LucideIcons.repeat,
                                                  size: 13,
                                                  color: continuous
                                                      ? colorScheme
                                                          .onPrimaryContainer
                                                      : colorScheme
                                                          .onSurfaceVariant,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  count > 0
                                                      ? '连记 $count'
                                                      : '连记',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                    color: continuous
                                                        ? colorScheme
                                                            .onPrimaryContainer
                                                        : colorScheme
                                                            .onSurfaceVariant,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                        Expanded(
                          child: Center(
                            child: ValueListenableBuilder<TransactionType>(
                              valueListenable: _transactionType,
                              builder: (context, type, _) {
                                return M3SegmentedSwitch<TransactionType>(
                                  segments: [
                                    const ButtonSegment<TransactionType>(
                                      value: TransactionType.expense,
                                      label: Text('支出'),
                                    ),
                                    const ButtonSegment<TransactionType>(
                                      value: TransactionType.income,
                                      label: Text('收入'),
                                    ),
                                    if (canTransfer)
                                      const ButtonSegment<TransactionType>(
                                        value: TransactionType.transfer,
                                        label: Text('转账'),
                                      ),
                                  ],
                                  selected: type,
                                  onChanged: _onTypeChanged,
                                );
                              },
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(LucideIcons.x, size: 20),
                          tooltip: '关闭',
                        ),
                      ],
                    ),
                  ),
                  // Compact Remark + Amount + Date/Time + Account card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: DecoratedBox(
                      decoration: AppTheme.cardDecoration(
                        colorScheme,
                        radius: 20,
                        backgroundColor: colorScheme.surfaceContainerLow,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 16, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _remarkController,
                                    focusNode: _remarkFocusNode,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) =>
                                        _remarkFocusNode.unfocus(),
                                    decoration: InputDecoration(
                                      hintText: '写点备注（如：瑞幸冰美式）',
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                      hintStyle: TextStyle(
                                        fontSize: 14,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                GestureDetector(
                                  onTap: () => _remarkFocusNode.unfocus(),
                                  behavior: HitTestBehavior.opaque,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      ValueListenableBuilder<String>(
                                        valueListenable: _amountString,
                                        builder: (context, amount, _) {
                                          return ValueListenableBuilder<
                                              TransactionType>(
                                            valueListenable: _transactionType,
                                            builder: (context, type, _) {
                                              final amountColor = switch (type) {
                                                TransactionType.income =>
                                                  const Color(0xFF146C2E),
                                                TransactionType.transfer =>
                                                  colorScheme.tertiary,
                                                TransactionType.expense =>
                                                  colorScheme.primary,
                                              };
                                              return Text(
                                                '¥ $amount',
                                                style: TextStyle(
                                                  fontSize: 26,
                                                  fontWeight: FontWeight.w500,
                                                  letterSpacing: -0.4,
                                                  color: amountColor,
                                                ).merge(AppTheme.tabularStyle),
                                              );
                                            },
                                          );
                                        },
                                      ),
                                      ValueListenableBuilder<String?>(
                                        valueListenable: _amountError,
                                        builder: (context, error, _) {
                                          if (error == null) {
                                            return const SizedBox.shrink();
                                          }
                                          return Text(
                                            error,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: colorScheme.error,
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Date & Time merged compactly inside the Remark card
                            ValueListenableBuilder<DateTime>(
                              valueListenable: _selectedDateTime,
                              builder: (context, dt, _) {
                                final dateLabel =
                                    LedgerFormatters.formatGroupDate(
                                  dt,
                                  widget.controller.now,
                                );
                                final timeLabel =
                                    LedgerFormatters.formatTime(dt);
                                return Row(
                                  children: [
                                    _MetaPillButton(
                                      icon: LucideIcons.calendar,
                                      label: dateLabel,
                                      onTap: _pickDate,
                                    ),
                                    const SizedBox(width: 8),
                                    _MetaPillButton(
                                      icon: LucideIcons.clock,
                                      label: timeLabel,
                                      onTap: _pickTime,
                                    ),
                                  ],
                                );
                              },
                            ),
                            ValueListenableBuilder<TransactionType>(
                              valueListenable: _transactionType,
                              builder: (context, type, _) {
                                if (type == TransactionType.transfer) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: SizedBox(
                                    height: 32,
                                    child: ValueListenableBuilder<String>(
                                      valueListenable: _selectedAccountId,
                                      builder: (context, selectedAccountId, _) {
                                        return ListView.separated(
                                          scrollDirection: Axis.horizontal,
                                          itemCount: visibleAccounts.length,
                                          separatorBuilder: (_, _) =>
                                              const SizedBox(width: 8),
                                          itemBuilder: (context, index) {
                                            final account =
                                                visibleAccounts[index];
                                            final selected =
                                                account.id == selectedAccountId;
                                            final fgColor = selected
                                                ? colorScheme
                                                    .onSecondaryContainer
                                                : colorScheme.onSurfaceVariant;
                                            return ChoiceChip(
                                              selected: selected,
                                              showCheckmark: false,
                                              label: Text(account.name),
                                              avatar: IconTheme(
                                                data: IconThemeData(
                                                  color: fgColor,
                                                  size: 14,
                                                ),
                                                child: Icon(
                                                  account.icon,
                                                  size: 14,
                                                  color: fgColor,
                                                ),
                                              ),
                                              onSelected: (_) {
                                                HapticFeedback.selectionClick();
                                                _selectedAccountId.value =
                                                    account.id;
                                              },
                                              selectedColor: colorScheme
                                                  .secondaryContainer,
                                              backgroundColor: colorScheme
                                                  .surfaceContainerLowest,
                                              labelStyle: TextStyle(
                                                fontSize: 12,
                                                fontWeight: selected
                                                    ? FontWeight.w500
                                                    : FontWeight.w400,
                                                color: selected
                                                    ? colorScheme
                                                        .onSecondaryContainer
                                                    : colorScheme.onSurface,
                                              ),
                                              visualDensity:
                                                  VisualDensity.compact,
                                              side: BorderSide(
                                                color: selected
                                                    ? Colors.transparent
                                                    : colorScheme.outlineVariant
                                                        .withValues(alpha: 0.4),
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Transfer mode: dedicated From/To account card; Expense/Income: focus-only notes + category grid
                  ValueListenableBuilder<TransactionType>(
                    valueListenable: _transactionType,
                    builder: (context, type, _) {
                      if (type == TransactionType.transfer) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                          child: _TransferAccountsCard(
                            accounts: allAccounts,
                            allowedAccountIds: widget
                                .controller.activeMember.allowedAccountIds
                                .toSet(),
                            hideUnauthorizedBalance: !widget
                                .controller.activeRole.canViewTotalAssets,
                            fromNotifier: _selectedAccountId,
                            toNotifier: _toAccountId,
                            onSwap: _swapTransferAccounts,
                          ),
                        );
                      }
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ValueListenableBuilder<bool>(
                            valueListenable: _isRemarkFocused,
                            builder: (context, isFocused, _) {
                              if (!isFocused) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: SizedBox(
                                  height: 28,
                                  child: ValueListenableBuilder<String>(
                                    valueListenable: _selectedCategoryId,
                                    builder: (context, categoryId, _) {
                                      final suggestions = widget.controller
                                          .quickNoteSuggestions(categoryId);
                                      if (suggestions.isEmpty) {
                                        return const SizedBox.shrink();
                                      }
                                      return ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                        ),
                                        itemCount: suggestions.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(width: 6),
                                        itemBuilder: (context, index) {
                                          final note = suggestions[index];
                                          return ActionChip(
                                            label: Text(note),
                                            onPressed: () {
                                              HapticFeedback.selectionClick();
                                              _remarkController.text = note;
                                            },
                                            backgroundColor:
                                                colorScheme.surfaceContainerLow,
                                            side: BorderSide(
                                              color: colorScheme.outlineVariant
                                                  .withValues(alpha: 0.35),
                                            ),
                                            labelStyle: TextStyle(
                                              fontSize: 11.5,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 138,
                            child: ListenableBuilder(
                              listenable: widget.controller,
                              builder: (context, _) {
                                final categories =
                                    type == TransactionType.expense
                                        ? widget.controller.expenseCategories
                                        : widget.controller.incomeCategories;
                                return GridView.builder(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4,
                                    mainAxisSpacing: 6,
                                    crossAxisSpacing: 8,
                                    mainAxisExtent: 64,
                                  ),
                                  itemCount: categories.length + 1,
                                  itemBuilder: (context, index) {
                                    if (index == categories.length) {
                                      return _DashedCustomCategoryButton(
                                        onTap: _openCustomCategoryDialog,
                                      );
                                    }
                                    final category = categories[index];
                                    return ValueListenableBuilder<String>(
                                      valueListenable: _selectedCategoryId,
                                      builder: (context, selectedId, _) {
                                        final isSelected =
                                            category.id == selectedId;
                                        return InkWell(
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            _remarkFocusNode.unfocus();
                                            _selectedCategoryId.value =
                                                category.id;
                                          },
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? colorScheme.primaryContainer
                                                      .withValues(alpha: 0.55)
                                                  : colorScheme
                                                      .surfaceContainerLowest,
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: isSelected
                                                    ? colorScheme.primary
                                                    : colorScheme.outlineVariant
                                                        .withValues(
                                                            alpha: 0.45),
                                                width: isSelected ? 1.8 : 1,
                                              ),
                                            ),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    color:
                                                        category.containerColor,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                  child: SizedBox(
                                                    width: 30,
                                                    height: 30,
                                                    child: Icon(
                                                      category.icon,
                                                      size: 16,
                                                      color: category.iconColor,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  category.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: isSelected
                                                        ? FontWeight.w500
                                                        : FontWeight.w400,
                                                    color:
                                                        colorScheme.onSurface,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      );
                    },
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _isRemarkFocused,
                    builder: (context, isFocused, _) {
                      if (isFocused) {
                        return Padding(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            math.max(10.0, MediaQuery.paddingOf(context).bottom),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '点击分类或金额区可切回数字键盘',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const Spacer(),
                              FilledButton.tonal(
                                onPressed: () => _remarkFocusNode.unfocus(),
                                style: FilledButton.styleFrom(
                                  elevation: 0,
                                  visualDensity: VisualDensity.compact,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text(
                                  '输入金额',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return RepaintBoundary(
                        child: _CustomNumericKeypad(
                          doneLabel: _isEditing ? '保存' : '完成',
                          onKeyTap: _handleKeyTap,
                          onDone: _submit,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaPillButton extends StatelessWidget {
  const _MetaPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: colorScheme.primary),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onSurface,
                  ).merge(AppTheme.tabularStyle),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransferAccountsCard extends StatelessWidget {
  const _TransferAccountsCard({
    required this.accounts,
    required this.allowedAccountIds,
    required this.hideUnauthorizedBalance,
    required this.fromNotifier,
    required this.toNotifier,
    required this.onSwap,
  });

  final List<AccountModel> accounts;
  final Set<String> allowedAccountIds;
  final bool hideUnauthorizedBalance;
  final ValueNotifier<String> fromNotifier;
  final ValueNotifier<String> toNotifier;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[fromNotifier, toNotifier]),
      builder: (context, _) {
        return DecoratedBox(
          decoration: AppTheme.cardDecoration(
            colorScheme,
            radius: 20,
            backgroundColor: colorScheme.surfaceContainerLowest,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: _AccountPickerTile(
                    label: '转出账户',
                    selectedId: fromNotifier.value,
                    otherAccountId: toNotifier.value,
                    accounts: accounts,
                    allowedAccountIds: allowedAccountIds,
                    hideUnauthorizedBalance: hideUnauthorizedBalance,
                    onPicked: (acc) => fromNotifier.value = acc.id,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: IconButton.filledTonal(
                    onPressed: onSwap,
                    tooltip: '互换转出与转入账户',
                    icon: Icon(
                      LucideIcons.arrowLeftRight,
                      size: 18,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
                Expanded(
                  child: _AccountPickerTile(
                    label: '转入账户',
                    selectedId: toNotifier.value,
                    otherAccountId: fromNotifier.value,
                    accounts: accounts,
                    allowedAccountIds: allowedAccountIds,
                    hideUnauthorizedBalance: hideUnauthorizedBalance,
                    onPicked: (acc) => toNotifier.value = acc.id,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AccountPickerTile extends StatelessWidget {
  const _AccountPickerTile({
    required this.label,
    required this.selectedId,
    required this.otherAccountId,
    required this.accounts,
    required this.allowedAccountIds,
    required this.hideUnauthorizedBalance,
    required this.onPicked,
  });

  final String label;
  final String selectedId;
  final String otherAccountId;
  final List<AccountModel> accounts;
  final Set<String> allowedAccountIds;
  final bool hideUnauthorizedBalance;
  final ValueChanged<AccountModel> onPicked;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final current = accounts.firstWhere(
      (a) => a.id == selectedId,
      orElse: () => accounts.first,
    );

    return Material(
      color: colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () async {
          HapticFeedback.selectionClick();
          final picked = await showAccountPickerSheet(
            context: context,
            accounts: accounts,
            selectedAccountId: current.id,
            disabledAccountId: accounts.length > 1 ? otherAccountId : null,
            allowedAccountIds: allowedAccountIds,
            hideUnauthorizedBalance: hideUnauthorizedBalance,
            title: '选择$label',
          );
          if (picked != null) {
            onPicked(picked);
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      LucideIcons.chevronDown,
                      size: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: current.containerColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: Icon(
                          current.icon,
                          size: 13,
                          color: current.iconColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        current.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '余额 ¥${LedgerFormatters.formatAmount(current.balance)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: colorScheme.onSurfaceVariant,
                  ).merge(AppTheme.tabularStyle),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedCustomCategoryButton extends StatelessWidget {
  const _DashedCustomCategoryButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: CustomPaint(
        painter: _DashedRoundedBorderPainter(
          color: colorScheme.outline.withValues(alpha: 0.6),
          radius: 16,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SizedBox(
                width: 30,
                height: 30,
                child: Icon(
                  LucideIcons.plus,
                  size: 16,
                  color: colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '自定义',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedRoundedBorderPainter extends CustomPainter {
  _DashedRoundedBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  Size? _cachedSize;
  Path? _cachedPath;

  Path _buildDashedPath(Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final source = Path()..addRRect(rrect);
    final dashed = Path();
    const dashLength = 5.0;
    const gapLength = 4.0;

    for (final metric in source.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        dashed.addPath(metric.extractPath(distance, next), Offset.zero);
        distance = next + gapLength;
      }
    }
    return dashed;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (_cachedSize != size || _cachedPath == null) {
      _cachedSize = size;
      _cachedPath = _buildDashedPath(size);
    }
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(_cachedPath!, paint);
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}

class _CustomNumericKeypad extends StatelessWidget {
  const _CustomNumericKeypad({
    required this.doneLabel,
    required this.onKeyTap,
    required this.onDone,
  });

  final String doneLabel;
  final ValueChanged<String> onKeyTap;
  final VoidCallback onDone;

  static const double _rowHeight = 42;
  static const double _gap = 6;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = math.max(12.0, MediaQuery.paddingOf(context).bottom);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _numKey(context, '7'),
                const SizedBox(width: _gap),
                _numKey(context, '8'),
                const SizedBox(width: _gap),
                _numKey(context, '9'),
                const SizedBox(width: _gap),
                _actionKey(
                  context,
                  icon: LucideIcons.delete,
                  tooltip: '退格（长按清空）',
                  onTap: () => onKeyTap('backspace'),
                  onLongPress: () => onKeyTap('clear'),
                ),
              ],
            ),
            const SizedBox(height: _gap),
            Row(
              children: [
                _numKey(context, '4'),
                const SizedBox(width: _gap),
                _numKey(context, '5'),
                const SizedBox(width: _gap),
                _numKey(context, '6'),
                const SizedBox(width: _gap),
                _actionKey(
                  context,
                  label: '清空',
                  onTap: () => onKeyTap('clear'),
                ),
              ],
            ),
            const SizedBox(height: _gap),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _numKey(context, '1'),
                          const SizedBox(width: _gap),
                          _numKey(context, '2'),
                          const SizedBox(width: _gap),
                          _numKey(context, '3'),
                        ],
                      ),
                      const SizedBox(height: _gap),
                      Row(
                        children: [
                          _numKey(context, '00'),
                          const SizedBox(width: _gap),
                          _numKey(context, '0'),
                          const SizedBox(width: _gap),
                          _numKey(context, '.'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: _gap),
                Expanded(
                  flex: 1,
                  child: SizedBox(
                    height: _rowHeight * 2 + _gap,
                    child: FilledButton(
                      onPressed: onDone,
                      style: FilledButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: Text(
                        doneLabel,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _numKey(BuildContext context, String label) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: SizedBox(
        height: _rowHeight,
        child: Material(
          color: colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => onKeyTap(label),
            splashFactory: NoSplash.splashFactory,
            highlightColor: colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurface,
                ).merge(AppTheme.tabularStyle),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _actionKey(
    BuildContext context, {
    String? label,
    IconData? icon,
    String? tooltip,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: SizedBox(
        height: _rowHeight,
        child: Material(
          color: colorScheme.secondaryContainer.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            splashFactory: NoSplash.splashFactory,
            highlightColor: colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            child: Tooltip(
              message: tooltip ?? label ?? '',
              child: Center(
                child: icon != null
                    ? Icon(
                        icon,
                        size: 20,
                        color: colorScheme.onSecondaryContainer,
                      )
                    : Text(
                        label ?? '',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
