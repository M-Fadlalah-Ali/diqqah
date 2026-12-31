import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/orders_screen.dart';
import 'package:diqqah_app/quotations_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س421 (ب — بأمر المالك «نفّذ ب و د: ترحيلة v56 وادفع لبناء
/// b129 وسد فجوة خريطة الحالة»): لقطة الصرف بنموذجي العرض والأمر —
/// الواجهة.
///
/// الجسر (قسم 7-11 المؤجل): العرض والأمر يحملان لقطة الصرف فتنتقل
/// بسلسلة الوعد عرض→أمر→فاتورة — فبذرة التحويل تعبّئ لقطة الأمر من
/// عرضه، وبذرة الفاتورة من أمرها، قبل الجلب الأحدث (D-070: الجدول
/// يملأ الافتراض فحسب والحقل المكتوب يدوياً لا يُمس).
void main() {
  installTestTimeoutGuard();

  Future<int> usdOf(DiqqahDatabase db) async => (await db.customSelect(
          "SELECT id FROM currencies WHERE code = 'USD'")
      .getSingle())
      .data['id'] as int;

  Future<String> yearOf(DiqqahDatabase db) async => (await db
          .customSelect('SELECT name FROM fiscal_years')
          .getSingle())
      .data['name'] as String;

  testWidgets('س421/الأمر: حقل اللقطة يظهر بعملة أجنبية معبأ من الجدول '
      'بلسان الإنسان — وبالأساسية لا حقل', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484: تجميد السنة (2026) — تواريخ البذرة والعرض والسعر الثابتة لا
    // تقع مستقبلاً بأوائل السنة (درس رأس السنة).
    await freezeFiscalYear(db);
    await seedKnownCycle(db);
    final usd = await usdOf(db);
    final year = await yearOf(db);
    // آخر سعر مسجل 15000 — الجدول يملأ الافتراض فحسب (D-070/D-194).
    await db.exchangeRateRecord(
        currencyId: usd, date: '$year-03-01', rateToBase: 15000000000);

    await tester.pumpWidget(
        MaterialApp(home: OrderEditScreen(db: db, direction: OrderDirection.sale)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // الأساسية: لا حقل لقطة (الحقل بعملة أجنبية حصراً).
    expect(find.textContaining('لقطة سعر الصرف'), findsNothing,
        reason: 'بالأساسية لقطة ثابتة فلا حقل');

    // عملة أجنبية: الحقل يظهر.
    final currencyField =
        find.widgetWithText(DropdownButtonFormField<int>, 'عملة الأسعار المرجعية');
    await tester.scrollUntilVisible(currencyField, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(currencyField);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('USD').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final fxLabel = find.textContaining('لقطة سعر الصرف').first;
    await tester.scrollUntilVisible(fxLabel, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    final fxFieldWidget = find
        .widgetWithText(TextField, tester.widget<Text>(fxLabel).data!)
        .first;
    expect(tester.widget<TextField>(fxFieldWidget).controller!.text, '15000',
        reason: 'س421: المعبأ بلسان الإنسان من آخر سعر بالجدول — عين '
            'الفاتورة حرفاً (س418)');
  });

  testWidgets('س421/العرض: حقل اللقطة يظهر بعملة أجنبية كذلك — '
      'بالعملة نفسها المعرروضة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484: تجميد السنة (2026) — تواريخ البذرة والعرض والسعر الثابتة لا
    // تقع مستقبلاً بأوائل السنة (درس رأس السنة).
    await freezeFiscalYear(db);
    await seedKnownCycle(db);
    final usd = await usdOf(db);
    final year = await yearOf(db);
    await db.exchangeRateRecord(
        currencyId: usd, date: '$year-03-01', rateToBase: 15500500000);

    await tester.pumpWidget(MaterialApp(
        home: QuotationEditScreen(db: db, direction: QuotationDirection.sale)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('لقطة سعر الصرف'), findsNothing,
        reason: 'بالأساسية لا حقل');

    final currencyField =
        find.widgetWithText(DropdownButtonFormField<int>, 'عملة الأسعار المرجعية');
    await tester.scrollUntilVisible(currencyField, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(currencyField);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('USD').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final fxLabel = find.textContaining('لقطة سعر الصرف').first;
    await tester.scrollUntilVisible(fxLabel, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    final fxFieldWidget = find
        .widgetWithText(TextField, tester.widget<Text>(fxLabel).data!)
        .first;
    expect(tester.widget<TextField>(fxFieldWidget).controller!.text, '15500.5',
        reason: 'س421: العرض كالأمر — إنساني عشري من آخر سعر بالجدول');
  });

  testWidgets('س421/الجسر: بذرة الأمر من عرض مقبول تعبّئ لقطة الصرف '
      'من عرضه — لا من الجدول الأحدث', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484: تجميد السنة (2026) — تواريخ البذرة والعرض والسعر الثابتة لا
    // تقع مستقبلاً بأوائل السنة (درس رأس السنة).
    await freezeFiscalYear(db);
    await seedKnownCycle(db);
    final usd = await usdOf(db);
    final year = await yearOf(db);
    // عرض مقبول بالدولار بلقطة 13500 — والسعر الأحدث بالجدول 15000:
    // البذرة تعبّئ لقطة الوعد 13500 لا الأحدث.
    final quotationId = await db.createQuotationDraft(QuotationDraft(
      direction: QuotationDirection.sale,
      quoteDate: '$year-03-15',
      validUntil: '$year-03-25',
      partyId: (await db.customSelect(
              "SELECT id FROM parties WHERE kind = 'customer' ORDER BY id LIMIT 1")
          .getSingle())
          .data['id'] as int,
      currencyId: usd,
      fxRate: 13500000000,
      lines: [
        QuotationLineDraft(
            itemId: (await db.customSelect(
                    'SELECT id FROM items ORDER BY id LIMIT 1')
                .getSingle())
                .data['id'] as int,
            unitId: (await db.customSelect(
                    'SELECT id FROM units ORDER BY id LIMIT 1')
                .getSingle())
                .data['id'] as int,
            qty: 2,
            qtyBase: 2,
            unitPriceMinor: 40000),
      ],
    ));
    await db.sendQuotation(quotationId);
    await db.acceptQuotation(quotationId);
    await db.exchangeRateRecord(
        currencyId: usd, date: '$year-03-02', rateToBase: 15000000000);

    final preview = await db.prepareQuotationConversion(quotationId);
    await tester.pumpWidget(MaterialApp(
        home: OrderEditScreen(
            db: db,
            direction: OrderDirection.sale,
            quotationSeed: preview)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final fxLabel = find.textContaining('لقطة سعر الصرف').first;
    await tester.scrollUntilVisible(fxLabel, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    final fxFieldWidget = find
        .widgetWithText(TextField, tester.widget<Text>(fxLabel).data!)
        .first;
    expect(tester.widget<TextField>(fxFieldWidget).controller!.text, '13500',
        reason: 'الجسر: بذرة الأمر تحمل لقطة عرضه (13500) لا الأحدث '
            '(15000) — وعدٌ بعملته سعرُه الذي وُعد به');
  });
}
