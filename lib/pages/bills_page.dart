import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/transaction_model.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/category_filter_bar.dart';
import '../widgets/hero_overview_card.dart';
import '../widgets/ledger_skeleton.dart';
import '../widgets/transaction_group_card.dart';

/// Primary Bills tab kept alive across navigation switches and rendered lazily via CustomScrollView + SliverList.builder.
class BillsPage extends StatefulWidget {
  const BillsPage({
    super.key,
    required this.controller,
    required this.onEditBudget,
    required this.onEditTransaction,
    this.onRepeatTransaction,
    this.scrollController,
  });

  final LedgerController controller;
  final VoidCallback onEditBudget;
  final ValueChanged<TransactionModel> onEditTransaction;
  final ValueChanged<TransactionModel>? onRepeatTransaction;
  final ScrollController? scrollController;

  @override
  State<BillsPage> createState() => _BillsPageState();
}

class _BillsPageState extends State<BillsPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  void _handleDelete(BuildContext context, TransactionModel tx) {
    final removed = widget.controller.deleteTransaction(tx.id);
    if (removed == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('已删除「${removed.title}」'),
          action: SnackBarAction(
            label: '撤销',
            onPressed: () => widget.controller.restoreTransaction(removed),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final groups = widget.controller.groupedTransactions;
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: widget.controller.isLoading
              ? const LedgerSkeleton(key: ValueKey('bills_skeleton'))
              : CustomScrollView(
                  key: const ValueKey('bills_content'),
                  controller: widget.scrollController,
                  slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 6)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: HeroOverviewCard(
                  controller: widget.controller,
                  onBudgetTap: widget.onEditBudget,
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
            SliverToBoxAdapter(
              child: CategoryFilterBar(controller: widget.controller),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 18)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    const Text(
                      '账单明细',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      widget.controller.selectedCategoryId != null
                          ? '匹配 ${widget.controller.filteredTransactions.length} 笔'
                          : '按时间倒序',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            if (groups.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DecoratedBox(
                    decoration:
                        AppTheme.cardDecoration(colorScheme, radius: 24),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 40,
                      ),
                      child: Column(
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: SizedBox(
                              width: 52,
                              height: 52,
                              child: Icon(
                                LucideIcons.sparkles,
                                size: 24,
                                color: colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '暂无符合条件的账单',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '点击右下角「记一笔」或调整筛选条件',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (widget.controller.selectedCategoryId != null) ...[
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: () =>
                                  widget.controller.setSelectedCategory(null),
                              child: const Text('查看全部分类'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final group = groups[index];
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index < groups.length - 1 ? 12 : 0,
                      ),
                      child: TransactionGroupCard(
                        group: group,
                        controller: widget.controller,
                        onEditTransaction: widget.onEditTransaction,
                        onDeleteTransaction: (tx) => _handleDelete(context, tx),
                        onRepeatTransaction: widget.onRepeatTransaction,
                      ),
                    );
                  },
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
        );
      },
    );
  }
}
