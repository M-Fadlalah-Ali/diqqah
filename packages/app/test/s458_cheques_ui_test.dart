import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/cheques_screen.dart';

import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 القائم.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س458 (سجل الشيكات — الوحدة الخامسة من موجة الوحدات):
/// الشاشة — الفراغ الصادق بقاعدة بلا شيكات، ثم التسجيل بحواره
/// وتأكيده الذي يسمي الشيك واتجاهه ومبلغه واستحقاقه — والمدقق
/// النقي يرفض بلسانه الصادق.
void main() {
  installTestTimeoutGuard();

  testWidgets('س458: الفراغ الصادق ثم التسجيل بحواره والتأكيد',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    // بذرة الفحص: صندوق جارٍ بنكي وجهة — قبل الشاشة (المصدر أولاً).
    await tester.runAsync(() async {
      await db.createCashBox(
          name: 'جارى الفحص',
          currencyId: 1,
          kind: 'bank',
          bankName: 'مصرف الفحص',
          accountNumber: '458-9');
      await db.insertParty(
          number: 'س458-ع',
          name: 'عميل الفحص',
          kind: 'customer',
          defaultCurrencyId: 1);
    });

    await tester.pumpWidget(MaterialApp(
        home: ChequesScreen(db: db, key: const ValueKey('cheques-1'))));
    await pumpIsolateHops(tester, hops: 1);

    expect(find.text('لا شيكات مسجلة بعد — أضف أول شيك.'), findsOneWidget,
        reason: 'س458: الفراغ بلسانه الصادق');

    // فتح حوار التسجيل وملء حقوله — الوارد افتراضاً والتاريخان اليوم.
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'رقم الشيك'), '458900');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'رقم الجهة'), 'س458-ع');
    await tester.pump();
    // الصندوق الجاري البنكي — قائمة منسدلة ببنوك القاعدة.
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('جارى الفحص').last);
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'المبلغ (ل.س)'), '250000');
    await tester.pump();

    // التأكيد الصادق: يسمي الشيك واتجاهه ومبلغه واستحقاقه.
    await tester.tap(find.text('تسجيل شيك').last);
    await settle(tester);
    expect(find.text('تأكيد تسجيل الشيك؟'), findsOneWidget);
    expect(find.textContaining('الشيك رقم 458900'), findsOneWidget,
        reason: 'س458: الحوار يسمي الشيك برقمه');
    expect(find.textContaining('وارد (نتحصله) — بمبلغ'), findsOneWidget,
        reason: 'س458: الحوار يسمي اتجاه الشيك');
    expect(find.textContaining('بمبلغ 250,000.00'), findsOneWidget,
        reason: 'س458: الحوار يسمي المبلغ (2,500.00 × 100)');
    await tester.tap(find.text('تسجيل شيك').last);
    await settle(tester);

    // النتيجة: بطاقة الشيك بالقائمة — والبشارة برقمه.
    expect(find.textContaining('سُجِّل الشيك رقم 458900'), findsOneWidget,
        reason: 'س458: بشارة التسجيل بعد الحفظ');
    expect(find.textContaining('458900 — عميل الفحص'), findsOneWidget,
        reason: 'س458: بطاقة الشيك بالقائمة');
    final rows = await tester.runAsync(() => db.chequesOf()) ?? const [];
    expect(rows, hasLength(1));
    expect(rows.single.amountMinor, 25000000,
        reason: 'ربع مليون ليرة بخانتين صغريتين (2,500.00 × 100)');
    expect(rows.single.direction, 'received');
    expect(rows.single.status, 'pending');
  });

  testWidgets('س458: مدقق الحوار يرفض الاستحقاق قبل التحرير بلسانه',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.runAsync(() async {
      await db.createCashBox(
          name: 'جارى المدقق',
          currencyId: 1,
          kind: 'bank',
          bankName: 'مصرف المدقق',
          accountNumber: '458-10');
      await db.insertParty(
          number: 'س458-م',
          name: 'مورد المدقق',
          kind: 'supplier',
          defaultCurrencyId: 1);
    });

    await tester.pumpWidget(MaterialApp(
        home: ChequesScreen(db: db, key: const ValueKey('cheques-2'))));
    await pumpIsolateHops(tester, hops: 1);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'رقم الشيك'), '458901');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'رقم الجهة'), 'س458-م');
    await tester.pump();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('جارى المدقق').last);
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'المبلغ (ل.س)'), '100000');
    await tester.pump();
    // الاستحقاق قبل اليوم (التحرير) — يُدخل يدوياً فالحقل حر.
    await tester.enterText(
        find.widgetWithText(TextField, 'تاريخ الاستحقاق (YYYY-MM-DD)'),
        '2020-01-01');
    await tester.pump();
    await tester.tap(find.text('تسجيل شيك').last);
    await settle(tester);

    expect(
        find.text(
            'التاريخان بصيغة YYYY-MM-DD — والاستحقاق لا يسبق التحرير'),
        findsOneWidget,
        reason: 'س458: المدقق النقي يرفض بلسان معرّف');
    expect(find.text('تأكيد تسجيل الشيك؟'), findsNothing,
        reason: 'لا تأكيد قبل أن يصل المدقق');
    expect((await tester.runAsync(() => db.chequesOf()) ?? const []),
        isEmpty,
        reason: 'س458: لا كتابة قبل المدقق');
  });
}
