import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';

/// س272: اختبارات موجة توحيد البحث والاختيار — D-283..D-288:
/// حقل الصنف الموحد (لا اقتراحات مسبقة بالفراغ، نتائج مصغرة بالكتابة،
/// الإضافة الفورية آخر الصفوف)، وحقل الطرف القابل للكتابة، والافتراضي
/// سعر البطاقة مع قائمة أسعار الطرف القابلة للاختيار، والنجمة
/// للإلزامي، والإشعار الموحد لأخطاء الحفظ قرب الزر بلا بطاقة علوية.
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

  /// بذرة التاريخ: شراء يغطي المبيع + ثلاث مبيعات مرحّلة بأسعار
  /// مختلفة لعميل واحد — فقائمة أسعار الطرف جاهزة بالتحقق.
  Future<int> seedHistory(DiqqahDatabase db) async {
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    final unitId = await db.insertUnit(name: 'قطعة س272');
    final supplierId = await db.insertParty(
        number: 'س272-م',
        name: 'مورد التاريخ',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final customerId = await db.insertParty(
        number: 'س272-ع',
        name: 'عميل التاريخ',
        kind: 'customer',
        defaultCurrencyId: 1);
    final itemId = await db.insertItem(
        sku: 'س272-ز',
        name: 'زيت التاريخ',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 8000,
        salePriceMinor: 20000,
        priceCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final purchase = await db.createInvoiceDraft(InvoiceDraft(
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
    await db.postInvoice(purchase);
    final prices = [11000, 12000, 13000];
    for (var i = 0; i < prices.length; i++) {
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$year-01-1${i + 1}',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 1,
              unitPriceMinor: prices[i]),
        ],
      ));
      await db.postInvoice(id);
    }
    return itemId;
  }

  testWidgets('D-284: لا اقتراحات مسبقة بالفراغ — والكتابة تجيء بالصفوف '
      'و«عرض الكل» وصف الإضافة الفورية آخراً', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedHistory(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);

    // الفراغ نظيف — لا اقتراحات مسبقة تستهلك المساحة (بكلمة المالك).
    final itemField = find.byKey(const ValueKey('item_search_field'));
    expect(itemField, findsOneWidget);
    expect(find.byKey(const ValueKey('item_suggest_empty')), findsNothing);
    expect(find.byKey(const ValueKey('item_view_all')), findsNothing,
        reason: 'لا لوحة نتائج بلا كتابة');

    // الكتابة تجيء بلوحة النتائج المصغرة — الصفوف والعرض والإنشاء.
    await tester.enterText(itemField, 'زيت');
    await settle(tester);
    expect(
        find.byWidgetPredicate((w) =>
            w.key is ValueKey &&
            (w.key as ValueKey).value.toString().startsWith('item_suggest_')),
        findsWidgets,
        reason: 'صفوف النتائج المصغرة بالكتابة');
    expect(find.byKey(const ValueKey('item_view_all')), findsOneWidget);
    expect(find.byKey(const ValueKey('item_create_new')), findsOneWidget,
        reason: 'الإضافة الفورية آخر الصفوف دوماً');
  });

  testWidgets('D-285: حقل الطرف القابل للكتابة — تصفية أثناء الكتابة '
      'واختيار من الصف', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedHistory(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);

    // الآجل يطلب طرفاً — والحقل قابل للكتابة لا قائمة منسدلة.
    await tester.tap(find.text('نقدي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('آجل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final partyField = find.byKey(const ValueKey('party_search_field'));
    expect(partyField, findsOneWidget);

    await tester.enterText(partyField, 'عميل التاريخ');
    await settle(tester);
    final partyRow = find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_'));
    expect(partyRow, findsOneWidget);
    await tester.tap(partyRow.last);
    await settle(tester);
    expect(find.byKey(const ValueKey('party_selected_box')), findsOneWidget,
        reason: 'الاختيار مثبت بالحقل بعد الكتابة');
  });

  testWidgets('D-287: الافتراضي سعر البطاقة دوماً — وقائمة أسعار الطرف '
      'تعرض وتختار بالنقر', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await seedHistory(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);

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
    await tester.tap(find.textContaining('س272-ز').last);
    await settle(tester);

    // الافتراضي سعر البطاقة (200.00) — لا اقتراض بلا خيار (D-287).
    final priceField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'سعر الوحدة'));
    expect(priceField.controller!.text, '200.00',
        reason: 'الافتراضي دوماً سعر البطاقة بكلمة المالك — بلسان '
            'الإنسان ببيت المال (س459)');

    // قائمة أسعار الطرف — أسعار البذرة الثلاثة كلها بسقف العرض
    // (D-296/س275: سقف «آخر ثلاثة» عاد ناسخاً فتح D-293).
    expect(
        find.byWidgetPredicate((w) =>
            w.key is ValueKey &&
            (w.key as ValueKey)
                .value
                .toString()
                .startsWith('price_history_${itemId}_')),
        findsNWidgets(3),
        reason: 'أسعار البذرة الثلاثة كلها معروضة — بسقف «آخر ثلاثة»');
    // اختيار الأقدم (13000 هو الثالث أقدم؟ الأحدث أولاً: 13000/12000/11000
    // بالترتيب) — نقرة تختار صراحة بلسان مصدرها.
    await tester.tap(find.byKey(ValueKey('price_history_${itemId}_1')));
    await settle(tester);
    final picked = tester.widget<TextField>(
        find.widgetWithText(TextField, 'سعر الوحدة'));
    expect(picked.controller!.text, '120.00',
        reason: 'الاختيار من القائمة صريح بالنقر — بلسان الإنسان (س459)');
    expect(find.textContaining('آخر سعر مع عميل التاريخ'), findsOneWidget,
        reason: 'لسان المصدر يسمّي مصدر السعر المختار');
  });

  testWidgets('D-288: النجمة على التاريخ — وخطأ الحفظ إشعار قرب الزر '
      'يسمّي السبب بلا بطاقة علوية صامتة', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedHistory(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);

    // النجمة على تسمية التاريخ الإلزامي (بلون النص نفسه وعريضة) —
    // س273 (D-291): بنيةً مستقلة بجوار التسمية لا ذيلاً فيها، والتسمية
    // قصيرة «التاريخ» والصيغة تلميح داخل الحقل فلا التفاف بنصف العرض.
    expect(find.widgetWithText(TextField, 'التاريخ'), findsOneWidget);
    expect(find.text(' *'), findsWidgets,
        reason: 'النجمة عنصر مستقل بجوار التسمية — لا تضيع بالالتفاف');
    final dateField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'التاريخ'));
    expect(dateField.decoration!.hintText, 'YYYY-MM-DD',
        reason: 'D-291: الصيغة انتقلت إلى تلميح الحقل');

    // تفريغ التاريخ ثم الحفظ — الإشعار يسمّي السبب قرب الزر.
    await tester.enterText(
        find.widgetWithText(TextField, 'التاريخ'), '');
    await tester.tap(find.text('حفظ وترحيل'));
    await settle(tester);
    expect(find.textContaining('تعذّر الحفظ:'), findsOneWidget,
        reason: 'الإشعار يسمّي أول خطأ — الزر لا يفشل صامتاً');
    // ووسم الحقل تحت نفسه — لا بطاقة علوية بعد اليوم.
    expect(
        find.byWidgetPredicate((w) =>
            w is Card &&
            w.color ==
                Theme.of(tester.element(find.byType(Scaffold)))
                    .colorScheme
                    .errorContainer),
        findsNothing,
        reason: 'بطاقة الأخطاء العلوية ألغيت (شكوى المالك)');
  });

  testWidgets('D-286: صف الإضافة الفورية يفتح بطاقة الصنف الكاملة '
      'بالأسم المعبأ من البحث', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedHistory(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);

    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'صنف غير موجود قط');
    await settle(tester);
    expect(find.byKey(const ValueKey('item_suggest_empty')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('item_create_new')));
    await settle(tester);
    // البطاقة الكاملة القائمة نفسها تفتح — بعنوانها واسمها المعبأ.
    expect(find.text('بطاقة صنف جديدة'), findsOneWidget,
        reason: 'البطاقة الكاملة لا نموذج مكرر');
    expect(find.text('صنف غير موجود قط'), findsWidgets,
        reason: 'الاسم معبأ من البحث الذي كتبه المستخدم');
  });
}
