import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';

/// س277: اختبارات الواجهة — D-302 الكشف الصلب الصاعد المهلّ (بجواب المالك
/// على تجربته الحية لـ0.309 بكلماته الثلاث: «الشفافية تعيق الرؤية في
/// الربح السطري، وتختفي خلف حقل التنبيهات في الربح الإجمالي، والأرقام
/// تحتاج إلى 3 ثوانٍ للاختفاء بعد رفع اليد لتتيح القراءة» وبأمره
/// «نفّذ، الصاعد»): الكشف يُرسم صاعداً من أسفل مقرّه فوق ما رُسم قبله
/// — فلا يختفي خلف بطاقة إفصاح المسودة (حقل التنبيهات تحت بطاقة
/// المجاميع) ولا خلف أسطر القائمة التي تحت كشف السطر أبداً — والصلب
/// والمهلة الربعية مقيسان بس275 (المكوّن الخالص) وس276 (المحرر).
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

  /// بذرة س277 (نمط س276 ذاته): شراءان مرحّلان بأسعار مختلفة فالأسس
  /// الأربعة مميزة — 10×6,000 ثم 30×10,000.
  Future<int> seedBases(DiqqahDatabase db) async {
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    final supplierId = await db.insertParty(
        number: 'س277-م',
        name: 'مورد الصاعد',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final customerId = await db.insertParty(
        number: 'س277-ع',
        name: 'عميل الصاعد',
        kind: 'customer',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة س277');
    final itemId = await db.insertItem(
        sku: 'س277-ز',
        name: 'زيت الصاعد',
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
        find.byKey(const ValueKey('party_search_field')), 'عميل الصاعد');
    await settle(tester);
    await tester.tap(find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_')).last);
    await settle(tester);
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت');
    await settle(tester);
    await tester.tap(find.textContaining('س277-ز').last);
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'الكمية'), qty);
    await settle(tester);
    return itemId;
  }

  testWidgets('D-302: كشف السطر صاعد — لا يختفي خلف السطر الذي تحته',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await fillCreditSale(tester, db);
    // سطر ثانٍ للصنف ذاته (كمية 3): «إضافة بند» تفتح سطراً فارغاً
    // (فحقل البحث لسطر بلا صنف حصراً — س-284) فالبحث والاختيار عليه —
    // فقائمة الأسطر سطران ويقع اختبار اتجاه النمو بينهما: كشف الأول
    // صاعد فوقه فلا يمتد إلى الثاني.
    await tester.ensureVisible(find.text(S.addLine));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.addLine));
    await settle(tester);
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت');
    await settle(tester);
    await tester.tap(find.textContaining('س277-ز').last);
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, 'الكمية').last, '3');
    await settle(tester);

    final lineRevealFirst = find.byKey(ValueKey('line_profit_$itemId')).first;
    final lineTotalFirst = find.byKey(ValueKey('line_total_$itemId')).first;
    final lineTotalLast = find.byKey(ValueKey('line_total_$itemId')).last;
    await tester.ensureVisible(lineTotalFirst);
    await tester.pumpAndSettle();
    final anchor = tester.getCenter(lineTotalFirst);
    final g = await tester.startGesture(anchor);
    await g.moveBy(const Offset(-50, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(lineRevealFirst).opacity, 1.0,
        reason: 'كشف صلب (D-302): بلوغ العتبة يكشف كاملاً');
    final revealRect = tester.getRect(lineRevealFirst);
    final anchorRect = tester.getRect(lineTotalFirst);
    final belowRect = tester.getRect(lineTotalLast);
    expect(revealRect.bottom, closeTo(anchorRect.bottom, 0.5),
        reason: 'الكشف مرتكز على قاعدة مقرّه');
    expect(revealRect.top, lessThan(anchorRect.top),
        reason: 'النمو صاعد: أعلى الكشف فوق قمة مقرّه — فوق ما رسم قبله');
    expect(revealRect.overlaps(belowRect), isFalse,
        reason: 'لا اختفاء خلف السطر الذي تحت — النمو صاعد حصراً فما '
            'تحت مرسوم بعده لا فوقه');
    await g.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3, milliseconds: 1));
    expect(tester.widget<Opacity>(lineRevealFirst).opacity, 0.0,
        reason: 'انقضاء المهلة الثلاثية يخفي بعد القراءة (D-302)');
  });

  testWidgets('D-302: كشف الإجمالي صاعد — لا يختفي خلف حقل التنبيهات '
      '(بطاقة إفصاح المسودة)', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await fillCreditSale(tester, db);

    final invoiceReveal =
        find.byKey(const ValueKey('invoice_estimated_profit'));
    final invoiceTotal = find.byKey(const ValueKey('invoice_total'));
    final explainer = find.textContaining(S.draftExplainer(''));
    await tester.ensureVisible(invoiceTotal);
    await tester.pumpAndSettle();
    final anchor = tester.getCenter(invoiceTotal);
    final g = await tester.startGesture(anchor);
    await g.moveBy(const Offset(-50, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(invoiceReveal).opacity, 1.0,
        reason: 'كشف صلب (D-302): بلوغ العتبة يكشف كاملاً');
    final revealRect = tester.getRect(invoiceReveal);
    final anchorRect = tester.getRect(invoiceTotal);
    final explainerRect = tester.getRect(explainer);
    expect(revealRect.bottom, closeTo(anchorRect.bottom, 0.5),
        reason: 'الكشف مرتكز على قاعدة إجمالي الفاتورة');
    expect(revealRect.top, lessThan(anchorRect.top),
        reason: 'النمو صاعد: أعلى الكشف فوق قمة الإجمالي — فوق ما رسم '
            'قبله لا خلف ما رسم بعده');
    expect(revealRect.overlaps(explainerRect), isFalse,
        reason: 'لا اختفاء خلف حقل التنبيهات — بطاقة إفصاح المسودة '
            'المرسومة بعد بطاقة المجاميع لا تحجب الكشف الصاعد أبداً');
    await g.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3, milliseconds: 1));
    expect(tester.widget<Opacity>(invoiceReveal).opacity, 0.0,
        reason: 'انقضاء المهلة الثلاثية يخفي بعد القراءة (D-302)');
  });
}
