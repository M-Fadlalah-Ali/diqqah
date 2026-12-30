import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/payroll_screen.dart';

import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 القائم.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س454 (تنفيذ D-221 — الوحدة الثانية من موجة الوحدات):
/// شاشة الرواتب — الفراغ الصادق، والإضافة بحوارها ومدققها وتأكيدها
/// الذي يسمي الحساب والشهر والمبلغ — والفحص الآلي حكمها.
void main() {
  installTestTimeoutGuard();

  testWidgets('س454: الفراغ الصادق ثم الإضافة بحوارها والتأكيد',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: PayrollScreen(db: db)));
    await settle(tester);

    expect(find.text('لا استحقاقات مسجلة بعد — أضف أول استحقاق.'),
        findsOneWidget,
        reason: 'س454: الفراغ بلسانه الصادق');

    // فتح حوار الإضافة وملء حقوله.
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'البيان'), 'رواتب الموظفين');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'كود حساب المصروف'), '541');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'المبلغ (ل.س)'), '500000');
    await tester.pump();

    // التأكيد الصادق: يسمي الحساب والشهر والمبلغ.
    await tester.tap(find.text('تسجيل استحقاق').last);
    await settle(tester);
    expect(find.text('تأكيد تسجيل الاستحقاق؟'), findsOneWidget);
    expect(find.textContaining('على حساب 541 لشهر'), findsOneWidget,
        reason: 'س454: الحوار يسمي الحساب والشهر');
    expect(find.textContaining('بمبلغ 500,000.00'), findsOneWidget,
        reason: 'س454: الحوار يسمي المبلغ');
    await tester.tap(find.text('تسجيل استحقاق').last);
    await settle(tester);

    // النتيجة: بطاقة الاستحقاق بالقائمة — والبشارة باسم الشهر كاملاً.
    expect(find.textContaining('سُجِّل استحقاق شهر'), findsOneWidget,
        reason: 'س454: بشارة الاستحقاق بعد الحفظ');
    expect(find.text('رواتب الموظفين'), findsOneWidget);
    final rows = await db.recurringAccrualsOf();
    expect(rows, hasLength(1));
    expect(rows.single.expenseAccountCode, '541');
    expect(rows.single.amountMinor, 50000000,
        reason: 'خمسمائة ألف ليرة بخانتين صغريتين (5,000.00 × 100)');
  });

  testWidgets('س454: مدقق الحوار يرفض الشهر غير الصالح بلسانه الصادق',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: PayrollScreen(db: db)));
    await settle(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'البيان'), 'إيجار المحل');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'كود حساب المصروف'), '542');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'المبلغ (ل.س)'), '250000');
    await tester.pump();
    // الشهر بغير يومه الأول — يُدخل يدوياً فالحقل حر.
    final monthField = find.widgetWithText(TextField, 'الشهر (YYYY-MM-01)');
    await tester.enterText(monthField, '2026-12-15');
    await tester.pump();
    await tester.tap(find.text('تسجيل استحقاق').last);
    await settle(tester);

    expect(find.text('الشهر بصيغة YYYY-MM-01 غير مستقبلي'), findsOneWidget,
        reason: 'س454: المدقق النقي يرفض بلسان معرّف');
    expect(find.text('تأكيد تسجيل الاستحقاق؟'), findsNothing,
        reason: 'لا تأكيد قبل أن يصل المدقق');
  });
}
