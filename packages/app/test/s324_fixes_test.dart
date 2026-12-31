// اختبارات س324 بالواجهة (الشطر الثاني من موجة «الذمم» — تصحيحات
// المراجعة المستقلة الموحدة v2.00 — عرف بوابات المستشار):
//   - ن-36 (أ): تغيير تاريخ الكشف يعيد التقاط الرصيد الدفتري بلقطة
//     تاريخه — فكشف الشهر الماضي يقارن برصيد نهايته.
//   - ن-36 (ب): صندوق بنكي بعملة أجنبية بلا سعر مسجل — لافتة تقفل
//     التسوية لا صمت (الرصيد الأساسي لا يُسمّى بعملة الصندوق).
//   - ن-36 (ج): البنود المعلقة بواجهتها — إضافة بند ووصفه ومبلغه
//     والفرق المتبقي بعد البنود هو ما يُرحَّل.
//   - ن-37: مراكز العملات بثلاثتها الصادقة — مستحق لك ومستحق عليك
//     بوجهيهما لا رقماً إجمالياً واحداً.
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/bank_recon_screen.dart';
import 'package:diqqah_app/reports_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

import 'seed_cycle.dart';

void main() {
  testWidgets('ن-36 (أ): تغيير تاريخ الكشف يعيد التقاط الرصيد بلقطته',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484 (درس انقلاب السنة): سنة الدورة المجمدة 2026 — الأدوار بتواريخها
    // الثابتة (10-05 و11-20) لا فترة لها بسنة الساعة.
    await freezeFiscalYear(db);
    final boxId = await db.createCashBox(
        name: 'بنك الاتحاد', currencyId: 1, kind: 'bank');

    // سندان بأدوار متباعدة: أكتوبر 600.00 ونوفمبر 500.00.
    final capitalId = (await db.customSelect(
      "SELECT id FROM accounts WHERE code = '311'",
    ).getSingle()).data['id'] as int;
    for (final (date, amount) in [
      ('2026-10-05', 60000),
      ('2026-11-20', 50000),
    ]) {
      final v = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: date,
        directAccountId: capitalId,
        cashBoxId: boxId,
        amountDocMinor: amount,
      ));
      await db.postVoucher(v);
    }

    final boxes = await db.cashBoxesReport();
    final bank = boxes.firstWhere((b) => b.boxId == boxId);
    await tester.pumpWidget(MaterialApp(home: BankReconScreen(db: db, box: bank)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // الرصيد المعروض عند الفتح بتاريخ اليوم الافتراضي: 1,100.00.
    expect(find.textContaining('1,100.00'), findsOneWidget,
        reason: 'الرصيد الآني الكامل معلن بشاشته');

    // ن-36 (أ): تغيير التاريخ إلى نهاية أكتوبر يعيد الالتقاط بلقطة
    // تاريخه — فسند نوفمبر يغيب عن كشف أكتوبر.
    await tester.enterText(
        find.widgetWithText(
            TextField, 'التاريخ (YYYY-MM-DD)'),
        '2026-10-31');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('600.00'), findsOneWidget,
        reason: 'لقطة نهاية أكتوبر لا تتأثر بسند نوفمبر');
  });

  testWidgets('ن-36 (ب): أجنبي بلا سعر مسجل — لافتة تقفل التسوية',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484 (درس انقلاب السنة): سنة الدورة المجمدة 2026 — الأدوار بتواريخها
    // الثابتة (10-05 و11-20) لا فترة لها بسنة الساعة.
    await freezeFiscalYear(db);
    final eurId = await db.currenciesAdd(
        code: 'EUR', name: 'يورو', minorUnits: 2);
    final boxId = await db.createCashBox(
        name: 'بنكي يورو', currencyId: eurId, kind: 'bank');

    final boxes = await db.cashBoxesReport();
    final bank = boxes.firstWhere((b) => b.boxId == boxId);
    await tester.pumpWidget(MaterialApp(home: BankReconScreen(db: db, box: bank)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // لافتة بلسانها الصريح — وزر الترحيل مقفل لا ميت.
    expect(find.text(S.reconForeignNoRate), findsOneWidget);
    final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'حفظ وترحيل التسوية'));
    expect(button.onPressed, isNull,
        reason: 'لا تسوية بمقياس مخالف — سجّل سعرها أولاً');
  });

  testWidgets('ن-36 (ج): بند معلق يفسّر الفرق فلا يُقيد على 57',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484 (درس انقلاب السنة): سنة الدورة المجمدة 2026 — الأدوار بتواريخها
    // الثابتة (10-05 و11-20) لا فترة لها بسنة الساعة.
    await freezeFiscalYear(db);
    final boxId = await db.createCashBox(
        name: 'بنك الاتحاد', currencyId: 1, kind: 'bank');

    final capitalId = (await db.customSelect(
      "SELECT id FROM accounts WHERE code = '311'",
    ).getSingle()).data['id'] as int;
    final v = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: '2026-11-20',
      directAccountId: capitalId,
      cashBoxId: boxId,
      amountDocMinor: 100000,
    ));
    await db.postVoucher(v);

    final boxes = await db.cashBoxesReport();
    final bank = boxes.firstWhere((b) => b.boxId == boxId);
    await tester.pumpWidget(MaterialApp(home: BankReconScreen(db: db, box: bank)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // س484: تاريخ التسوية داخل سنة الدورة المجمدة — الافتراضي اليوم
    // بالساعة ولا فترة مفتوحة له بعد التجميد (والحقل أعلى الشاشة
    // قبل أن يهدمه السرد الكسول بالنزول — درس س35/س36).
    await tester.enterText(
        find.widgetWithText(TextField, 'التاريخ (YYYY-MM-DD)'), '2026-11-30');
    await tester.pump();

    // الكشف 750.00 والدفتري 1,000.00 — إيداع في الطريق 250.00 يفسّره.
    await tester.enterText(
        find.widgetWithText(TextField, 'رصيد كشف البنك'),
        '750');
    await tester.pump();
    expect(find.textContaining('عجز: 250.00'), findsOneWidget,
        reason: 'الفرق الخام قبل البنود');

    // إضافة بند معلق: إيداع في الطريق 250.00 بوصفه الإلزامي.
    await tester.tap(find.text(S.reconPendingAdd));
    await tester.pump();
    await tester.enterText(
        find.widgetWithText(TextField, 'وصف البند'),
        'إيداع 25-11 لم يظهر بالكشف بعد');
    await tester.enterText(
        find.widgetWithText(TextField, 'مبلغ البند'),
        '250');
    await tester.pump();

    // الفرق المتبقي بعد البنود صفر — لا شيء يُقيد على 57 (العنوان أسفل
    // الطية فإظهاره قبل التحقق — درس س35/س36).
    await tester.ensureVisible(find.text(S.reconPendingExplained));
    await tester.pump();
    expect(find.text(S.reconPendingExplained), findsOneWidget);
    expect(find.text(S.reconNoDifference), findsOneWidget,
        reason: 'ما فسّرته البنود ليس عجزاً ولا زيادة');

    await tester.enterText(
        find.widgetWithText(TextField, 'سبب الفرق (إلزامي)'),
        'إيداع في الطريق');
    await tester.ensureVisible(find.text('حفظ وترحيل التسوية'));
    await tester.tap(find.text('حفظ وترحيل التسوية'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // مستند اثبات مرحّل بلا قيد على 57 حصراً.
    final acc57 = (await db.customSelect(
      "SELECT id FROM accounts WHERE code = '57'",
    ).getSingle()).data['id'] as int;
    final moves57 = await db.customSelect(
      'SELECT COUNT(*) AS c FROM move_lines ml '
      'JOIN moves m ON m.id = ml.move_id '
      "WHERE m.state = 'posted' AND ml.account_id = ?",
      variables: [drift.Variable.withInt(acc57)],
    ).getSingle();
    expect(moves57.data['c'], 0, reason: 'لا قيد بلا فرق متبقٍ');

    final rows = await db.bankReconciliationsOf(cashBoxId: boxId);
    expect(rows.single.state, 'posted');
    expect(rows.single.pendingItemsCount, 1,
        reason: 'البند مخزّن بسجله المعلق');
  });

  testWidgets('ن-37: مراكز العملات بثلاثتها الصادقة لا رقماً واحداً',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س484 (درس انقلاب السنة): سنة الدورة المجمدة 2026 — الأدوار بتواريخها
    // الثابتة (10-05 و11-20) لا فترة لها بسنة الساعة.
    await freezeFiscalYear(db);

    // مشهد: بيع دولاري مفتوح 100.00 دولار بسعر 150.00.
    final unitId = await db.insertUnit(name: 'قطعة');
    final itemId = await db.insertItem(
        sku: 'IT-1', name: 'صنف الدولار', kind: 'good',
        baseUnitId: unitId, purchasePriceMinor: 1000,
        salePriceMinor: 2000, priceCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final customerId = await db.insertParty(
        number: '0001', name: 'عميل الدولار', kind: 'customer',
        defaultCurrencyId: 1);
    final usdId = (await db.customSelect(
      "SELECT id FROM currencies WHERE code = 'USD'",
    ).getSingle()).data['id'] as int;

    final purchase = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '2026-01-10',
      partyId: customerId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId, unitId: unitId, qtyBase: 2,
            unitPriceMinor: 1000),
      ],
    ));
    await db.postInvoice(purchase);
    final sale = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '2026-02-01',
      partyId: customerId,
      warehouseId: warehouseId,
      currencyId: usdId,
      fxRate: 15000 * fxRateScale,
      lines: [
        InvoiceLineDraft(
            itemId: itemId, unitId: unitId, qtyBase: 1,
            unitPriceMinor: 10000),
      ],
    ));
    await db.postInvoice(sale);

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // البند بنهاية القائمة — سحب حتى الظهور (نمط الدفعة 34).
    var found = false;
    for (var i = 0; i < 8 && !found; i++) {
      final matcher = find.text('مراكز العملات');
      found = matcher.evaluate().isNotEmpty;
      if (!found) {
        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
      }
    }
    expect(found, isTrue);
    await tester.tap(find.text('مراكز العملات'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // الأعمدة الصادقة: مستحق لك ومستحق عليك كلٌّ بوجهيه — والمكافئ
    // الإجمالي غاب (ن-37: ما يُجمع يُعرض بوجهيه لا رقماً واحداً).
    expect(find.text(S.receivableDueCurrency), findsOneWidget);
    expect(find.text(S.receivableDueBase), findsOneWidget);
    expect(find.text(S.payableDueCurrency), findsOneWidget);
    expect(find.text(S.payableDueBase), findsOneWidget);
    expect(find.text('المكافئ الإجمالي بالأساسية'), findsNothing,
        reason: 'الرقم الواحد المجموع لم يكن له معنى محاسبي');

    // والبيع المفتوح بعملته وأساسه بلقطة فاتورته.
    expect(find.textContaining('100.00'), findsWidgets,
        reason: '100.00 دولار مستحقاً لك');
    expect(find.textContaining('1,500,000.00'), findsWidgets,
        reason: 'أساسه بلقطة سعر فاتورته');
  });
}
