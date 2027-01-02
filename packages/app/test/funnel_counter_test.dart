// اختبارات س250 — جولة المالك الثالثة على مراجعة الوثيقة التصميمية
// (بكلمتيه «إذن انقل الأيقونات إلى الشريط العلوي» و«الهدف من ذلك ضغط
// ما يعرض قدر الإمكان» وبكلمته «نفّذ الأولى ولكن لا أوافق على كمية
// افتراضية»):
//
// 1. D-273: عدسة البحث وقُمع الفلاتر بالشريط العلوي — بلا سطر جسم قبل
//    القائمة (البحث والمدى والمنسدلات الثلاثة انتقلت كلها).
// 2. D-273: ورقة القُمع الواحدة بلا زر تطبيق — والرقاقة لحظية.
// 3. D-273: عدّاد القُمع يصعد بمدى أو فلتر وينزل بالمسح.
// 4. D-273: العدسة تمسح كلمتها بالإغلاق فلا يبقى شرط تصفية خفي.
// 5. D-273: الطلبات وعروض الأسعار توأمان بعقد الورقة ذاته.
// 6. D-274: الصبّ الجماعي بحقول كمية فارغة يملؤها المستخدم.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/orders_screen.dart';
import 'package:diqqah_app/quotations_screen.dart';

import 'test_guard.dart';

void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// بذرة فاتورة شراء مرحّلة بتاريخ معطى — نمط س234 محلياً.
  Future<int> seedPurchase(DiqqahDatabase db, String dateText) async {
    final unitId = await db.insertUnit(name: 'قطعة $dateText');
    final itemId = await db.insertItem(
      sku: 'S-250-$dateText',
      name: 'صنف س250',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 1000,
      salePriceMinor: 2000,
      priceCurrencyId: 1,
    );
    final partyId = await db.insertParty(
      number: '250-$dateText',
      name: 'طرف س250',
      kind: 'both',
      defaultCurrencyId: 1,
    );
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final id = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: dateText,
      partyId: partyId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId, unitId: unitId, qtyBase: 1, unitPriceMinor: 2000),
      ],
    ));
    await db.postInvoice(id);
    return id;
  }

  String iso(DateTime x) =>
      DateTime(x.year, x.month, x.day).toIso8601String().substring(0, 10);

  /// العرض الكبير — محتوى ورقة القُمع كله ظاهر بلا تمرير (نمط س210).
  void _bigView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1600, 2800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  testWidgets('D-273: الأيقونات بالشريط العلوي — ولا سطر جسم قبل القائمة '
      '(البحث والمدى والمنسدلات انتقلت كلها)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedPurchase(db, iso(DateTime.now()));

    await tester.pumpWidget(
        MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
    await settle(tester);

    // أيقونتا الشريط العلوي: العدسة (فتح البحث) والقُمع (ورقة الفلاتر).
    expect(find.byKey(const ValueKey('archive_search_open')), findsOneWidget,
        reason: 'عدسة البحث بالشريط العلوي');
    expect(find.byKey(const ValueKey('archive_filter_funnel')), findsOneWidget,
        reason: 'قُمع الفلاتر بالشريط العلوي');
    // بلا عدّاد بعد — الافتتاح بالسذاجة الأولى فلا فلتر نشط.
    expect(find.byKey(const ValueKey('archive_filter_badge')), findsNothing);

    // الجسم للقائمة وحده: لا حقل بحث ولا شريط مدى ولا منسدلة قبله.
    expect(find.text('بحث بالطرف أو الرقم'), findsNothing,
        reason: 'حقل البحث انتقل خلف العدسة فلا موضع له بالجسم');
    expect(find.byKey(const ValueKey('date_range_from_field')), findsNothing,
        reason: 'شريط المدى انتقل إلى ورقة القُمع');
    expect(find.byKey(const ValueKey('date_range_to_field')), findsNothing);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing,
        reason: 'منسدلات النوع والاستلام والحالة انتقلت رقائق إلى الورقة');
  });

  testWidgets('D-273: الورقة الواحدة بلا زر تطبيق — والرقاقة لحظية',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final id = await seedPurchase(db, iso(DateTime.now()));
    // مسودة بلا ترحيل — تُرى بفلتر «المسودات» حصراً.
    final draftId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: iso(DateTime.now()),
      partyId: (await db.customSelect(
        'SELECT id FROM parties ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int,
      warehouseId: (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int,
      lines: [
        InvoiceLineDraft(
          itemId: (await db.customSelect(
            'SELECT id FROM items ORDER BY id LIMIT 1',
          ).getSingle()).data['id'] as int,
          unitId: (await db.customSelect(
            'SELECT id FROM units ORDER BY id LIMIT 1',
          ).getSingle()).data['id'] as int,
          qtyBase: 1,
          unitPriceMinor: 1000,
        ),
      ],
    ));

    await tester.pumpWidget(
        MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
    await settle(tester);

    // فتح الورقة بالقُمع — ورقة سفلية واحدة تجمع المدى والفلاتر الثلاثة.
    await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('archive_filter_sheet')), findsOneWidget,
        reason: 'ورقة القُمع الواحدة');
    expect(find.byKey(const ValueKey('date_range_from_field')), findsOneWidget,
        reason: 'شريط المدى القائم انتقل إلى الورقة كما هو');
    expect(find.text('النوع'), findsOneWidget);
    expect(find.text('الاستلام'), findsOneWidget);
    expect(find.text('الحالة'), findsOneWidget);
    // بلا زر تطبيق — التطبيق فوري (عقد D-234 يسري داخلها كما خارجها).
    expect(find.text('تطبيق'), findsNothing,
        reason: 'نقل زر التطبيق قلب لنمط قائم رُفض');
    // مسح الفلاتر بالقاع — عقد واحد موحد.
    expect(find.byKey(const ValueKey('filter_sheet_clear')), findsOneWidget);

    // الرقاقة لحظية: اختيار «المسودات» يطبق فوراً والورقة باقية —
    // المرحّلة تسقط من القائمة خلف الورقة قبل أي ضغطة أخرى.
    expect(find.byIcon(Icons.more_vert_outlined), findsNWidgets(2),
        reason: 'قبل الفلتر: المرحّلة والمسودة معاً');
    await tester.tap(find.text('المسودات'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('archive_filter_sheet')), findsOneWidget,
        reason: 'الورقة باقية — الرقاقة لحظية لا تُغلق الورقة');
    expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget,
        reason: 'الرقاقة طبقت لحظتها: المسودة وحدها مرئية (والمرحّلة id '
            'خارج «المسودات» — العدّ بأيقونة (⋯) لكل بطاقة)');
    expect(id, isNonZero);
    expect(draftId, isNonZero);

    // والرقاقة المختارة معبأة لحظتها (تبني الورقة ذاتها).
    final chip = tester.widget<FilterChip>(
        find.byKey(const ValueKey('filter_chip_state_draft')));
    expect(chip.selected, isTrue, reason: 'رقاقة «المسودات» معبأة لحظتها');
  });

  testWidgets('D-273: عدّاد القُمع يصعد بمدى أو فلتر وينزل بالمسح',
      (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedPurchase(db, iso(DateTime.now()));

    await tester.pumpWidget(
        MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
    await settle(tester);
    // بلا عدّاد عند الافتتاح — السذاجة الأولى ليست فلتراً نشطاً.
    expect(find.byKey(const ValueKey('archive_filter_badge')), findsNothing);

    // يصعد بواحد باختيار مدى — ثم بآخر باختيار فلتر (اثنان).
    await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('هذا الشهر'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    // الرقاقة بمفتاحها — لسان البطاقة خلف الورقة يحمل النص ذاته.
    await tester.tap(
        find.byKey(const ValueKey('filter_chip_receipt_undelivered')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    // إغلاق الورقة (النقر خارجها) — العدّاد على كتف القُمع.
    await tester.tapAt(const Offset(5, 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('archive_filter_badge')),
        findsOneWidget,
        reason: 'العدّاد ظهر: مدى (هذا الشهر) + فلتر استلام (غير مستلم)');
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('archive_filter_badge')),
            matching: find.text('2')),
        findsOneWidget,
        reason: 'عدّاد القُمع يصعد بمدى أو فلتر: اثنان');

    // وينزل بالمسح الشامل — الورقة تغلق والعدّاد يزول.
    await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('filter_sheet_clear')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('archive_filter_sheet')), findsNothing,
        reason: 'المسح يغلق الورقة — عقد واحد يعيد البداية النظيفة');
    expect(find.byKey(const ValueKey('archive_filter_badge')), findsNothing,
        reason: 'المسح الشامل ينزل بالعدّاد إلى صفره');
  });

  testWidgets('D-273: العدسة تمسح كلمتها بالإغلاق فلا يبقى شرط تصفية خفي',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedPurchase(db, iso(DateTime.now()));

    await tester.pumpWidget(
        MaterialApp(home: InvoicesScreen(db: db, initialDatePreset: null)));
    await settle(tester);

    // فتح العدسة: الحقل يقيم مكان العنوان — والكتابة تطبق بتأخير قصير.
    await tester.tap(find.byKey(const ValueKey('archive_search_open')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final field = tester.widget<TextField>(
        find.byKey(const ValueKey('archive_search_field')));
    expect(field.controller!.text, '', reason: 'الحقل يفتح فارغاً');
    await tester.enterText(
        find.byKey(const ValueKey('archive_search_field')), 'كلمة لا تطابق');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('لا نتائج مطابقة للبحث ضمن العرض الحالي'), findsOneWidget,
        reason: 'الكلمة طبقت بتأخيرها القصير');

    // الإغلاق يمسح الكلمة — فتعود القائمة كاملة ولا يبقى شرط خفي.
    await tester.tap(find.byKey(const ValueKey('archive_search_close')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('archive_search_field')), findsNothing,
        reason: 'الحقل اختبأ والإغلاق عاد مكان العنوان');
    expect(find.text('لا نتائج مطابقة للبحث ضمن العرض الحالي'), findsNothing,
        reason: 'لا شرط تصفية خفي بعد الإغلاق');
    expect(find.byIcon(Icons.more_vert_outlined), findsOneWidget,
        reason: 'القائمة عادت كاملة — الكلمة مسحت بالإغلاق');
    expect(find.byKey(const ValueKey('archive_search_open')), findsOneWidget);
  });

  testWidgets('D-273: الطلبات وعروض الأسعار توأمان بعقد الورقة ذاته',
      (tester) async {
    // بذرة سجلَي الطلبات والعروض: وحدة وصنف وطرف وأمر مسودة وعرض مسودة.
    Future<(DiqqahDatabase, DiqqahDatabase)> seedTwins() async {
      Future<DiqqahDatabase> one() async {
        final db = DiqqahDatabase.inMemorySyncClose();
        final unitId = await db.insertUnit(name: 'قطعة توأم');
        final itemId = await db.insertItem(
          sku: 'Z-TWIN',
          name: 'زيت محلي',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 25000,
          salePriceMinor: 40000,
          priceCurrencyId: 1,
        );
        final partyId = await db.insertParty(
          number: '0001',
          name: 'عميل الأمل',
          kind: 'customer',
          defaultCurrencyId: 1,
        );
        final yearRows =
            await db.customSelect('SELECT name FROM fiscal_years').get();
        final year = int.parse(yearRows.single.data['name'] as String);
        await db.createOrderDraft(OrderDraft(
          direction: OrderDirection.sale,
          partyId: partyId,
          orderDate: '$year-03-15',
          lines: [
            OrderLineDraft(
                itemId: itemId,
                unitId: unitId,
                qty: 10,
                qtyBase: 10,
                unitPriceMinor: 40000),
          ],
        ));
        final today = DateTime.now();
        final quoteDate =
            '${today.year}-${today.month.toString().padLeft(2, '0')}'
            '-${today.day.toString().padLeft(2, '0')}';
        await db.createQuotationDraft(QuotationDraft(
          direction: QuotationDirection.sale,
          quoteDate: quoteDate,
          validUntil: computeValidUntil(
              quoteDate, kQuotationDefaultValidityDays),
          partyId: partyId,
          currencyId: 1,
          lines: [
            QuotationLineDraft(
                itemId: itemId,
                unitId: unitId,
                qty: 10,
                qtyBase: 10,
                unitPriceMinor: 1000),
          ],
        ));
        return db;
      }

      return (await one(), await one());
    }

    final (ordersDb, quotationsDb) = await seedTwins();
    addTearDown(ordersDb.close);
    addTearDown(quotationsDb.close);

    Future<void> assertTwinContract(WidgetTester tester, Widget screen) async {
      await tester.pumpWidget(MaterialApp(home: screen));
      await settle(tester);
      // العقد ذاته: عدسة وقُمع بالشريط — ولا سطر جسم قبل القائمة.
      expect(find.byKey(const ValueKey('archive_search_open')), findsOneWidget);
      expect(find.byKey(const ValueKey('archive_filter_funnel')),
          findsOneWidget);
      expect(
          find.byType(DropdownButtonFormField<Object?>), findsNothing,
          reason: 'منسدلتا الاتجاه والحالة انتقلتا إلى الورقة');
      expect(find.byKey(const ValueKey('archive_filter_sheet')), findsNothing);

      // فتح الورقة — المدى والاتجاه والحالة بذاتها وبلا زر تطبيق.
      await tester.tap(find.byKey(const ValueKey('archive_filter_funnel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('archive_filter_sheet')),
          findsOneWidget);
      expect(
          find.byKey(const ValueKey('date_range_from_field')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter_chip_direction_all')),
          findsOneWidget,
          reason: 'رقاقة «كل الاتجاهات» بقسم الاتجاه');
      expect(find.byKey(const ValueKey('filter_chip_state_all')),
          findsOneWidget,
          reason: 'رقاقة «الكل» بقسم الحالة');
      expect(find.text('تطبيق'), findsNothing,
          reason: 'لا زر تطبيق بالورقة التوأم');
      expect(find.byKey(const ValueKey('filter_sheet_clear')), findsOneWidget,
          reason: 'مسح الفلاتر بالقاع بالعقد الموحد');
      // إغلاق الورقة قبل الشطر الثاني.
      await tester.tapAt(const Offset(5, 5));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    // الطلبات توأم العروض بعقد الورقة ذاته — ثم العروض كذلك.
    await assertTwinContract(
        tester, OrdersScreen(db: ordersDb, initialDatePreset: null));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await assertTwinContract(
        tester, QuotationsScreen(db: quotationsDb, initialDatePreset: null));
  });

  testWidgets('D-274: الصبّ الجماعي بحقلَي كمية فارغين يملؤهما المستخدم — '
      'والتركيز على أول مضاف', (tester) async {
    _bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final unitId = await db.insertUnit(name: 'قطعة س250-صب');
    final oilId = await db.insertItem(
      sku: 'Z-250-A',
      name: 'زيت الصب أ',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 1000,
      salePriceMinor: 2000,
      priceCurrencyId: 1,
    );
    final riceId = await db.insertItem(
      sku: 'Z-250-B',
      name: 'أرز الصب ب',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 1500,
      salePriceMinor: 2500,
      priceCurrencyId: 1,
    );
    expect(riceId, isNonZero);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);

    // س272 (D-284): الصبّ الجماعي من منتقي ملء الشاشة — الكتابة بحقل
    // السطر تفتح لوحة النتائج فـ«عرض الكل» يفتح المنتقي (عقد س225 ببابه
    // الجديد: الدخول باللمس الطويل على الصف الأول).
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'الصب');
    await tester.pump();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('item_view_all')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(ValueKey('item_picker_row_$riceId')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('إضافة المحدد — صنف واحد'), findsOneWidget,
        reason: 'D-289 (س273): الزر يحمل العدد وحده فلا سطر باهت');

    // تحديد الثاني — ثم الصبّ الجماعي.
    await tester.tap(find.byKey(ValueKey('item_picker_row_$oilId')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('إضافة المحدد — صنفان'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('item_picker_add')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // السطران المضافان بحقلَي كمية فارغين — لا كمية افتراضية بعد اليوم.
    final qtyFields = tester
        .widgetList<TextField>(
            find.widgetWithText(TextField, 'الكمية'))
        .toList();
    expect(qtyFields.length, greaterThanOrEqualTo(2),
        reason: 'سطرا الصبّ الجماعي موجودان');
    final emptyQty = qtyFields.where((f) => f.controller!.text.isEmpty);
    expect(emptyQty.length, 2,
        reason: 'حقلَا الكمية فارغان يملؤهما المستخدم بنفسه (D-274)');
    // والتركيز على كمية أول مضاف (عقد س-109/D-110 باق بحرفه).
    final focused = tester.widgetList<TextField>(find.byType(TextField))
        .firstWhere((f) => f.focusNode?.hasFocus ?? false);
    expect(focused.controller!.text, '',
        reason: 'التركيز على كمية أول مضاف — وهي فارغة تنتظر ملء الإنسان');
  });
}
