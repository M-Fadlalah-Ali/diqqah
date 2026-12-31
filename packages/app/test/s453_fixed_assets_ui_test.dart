import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/fixed_assets_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// استقرار الضخّات — نمط س414 القائم.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 100));
}

/// اختبارات س453 (تنفيذ D-220 — موجة الوحدات): شاشة الأصول —
/// الفراغ الصادق، والإضافة بحوارها ومدققها وتأكيدها، وترحيل الأقساط
/// بزرها الواحد — والفحص الآلي حكمها.
void main() {
  installTestTimeoutGuard();

  Future<int> baseBoxId(DiqqahDatabase db) async => (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

  /// تمويل الصندوق من رأس المال — عين عُدة س441/س453 القائمة.
  Future<void> fundBox(DiqqahDatabase db, int amountDocMinor) async {
    final year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle()).data['name'] as String;
    final capitalId = (await db.customSelect(
      "SELECT id FROM accounts WHERE code = '311'",
    ).getSingle()).data['id'] as int;
    final v = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: '$year-01-10',
      directAccountId: capitalId,
      cashBoxId: await baseBoxId(db),
      amountDocMinor: amountDocMinor,
    ));
    await db.postVoucher(v);
  }

  testWidgets('س453: الفراغ الصادق ثم الإضافة بحوارها والتأكيد',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await fundBox(db, 5000000000);

    await tester.pumpWidget(MaterialApp(home: FixedAssetsScreen(db: db)));
    await settle(tester);

    expect(find.text('لا أصول مسجلة بعد — أضف أول أصل.'), findsOneWidget,
        reason: 'س453: الفراغ بلسانه الصادق');

    // فتح حوار الإضافة وملء حقوله.
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'اسم الأصل'), 'سيارة نقل');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'كلفة الأصل (ل.س)'), '1000000');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'العمر بالأشهر'), '3');
    await tester.pump();

    // التأكيد الصادق الأول (CR-4): يسمي الكلفة والعمر والقسط.
    await tester.tap(find.text('إضافة أصل').last);
    await settle(tester);
    expect(find.text('تأكيد شراء الأصل؟'), findsOneWidget);
    expect(find.textContaining('بكلفة 1,000,000.00 وعمر 3 شهراً'),
        findsOneWidget,
        reason: 'س453: الحوار يسمي الكلفة والعمر والقسط الشهري');
    await tester.tap(find.text('إضافة أصل').last);
    await settle(tester);

    // النتيجة: بطاقة الأصل بالقائمة.
    expect(find.text('سُجِّل الأصل «سيارة نقل» وسُدِّد شراؤه من الصندوق.'),
        findsOneWidget);
    expect(find.text('سيارة نقل'), findsOneWidget);
    final rows = await db.fixedAssetsOf();
    expect(rows, hasLength(1));
    expect(rows.single.costMinor, 100000000,
        reason: 'المليون ليرة بخانتين صغريتين حرفاً');
  });

  testWidgets('س453: مدقق الحوار يرفض الاسم القصير بلسانه الصادق',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await fundBox(db, 5000000000);

    await tester.pumpWidget(MaterialApp(home: FixedAssetsScreen(db: db)));
    await settle(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'اسم الأصل'), 'س');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'كلفة الأصل (ل.س)'), '1000000');
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'العمر بالأشهر'), '3');
    await tester.pump();
    await tester.tap(find.text('إضافة أصل').last);
    await settle(tester);

    expect(find.text('اسم الأصل بين 3 و80 حرفاً'), findsOneWidget,
        reason: 'س453: المدقق النقي يرفض بلسان معرّف');
    expect(find.text('تأكيد شراء الأصل؟'), findsNothing,
        reason: 'لا تأكيد قبل أن يصل المدقق');
  });

  testWidgets('س453: زر الترحيل يرحّل القسط التالي ببشارة عدده',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484: شراء الأصل بتاريخ ثابت (منتصف يناير) لا يقع مستقبلاً في
    // أوائل السنة فتجمَّد سنة 2026 بفتراتها أولاً (درس رأس السنة).
    await freezeFiscalYear(db);
    await fundBox(db, 5000000000);
    final year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle()).data['name'] as String;
    await db.createFixedAsset(FixedAssetDraft(
      name: 'مكيف',
      purchaseDateText: '$year-01-15',
      costMinor: 1000000,
      usefulLifeMonths: 2,
      cashBoxId: await baseBoxId(db),
    ));

    await tester.pumpWidget(MaterialApp(home: FixedAssetsScreen(db: db)));
    await settle(tester);

    await tester.tap(find.text('ترحيل أقساط الإهلاك'));
    await settle(tester);
    expect(find.text('ترحيل أقساط الإهلاك؟'), findsOneWidget);
    await tester.tap(find.text('ترحيل أقساط الإهلاك').last);
    await settle(tester);

    expect(find.text('رُحِّل 1 قسط إهلاك.'), findsOneWidget,
        reason: 'س453: بشارة العدد بعد الترحيل');
    final rows = await db.fixedAssetsOf();
    expect(rows.single.postedInstallments, 1);
    // القسط المسدد على 599 — والقيد بمرجع الأصل.
    final dep = await db.fixedAssetDepreciationsOf(rows.single.id);
    expect(dep.single.moveId, isPositive);
  });
}
