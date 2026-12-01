import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/account_model.dart';
import '../state/ledger_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/account_editor_sheet.dart';

/// Accounts tab with net worth overview, quick transfer & add account actions, and tap-to-edit accounts.
class AccountsPage extends StatefulWidget {
  const AccountsPage({
    super.key,
    required this.controller,
    required this.onStartTransfer,
  });

  final LedgerController controller;
  final VoidCallback onStartTransfer;

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _openAccountEditor({AccountModel? editing}) async {
    await showAccountEditorSheet(
      context: context,
      controller: widget.controller,
      editingAccount: editing,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final privacy = widget.controller.privacyMode;
        final accounts = widget.controller.accounts;

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              sliver: SliverToBoxAdapter(
                child: RepaintBoundary(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          colorScheme.primary,
                          Color.lerp(
                            colorScheme.primary,
                            colorScheme.tertiary,
                            0.25,
                          )!,
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '净资产总览',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                  color: colorScheme.onPrimary
                                      .withValues(alpha: 0.85),
                                ),
                              ),
                              const Spacer(),
                              InkWell(
                                onTap: widget.controller.togglePrivacyMode,
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    privacy
                                        ? LucideIcons.eyeOff
                                        : LucideIcons.eye,
                                    size: 16,
                                    color: colorScheme.onPrimary
                                        .withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            privacy
                                ? '¥ ****'
                                : '¥ ${LedgerFormatters.formatAmount(widget.controller.totalNetAssets)}',
                            style: TextStyle(
                              fontSize: 35,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.5,
                              color: colorScheme.onPrimary,
                            ).merge(AppTheme.tabularStyle),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Text(
                                privacy
                                    ? '总资产 ¥****'
                                    : '总资产 ¥${LedgerFormatters.formatAmount(widget.controller.positiveAssets)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: colorScheme.onPrimary
                                      .withValues(alpha: 0.85),
                                ).merge(AppTheme.tabularStyle),
                              ),
                              const SizedBox(width: 16),
                              Text(
                                privacy
                                    ? '负债 ¥****'
                                    : '负债 ¥${LedgerFormatters.formatAmount(widget.controller.liabilities)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: colorScheme.onPrimary
                                      .withValues(alpha: 0.85),
                                ).merge(AppTheme.tabularStyle),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: widget.onStartTransfer,
                                  style: FilledButton.styleFrom(
                                    elevation: 0,
                                    backgroundColor: colorScheme.onPrimary
                                        .withValues(alpha: 0.18),
                                    foregroundColor: colorScheme.onPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(
                                    LucideIcons.arrowLeftRight,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    '账户转账',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  onPressed: () => _openAccountEditor(),
                                  style: FilledButton.styleFrom(
                                    elevation: 0,
                                    backgroundColor: colorScheme.onPrimary
                                        .withValues(alpha: 0.18),
                                    foregroundColor: colorScheme.onPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(LucideIcons.plus, size: 16),
                                  label: const Text(
                                    '添加账户',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const Text(
                      '全部账户',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '点击账户可编辑余额',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverToBoxAdapter(
                child: RepaintBoundary(
                  child: DecoratedBox(
                    decoration:
                        AppTheme.cardDecoration(colorScheme, radius: 24),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: accounts.length,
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
                        final account = accounts[index];
                        final isNegative = account.balance < 0;
                        return InkWell(
                          onTap: () => _openAccountEditor(editing: account),
                          borderRadius: BorderRadius.vertical(
                            top: index == 0
                                ? const Radius.circular(24)
                                : Radius.zero,
                            bottom: index == accounts.length - 1
                                ? const Radius.circular(24)
                                : Radius.zero,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 16,
                            ),
                            child: Row(
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: account.containerColor,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: Icon(
                                      account.icon,
                                      size: 20,
                                      color: account.iconColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        account.name,
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w500,
                                          color: colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        account.subtitle,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  privacy
                                      ? '¥ ****'
                                      : '${isNegative ? '-' : ''}¥ ${LedgerFormatters.formatAmount(account.balance)}',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: isNegative
                                        ? colorScheme.error
                                        : colorScheme.onSurface,
                                  ).merge(AppTheme.tabularStyle),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
