import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/account_model.dart';
import '../models/category_model.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import 'common/app_bottom_sheet.dart';
import 'common/icon_color_picker.dart';

/// Opens a keyboard-safe AppBottomSheet for creating or editing a payment/asset account.
Future<bool?> showAccountEditorSheet({
  required BuildContext context,
  required LedgerController controller,
  AccountModel? editingAccount,
}) {
  return showModalBottomSheet<bool>(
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
    builder: (_) => _AccountEditorSheetContent(
      controller: controller,
      editingAccount: editingAccount,
    ),
  );
}

class _AccountEditorSheetContent extends StatefulWidget {
  const _AccountEditorSheetContent({
    required this.controller,
    this.editingAccount,
  });

  final LedgerController controller;
  final AccountModel? editingAccount;

  @override
  State<_AccountEditorSheetContent> createState() =>
      _AccountEditorSheetContentState();
}

class _AccountEditorSheetContentState
    extends State<_AccountEditorSheetContent> {
  static const List<LucideIconOption> _accountIconOptions =
      <LucideIconOption>[
    LucideIconOption(key: 'wallet', label: '钱包', keywords: 'wallet 钱包'),
    LucideIconOption(key: 'landmark', label: '银行', keywords: 'landmark 银行'),
    LucideIconOption(
        key: 'smartphone', label: '手机支付', keywords: 'smartphone 支付宝 微信'),
    LucideIconOption(key: 'creditCard', label: '银行卡', keywords: 'creditcard 信用卡'),
    LucideIconOption(key: 'piggyBank', label: '储蓄', keywords: 'piggybank 储蓄'),
    LucideIconOption(key: 'banknote', label: '现金', keywords: 'banknote 现金'),
    LucideIconOption(key: 'coins', label: '零钱', keywords: 'coins 零钱'),
  ];

  late final TextEditingController _nameController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _balanceController;

  late final ValueNotifier<String> _selectedIconKey;
  late final ValueNotifier<CategoryColorSwatch> _selectedSwatch;
  final ValueNotifier<String?> _errorText = ValueNotifier<String?>(null);

  bool get _isEditing => widget.editingAccount != null;

  @override
  void initState() {
    super.initState();
    final editing = widget.editingAccount;
    _nameController = TextEditingController(text: editing?.name ?? '');
    _subtitleController = TextEditingController(text: editing?.subtitle ?? '');
    _balanceController = TextEditingController(
      text: editing != null ? editing.balance.toStringAsFixed(2) : '0.00',
    );
    _selectedIconKey = ValueNotifier<String>(editing?.iconKey ?? 'wallet');

    CategoryColorSwatch initialSwatch = AppTheme.categorySwatches.first;
    if (editing != null) {
      for (final swatch in AppTheme.categorySwatches) {
        if (swatch.containerColor.toARGB32() == editing.containerColorValue) {
          initialSwatch = swatch;
          break;
        }
      }
    }
    _selectedSwatch = ValueNotifier<CategoryColorSwatch>(initialSwatch);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _subtitleController.dispose();
    _balanceController.dispose();
    _selectedIconKey.dispose();
    _selectedSwatch.dispose();
    _errorText.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _errorText.value = '请输入账户名称';
      return;
    }
    final balance = double.tryParse(_balanceController.text.trim()) ?? 0.0;
    final swatch = _selectedSwatch.value;
    final editing = widget.editingAccount;

    if (editing != null) {
      widget.controller.updateAccount(
        editing.copyWith(
          name: name,
          subtitle: _subtitleController.text.trim(),
          balance: balance,
          iconKey: _selectedIconKey.value,
          containerColorValue: swatch.containerColor.toARGB32(),
          iconColorValue: swatch.iconColor.toARGB32(),
        ),
      );
    } else {
      widget.controller.addAccount(
        name: name,
        subtitle: _subtitleController.text.trim(),
        balance: balance,
        iconKey: _selectedIconKey.value,
        swatch: swatch,
      );
    }
    Navigator.of(context).pop(true);
  }

  void _delete() {
    final editing = widget.editingAccount;
    if (editing == null) return;
    final deleted = widget.controller.deleteAccount(editing.id);
    if (!deleted) {
      _errorText.value = '至少需要保留 1 个账户';
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AppBottomSheet(
      title: _isEditing ? '编辑账户' : '新建账户',
      maxHeightFactor: 0.88,
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
        visualDensity: VisualDensity.compact,
      ),
      trailing: FilledButton(
        onPressed: _save,
        style: FilledButton.styleFrom(
          elevation: 0,
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Text(
          '保存',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ValueListenableBuilder<String?>(
              valueListenable: _errorText,
              builder: (context, error, _) {
                return TextField(
                  controller: _nameController,
                  maxLength: 14,
                  onChanged: (_) {
                    if (_errorText.value != null) _errorText.value = null;
                  },
                  decoration: InputDecoration(
                    labelText: '账户名称',
                    hintText: '如：支付宝、工商银行卡',
                    errorText: error,
                    counterText: '',
                    filled: true,
                    fillColor: colorScheme.surfaceContainerLowest,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _subtitleController,
              maxLength: 20,
              decoration: InputDecoration(
                labelText: '账户说明（选填）',
                hintText: '如：日常消费 / 尾号 1234',
                counterText: '',
                filled: true,
                fillColor: colorScheme.surfaceContainerLowest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _balanceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              style: AppTheme.tabularStyle,
              decoration: InputDecoration(
                labelText: '当前余额（负数表示负债/信用卡欠款）',
                prefixText: '¥ ',
                filled: true,
                fillColor: colorScheme.surfaceContainerLowest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 14),
            IconColorPicker(
              selectedIconKey: _selectedIconKey,
              selectedSwatch: _selectedSwatch,
              iconOptions: _accountIconOptions,
              showSearch: false,
              gridHeight: 72,
              crossAxisCount: 7,
            ),
            if (_isEditing && widget.controller.accounts.length > 1) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: _delete,
                  style: FilledButton.styleFrom(
                    elevation: 0,
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(LucideIcons.trash2, size: 17),
                  label: const Text(
                    '删除该账户',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
