import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/ledger_space_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/common/app_bottom_sheet.dart';
import '../widgets/common/m3_segmented_switch.dart';
import '../widgets/common/transaction_tile.dart';
import '../widgets/ledger_skeleton.dart';

enum _StatsDimension { category, member }

/// Statistics tab with interactive Expense/Income Donut chart, Member contribution analysis,
/// and drill-down category/member detail sheets.
class StatsPage extends StatefulWidget {
  const StatsPage({
    super.key,
    required this.controller,
    required this.onEditTransaction,
    this.scrollController,
  });

  final LedgerController controller;
  final ValueChanged<TransactionModel> onEditTransaction;
  final ScrollController? scrollController;

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage>
    with AutomaticKeepAliveClientMixin {
  final ValueNotifier<TransactionType> _activeType =
      ValueNotifier<TransactionType>(TransactionType.expense);
  final ValueNotifier<_StatsDimension> _dimension =
      ValueNotifier<_StatsDimension>(_StatsDimension.category);
  final ValueNotifier<String?> _selectedCategoryId =
      ValueNotifier<String?>(null);

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _activeType.dispose();
    _dimension.dispose();
    _selectedCategoryId.dispose();
    super.dispose();
  }

  void _onCategoryTapped(CategoryStatItem item) {
    HapticFeedback.selectionClick();
    if (_selectedCategoryId.value == item.category.id) {
      _openCategoryDetailSheet(item);
    } else {
      _selectedCategoryId.value = item.category.id;
    }
  }

  Future<void> _openCategoryDetailSheet(CategoryStatItem item) async {
    final category = item.category;
    final type = _activeType.value;
    await showAppBottomSheet<void>(
      context: context,
      title: '${category.name}明细',
      leading: Padding(
        padding: const EdgeInsets.only(right: 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: category.containerColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(
              category.icon,
              size: 16,
              color: category.iconColor,
            ),
          ),
        ),
      ),
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      wrapInScrollView: false,
      maxHeightFactor: 0.72,
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        return ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final entries = widget.controller.monthTransactions
                .where(
                  (tx) => tx.type == type && tx.categoryId == category.id,
                )
                .toList(growable: false);
            final sum = entries.fold(0.0, (acc, tx) => acc + tx.amount);

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                  child: Row(
                    children: [
                      Text(
                        '${widget.controller.activePeriodLabel} · 共 ${entries.length} 笔',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        LedgerFormatters.formatCurrency(
                          sum,
                          privacyMode: widget.controller.privacyMode,
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: colorScheme.onSurface,
                        ).merge(AppTheme.tabularStyle),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  thickness: 0.6,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                ),
                if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      '暂无该分类账单',
                      style: TextStyle(
                        fontSize: 14,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Divider(
                          height: 1,
                          thickness: 0.6,
                          color: colorScheme.outlineVariant
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      itemBuilder: (context, index) {
                        final tx = entries[index];
                        return TransactionTile(
                          transaction: tx,
                          controller: widget.controller,
                          showFullDate: true,
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            widget.onEditTransaction(tx);
                          },
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openMemberDetailSheet(MemberStatItem item) async {
    final type = _activeType.value;
    await showAppBottomSheet<void>(
      context: context,
      title: '${item.creatorName} (${item.roleName})',
      leading: Padding(
        padding: const EdgeInsets.only(right: 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: item.avatarColor.withValues(alpha: 0.16),
            shape: BoxShape.circle,
          ),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Center(
              child: Text(
                item.creatorName.characters.first,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: item.avatarColor,
                ),
              ),
            ),
          ),
        ),
      ),
      trailing: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(LucideIcons.x, size: 20),
      ),
      wrapInScrollView: false,
      maxHeightFactor: 0.72,
      builder: (sheetContext) {
        final colorScheme = Theme.of(sheetContext).colorScheme;
        return ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final entries = widget.controller.monthTransactions
                .where(
                  (tx) => tx.type == type && tx.creatorId == item.creatorId,
                )
                .toList(growable: false);
            final sum = entries.fold(0.0, (acc, tx) => acc + tx.amount);

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Row(
                    children: [
                      Text(
                        '${widget.controller.activePeriodLabel} · 共 ${entries.length} 笔',
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        widget.controller.privacyMode
                            ? '¥****'
                            : LedgerFormatters.formatCurrency(sum),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: colorScheme.primary,
                        ).merge(AppTheme.tabularStyle),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
                if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      '暂无记录',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Divider(
                          height: 1,
                          thickness: 0.6,
                          color: colorScheme.outlineVariant
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      itemBuilder: (context, index) {
                        final tx = entries[index];
                        return TransactionTile(
                          transaction: tx,
                          controller: widget.controller,
                          showFullDate: true,
                          onTap: () {
                            if (!widget.controller.canEditTransaction(tx)) {
                              return;
                            }
                            Navigator.of(sheetContext).pop();
                            widget.onEditTransaction(tx);
                          },
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.controller,
        _activeType,
        _dimension,
      ]),
      builder: (context, _) {
        final type = _activeType.value;
        final canCompareMembers =
            widget.controller.activeRole.canViewAllTransactions &&
                widget.controller.activeSpaceMembers.length > 1;
        final activeDim = canCompareMembers
            ? _dimension.value
            : _StatsDimension.category;
        final breakdown = widget.controller.categoryBreakdown(type);
        final memberList = widget.controller.memberBreakdown(type);
        final totalAmount = type == TransactionType.expense
            ? widget.controller.monthExpense
            : widget.controller.monthIncome;
        final privacy = widget.controller.privacyMode;

        if (_selectedCategoryId.value != null &&
            !breakdown
                .any((item) => item.category.id == _selectedCategoryId.value)) {
          _selectedCategoryId.value = null;
        }

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: widget.controller.isLoading
              ? const LedgerSkeleton(
                  key: ValueKey('stats_skeleton'),
                  isStats: true,
                )
              : CustomScrollView(
                  key: const ValueKey('stats_content'),
                  controller: widget.scrollController,
                  slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
              sliver: SliverToBoxAdapter(
                child: RepaintBoundary(
                  child: DecoratedBox(
                    decoration:
                        AppTheme.cardDecoration(colorScheme, radius: 24),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      type == TransactionType.expense
                                          ? '支出结构分析'
                                          : '收入结构分析',
                                      style: const TextStyle(
                                        fontSize: 17.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '点击高亮，再次点击或点箭头看明细',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w400,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              M3SegmentedSwitch<TransactionType>(
                                segments: const [
                                  ButtonSegment<TransactionType>(
                                    value: TransactionType.expense,
                                    label: Text('支出'),
                                  ),
                                  ButtonSegment<TransactionType>(
                                    value: TransactionType.income,
                                    label: Text('收入'),
                                  ),
                                ],
                                selected: type,
                                onChanged: (next) {
                                  _selectedCategoryId.value = null;
                                  _activeType.value = next;
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (canCompareMembers) ...[
                            M3SegmentedSwitch<_StatsDimension>(
                              segments: const [
                                ButtonSegment<_StatsDimension>(
                                  value: _StatsDimension.category,
                                  label: Text('按分类分析'),
                                ),
                                ButtonSegment<_StatsDimension>(
                                  value: _StatsDimension.member,
                                  label: Text('按成员贡献'),
                                ),
                              ],
                              selected: activeDim,
                              onChanged: (next) => _dimension.value = next,
                            ),
                            const SizedBox(height: 18),
                          ] else
                            const SizedBox(height: 8),
                          if (activeDim == _StatsDimension.member) ...[
                            if (memberList.isEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 36),
                                child: Center(
                                  child: Text(
                                    '本月暂无成员${type.label}数据',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: memberList.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = memberList[index];
                                  return _MemberBreakdownRow(
                                    item: item,
                                    privacyMode: privacy,
                                    onTap: () => _openMemberDetailSheet(item),
                                  );
                                },
                              ),
                          ] else if (breakdown.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 36),
                              child: Center(
                                child: Column(
                                  children: [
                                    Icon(
                                      LucideIcons.trendingUp,
                                      size: 32,
                                      color: colorScheme.onSurfaceVariant
                                          .withValues(alpha: 0.6),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      '本月暂无${type.label}数据',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else ...[
                            Center(
                              child: _InteractiveDonutChart(
                                items: breakdown,
                                totalAmount: totalAmount,
                                typeLabel: type.label,
                                privacyMode: privacy,
                                selectedCategoryId: _selectedCategoryId,
                                onSelectItem: _onCategoryTapped,
                                onClearSelection: () {
                                  HapticFeedback.selectionClick();
                                  _selectedCategoryId.value = null;
                                },
                              ),
                            ),
                            const SizedBox(height: 24),
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: breakdown.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final item = breakdown[index];
                                return ValueListenableBuilder<String?>(
                                  valueListenable: _selectedCategoryId,
                                  builder: (context, selectedId, _) {
                                    return _CategoryBreakdownRow(
                                      item: item,
                                      privacyMode: privacy,
                                      isSelected:
                                          selectedId == item.category.id,
                                      onTap: () => _onCategoryTapped(item),
                                      onDetailTap: () =>
                                          _openCategoryDetailSheet(item),
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.controller.activeSpace.type ==
                    LedgerSpaceType.groupPool &&
                widget.controller.activeRole.canViewAllTransactions)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverToBoxAdapter(
                  child: _AaSettlementCard(
                    controller: widget.controller,
                    privacyMode: privacy,
                  ),
                ),
              ),
          ],
        ),
        );
      },
    );
  }
}

class _InteractiveDonutChart extends StatelessWidget {
  const _InteractiveDonutChart({
    required this.items,
    required this.totalAmount,
    required this.typeLabel,
    required this.privacyMode,
    required this.selectedCategoryId,
    required this.onSelectItem,
    required this.onClearSelection,
  });

  final List<CategoryStatItem> items;
  final double totalAmount;
  final String typeLabel;
  final bool privacyMode;
  final ValueNotifier<String?> selectedCategoryId;
  final ValueChanged<CategoryStatItem> onSelectItem;
  final VoidCallback onClearSelection;

  static const double _size = 196;

  void _handleTapDown(TapDownDetails details) {
    const center = Offset(_size / 2, _size / 2);
    final delta = details.localPosition - center;
    final distance = delta.distance;
    if (distance < 48) {
      if (selectedCategoryId.value != null) {
        onClearSelection();
      }
      return;
    }
    if (distance > _size / 2 + 6) return;

    var angle = math.atan2(delta.dy, delta.dx) + math.pi / 2;
    if (angle < 0) angle += math.pi * 2;
    final fraction = angle / (math.pi * 2);

    double cumulative = 0.0;
    for (final item in items) {
      cumulative += item.ratio;
      if (fraction <= cumulative) {
        onSelectItem(item);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<String?>(
      valueListenable: selectedCategoryId,
      builder: (context, selectedId, _) {
        CategoryStatItem? selectedItem;
        if (selectedId != null) {
          for (final item in items) {
            if (item.category.id == selectedId) {
              selectedItem = item;
              break;
            }
          }
        }

        final centerTitle =
            selectedItem != null ? selectedItem.category.name : '本月总$typeLabel';
        final centerValue = LedgerFormatters.formatCurrency(
          selectedItem?.amount ?? totalAmount,
          privacyMode: privacyMode,
        );
        final centerSub = selectedItem != null
            ? '${(selectedItem.ratio * 100).toStringAsFixed(1)}% · ${selectedItem.count} 笔'
            : '${items.length} 个分类';

        return GestureDetector(
          onTapDown: _handleTapDown,
          child: SizedBox(
            width: _size,
            height: _size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(_size, _size),
                  painter: _DonutChartPainter(
                    items: items,
                    selectedCategoryId: selectedId,
                    trackColor: colorScheme.surfaceContainerHigh,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        centerTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        centerValue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.4,
                          color: colorScheme.onSurface,
                        ).merge(AppTheme.tabularStyle),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        centerSub,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                          color: colorScheme.onSurfaceVariant,
                        ).merge(AppTheme.tabularStyle),
                      ),
                    ],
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

class _DonutChartPainter extends CustomPainter {
  const _DonutChartPainter({
    required this.items,
    required this.selectedCategoryId,
    required this.trackColor,
  });

  final List<CategoryStatItem> items;
  final String? selectedCategoryId;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width / 2 - 18;
    const baseStroke = 20.0;
    const selectedStroke = 26.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = baseStroke;
    canvas.drawCircle(center, baseRadius, trackPaint);

    double startAngle = -math.pi / 2;
    final gapRadians = items.length > 1 ? 0.035 : 0.0;

    for (final item in items) {
      final rawSweep = item.ratio * math.pi * 2;
      final sweep = math.max(0.02, rawSweep - gapRadians);
      final isSelected = item.category.id == selectedCategoryId;
      final paint = Paint()
        ..color = selectedCategoryId != null && !isSelected
            ? item.category.iconColor.withValues(alpha: 0.35)
            : item.category.iconColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? selectedStroke : baseStroke
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: baseRadius),
        startAngle,
        sweep,
        false,
        paint,
      );
      startAngle += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.items != items ||
        oldDelegate.selectedCategoryId != selectedCategoryId ||
        oldDelegate.trackColor != trackColor;
  }
}

class _CategoryBreakdownRow extends StatelessWidget {
  const _CategoryBreakdownRow({
    required this.item,
    required this.privacyMode,
    required this.isSelected,
    required this.onTap,
    required this.onDetailTap,
  });

  final CategoryStatItem item;
  final bool privacyMode;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onDetailTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final category = item.category;
    final percentText = '${(item.ratio * 100).toStringAsFixed(1)}%';
    final amountText = LedgerFormatters.formatCurrency(
      item.amount,
      privacyMode: privacyMode,
    );

    return Material(
      color: isSelected
          ? colorScheme.secondaryContainer.withValues(alpha: 0.42)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: category.containerColor,
                      borderRadius: BorderRadius.circular(10),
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
                  const SizedBox(width: 10),
                  Text(
                    category.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$percentText · ${item.count}笔',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: colorScheme.onSurfaceVariant,
                    ).merge(AppTheme.tabularStyle),
                  ),
                  const Spacer(),
                  Text(
                    amountText,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ).merge(AppTheme.tabularStyle),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: onDetailTap,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        LucideIcons.chevronRight,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: item.ratio.clamp(0.0, 1.0),
                minHeight: 7,
                borderRadius: BorderRadius.circular(6),
                backgroundColor: colorScheme.surfaceContainerHigh,
                valueColor: AlwaysStoppedAnimation<Color>(category.iconColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberBreakdownRow extends StatelessWidget {
  const _MemberBreakdownRow({
    required this.item,
    required this.privacyMode,
    required this.onTap,
  });

  final MemberStatItem item;
  final bool privacyMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final percentText = '${(item.ratio * 100).toStringAsFixed(1)}%';
    final amountText = privacyMode
        ? '¥****'
        : LedgerFormatters.formatCurrency(item.amount);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: item.avatarColor.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: Center(
                        child: Text(
                          item.creatorName.characters.first,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: item.avatarColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    item.creatorName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 6),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        item.roleName,
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$percentText · ${item.count}笔',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ).merge(AppTheme.tabularStyle),
                  ),
                  const Spacer(),
                  Text(
                    amountText,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ).merge(AppTheme.tabularStyle),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: item.ratio.clamp(0.0, 1.0),
                minHeight: 7,
                borderRadius: BorderRadius.circular(6),
                backgroundColor: colorScheme.surfaceContainerHigh,
                valueColor: AlwaysStoppedAnimation<Color>(item.avatarColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AaSettlementCard extends StatelessWidget {
  const _AaSettlementCard({
    required this.controller,
    required this.privacyMode,
  });

  final LedgerController controller;
  final bool privacyMode;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final items = controller.aaSettlements;
    final total = controller.monthExpense;
    final share = items.isEmpty ? 0.0 : total / items.length;

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: AppTheme.cardDecoration(colorScheme, radius: 24),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AA 公费均摊结算单',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          privacyMode
                              ? '${items.length} 人人均 ¥****'
                              : '${items.length} 人人均 ¥${LedgerFormatters.formatAmount(share)}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colorScheme.onSurfaceVariant,
                          ).merge(AppTheme.tabularStyle),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      HapticFeedback.selectionClick();
                      await Clipboard.setData(
                        ClipboardData(text: controller.formatAaSettlementText()),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(content: Text('已复制 AA 结算单到剪贴板')),
                        );
                    },
                    style: FilledButton.styleFrom(
                      elevation: 0,
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(LucideIcons.copy, size: 14),
                    label: const Text('复制账单'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final isReceive = item.netBalance >= 0.01;
                  final isPay = item.netBalance <= -0.01;
                  final badgeColor = isReceive
                      ? const Color(0xFF146C2E)
                      : isPay
                          ? colorScheme.error
                          : colorScheme.onSurfaceVariant;
                  final statusText = privacyMode
                      ? '****'
                      : isReceive
                          ? '应收回 ¥${LedgerFormatters.formatAmount(item.netBalance)}'
                          : isPay
                              ? '应补交 ¥${LedgerFormatters.formatAmount(item.netBalance.abs())}'
                              : '已结清';

                  return Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: item.avatarColor.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: Center(
                            child: Text(
                              item.nickname.characters.first,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: item.avatarColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.nickname} · ${item.roleName}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              privacyMode
                                  ? '已垫付 ¥****'
                                  : '已垫付 ¥${LedgerFormatters.formatAmount(item.paidAmount)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ).merge(AppTheme.tabularStyle),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        statusText,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: badgeColor,
                        ).merge(AppTheme.tabularStyle),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
