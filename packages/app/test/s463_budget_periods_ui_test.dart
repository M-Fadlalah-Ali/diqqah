import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/budgets_screen.dart';

import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 القائم.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س463 (الموازنات التقديرية بالدورات): الشاشة — منتقي
/// الدورة الأربع يبدّل القراءة، والإضافة تسجل سطر دورته، والتسمية
/// الموحدة «التخطيط والموازنات التقديرية» بالعنوان والبلاطة.
void main() {
  installTestTimeoutGuard();

  testWidgets('س463: منتقي الدورة يبدّل القراءة والإضافة بدورتها',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final year = await tester.runAsync(() async {
      final y = (await db.customSelect('SELECT name FROM fiscal_years')
              .getSingle())
          .data['name'] as String;
      // سطران بدورتين مختلفتين: شهر (كانون الثاني) والسنة الكاملة.
      await db.upsertBudgetLine(BudgetLineDraft(
        accountCode: '541',
        yearName: y,
        periodKind: kBudgetPeriodMonth,
        periodIndex: 1,
        amountMinor: 90000000,
      ));
      await db.upsertBudgetLine(BudgetLineDraft(
        accountCode: '542',
        yearName: y,
        amountMinor: 250000000,
      ));
      return y;
    });
    await tester.pump();

    await tester.pumpWidget(MaterialApp(
        home: BudgetsScreen(db: db, key: const ValueKey('bg-463'))));
    await settle(tester);

    // التسمية الموحدة بالشريط وبطاقة القائمة معاً.
    expect(find.text('التخطيط والموازنات التقديرية'), findsWidgets,
        reason: 'س463: التسمية الموحدة بأمره');

    // الافتراض: السنة الكاملة — سطرها واحد (542).
    expect(find.textContaining('542'), findsWidgets,
        reason: 'س463: السنة الكاملة سطرها وحده');

    // الانتقال إلى الشهر: كانون الثاني — سطر 541 الشهري يظهر.
    await tester.tap(find.text('شهر'));
    await settle(tester);
    // عنصر الشهر: المنسدل يفتح أولاً (عرف القوائم المنسدلة) ثم الأول.
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('شهر 1').last);
    await settle(tester);
    expect(find.textContaining('شهر 1'), findsWidgets,
        reason: 'س463: عنصر الدورة الشهرية الأول');
    // سطر 541 الشهري ظاهر الآن — وسطر السنة خفي.
    expect(find.textContaining('541'), findsWidgets,
        reason: 'س463: قراءة الشهر سطره الشهري وحده');
    final rows = await tester.runAsync(() =>
        db.budgetsOfYear(
            yearName: year ?? '2026',
            periodKind: kBudgetPeriodMonth,
            periodIndex: 1));
    expect(rows, hasLength(1),
        reason: 'س463: قراءة الشهر سطره وحده');
  });

  testWidgets('س463: الإضافة بحوارها تسجل سطر دورته المختارة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(
        home: BudgetsScreen(db: db, key: const ValueKey('bg-463b'))));
    await settle(tester);

    // اختيار «ربع» ثم عنصره الرابع — المنسدل يفتح أولاً.
    await tester.tap(find.text('ربع'));
    await settle(tester);
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('الربع 4').last);
    await settle(tester);

    // الإضافة: البيان 541 والمبلغ.
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'كود حساب الهدف'), '541');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'تقدير الدورة (ل.س)'), '2000000');
    await tester.pump();
    await tester.tap(find.text('إضافة سطر موازنة').last);
    await settle(tester);

    // التأكيد يسمي السنة والدورة معاً.
    expect(find.text('تأكيد سطر الموازنة؟'), findsOneWidget);
    expect(find.textContaining('الربع 4'), findsWidgets,
        reason: 'س463: الحوار يسمي الدورة المختارة');
    await tester.tap(find.text('إضافة سطر موازنة').last);
    await settle(tester);

    // والمخزن: سطر الربع الرابع وحده.
    final year2 = await tester.runAsync(() => db.customSelect(
            'SELECT name FROM fiscal_years')
        .getSingle());
    final rows = await tester.runAsync(() => db.budgetsOfYear(
        yearName: year2!.data['name'] as String,
        periodKind: kBudgetPeriodQuarter,
        periodIndex: 4));
    expect(rows, hasLength(1),
        reason: 'س463: السطر مسجل بدورته الربعية الرابعة');
    expect(rows!.single.periodKind, kBudgetPeriodQuarter);
    expect(rows.single.periodIndex, 4);
    expect(rows.single.budgetedMinor, 200000000,
        reason: 'س463: 2,000,000 ليرة بخانتين صغريتين');
  });
}
