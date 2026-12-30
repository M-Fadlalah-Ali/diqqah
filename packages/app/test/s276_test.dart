import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

/// س276: اختبارات الواجهة — أجوبة تجربة 0.308 بكلمته الحرفية:
/// «الربح = صافي سعر البيع (سعر البيع − الخصم) − وسطي الكلفة/آخر
/// شراء/أعلى شراء/أدنى شراء — أعرض أربعة أرقام» (D-300): ربح السطر
/// وربح الفاتورة كلاهما بأربعة أرقام بمقدار (ل.س) وهامش (٪) على صافي
/// البيع، والسحبة الواحدة من اليمين إلى اليسار قائمة (D-299 —
/// وبأحكام D-302 بس277: كشف صلب بعتبة ربعية ومهلة قراءة ثلاثية
/// بعد اليد) —
/// و«أريد وضع زري الاختيار في سطر الخصم نفسه» (D-301): زرا الاختيار
/// الدائريان داخل سطر الخصم نفسه بجوار الحقه لا فوقه.
void main() {
  void bigView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1600, 2800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  /// بذرة س276: شراءان مرحّلان بأسعار مختلفة فالأسس الأربعة مميزة —
  /// 10×6,000 ثم 30×10,000: الوسطي 9,000 وآخر شراء 10,000 وأقصاه
  /// 10,000 وأدناه 6,000 (وبطاقة الشراء 8,000 احتياطاً لا تُستعمل).
  Future<int> seedBases(DiqqahDatabase db) async {
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    final supplierId = await db.insertParty(
        number: 'س276-م',
        name: 'مورد الأسس',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final customerId = await db.insertParty(
        number: 'س276-ع',
        name: 'عميل الأسس',
        kind: 'customer',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة س276');
    final itemId = await db.insertItem(
        sku: 'س276-ز',
        name: 'زيت الأسس',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 8000,
        salePriceMinor: 20000,
        priceCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    for (var i = 0; i < 2; i++) {
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText:
            '$year-01-${(5 + i).toString().padLeft(2, '0')}',
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: i == 0 ? 10 : 30,
              unitPriceMinor: i == 0 ? 6000 : 10000),
        ],
      ));
      await db.postInvoice(id);
    }
    // إشارة العميل مرجعاً لا استخداماً — البذرة تُقرأ لا تُمسك.
    expect(customerId, greaterThan(0));
    return itemId;
  }

  /// فتح المحرر كطريق مضاف فوق جذر — فنجاح الحفظ يُفرغ الطريق كما
  /// بالإنتاج (pop) لا انكسار بجذر وحيد.
  Future<void> openEditor(WidgetTester tester, DiqqahDatabase db) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (ctx) => FilledButton(
                      onPressed: () => Navigator.of(ctx).push(
                          MaterialPageRoute(
                              builder: (_) => InvoiceEditScreen(
                                  db: db,
                                  initialKind: InvoiceKind.sale))),
                      child: const Text('افتح المحرر'),
                    )))));
    await settle(tester);
    await tester.tap(find.text('افتح المحرر'));
    await settle(tester);
  }

  /// مسار البذرة المشترك: بيع آجل بطرف وصنف وكمية (2 × 20,000).
  Future<int> fillCreditSale(WidgetTester tester, DiqqahDatabase db,
      {String qty = '2'}) async {
    final itemId = await seedBases(db);
    await openEditor(tester, db);
    await tester.tap(find.text('نقدي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('آجل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
        find.byKey(const ValueKey('party_search_field')), 'عميل الأسس');
    await settle(tester);
    await tester.tap(find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_')).last);
    await settle(tester);
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت');
    await settle(tester);
    await tester.tap(find.textContaining('س276-ز').last);
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'الكمية'), qty);
    await settle(tester);
    return itemId;
  }

  testWidgets('D-300: أربعة أرقام لربح السطر — الأسس الأربعة بمقدار وهامش '
      'والسحبة قائمة بحرفها', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await fillCreditSale(tester, db);

    // الأربعة مبنيون مكتومين بتعتيم صفر (D-299 قائمة) — وقيمتهم صادقة
    // على إجمالي السطر 2 × 20,000 = 40,000: الوسطي 40,000 − 2×9,000 =
    // 22,000 (55٪)، وآخر شراء 20,000 (50٪)، وأعلى شراء 20,000 (50٪)،
    // وأدنى شراء 40,000 − 2×6,000 = 28,000 (70٪).
    final lineReveal = find.byKey(ValueKey('line_profit_$itemId'));
    expect(lineReveal, findsOneWidget);
    expect(tester.widget<Opacity>(lineReveal).opacity, 0.0,
        reason: 'D-299: الربح السطري مكتوم افتراضاً — لا عرض بلا سحبة');
    expect(
        find.descendant(
            of: lineReveal, matching: find.text(S.lineProfitCaption)),
        findsOneWidget);
    expect(
        find.descendant(
            of: lineReveal,
            matching: find.text(S.profitByBasisRow(
                S.profitBasisAverageLabel, '220.00', '55'))),
        findsOneWidget,
        reason: 'الوسطي 9,000 بمرجحية الكمية من التاريخ كله');
    expect(
        find.descendant(
            of: lineReveal,
            matching: find.text(S.profitByBasisRow(
                S.profitBasisLastPurchaseLabel, '200.00', '50'))),
        findsOneWidget,
        reason: 'آخر شراء — سطر الشراء الأحدث بلسان الإنسان (س459)');
    expect(
        find.descendant(
            of: lineReveal,
            matching: find.text(S.profitByBasisRow(
                S.profitBasisHighestPurchaseLabel, '200.00', '50'))),
        findsOneWidget,
        reason: 'أعلى شراء بلسان الإنسان (س459)');
    expect(
        find.descendant(
            of: lineReveal,
            matching: find.text(S.profitByBasisRow(
                S.profitBasisLowestPurchaseLabel, '280.00', '70'))),
        findsOneWidget,
        reason: 'أدنى شراء بلسان الإنسان (س459)');

    // والسحبة الواحدة من اليمين إلى اليسار على إجمالي السطر تكشفها
    // كشفاً صلباً (D-302) ورفع الإصبع يبقيها مهلة قراءة ثلاثية ثم يخفيها.
    await tester.ensureVisible(find.byKey(ValueKey('line_total_$itemId')));
    await tester.pumpAndSettle();
    final lineAnchor =
        tester.getCenter(find.byKey(ValueKey('line_total_$itemId')));
    var g = await tester.startGesture(lineAnchor);
    await g.moveBy(const Offset(-25, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(lineReveal).opacity, 1.0,
        reason: 'كشف صلب (D-302): بلوغ العتبة يكشف كاملاً — لا شفافية');
    await g.up();
    await tester.pump();
    expect(tester.widget<Opacity>(lineReveal).opacity, 1.0,
        reason: 'مهلة القراءة (D-302): الكشف باقٍ بعد اليد');
    await tester.pump(const Duration(seconds: 3, milliseconds: 1));
    expect(tester.widget<Opacity>(lineReveal).opacity, 0.0,
        reason: 'انقضاء المهلة الثلاثية يخفي بعد القراءة (D-302)');
  });

  testWidgets('D-300: والأمر نفسه للفاتورة كاملة — خصم الفاتورة بصافي '
      'البيع بحرف صيغة المالك', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await fillCreditSale(tester, db);

    // خصم فاتورة 10٪ (النسبة الافتراضية القائمة — D-298) فصافي البيع
    // 36,000: بصيغة المالك «الربح = صافي سعر البيع − الكلفة».
    await tester.ensureVisible(find.byKey(const ValueKey('discount_field')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('discount_field')), '10');
    await settle(tester);

    final invoiceReveal =
        find.byKey(const ValueKey('invoice_estimated_profit'));
    expect(invoiceReveal, findsOneWidget);
    expect(tester.widget<Opacity>(invoiceReveal).opacity, 0.0);
    expect(
        find.descendant(
            of: invoiceReveal,
            matching: find.text(S.invoiceProfitCaption)),
        findsOneWidget);
    // الوسطي: 36,000 − 2×9,000 = 18,000 (50٪).
    expect(
        find.descendant(
            of: invoiceReveal,
            matching: find.text(S.profitByBasisRow(
                S.profitBasisAverageLabel, '180.00', '50'))),
        findsOneWidget);
    // آخر شراء: 36,000 − 2×10,000 = 16,000 (44.44٪).
    expect(
        find.descendant(
            of: invoiceReveal,
            matching: find.text(S.profitByBasisRow(
                S.profitBasisLastPurchaseLabel, '160.00', '44.44'))),
        findsOneWidget);
    // أعلى شراء: 16,000 (44.44٪) كذلك.
    expect(
        find.descendant(
            of: invoiceReveal,
            matching: find.text(S.profitByBasisRow(
                S.profitBasisHighestPurchaseLabel, '160.00', '44.44'))),
        findsOneWidget);
    // أدنى شراء: 36,000 − 2×6,000 = 24,000 (66.67٪).
    expect(
        find.descendant(
            of: invoiceReveal,
            matching: find.text(S.profitByBasisRow(
                S.profitBasisLowestPurchaseLabel, '240.00', '66.67'))),
        findsOneWidget);

    // وسحبة الإجمالي تكشفها كاملة صلبة (D-302) وتبقيها مهلة قراءة
    // ثلاثية بعد اليد ثم تخفيها.
    await tester.ensureVisible(find.byKey(const ValueKey('invoice_total')));
    await tester.pumpAndSettle();
    final anchor = tester.getCenter(find.byKey(const ValueKey('invoice_total')));
    final g = await tester.startGesture(anchor);
    await g.moveBy(const Offset(-50, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(invoiceReveal).opacity, 1.0,
        reason: 'سحبة كاملة من اليمين إلى اليسار تكشف أربعة الفاتورة');
    await g.up();
    await tester.pump();
    expect(tester.widget<Opacity>(invoiceReveal).opacity, 1.0,
        reason: 'مهلة القراءة (D-302): الكشف باقٍ بعد اليد');
    await tester.pump(const Duration(seconds: 3, milliseconds: 1));
    expect(tester.widget<Opacity>(invoiceReveal).opacity, 0.0);
  });

  testWidgets('D-301: زرا الاختيار داخل سطر الخصم نفسه — والنقر يقلب '
      'النمط بالترجمة القائمة', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await fillCreditSale(tester, db);

    await tester.ensureVisible(find.byKey(const ValueKey('discount_field')));
    await tester.pumpAndSettle();

    // المحدد الثنائي فوق الحقل زال — وزرا الاختيار الدائريان مكانهما
    // داخل سطر الخصم نفسه: الحقل والزران أبناء الصف الواحد.
    expect(find.byType(SegmentedButton), findsNothing,
        reason: 'بطلب المالك: «أريد وضع زري الاختيار في سطر الخصم نفسه»');
    final discountRow = find.byKey(const ValueKey('discount_mode_switch'));
    expect(
        find.descendant(
            of: discountRow,
            matching: find.byKey(const ValueKey('discount_field'))),
        findsOneWidget,
        reason: 'الحقل باب السطر ذاته');
    expect(
        find.descendant(
            of: discountRow,
            matching: find.byKey(const ValueKey('discount_mode_rate'))),
        findsOneWidget);
    expect(
        find.descendant(
            of: discountRow,
            matching: find.byKey(const ValueKey('discount_mode_fixed'))),
        findsOneWidget);

    // النسبة افتراضاً — والنقر على زر المبلغ يقلب النمط بالترجمة
    // القائمة فلا يضيع ما كتب المالك (D-298 بحرفه): 10٪ من 40,000 =
    // 4,000 بصيغة المجال.
    expect(find.text(S.invoiceDiscountPercentHint), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('discount_field')), '10');
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('discount_mode_fixed')));
    await settle(tester);
    final fixedField = tester.widget<TextField>(
        find.byKey(const ValueKey('discount_field')));
    expect(fixedField.controller!.text, '40.00',
        reason: 'النقر على زر المبلغ داخل السطر نفسه يترجم القيمة '
            '— ببيت المال (س459)');
    expect(find.text(S.invoiceDiscountAmountHint), findsOneWidget);

    // وبالعودة للنسبة كذلك — الزر نفسه داخل السطر.
    await tester.tap(find.byKey(const ValueKey('discount_mode_rate')));
    await settle(tester);
    final rateField = tester.widget<TextField>(
        find.byKey(const ValueKey('discount_field')));
    expect(rateField.controller!.text, '10',
        reason: 'المبلغ يترجم نسبته المكافئة — والزر بالسطر ذاته');
  });
}
