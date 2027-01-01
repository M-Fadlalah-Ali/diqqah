import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/stock_counts_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س485 (الموجة الثالثة — CS-1/2/4/5 من مراجعة 0.311):
/// اللقطة الموحدة (العرض والحوار والمحرك على لقطة الفتح عينها)،
/// وحفظ الأعداد المكتوبة عبر إضافة صنف مكتشف، والشحنة المتدرجة لأسطر
/// الجلسة، وإفصاح تاريخ قيد التسوية.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// أرضية الجرد: زيت بالرئيسي (10) — وسند البذرة بفترة مجمدة 2026.
  Future<(int, int, int)> _ground(DiqqahDatabase db) async {
    await freezeFiscalYear(db);
    final unitId = await db.insertUnit(name: 'قطعة');
    final oilId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        category: 'زيوت',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final supplierId = await db.insertParty(
        number: '0001',
        name: 'مورد الشرق',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final mainId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final purchase = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '2026-03-10',
      partyId: supplierId,
      warehouseId: mainId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: 25000),
      ],
    ));
    await db.postInvoice(purchase);
    return (oilId, unitId, mainId);
  }

  Future<void> _pump(WidgetTester tester, DiqqahDatabase db) async {
    await tester.pumpWidget(MaterialApp(home: StockCountsScreen(db: db)));
    await settle(tester);
  }

  testWidgets('س485/CS-1: بيع أثناء الجلسة — السطر والحوار بلقطة الفتح '
      'والآني تلميحه، والترحيل يسوّي على اللقطة', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (oilId, unitId, mainId) = await _ground(db);
    final session = await db.stockCountStart(StockCountStartDraft(
      dateText: '2026-03-15',
      warehouseId: mainId,
      scope: StockCountScope.all,
    ));

    // حركة مشروعة أثناء الجلسة: بيع 3 — الرصيد الآني 7 واللقطة 10.
    final customerId = await db.insertParty(
        number: '0002',
        name: 'عميل الأمل',
        kind: 'customer',
        defaultCurrencyId: 1);
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final sale = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '2026-03-16',
      partyId: customerId,
      warehouseId: mainId,
      cashBoxId: boxId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 3, unitPriceMinor: 40000),
      ],
    ));
    await db.postInvoice(sale);

    await _pump(tester, db);

    // السطر: «النظامي» لقطة الفتح (10) لا الآني (7) — والآني تلميحه.
    expect(find.textContaining('لقطة الفتح: 10'), findsOneWidget,
        reason: 'س485/CS-1: «النظامي» المعروض لقطة الفتح — عين ما يحسب '
            'عليه المحرك الفرق فالعرض لا يكذب على ما سيُرحَّل');
    expect(find.textContaining('الحالي الآن: 7'), findsOneWidget,
        reason: 'س485/CS-1: الرصيد الآني تلميح ثانوي — العادّ يرى أن '
            'مخزونه تحرك أثناء جلسته');
    expect(find.textContaining('الحالي الآن: 10'), findsNothing);

    // العدّ على اللقطة (10): الفرق الحي صفر — لا عجز ولا فائض وهمي.
    await tester.enterText(
        find.widgetWithText(TextField, 'المعدود'), '10');
    await tester.pump();
    expect(find.text('مطابق'), findsOneWidget,
        reason: 'الفرق على اللقطة صفر — بيع أثناء الجلسة لا يصنع عجزاً');

    // حوار الترحيل: العدّ على اللقطة (10=10) → لا فروق أصلاً.
    await tester.drag(find.byType(ListView), const Offset(0, -260));
    await tester.pump();
    await tester.tap(find.text('ترحيل الجلسة'));
    await settle(tester);
    expect(find.textContaining('لا فروقات — ترحيل بلا قيد'), findsOneWidget,
        reason: 'س485/CS-1: الفرق على اللقطة صفر فلا قيد أصلاً — '
            'لو حسب على الآني لكان فائضاً وهمياً');
    expect(find.textContaining('النظام 7'), findsNothing,
        reason: 'الحوار لا يعرض الرصيد الآني أساساً للفرق');
    await tester.tap(find.text('ترحيل').last);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 400));

    // المحرك سوى على اللقطة: فرق صفر فلا حركة تسوية — الرصيد 7.
    final bal = (await db.customSelect(
      'SELECT qty_base FROM stock_balances '
      'WHERE warehouse_id = $mainId AND item_id = $oilId',
    ).getSingle()).data['qty_base'] as int;
    expect(bal, 7,
        reason: 'ن-34: البيع المشروع أثناء الجلسة خارج التسوية');
    final adjust = await db.customSelect(
      "SELECT COUNT(*) AS c FROM stock_moves "
      "WHERE ref_doc_type = 'stock_count' AND ref_doc_id = $session",
    ).getSingle();
    expect(adjust.data['c'], 0);
  });

  testWidgets('س485/CS-1: حوار الفروق بأرقام اللقطة — العدّ تحتها يظهر '
      'الفرق الصادق', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (oilId, unitId, mainId) = await _ground(db);
    await db.stockCountStart(StockCountStartDraft(
      dateText: '2026-03-15',
      warehouseId: mainId,
      scope: StockCountScope.all,
    ));
    final customerId = await db.insertParty(
        number: '0002',
        name: 'عميل الأمل',
        kind: 'customer',
        defaultCurrencyId: 1);
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final sale = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '2026-03-16',
      partyId: customerId,
      warehouseId: mainId,
      cashBoxId: boxId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 3, unitPriceMinor: 40000),
      ],
    ));
    await db.postInvoice(sale);

    await _pump(tester, db);
    // عُدّ 9 — الفرق الحي عجز 1 على اللقطة (لا فائض 2 على الآني).
    await tester.enterText(find.widgetWithText(TextField, 'المعدود'), '9');
    await tester.pump();
    expect(find.textContaining('عجز 1'), findsOneWidget,
        reason: 'الفرق الحي على اللقطة: 9-10 = -1 لا على الآني 9-7=2');

    await tester.drag(find.byType(ListView), const Offset(0, -260));
    await tester.pump();
    await tester.tap(find.text('ترحيل الجلسة'));
    await settle(tester);
    expect(
        find.textContaining('النظام 10 / المعدود 9'), findsOneWidget,
        reason: 'س485/CS-1: سطر الفرق بالحوار بلقطة الفتح حرفاً');
    expect(find.textContaining('النظام 7 /'), findsNothing);
    expect(find.textContaining('الفرق -1'), findsOneWidget);
    await tester.tap(find.text('رجوع للتعديل').last);
    await settle(tester);
  });

  testWidgets('س485/CS-2: أعداد كُتبت ولم تُحفظ تعبر إضافة «صنف مكتشف»',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (oilId, unitId, mainId) = await _ground(db);
    // صنف ثانٍ لا رصيد له — مرشح «المكتشف»، وثالث خارج مرشحي الجدية؟
    // لا: كل بضاعة نشطة مرشحة إن لم يكن بالأسطر — فنكتفِ بالثاني.
    final foundId = await db.insertItem(
        sku: 'Z-101',
        name: 'سلك مكتشف',
        category: 'زيوت',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 5000,
        salePriceMinor: 8000,
        priceCurrencyId: 1);
    await db.stockCountStart(StockCountStartDraft(
      dateText: '2026-03-15',
      warehouseId: mainId,
      scope: StockCountScope.all,
    ));

    await _pump(tester, db);
    // عدّان بلا حفظ — ثم إضافة المكتشف فإعادة التحميل.
    await tester.enterText(find.widgetWithText(TextField, 'المعدود'), '7');
    await tester.pump();

    await tester.drag(find.byType(ListView), const Offset(0, -260));
    await tester.pump();
    await tester.tap(find.text('صنف وجدناه'));
    await settle(tester);

    await tester.tap(find.text('الصنف').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('سلك مكتشف (Z-101)').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
        find.widgetWithText(TextField, 'العدّة الموجودة'), '2');
    await tester.pump();
    await tester.tap(find.text('أضف للجلسة').last);
    await settle(tester);

    // المكتوب الأول لم يُمح — س485/CS-2.
    final oilField = find.widgetWithText(TextField, 'المعدود').first;
    expect(tester.widget<TextField>(oilField).controller!.text, '7',
        reason: 'س485/CS-2: أعداد العدّ المكتوبة تعبر إعادة التحميل — '
            'كانت تُمح صمتاً');
    // والمكتشف في أسطر الجلسة بعدُ (بذر المحرك لسطره).
    final lines = await db.stockCountLinesOf(
        (await db.customSelect('SELECT id FROM stock_counts '
                "WHERE state = 'open'").getSingle()).data['id'] as int);
    expect(lines.map((l) => l.itemId), contains(foundId));
  });

  testWidgets('س485/CS-4: أسطر الجلسة شحنة متدرجة — الستون ثم زر الباقي',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    final unitId = await db.insertUnit(name: 'قطعة');
    final supplierId = await db.insertParty(
        number: '0001',
        name: 'مورد الشرق',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final mainId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    // 65 صنفاً برصيد — بشراء واحد بأسطرها كلها.
    final lines = <InvoiceLineDraft>[];
    for (var i = 1; i <= 65; i++) {
      final id = await db.insertItem(
          sku: 'S-$i',
          name: 'صنف $i',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 1500,
          priceCurrencyId: 1);
      lines.add(InvoiceLineDraft(
          itemId: id, unitId: unitId, qtyBase: 5, unitPriceMinor: 1000));
    }
    final purchase = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '2026-03-10',
      partyId: supplierId,
      warehouseId: mainId,
      lines: lines,
    ));
    await db.postInvoice(purchase);

    await db.stockCountStart(StockCountStartDraft(
      dateText: '2026-03-15',
      warehouseId: mainId,
      scope: StockCountScope.all,
    ));

    await _pump(tester, db);
    // س485/CS-4: الشحنة الأولى 60 والباقي خلف زر التوسيع بعدّاده —
    // (السرد كسول فالزر أسفل الشحنة يُطال بالتمرير — درس س35/س36).
    for (var i = 0;
        i < 40 && find.textContaining('عرض المزيد — الباقي 5').evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();
    }
    expect(find.textContaining('عرض المزيد — الباقي 5'), findsOneWidget,
        reason: 'س485/CS-4: 65 سطراً بستين ظاهرة وخمسة خلف الزر');

    await tester.tap(find.textContaining('عرض المزيد — الباقي 5'));
    await settle(tester);
    expect(find.textContaining('عرض المزيد — الباقي 5'), findsNothing,
        reason: 'التوسيع أظهر الكل فالزر زال');
    // وآخر الأصناف يصله التمرير بعد التوسيع.
    for (var i = 0;
        i < 40 && find.textContaining('صنف 65 (S-65)').evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();
    }
    expect(find.textContaining('صنف 65 (S-65)'), findsOneWidget,
        reason: 'بعد التوسيع يصل التمرير لآخر سطر');
  });

  testWidgets('س485/CS-6: أدوات العدّ — البحث يقصر الأسطر وEnter ينتقل '
      'للسطر التالي وزر المسح حاضر', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    final unitId = await db.insertUnit(name: 'قطعة');
    final supplierId = await db.insertParty(
        number: '0001',
        name: 'مورد الشرق',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final mainId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final lines = <InvoiceLineDraft>[];
    for (var i = 1; i <= 3; i++) {
      final id = await db.insertItem(
          sku: 'S-$i',
          name: 'صنف $i',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 1500,
          priceCurrencyId: 1);
      lines.add(InvoiceLineDraft(
          itemId: id, unitId: unitId, qtyBase: 5, unitPriceMinor: 1000));
    }
    final purchase = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '2026-03-10',
      partyId: supplierId,
      warehouseId: mainId,
      lines: lines,
    ));
    await db.postInvoice(purchase);
    await db.stockCountStart(StockCountStartDraft(
      dateText: '2026-03-15',
      warehouseId: mainId,
      scope: StockCountScope.all,
    ));

    await _pump(tester, db);

    // زر المسح حاضر بأدوات الجلسة (الكاميرا نفسها خارج الفحص الآلي).
    expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget,
        reason: 'س485/CS-6: المسح بأدوات العدّ — أهم موضع له بالتطبيق');

    // البحث يقصر الأسطر على المطابق.
    await tester.enterText(
        find.widgetWithText(TextField, 'بحث في أسطر الجلسة — بالاسم أو الكود'),
        'صنف 2');
    await tester.pump();
    expect(find.textContaining('صنف 1 (S-1)'), findsNothing);
    expect(find.textContaining('صنف 2 (S-2)'), findsOneWidget,
        reason: 'س485/CS-6: البحث بالاسم يقصر الجلسة');
    await tester.enterText(
        find.widgetWithText(TextField, 'بحث في أسطر الجلسة — بالاسم أو الكود'),
        'S-3');
    await tester.pump();
    expect(find.textContaining('صنف 3 (S-3)'), findsOneWidget,
        reason: 'والبحث بالكود كذلك');
    // مسح البحث يعيد الكل.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.textContaining('صنف 1 (S-1)'), findsOneWidget);

    // Enter بعد كتابة العدّة ينتقل لعدّة السطر التالي.
    final fields = find.widgetWithText(TextField, 'المعدود');
    await tester.tap(fields.first);
    await tester.pump();
    await tester.enterText(fields.first, '4');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    final focused = find.byWidgetPredicate(
        (w) => w is TextField && w.focusNode?.hasFocus == true);
    expect(focused, findsOneWidget);
    final focusedField = tester.widget<TextField>(focused);
    expect(focusedField.decoration?.labelText, 'المعدود');
    // التركيز صار على حقل السطر الثاني لا الأول — قيمة الأول محفوظة.
    expect((focusedField.controller!.text), '',
        reason: 'السطر التالي لم يُعدّ بعد — والترتيب تقدّم');
    final first = tester.widget<TextField>(fields.first);
    expect(first.controller!.text, '4',
        reason: 'عدّة السطر الأول بقيت بعد انتقال التركيز');
  });

  testWidgets('س485/CS-2 تصويب الحراسة: مكتوب بلا حفظ ثم صنف مكتشف ثم '
      'مغادرة — حارس د7 يوقف بنافذة القرار لا خروج صامت', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (oilId, unitId, mainId) = await _ground(db);
    await db.stockCountStart(StockCountStartDraft(
      dateText: '2026-03-15',
      warehouseId: mainId,
      scope: StockCountScope.all,
    ));

    // الشاشة فوق جذر — المغادرة تُقاس نفسها (نمط س316).
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                    builder: (_) => StockCountsScreen(db: db)),
              ),
              child: const Text('جذر الاختبار'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('جذر الاختبار'));
    await settle(tester);

    // مكتوب بلا حفظ.
    final oilField = find.widgetWithText(TextField, 'المعدود').first;
    await tester.enterText(oilField, '7');
    await settle(tester);
    // ثم إضافة صنف مكتشف (إعادة تحميل تحفظ المكتوب — CS-2).
    final foundId = await db.insertItem(
        sku: 'Z-101',
        name: 'سلك مكتشف',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 5000,
        salePriceMinor: 8000,
        priceCurrencyId: 1);
    await db.stockCountAddFoundItem(
        (await db.customSelect('SELECT id FROM stock_counts '
                "WHERE state = 'open'").getSingle()).data['id'] as int,
        StockCountLineDraft(itemId: foundId, countedQtyBase: 2));
    await settle(tester);

    // المكتوب محفوظ عبر إعادة التحميل (CS-2).
    expect(tester.widget<TextField>(oilField).controller!.text, '7',
        reason: 'س485/CS-2: المكتوب عبر إعادة التحميل باقٍ');
    // والمغادرة رغم المحافظة توقف على نافذة القرار — المكتوب «غير محفوظ'
    // بالقاعدة» فحارس د7 يظل صادقاً (تصويب خط الأساس المحفوظ).
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsOneWidget,
        reason: 'س485 (تصويب الحراسة): المكتوب المحفوظ عرضاً لا قاعدةً '
            'يظل محروساً — لا خروج صامت');
    await tester.tap(find.text('متابعة التحرير'));
    await settle(tester);
    expect(find.text('تغييرات غير محفوظة'), findsNothing);
    expect(tester.widget<TextField>(oilField).controller!.text, '7',
        reason: 'القرار أبقى التحرير والمكتوب معه');
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await tester.tap(find.text('تجاهل والمغادرة'));
    await settle(tester);
    expect(find.text('جذر الاختبار'), findsOneWidget,
        reason: 'القرار الصريح وحده يُضيع المحتوى');
  });

  testWidgets('س485/CS-5: حوار الفتح يفصح أن قيد التسوية بتاريخ الترحيل',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await _ground(db);

    await _pump(tester, db);
    await tester.tap(find.text('جلسة جرد جديدة'));
    await settle(tester);
    expect(find.textContaining('قيد التسوية يؤرَّخ بتاريخ يوم الترحيل'),
        findsOneWidget,
        reason: 'س485/CS-5: الإفصاح الصادق قبل الفتح — لا مفاجأة بعد أيام');
    await tester.tap(find.text('إلغاء').first);
    await tester.pump();
  });
}
