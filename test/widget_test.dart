import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:plink/main.dart';
import 'package:plink/models/category_model.dart';
import 'package:plink/models/ledger_space_model.dart';
import 'package:plink/models/time_dimension.dart';
import 'package:plink/models/transaction_type.dart';
import 'package:plink/pages/bills_page.dart';
import 'package:plink/pages/profile_page.dart';
import 'package:plink/pages/stats_page.dart';
import 'package:plink/state/ledger_controller.dart';
import 'package:plink/theme/app_theme.dart';
import 'package:plink/widgets/common/app_bottom_sheet.dart';
import 'package:plink/widgets/ledger_skeleton.dart';

void main() {
  testWidgets('Plink clean default state shows empty guide and supports privacy toggle',
      (WidgetTester tester) async {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );
    await tester.pumpWidget(PlinkLedgerApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('我的账本'), findsOneWidget);
    expect(find.text('0.00'), findsOneWidget);
    expect(find.text('共 0 笔'), findsOneWidget);
    expect(find.text('暂无符合条件的账单'), findsOneWidget);

    await tester.tap(find.byIcon(LucideIcons.eye));
    await tester.pumpAndSettle();
    expect(find.text('****'), findsWidgets);
  });

  testWidgets(
      'Global fuzzy search works from Stats without jumping tabs, plus delete & undo',
      (WidgetTester tester) async {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );
    controller.addTransaction(
      title: '瑞幸冰美式',
      amount: 19.9,
      type: TransactionType.expense,
      categoryId: controller.expenseCategories.first.id,
      accountId: controller.visibleAccounts.first.id,
      dateTime: DateTime(2026, 12, 15, 10, 0),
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
    await tester.enterText(searchField, '瑞幸');
    await tester.pump(const Duration(milliseconds: 160));
    await tester.pumpAndSettle();
    expect(find.text('瑞幸冰美式'), findsOneWidget);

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

    final target = find.text('瑞幸冰美式');
    expect(target, findsOneWidget);
    await tester.drag(target, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('瑞幸冰美式'), findsNothing);
    expect(find.text('撤销'), findsOneWidget);

    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    expect(find.text('瑞幸冰美式'), findsOneWidget);
  });

  testWidgets(
      'Full bookkeeping loop: custom category, keypad, Stats drill-down, Profile & Appearance',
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

    expect(find.text('50.00'), findsOneWidget);
    expect(find.text('共 1 笔'), findsOneWidget);

    // Switch to Stats tab and drill down into 养宠明细
    await tester.tap(find.text('统计'));
    await tester.pumpAndSettle();
    final statsScrollable = find.descendant(
      of: find.byType(StatsPage),
      matching: find.byType(Scrollable),
    ).first;
    await tester.drag(statsScrollable, const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.tap(find.text('养宠').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('养宠').last);
    await tester.pumpAndSettle();
    expect(find.text('养宠明细'), findsOneWidget);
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

  test('Multi-space isolation, dynamic role templates, elder mode, account RBAC & AA settlements', () {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );

    expect(controller.activeSpace.name, '我的账本');
    expect(controller.visibleAccounts.length, 2);
    expect(controller.monthTransactions, isEmpty);

    // Create a groupPool space with savingsGoal & independent cover
    final poolSpace = controller.createSpace(
      name: '周末露营公费',
      type: LedgerSpaceType.groupPool,
      monthlyBudget: 3000,
      colorValue: AppSeedTheme.terracottaOrange.seedColor.toARGB32(),
      coverImagePath: '/tmp/camp.jpg',
      savingsGoal: 3000,
    );
    expect(controller.activeSpace.id, poolSpace.id);
    expect(controller.seedColor, AppSeedTheme.terracottaOrange.seedColor);
    expect(controller.wallpaperPath, '/tmp/camp.jpg');

    // Add a second restricted member & custom role
    final elderRole = controller.saveRoleConfig(
      MemberRoleConfig(
        id: 'role_elder_test',
        ledgerId: poolSpace.id,
        name: '长辈观察员',
        description: '只读大字模式',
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
    );
    final member2 = controller.saveMember(
      LedgerMember(
        id: 'mem_friend',
        ledgerId: poolSpace.id,
        nickname: '好友B',
        roleConfigId: elderRole.id,
        avatarColorValue: 0xFF00639B,
        allowedAccountIds: <String>[controller.visibleAccounts.first.id],
        monthlySpendLimit: 500,
      ),
    );

    final tx = controller.addTransaction(
      title: '天幕租赁',
      amount: 300,
      type: TransactionType.expense,
      categoryId: controller.expenseCategories.first.id,
      accountId: controller.visibleAccounts.first.id,
    );
    expect(controller.aaSettlements.length, 2);
    expect(controller.formatAaSettlementText(), contains('AA 均摊结算单'));

    // Switch to elder observer perspective
    controller.switchPerspective(member2.id);
    expect(controller.activeRole.isElderFriendlyMode, isTrue);
    expect(controller.activeRole.canCreateTransaction, isFalse);
    expect(controller.canEditTransaction(tx), isFalse);
    expect(controller.activeMember.monthlySpendLimit, 500);

    // Period & memoized stress test
    controller.setBillingStartDay(15);
    expect(controller.activePeriodLabel, '12/15-1/14');
    controller.setTimeDimension(TimeDimension.year);
    expect(controller.activePeriodLabel, '2026年');

    controller.shiftPeriod(-1);
    expect(controller.isCurrentPeriod, isFalse);
    expect(controller.searchAllTransactions('天幕').length, 1);

    controller.resetToCurrentPeriod();
    expect(controller.isCurrentPeriod, isTrue);

    final beforeCount = controller.searchAllTransactions('').length;
    controller.generateStressTestTransactions(count: 100);
    expect(controller.searchAllTransactions('').length, beforeCount + 100);
    expect(
      identical(controller.monthTransactions, controller.monthTransactions),
      isTrue,
    );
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
    expect(find.text('0.00'), findsOneWidget);
  });
}
