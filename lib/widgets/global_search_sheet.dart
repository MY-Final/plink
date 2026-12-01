import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/transaction_model.dart';
import '../state/ledger_controller.dart';
import 'common/app_bottom_sheet.dart';
import 'common/transaction_tile.dart';

/// Global fuzzy search bottom sheet spanning ALL historical months, categories, accounts, and amounts.
Future<void> showGlobalSearchSheet({
  required BuildContext context,
  required LedgerController controller,
  required ValueChanged<TransactionModel> onEditTransaction,
}) {
  return showAppBottomSheet<void>(
    context: context,
    title: '全局搜索账单',
    trailing: IconButton(
      onPressed: () => Navigator.of(context).pop(),
      icon: const Icon(LucideIcons.x, size: 20),
    ),
    wrapInScrollView: false,
    maxHeightFactor: 0.85,
    builder: (sheetContext) => _GlobalSearchContent(
      controller: controller,
      onEditTransaction: (tx) {
        Navigator.of(sheetContext).pop();
        onEditTransaction(tx);
      },
    ),
  );
}

class _GlobalSearchContent extends StatefulWidget {
  const _GlobalSearchContent({
    required this.controller,
    required this.onEditTransaction,
  });

  final LedgerController controller;
  final ValueChanged<TransactionModel> onEditTransaction;

  @override
  State<_GlobalSearchContent> createState() => _GlobalSearchContentState();
}

class _GlobalSearchContentState extends State<_GlobalSearchContent> {
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _query = ValueNotifier<String>('');
  Timer? _debounceTimer;

  void _onSearchChanged(String val) {
    _debounceTimer?.cancel();
    if (val.isEmpty) {
      _query.value = '';
      return;
    }
    _debounceTimer = Timer(const Duration(milliseconds: 120), () {
      _query.value = val;
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: ValueListenableBuilder<String>(
            valueListenable: _query,
            builder: (context, query, _) {
              return TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: '搜索全历史备注、分类、账户或金额...',
                  prefixIcon: Icon(
                    LucideIcons.search,
                    size: 18,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _debounceTimer?.cancel();
                            _searchController.clear();
                            _query.value = '';
                          },
                          icon: Icon(
                            LucideIcons.x,
                            size: 18,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: colorScheme.surfaceContainerLow,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: Listenable.merge(<Listenable>[
              _query,
              widget.controller,
            ]),
            builder: (context, _) {
              final results =
                  widget.controller.searchAllTransactions(_query.value);
              if (results.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.search,
                        size: 32,
                        color:
                            colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '未找到匹配的账单记录',
                        style: TextStyle(
                          fontSize: 14,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              }
              return ListView.separated(
                itemCount: results.length,
                separatorBuilder: (_, _) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(
                    height: 1,
                    thickness: 0.6,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                  ),
                ),
                itemBuilder: (context, index) {
                  final tx = results[index];
                  return TransactionTile(
                    transaction: tx,
                    controller: widget.controller,
                    showFullDate: true,
                    onTap: () => widget.onEditTransaction(tx),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
