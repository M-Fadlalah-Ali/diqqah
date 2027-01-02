import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/swipe_reveal.dart';

/// س275: اختبارات الواجهة — أجوبة تجربة 0.307 الأربعة:
/// محدد نمطي خصم الفاتورة (نسبة | مبلغ) بترجمة القيمة بين النمطين
/// ذهاباً وإياباً فلا يضيع ما كتب المالك (D-298)، والكتابة بالمبلغ من
/// الحقل إلى القاعدة (المكتوب يُقيَّد حرفاً)، والكتابة بالأرقام
/// العربية-الهندية ١٠٠١ تجد الكود اللاتيني وبلا مطابقة لا اقتراح
/// زائف (D-297)، والسحبة الواحدة من اليمين إلى اليسار حصراً بكشف
/// تدريجي ورفعٍ يخفي وحرس حواف وأمان ثلاثي وتمرير عمودي حر (D-299).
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

  /// بذرة س275: عميل آجل ومورد وصنف كوده لاتيني «1001» وبطاقة بيع
  /// 200.00 — وشراء مرحّل يغطي مبيعات الاختبار (منع السالب F-042) —
  /// فالبحث بالأرقام العربية-الهندية يختبر على كود لاتيني حقيقي.
  Future<int> seed(DiqqahDatabase db) async {
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    final customerId = await db.insertParty(
        number: 'س275-ع',
        name: 'عميل التاريخ',
        kind: 'customer',
        defaultCurrencyId: 1);
    final supplierId = await db.insertParty(
        number: 'س275-م',
        name: 'مورد التاريخ',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة س275');
    final itemId = await db.insertItem(
        sku: '1001',
        name: 'زيت المئة',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 8000,
        salePriceMinor: 20000,
        priceCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-05',
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 50,
            unitPriceMinor: 8000),
      ],
    ));
    await db.postInvoice(purchaseId);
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

  /// مسار البذرة المشترك: بيع آجل بطرف وصنف — والسطر بكميته (2 × 200.00).
  Future<void> fillCreditSale(WidgetTester tester, DiqqahDatabase db) async {
    await openEditor(tester, db);
    await tester.tap(find.text('نقدي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('آجل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
        find.byKey(const ValueKey('party_search_field')), 'عميل التاريخ');
    await settle(tester);
    await tester.tap(find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_')).last);
    await settle(tester);
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت');
    await settle(tester);
    await tester.tap(find.textContaining('1001').last);
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'الكمية'), '2');
    await settle(tester);
  }

  testWidgets('D-298: محدد النمطين — النسبة افتراضاً والترجمة بين '
      'النمطين ذهاباً وإياباً فلا يضيع ما كتب المالك', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seed(db);

    await fillCreditSale(tester, db);

    // النسبة افتراضاً — لا فرض بلا طلب (القائم كله قبل الدفعة).
    expect(find.text(S.invoiceDiscountPercentHint), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('discount_field')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('discount_field')), '10');
    await settle(tester);

    // الترجمة ذهاباً: 10% من 400.00 = 40.00 بصيغة المجال (فواصل الألوف).
    await tester.tap(find.text(S.discountModeAmountLabel));
    await settle(tester);
    final fixedField = tester.widget<TextField>(
        find.byKey(const ValueKey('discount_field')));
    expect(fixedField.controller!.text, '40.00',
        reason: 'النسبة تترجم مبلغها المقيَّد فلا يضيع ما كتب المالك — '
            'ببيت المال (س459)');
    expect(find.text(S.invoiceDiscountAmountHint), findsOneWidget);

    // وإياباً: 40.00 من 400.00 = 10% بخانتين عشريتين (10 بلا أذناب).
    await tester.tap(find.text(S.discountModeRateLabel));
    await settle(tester);
    final rateField = tester.widget<TextField>(
        find.byKey(const ValueKey('discount_field')));
    expect(rateField.controller!.text, '10',
        reason: 'المبلغ يترجم نسبته المكافئة — تقديرٌ للعرض والتحرير '
            'بعده للإنسان');
  });

  testWidgets('D-298: الكتابة بالمبلغ من الحقل إلى القاعدة — المكتوب '
      'يُقيَّد حرفاً والنسبة صفر', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seed(db);

    await fillCreditSale(tester, db);

    await tester.ensureVisible(find.byKey(const ValueKey('discount_field')));
    await tester.pumpAndSettle();
    // نمط المبلغ مباشرة بلا نسبة مكتوبة — فالحقل فارغ يبقى فارغاً.
    await tester.tap(find.text(S.discountModeAmountLabel));
    await settle(tester);
    await tester.enterText(find.byKey(const ValueKey('discount_field')), '50');
    await settle(tester);
    final field = tester.widget<TextField>(
        find.byKey(const ValueKey('discount_field')));
    expect(field.controller!.text, '50',
        reason: 'المبلغ بلسان الإنسان ببيت المال — كما كتبه الإنسان '
            '(المنسق لا يلحق كسراً بلا كسر)');

    await tester.ensureVisible(find.text(S.saveAsDraft));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.saveAsDraft));
    await settle(tester);

    final row = await db.customSelect(
      'SELECT discount_fixed_doc_minor, discount_rate, '
      'discount_doc_minor, subtotal_doc_minor, total_doc_minor '
      'FROM invoices ORDER BY id DESC LIMIT 1',
    ).getSingle();
    expect(row.data['discount_fixed_doc_minor'], 5000,
        reason: 'من الحقل إلى القاعدة بالمبلغ الحرفي');
    expect(row.data['discount_rate'], 0,
        reason: 'الحصر متبادل: نمط المبلغ فالنسبة صفر');
    expect(row.data['discount_doc_minor'], 5000,
        reason: 'المكتوب بالمبلغ يُقيَّد بالمبلغ لا تقريباً بنسبة');
    expect(row.data['subtotal_doc_minor'], 40000);
    expect(row.data['total_doc_minor'], 35000);
  });

  testWidgets('ن-55 (س345 — م8-2): الرمز المكتوب أول الاقتراحات — '
      'البحث بالباركود يرتبه فيظهر صنفه (درجته كانت صفراً فلا يظهر '
      'بأول خمسة أصلاً) — والفهرس المطبَّع للمحرر حاضر (IT-1/IT-4)',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await seed(db);
    await db.insertItemBarcode(itemId: itemId, barcode: '5280');
    // مشتت باسم يبدأ بالرقم نفسه: يطابق بداية الاسم (درجة 2) والرمز
    // تام (درجة 3) — فترتيب العرض برهان الرتبة لا مجرد الظهور.
    final unitId = (await db
            .customSelect('SELECT id FROM units')
            .get())
        .first
        .data['id'] as int;
    await db.insertItem(
        sku: '2002',
        name: '5280 شاي لذيذ',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 0,
        salePriceMinor: 0,
        priceCurrencyId: 1);

    await openEditor(tester, db);
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), '5280');
    await settle(tester);

    final suggests = find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('item_suggest_'));
    expect(suggests, findsWidgets);
    expect(
      (suggests.evaluate().first.widget.key as ValueKey).value,
      'item_suggest_$itemId',
      reason: 'صاحب الرمز أول النتائج وصاحب الاسم المشابه ثانياً — '
          'ترتيب «الأقرب مطابقة» رأى الباركود أخيراً',
    );
  });

  testWidgets('D-297: الكتابة بالأرقام العربية-الهندية ١٠٠١ تجد الكود '
      'اللاتيني — وبلا مطابقة لا اقتراح زائف', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await seed(db);

    await openEditor(tester, db);

    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), '١٠٠١');
    await settle(tester);
    expect(find.byKey(ValueKey('item_suggest_$itemId')), findsOneWidget,
        reason: 'بكلمة المالك: «البحث بعد الكتابة بالأرقام العربية ١٢٣٤ '
            'لم تفعل» — فما كُتب بأي لوحة مفاتيح يجد رقمه المخزن');

    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), '٩٩٩٩');
    await settle(tester);
    expect(find.byKey(const ValueKey('item_suggest_empty')), findsOneWidget,
        reason: 'لا اقتراح زائف بلا مطابقة — الإفصاح الصادق');
    expect(
        find.byWidgetPredicate((w) =>
            w.key is ValueKey &&
            (w.key as ValueKey).value != 'item_suggest_empty' &&
            (w.key as ValueKey)
                .value
                .toString()
                .startsWith('item_suggest_')),
        findsNothing);
  });

  testWidgets('D-299 بس275 ثم D-302 بس277: السحبة الواحدة من اليمين '
      'إلى اليسار حصراً — كشف صلب صاعد ومهلة قراءة ثلاثية وحرس حواف '
      'وأمان وعمودي حر', (tester) async {
    // نافذة الاختبار الافتراضية 800×600: نقطة البدء بوسطها بعيدة عن
    // الحافتين (24 بكسلاً) فتجوز حرس الحواف — والاختبار على المكوّن
    // الخالص فكل بنود المواصفة المعدلة تُقاس واحداً واحداً.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SwipeReveal(
            revealKey: const ValueKey('swipe_reveal_reveal'),
            reveal: const Text('reveal-me'),
            child: const Text('total-anchor'),
          ),
        ),
      ),
    ));
    await tester.pump();

    final reveal = find.byKey(const ValueKey('swipe_reveal_reveal'));
    expect(tester.widget<Opacity>(reveal).opacity, 0.0,
        reason: 'مكتوم افتراضاً بتعتيم صفر — لا كشف بلا سحبة');

    final anchor = tester.getCenter(find.text('total-anchor'));

    // اليمينية (يسار→يمين) لا تكشف شيئاً — اتجاه واحد حصراً (D-299) —
    // والعمودية الحر لا تكشف بعدها: التمرير لا إيماءة كشف (نظير pan-y)
    // — ثم تُرفع اليد فلا شيء كُشف بيمينية ولا عمودية.
    var g = await tester.startGesture(anchor);
    await g.moveBy(const Offset(50, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 0.0,
        reason: 'اتجاه واحد حصراً: اليمينية لا تكشف شيئاً');
    await g.moveBy(const Offset(0, 40));
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 0.0,
        reason: 'الحركة العمودية تمريرٌ حرّ لا كشف');
    await g.up();
    await tester.pump();

    // عتبة الكشف الربعية (D-302): عشر بكسلات (خُمس المسافة) لا تبلغ
    // الربع فلا كشف — فالنقرة الملسوعة ببضع بكسلات لا تكشف شيئاً.
    g = await tester.startGesture(anchor);
    await g.moveBy(const Offset(-10, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 0.0,
        reason: 'دون العتبة الربعية (12.5 من 50) لا كشف — النقرة '
            'الملسوعة لا تكشف');

    // الكشف الصلب (D-302): بلوغ العتبة يكشف كاملاً — لا نصف تعتيم عند
    // نصف المسافة فلا شفافية تعيق القراءة — والرجوع بالسحب نحو اليمين
    // ما دامت اليد لا يخفي ما كُشف (الإخفاء بالمهلة بعد اليد حصراً).
    await g.moveBy(const Offset(-15, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 1.0,
        reason: 'كشف صلب (D-302): بلوغ العتبة يكشف كاملاً — لا شفافية '
            'تعيق القراءة');
    await g.moveBy(const Offset(20, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 1.0,
        reason: 'الرجوع بالسحب ما دامت اليد لا يخفي — مهلة القراءة '
            'بعد اليد حصراً');

    // مهلة القراءة الثلاثية (D-302): رفع الإصبع يبقي الكشف ثلاث
    // ثوانٍ كاملة تتيح القراءة ثم يخفي — لا إخفاء لحظة الرفع.
    await g.up();
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 1.0,
        reason: 'رفع الإصبع يبقي الكشف — مهلة القراءة ثلاث ثوانٍ');
    await tester.pump(const Duration(milliseconds: 1500));
    expect(tester.widget<Opacity>(reveal).opacity, 1.0,
        reason: 'منتصف المهلة: الكشف باقٍ للقراءة');
    await tester.pump(const Duration(milliseconds: 1501));
    expect(tester.widget<Opacity>(reveal).opacity, 0.0,
        reason: 'انقضاء المهلة الثلاثية يخفي بعد القراءة');

    // ومسّة جديدة على المقرّ أثناء مهلة القراءة تختمها — فالكشف
    // القائم يخفى فوراً وتُفتح سحبة جديدة نظيفة.
    g = await tester.startGesture(anchor);
    await g.moveBy(const Offset(-25, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 1.0);
    await g.up();
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 1.0,
        reason: 'مهلة القراءة قائمة بعد اليد');
    final g2 = await tester.startGesture(anchor);
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 0.0,
        reason: 'المسّة الجديدة على المقرّ تختم مهلة القراءة فوراً');
    await g2.up();
    await tester.pump();

    // مؤقّت الأمان: كشف واقف بلا رفع — ثلاث ثوانٍ فتخفي وحدها
    // (إن ضاع حدث الرفع لا يبقى المكتوم مكشوفاً بلا يدين عليه).
    g = await tester.startGesture(anchor);
    await g.moveBy(const Offset(-50, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 1.0);
    await tester.pump(const Duration(seconds: 3, milliseconds: 1));
    expect(tester.widget<Opacity>(reveal).opacity, 0.0,
        reason: 'مؤقّت الأمان الثلاثي يخفي إن ضاع حدث الرفع');
    await g.up();
    await tester.pump();

    // النمو الصاعد (D-302): الكشف مثبّت بأسفل مقرّه ويعلو فوقه —
    // فبمضمون أعلى من مقرّه لا يختفي خلف بطاقة مرسومة بعده تحته أبداً.
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SwipeReveal(
            revealKey: const ValueKey('swipe_reveal_reveal'),
            reveal: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('caption'),
                Text('row-1'),
                Text('row-2'),
                Text('row-3'),
                Text('row-4'),
              ],
            ),
            child: const Text('total-anchor'),
          ),
        ),
      ),
    ));
    await tester.pump();
    final anchor2 = tester.getCenter(find.text('total-anchor'));
    g = await tester.startGesture(anchor2);
    await g.moveBy(const Offset(-50, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 1.0);
    final revealRect = tester.getRect(reveal);
    final childRect = tester.getRect(find.text('total-anchor'));
    expect(revealRect.bottom, closeTo(childRect.bottom, 0.5),
        reason: 'الكشف مثبت بأسفل المقرّ — يرتكز على قاعدته');
    expect(revealRect.top, lessThan(childRect.top),
        reason: 'النمو صاعد: أعلى الكشف فوق قمة مقرّه — فوق ما رسم قبله');
    await g.up();
    await tester.pump();
    // انقضاء مهلة القراءة قبل الشجرة الجديدة — فحرس الحواف يبدأ من حال
    // نظيف لا من كشف سابق باقٍ (الشجرة تُبنى والحال يُحمل إذا تطابقت).
    await tester.pump(const Duration(seconds: 3, milliseconds: 1));
    expect(tester.widget<Opacity>(reveal).opacity, 0.0,
        reason: 'انقضاء مهلة القراءة الثلاثية قبل الشجرة الجديدة');

    // حرس الحواف: البدء قرب حافة الشاشة لا يكشف (24 بكسلاً) — بحرس
    // موسّع يبتلع نقطة البدء فلا كشف البتة (الاختبار الصافي للحرس).
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SwipeReveal(
            edgeGuard: 401,
            revealKey: const ValueKey('swipe_reveal_reveal'),
            reveal: const Text('reveal-me'),
            child: const Text('total-anchor'),
          ),
        ),
      ),
    ));
    await tester.pump();
    g = await tester.startGesture(tester.getCenter(find.text('total-anchor')));
    await g.moveBy(const Offset(-50, 0));
    await tester.pump();
    expect(tester.widget<Opacity>(reveal).opacity, 0.0,
        reason: 'البدء داخل حرس الحواف (الموسّع هنا) لا يفتح كشفاً — '
            'سحبة النظام لا تُبتلع');
    await g.up();
    await tester.pump();
  });
}
