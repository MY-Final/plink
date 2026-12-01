import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:plink/main.dart';
import 'package:plink/models/category_model.dart';
import 'package:plink/models/time_dimension.dart';
import 'package:plink/pages/bills_page.dart';
import 'package:plink/pages/profile_page.dart';
import 'package:plink/pages/stats_page.dart';
import 'package:plink/state/ledger_controller.dart';
import 'package:plink/theme/app_theme.dart';
import 'package:plink/widgets/common/app_bottom_sheet.dart';
import 'package:plink/widgets/ledger_skeleton.dart';

void main() {
  testWidgets('Plink ledger displays preset data and privacy toggle',
      (WidgetTester tester) async {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );
    await tester.pumpWidget(PlinkLedgerApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('2026年 12月'), findsOneWidget);
    expect(find.text('197.00'), findsOneWidget);
    expect(find.text('共 5 笔'), findsOneWidget);
    expect(find.text('¥9,800.00'), findsOneWidget);
    expect(find.text('¥9,603.00'), findsOneWidget);
    expect(find.text('今天'), findsOneWidget);
    expect(find.text('记一笔'), findsOneWidget);

    // Top bar no longer has palette button
    expect(find.byIcon(LucideIcons.palette), findsNothing);

    // Toggle privacy mode while Hero card is visible
    await tester.tap(find.byIcon(LucideIcons.eye));
    await tester.pump();
    expect(find.text('****'), findsWidgets);
    await tester.tap(find.byIcon(LucideIcons.eyeOff));
    await tester.pump();
    expect(find.text('197.00'), findsOneWidget);

    // Scroll down to verify Yesterday group card
    await tester.scrollUntilVisible(
      find.text('昨天'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('昨天'), findsOneWidget);
  });

  testWidgets('Global fuzzy search works from Stats without jumping tabs, plus delete & undo',
      (WidgetTester tester) async {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );
    await tester.pumpWidget(PlinkLedgerApp(controller: controller));
    await tester.pumpAndSettle();

    // Switch to Stats tab and tap Search: must stay on Stats and open Global Search sheet
    await tester.tap(find.text('统计'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.search));
    await tester.pumpAndSettle();

    expect(find.text('全局搜索账单'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '地铁');
    await tester.pump();
    expect(find.text('地铁通勤'), findsOneWidget);

    // Close global search sheet (header close button is first) and confirm we are still on Stats tab
    await tester.tap(find.byIcon(LucideIcons.x).first);
    await tester.pumpAndSettle();
    expect(find.text('支出结构分析'), findsOneWidget);

    // Switch back to Bills tab and verify delete + SnackBar undo
    await tester.tap(find.text('账单'));
    await tester.pumpAndSettle();
    final billsScrollable = find.descendant(
      of: find.byType(BillsPage),
      matching: find.byType(Scrollable),
    ).first;
    await tester.drag(billsScrollable, const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.tap(find.text('地铁通勤'));
    await tester.pumpAndSettle();
    expect(find.text('编辑账单'), findsOneWidget);
    await tester.tap(find.text('删除这笔账单'));
    await tester.pumpAndSettle();

    expect(find.text('地铁通勤'), findsNothing);
    expect(find.text('撤销'), findsOneWidget);

    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    expect(find.text('地铁通勤'), findsOneWidget);
  });

  testWidgets('Full bookkeeping loop: custom category, keypad, drill-down, Profile & Appearance',
      (WidgetTester tester) async {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );
    await tester.pumpWidget(PlinkLedgerApp(controller: controller));
    await tester.pumpAndSettle();

    // Open Add Transaction modal bottom sheet
    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    // Verify bottom wheel date picker sheet opens with CupertinoDatePicker
    await tester.tap(find.byIcon(LucideIcons.calendar));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoDatePicker), findsOneWidget);
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();

    // Switch to Transfer mode and verify AccountPickerSheet
    await tester.tap(find.text('转账'));
    await tester.pumpAndSettle();
    expect(find.text('转出账户'), findsOneWidget);
    expect(find.text('转入账户'), findsOneWidget);
    expect(find.byType(DropdownButton<String>), findsNothing);
    await tester.tap(find.text('转出账户'));
    await tester.pumpAndSettle();
    expect(find.text('选择转出账户'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.x).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('支出'));
    await tester.pumpAndSettle();

    // Verify remark FocusNode mutual exclusion with built-in numeric keypad
    expect(find.text('完成'), findsOneWidget);
    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();
    expect(find.text('完成'), findsNothing);
    expect(find.text('输入金额'), findsOneWidget);
    expect(find.text('午餐'), findsOneWidget);

    await tester.tap(find.text('输入金额'));
    await tester.pumpAndSettle();
    expect(find.text('完成'), findsOneWidget);

    // Open Custom Category sheet via "+ 自定义"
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

    expect(find.text('247.00'), findsOneWidget);
    expect(find.text('共 6 笔'), findsOneWidget);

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

    // Switch to Profile tab: verify concise settings and 个性装扮 sheet
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.text('2026年 12月'), findsNothing);
    expect(find.text('记账天数'), findsOneWidget);
    expect(find.text('账单起始日'), findsOneWidget);
    expect(find.text('默认周期'), findsOneWidget);
    expect(find.text('安全解锁'), findsOneWidget);
    expect(find.text('系统权限管理'), findsOneWidget);

    // Open System Permission Management sheet and verify restrained permissions
    final profileScrollable = find.descendant(
      of: find.byType(ProfilePage),
      matching: find.byType(Scrollable),
    ).first;
    await tester.drag(profileScrollable, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('系统权限管理'));
    await tester.pumpAndSettle();
    expect(find.text('通知提醒权限'), findsOneWidget);
    expect(find.text('相机权限'), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.x).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('个性装扮'));
    await tester.pumpAndSettle();
    expect(find.text('自由色相调节'), findsOneWidget);
    expect(find.text('从相册上传壁纸'), findsOneWidget);
    await tester.tap(find.text('赤陶橘'));
    await tester.pumpAndSettle();
    expect(controller.seedColor, AppSeedTheme.terracottaOrange.seedColor);
  });

  test('Controller supports custom billing cycles, dimensions, global search, profile, and lock', () {
    final controller = LedgerController(
      referenceDate: DateTime(2026, 12, 15, 12, 30),
      enablePersistence: false,
    );

    // Billing start day & TimeDimension
    controller.setBillingStartDay(15);
    expect(controller.billingStartDay, 15);
    expect(controller.activePeriodLabel, '12/15-1/14');

    controller.setTimeDimension(TimeDimension.year);
    expect(controller.activePeriodLabel, '2026年');

    // Global fuzzy search across all months even when viewing another year
    controller.shiftPeriod(-1); // 2025
    expect(controller.monthTransactions, isEmpty);
    expect(controller.searchAllTransactions('轻食').length, 1);
    expect(controller.searchAllTransactions('微信 86').length, 1);

    // Profile & Security Lock
    controller.updateProfile(nickname: '小明', gender: UserGender.male);
    expect(controller.nickname, '小明');
    expect(controller.gender, UserGender.male);

    expect(controller.lockType, AppLockType.none);
    controller.enablePinLock('2580');
    expect(controller.lockType, AppLockType.pin);
    expect(controller.verifyLockSecret('1111'), isFalse);
    expect(controller.verifyLockSecret('2580'), isTrue);
    controller.disableLock();
    expect(controller.lockType, AppLockType.none);

    // Current period indicator & resetToCurrentPeriod
    expect(controller.isCurrentPeriod, isFalse);
    controller.resetToCurrentPeriod();
    expect(controller.isCurrentPeriod, isTrue);

    // Stress test generator & memoized caching
    final beforeCount = controller.searchAllTransactions('').length;
    controller.generateStressTestTransactions(count: 100);
    expect(controller.searchAllTransactions('').length, beforeCount + 100);
    expect(identical(controller.monthTransactions, controller.monthTransactions), isTrue);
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
    expect(find.text('197.00'), findsOneWidget);
  });
}
