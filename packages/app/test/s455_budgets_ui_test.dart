import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/budgets_screen.dart';

import 'test_guard.dart';
import 'seed_cycle.dart';

/// استقرار الضخّات — نمط س414 القائم.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س455 (تنفيذ D-222 — الوحدة الثالثة من موجة الوحدات):
/// شاشة الموازنات — الفراغ الصادق، والإضافة بحوارها ومدققها
/// وتأكيدها الذي يسمي الحساب والسنة والمبلغ — والبطاقة بانحرافها —
/// والفحص الآلي حكمها.
void main() {
  installTestTimeoutGuard();

  testWidgets('س455: الفراغ الصادق ثم الإضافة بحوارها والتأكيد',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484 (درس انقلاب السنة): سنة 2026 مجمدة — سطر الموازنة بحوارها
    // على سنتها الثابتة لا سنة الساعة.
    await freezeFiscalYear(db);

    await tester.pumpWidget(MaterialApp(home: BudgetsScreen(db: db)));
    await settle(tester);

    expect(find.text('لا سطور موازنة بعد — أضف أول سطر.'), findsOneWidget,
        reason: 'س455: الفراغ بلسانه الصادق');

    // فتح حوار الإضافة وملء حقوله.
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'كود حساب الهدف'), '541');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'تقدير الدورة (ل.س)'), '6000000');
    await tester.pump();

    // التأكيد الصادق: يسمي الحساب والسنة والمبلغ.
    await tester.tap(find.text('إضافة سطر موازنة').last);
    await settle(tester);
    expect(find.text('تأكيد سطر الموازنة؟'), findsOneWidget);
    expect(find.textContaining('على حساب 541 لسنة'), findsOneWidget,
        reason: 'س455: الحوار يسمي الحساب والسنة');
    expect(find.textContaining('6,000,000.00'), findsOneWidget,
        reason: 'س455: الحوار يسمي المبلغ');
    await tester.tap(find.text('إضافة سطر موازنة').last);
    await settle(tester);

    // النتيجة: بطاقة السطر بالقائمة — الفعلي صفر (بلا قيود) والانحراف
    // سالب بتقدير كامل.
    expect(find.textContaining('سُجِّل سطر موازنة 541'), findsOneWidget);
    expect(find.text('الرواتب والأجور (541)'), findsOneWidget);
    // س484: سطر الموازنة يُخزَّن باسم سنة الساعة (لسان الشاشة من
    // اليوم نفسه) — لا سنة ثابتة.
    final rows = await db.budgetsOfYear(
        yearName: DateTime.now().year.toString());
    expect(rows, hasLength(1));
    expect(rows.single.budgetedMinor, 600000000,
        reason: 'ستة آلاف ألف ليرة (60,000.00 × 100)');
    expect(rows.single.actualMinor, 0, reason: 'بلا قيود على 541 بعد');
  });

  testWidgets('س455: مدقق الحوار يرفض الكود القصير بلسانه الصادق',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484 (درس انقلاب السنة): سنة 2026 مجمدة — سطر الموازنة بحوارها
    // على سنتها الثابتة لا سنة الساعة.
    await freezeFiscalYear(db);

    await tester.pumpWidget(MaterialApp(home: BudgetsScreen(db: db)));
    await settle(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'كود حساب الهدف'), '5');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'تقدير الدورة (ل.س)'), '100000');
    await tester.pump();
    await tester.tap(find.text('إضافة سطر موازنة').last);
    await settle(tester);

    expect(find.text('كود الحساب بين 2 و6 أرقام'), findsOneWidget,
        reason: 'س455: المدقق النقي يرفض بلسان معرّف');
    expect(find.text('تأكيد سطر الموازنة؟'), findsNothing,
        reason: 'لا تأكيد قبل أن يصل المدقق');
  });
}
