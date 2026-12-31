// اختبارات س237 — المرحلة ج (D-235): حقل الصنف والسطور — السطر الحر
// (وصف وسعر يدوي بلا صنف ولا حركة مخزون ومجمّع «أصناف حرة») وملاحظة
// السطر والترحيلة v39 وخانتا سياسات البيع ونافذة الصنف غير الموجود.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/settings/sales_section.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

InvoiceLineDraft _freeLine({String description = 'قهوة تركية',
    int qty = 2, int price = 15000}) {
  return InvoiceLineDraft(
    itemId: 0,
    unitId: 0,
    qtyBase: qty,
    unitPriceMinor: price,
    isFree: true,
    description: description,
    note: 'طلب العميل',
  );
}

void main() {
  installTestTimeoutGuard();

  group('س237/النطاق: عقود السطر الحر بالمدقق', () {
    test('بلا وصف مرفوض — وبلا سعر مرفوض — والسليم يمرّ', () {
      final noDesc = validateInvoiceDraftStructure(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-03-15',
        cashBoxId: 1,
        warehouseId: 1,
        lines: [
          InvoiceLineDraft(
              itemId: 0, unitId: 0, qtyBase: 1, unitPriceMinor: 100,
              isFree: true),
        ],
      ));
      expect(noDesc.single, isA<InvoiceLineDescriptionRequired>());

      final noPrice = validateInvoiceDraftStructure(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-03-15',
        cashBoxId: 1,
        warehouseId: 1,
        lines: [_freeLine(price: 0)],
      ));
      expect(noPrice.single, isA<InvoiceFreeLinePriceRequired>());

      final good = validateInvoiceDraftStructure(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-03-15',
        cashBoxId: 1,
        warehouseId: 1,
        lines: [_freeLine()],
      ));
      expect(good, isEmpty, reason: 'السطر الحر المكتمل يمرّ كأي سطر');
    });
  });

  group('س237/التخزين: الترحيلة v39 والمحرك يقبل الحر', () {
    test('المخطط 39: الأعمدة الثلاثة على invoice_lines', () async {
      // س246 ثم س272/D-286 ثم س275/D-298: الترقيم يقتضي الكتالوج وحارسه
      // معاً — v42 خصم الفاتورة المبلغ بعد v41 وسم العجالة بعد v40
      // عروض الأسعار — ثم v44 بس304 (الضريبة بجداولها ولقطاتها) ثم
      // v45 بس305 (الشرائح السعرية بجدوليها وعمود الفاتورة) ثم v46
      // بس312 (تقريب الشرائح بعموديه).
      expect(DiqqahDatabase.schemaVersionValue, 63); // س463: v63 بعرف س387 (قبله س455: v61)
    // س408 (ج-1 — بسند س408 بعرف س387): v53 — عمود القراءة فقط
    // وجدول سجل الرقابة بحارسيه (كانت v52 بسند س405).
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final cols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('invoice_lines')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(
          cols.containsAll(['is_free', 'description', 'note']), isTrue,
          reason: 'أعمدة السطر الحر والملاحظة حاضرة');
    });

    test('فاتورة بسطر حر: تُرحَّل بلا حركة مخزون والسطر يعود ببيانه',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // س484: تاريخ الفاتورة الثابت (2026-03-15) فتجمَّد سنتها أولاً.
      await freezeFiscalYear(db);
      await seedKnownCycle(db);
      final box = (await db.cashBoxesReport()).first;
      final wh = (await db.warehousesOf()).first;

      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-03-15',
        cashBoxId: box.boxId,
        warehouseId: wh.id,
        lines: [_freeLine()],
      ));
      await db.postInvoice(id);

      // بلا حركة مخزون للسطر الحر (عقده: لا صنف فلا حركة).
      final moves = await db.customSelect(
        "SELECT COUNT(*) AS n FROM stock_moves "
        "WHERE ref_doc_type = 'invoice' AND ref_doc_id = $id",
      ).getSingle();
      expect(moves.data['n'], 0,
          reason: 'السطر الحر بلا حركة مخزون (D-235)');

      // والسطر يعود ببيانه الثلاثة (الحر والوصف والملاحظة).
      final lines = await db.invoiceLines(id);
      expect(lines, hasLength(1));
      expect(lines.first.isFree, isTrue);
      expect(lines.first.description, 'قهوة تركية');
      expect(lines.first.note, 'طلب العميل');
    });

    test('تقرير حركة البيع يجمع الحرة تحت «أصناف حرة»', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // س484: تاريخ الفاتورة الثابت (2026-03-15) فتجمَّد سنتها أولاً.
      await freezeFiscalYear(db);
      await seedKnownCycle(db);
      final box = (await db.cashBoxesReport()).first;
      final wh = (await db.warehousesOf()).first;
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-03-15',
        cashBoxId: box.boxId,
        warehouseId: wh.id,
        lines: [_freeLine()],
      ));
      await db.postInvoice(id);

      final rows = await db.salesMovementReport(
          fromText: '2026-03-01', toText: '2026-03-31');
      final freeRow = rows.where((r) => r.name == 'أصناف حرة').toList();
      expect(freeRow, hasLength(1),
          reason: 'الحرة مجمّعة تحت سطرها الموحد (تطابق المجاميع)');
      expect(freeRow.first.qtySoldBase, 2);
      expect(freeRow.first.salesValueBaseMinor, 30000);
    });

    test('خانتا سياسات البيع: قيمتهما افتراضاً معطلة وتُحفظ وترجع',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      expect(await db.invoiceFreeLineAllowed(), isFalse,
          reason: 'الافتراضي معطل (عرف الخيارات)');
      expect(await db.invoiceLineNotesEnabled(), isFalse);
      await db.setInvoiceFreeLineAllowed(true);
      await db.setInvoiceLineNotesEnabled(true);
      expect(await db.invoiceFreeLineAllowed(), isTrue);
      expect(await db.invoiceLineNotesEnabled(), isTrue);
    });
  });

  group('س237/الواجهة: بطاقة الإعدادات ونافذة الصنف غير الموجود', () {
    testWidgets('بطاقة سطور الفاتورة: مفاتيحها تظهر وتبديلها يسري',
        (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                // س386/SE-1: صار القسم بيد المدير — والاختبار
                // يبقى على موضوعه (سريان المفاتيح) بيد مدير.
                child: SalesSection(db: db, isManager: true))),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('سطور الفاتورة'), findsOneWidget);
      expect(find.text('السطر الحر بالفواتير'), findsOneWidget);
      expect(find.text('ملاحظات السطور بالفواتير'), findsOneWidget);

      await tester.tap(find.text('السطر الحر بالفواتير'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(await db.invoiceFreeLineAllowed(), isTrue,
          reason: 'التبديل يسري على القاعدة فوراً');
    });

    testWidgets('البحث الصريح بغير موجود يفتح النافذة — و«إدراج صنف '
        'حر» يحول السطر موسوماً بوصفه', (tester) async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await seedKnownCycle(db);
      await db.setInvoiceFreeLineAllowed(true);

      await tester.pumpWidget(MaterialApp(
          home: InvoiceEditScreen(
              db: db, initialKind: InvoiceKind.sale)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));

      // س272 (D-284/D-286): النافذة ألغيت — لوحة النتائج بحقل السطر
      // نفسه: لا نتائج للغائب فحالة الفراغ وصفا السطر الحر والإضافة
      // الفورية ظاهران — وEnter بلا مطابقة برسالة الرمز غير المرتبط
      // (س-132 حرفه).
      await tester.enterText(
          find.byKey(const ValueKey('item_search_field')).first,
          'قهوة تركية');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('لا نتائج مطابقة للبحث'), findsOneWidget,
          reason: 'حالة الفراغ بلوحة النتائج الموحدة');
      expect(find.byKey(const ValueKey('item_create_new')), findsOneWidget,
          reason: 'صف الإضافة الفورية آخر الصفوف دوماً');
      expect(find.text('إدراج صنف حر'), findsOneWidget,
          reason: 'الخيار ظاهر — الخيار نافذ بسياسات البيع');

      await tester.ensureVisible(find.text('إدراج صنف حر'));
      await tester.pump();
      await tester.tap(find.text('إدراج صنف حر'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // السطر صار حرّاً: حقل وصفه معبأ بلسان البحث وشارة الحر ظاهرة.
      expect(find.textContaining('وصف السطر الحر'), findsOneWidget);
      expect(
          tester
              .widget<TextField>(find.widgetWithText(
                  TextField, 'وصف السطر الحر'))
              .controller!
              .text,
          'قهوة تركية');
      expect(find.textContaining('سطر حر'), findsWidgets,
          reason: 'الموسوم البصري للسطر الحر');
    });
  });
}
