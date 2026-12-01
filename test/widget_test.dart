import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:plink/main.dart';
import 'package:plink/models/category_model.dart';
import 'package:plink/models/ledger_space_model.dart';
import 'package:plink/models/time_dimension.dart';
import 'package:plink/pages/bills_page.dart';
import 'package:plink/pages/profile_page.dart';
import 'package:plink/pages/stats_page.dart';
import 'package:plink/state/ledger_controller.dart';
import 'package:plink/theme/app_theme.dart';
import 'package:plink/widgets/common/app_bottom_sheet.dart';
import 'package:plink/widgets/ledger_skeleton.dart';

void main() {
  testWidgets('Plink multi-space ledger displays 温馨大家庭 preset data and privacy toggle',
      (WidgetTester tester) async {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );
    await tester.pumpWidget(PlinkLedgerApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('温馨大家庭'), findsOneWidget);
    expect(find.text('940.50'), findsOneWidget);
    expect(find.text('共 5 笔'), findsOneWidget);

    await tester.tap(find.byIcon(LucideIcons.eye));
    await tester.pumpAndSettle();
    expect(find.text('940.50'), findsNothing);
    expect(find.text('****'), findsWidgets);
  });

  testWidgets(
      'Global fuzzy search works from Stats without jumping tabs, plus delete & undo',
      (WidgetTester tester) async {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );
    await tester.pumpWidget(PlinkLedgerApp(controller: controller));
    await tester.pumpAndSettle();

    // Switch to Stats tab and open global search
    await tester.tap(find.text('统计'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(LucideIcons.search));
    await tester.pumpAndSettle();

    final searchField = find.descendant(
      of: find.byType(AppBottomSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(searchField, '盒马');
    await tester.pump(const Duration(milliseconds: 160));
    await tester.pumpAndSettle();
    expect(find.text('盒马鲜生买菜与水果'), findsOneWidget);

    // Close search sheet and verify we stayed on Stats tab
    await tester.tap(find.byIcon(LucideIcons.x).first);
    await tester.pumpAndSettle();
    expect(find.byType(StatsPage), findsOneWidget);

    // Return to Bills and test swipe delete + undo
    await tester.tap(find.text('账单'));
    await tester.pumpAndSettle();
    final billsScrollable = find.descendant(
      of: find.byType(BillsPage),
      matching: find.byType(Scrollable),
    ).first;
    await tester.drag(billsScrollable, const Offset(0, -180));
    await tester.pumpAndSettle();

    final target = find.text('盒马鲜生买菜与水果');
    expect(target, findsOneWidget);
    await tester.drag(target, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('盒马鲜生买菜与水果'), findsNothing);
    expect(find.text('撤销'), findsOneWidget);

    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    expect(find.text('盒马鲜生买菜与水果'), findsOneWidget);
  });

  testWidgets(
      'Full bookkeeping loop: custom category, keypad, member drill-down, Profile & Appearance',
      (WidgetTester tester) async {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );
    await tester.pumpWidget(PlinkLedgerApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    // Open custom category bottom sheet and create 养宠
    await tester.tap(find.text('自定义'));
    await tester.pumpAndSettle();

    final sheetFields = find.descendant(
      of: find.byType(AppBottomSheet),
      matching: find.byType(TextField),
    );
    await tester.enterText(sheetFields.first, '养宠');
    await tester.enterText(sheetFields.last, '猫');
    await tester.pump();
    await tester.tap(find.byIcon(LucideIcons.cat));
    await tester.pump();
    await tester.tap(find.text('保存分类'));
    await tester.pumpAndSettle();

    expect(LucideIconRegistry.resolve('cat'), LucideIcons.cat);

    // Enter amount 50 via calculator keypad
    await tester.tap(find.text('5'));
    await tester.tap(find.text('0'));
    await tester.pump();
    expect(find.text('¥ 50'), findsOneWidget);

    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();

    expect(find.text('990.50'), findsOneWidget);
    expect(find.text('共 6 笔'), findsOneWidget);

    // Switch to Stats tab, switch to member contribution, and drill down into 妈妈
    await tester.tap(find.text('统计'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('按成员贡献'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('妈妈').first);
    await tester.pumpAndSettle();
    expect(find.text('妈妈 (家庭总管)'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.x).last);
    await tester.pumpAndSettle();

    // Switch to Profile tab: verify concise settings, RBAC center, and 个性装扮
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.text('记账天数'), findsOneWidget);
    expect(find.text('切换体验视角'), findsOneWidget);
    expect(find.text('成员与自定义角色管理'), findsOneWidget);
    expect(find.text('安全解锁'), findsOneWidget);

    final profileScrollable = find.descendant(
      of: find.byType(ProfilePage),
      matching: find.byType(Scrollable),
    ).first;
    await tester.scrollUntilVisible(
      find.text('系统权限管理'),
      200,
      scrollable: profileScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('系统权限管理'));
    await tester.pumpAndSettle();
    expect(find.text('通知提醒权限'), findsOneWidget);
    expect(find.text('相机权限'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.x).last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('个性装扮'),
      -200,
      scrollable: profileScrollable,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('个性装扮'));
    await tester.pumpAndSettle();
    expect(find.text('自由色相调节'), findsOneWidget);
    await tester.tap(find.text('赤陶橘'));
    await tester.pumpAndSettle();
    expect(controller.seedColor, AppSeedTheme.terracottaOrange.seedColor);
  });

  test('Multi-space isolation, dynamic role templates, elder mode, and account-level RBAC', () {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );

    // 1. Family space: 妈妈 sees all 4 accounts & 5 transactions
    expect(controller.activeSpace.name, '温馨大家庭');
    expect(controller.visibleAccounts.length, 4);
    expect(controller.monthTransactions.length, 5);

    // Switch perspective to 弟弟 (零花钱受限): isolated to 1 account & own tx only
    controller.switchPerspective('mem_kid');
    expect(controller.visibleAccounts.length, 1);
    expect(controller.visibleAccounts.first.id, 'acc_fam_pocket');
    expect(controller.activeRole.canViewTotalAssets, isFalse);
    expect(controller.monthTransactions.length, 1);
    expect(controller.monthTransactions.first.creatorId, 'mem_kid');

    // Switch perspective to 爷爷 (长辈关怀): elder mode, read-only, cannot edit/create
    controller.switchPerspective('mem_grandpa');
    expect(controller.activeRole.isElderFriendlyMode, isTrue);
    expect(controller.activeRole.canCreateTransaction, isFalse);
    expect(
      controller.canEditTransaction(controller.monthTransactions.first),
      isFalse,
    );

    // 2. Switch to Company space: 星辰科技财务账
    controller.switchSpace('space_company');
    expect(controller.activeSpace.type, LedgerSpaceType.company);
    expect(controller.activeMember.id, 'mem_boss');

    // 出纳专员 (小王): can edit own tx, cannot edit others (anti-tampering)
    controller.switchPerspective('mem_cashier');
    expect(controller.visibleAccounts.length, 2);
    final ownTx = controller.monthTransactions
        .firstWhere((t) => t.creatorId == 'mem_cashier');
    final otherTx = controller.monthTransactions
        .firstWhere((t) => t.creatorId != 'mem_cashier');
    expect(controller.canEditTransaction(ownTx), isTrue);
    expect(controller.canEditTransaction(otherTx), isFalse);

    // 市场部员工 (陈敏): sees only own reimbursements, total assets masked
    controller.switchPerspective('mem_staff');
    expect(controller.activeRole.canViewTotalAssets, isFalse);
    expect(controller.monthTransactions.length, 1);
    expect(controller.monthTransactions.first.creatorId, 'mem_staff');

    // 3. Dynamic custom role template creation
    final customRole = controller.saveRoleConfig(
      const MemberRoleConfig(
        id: 'role_custom_auditor',
        ledgerId: 'space_company',
        name: '外部审计员',
        description: '只读全公司账目与总资产',
        canViewAllTransactions: true,
        canViewTotalAssets: true,
        canCreateTransaction: false,
        canEditOwnTransaction: false,
        canEditAllTransactions: false,
        canTransfer: false,
        canManageAccountsAndBudget: false,
        canManageMembers: false,
        isElderFriendlyMode: false,
      ),
    );
    expect(
      controller.activeSpaceRoles.any((r) => r.id == customRole.id),
      isTrue,
    );

    // 4. Billing cycle, global search, period reset & memoized stress test
    controller.setBillingStartDay(15);
    expect(controller.activePeriodLabel, '12/15-1/14');
    controller.setTimeDimension(TimeDimension.year);
    expect(controller.activePeriodLabel, '2026年');

    controller.switchPerspective('mem_boss');
    controller.shiftPeriod(-1);
    expect(controller.isCurrentPeriod, isFalse);
    expect(controller.monthTransactions, isEmpty);
    expect(controller.searchAllTransactions('阿里云').length, 1);

    controller.resetToCurrentPeriod();
    expect(controller.isCurrentPeriod, isTrue);

    final beforeCount = controller.searchAllTransactions('').length;
    controller.generateStressTestTransactions(count: 100);
    expect(controller.searchAllTransactions('').length, beforeCount + 100);
    expect(
      identical(controller.monthTransactions, controller.monthTransactions),
      isTrue,
    );

    // 5. Space auto-theming, independent cover, member spend limit & AA settlements
    controller.switchSpace('space_family');
    expect(controller.seedColor, AppSeedTheme.sageGreen.seedColor);
    controller.updateSpaceAppearance(coverImagePath: '/tmp/family_cover.jpg');
    expect(controller.wallpaperPath, '/tmp/family_cover.jpg');
    controller.switchPerspective('mem_kid');
    expect(controller.activeMember.monthlySpendLimit, 400);
    expect(controller.activeMemberMonthExpense, 24.0);

    controller.switchSpace('space_pool');
    expect(controller.seedColor, AppSeedTheme.terracottaOrange.seedColor);
    expect(controller.wallpaperPath, isNull);
    expect(controller.activeSpace.savingsGoal, 15000);
    final settlements = controller.aaSettlements;
    expect(settlements.length, 3);
    expect(controller.formatAaSettlementText(), contains('AA 均摊结算单'));
  });

  testWidgets('BillsPage shows LedgerSkeleton while loading and renders content after',
      (WidgetTester tester) async {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );
    controller.isLoadingNotifier.value = true;
    await tester.pumpWidget(PlinkLedgerApp(controller: controller));
    await tester.pump();
    expect(find.byType(LedgerSkeleton), findsOneWidget);

    controller.isLoadingNotifier.value = false;
    controller.notifyListeners();
    await tester.pumpAndSettle();
    expect(find.byType(LedgerSkeleton), findsNothing);
    expect(find.text('账单明细'), findsOneWidget);
    expect(find.text('940.50'), findsOneWidget);
  });
}
