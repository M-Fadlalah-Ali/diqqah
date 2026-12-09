import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

/// اختبارات س300 (الموجة 6 — الدفعة الأولى): مفاتيح البحث أ و ب
/// (D-303 بكلمة المالك «أوافق على تنفيذ ال3: أ و ب و ج...» — أ و ب
/// نافذان وج بانتظار كلمته فليس هنا).
///
/// مفتاح أ (الملاحظة): قراءة القائمة تحمل بيان الفاتورة (narration)
/// وملاحظات أسطرها مجموعة نصاً واحداً (lineNotes) — قراءة لحاجة
/// البحث بالأرشيف حصراً بلا عمود عرض جديد (المطبوع والمصدَّر صورة
/// العرض القائمة — F-166). هذا الملف يقيس التخزين: الحقلان يقرآن
/// صادقين من القاعدة بلا مساس بالأعمدة القائمة، والمحذوف منطقياً
/// من الأسطر لا يدخل التجميع (is_deleted = 0 بعرف الدفعة 21 ذاته).
void main() {
  late DiqqahDatabase db;
  late String date;
  late int unitId;
  late int oilId;
  late int supplierId;
  late int warehouseId;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String);
    date = '$year-03-15';
    unitId = await db.insertUnit(name: 'قطعة');
    oilId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    // المشتري وحده — فاتورة شراء واحدة تكفي هذه الاختبارات (العميل
    // غير مستعمل فلا يُبذر — درس الجولة 618: unused_local_variable
    // تحذيرة قاتلة بحارس التحليل).
    supplierId = await db.insertParty(
        number: '0002', name: 'مورد الشرق', kind: 'supplier', defaultCurrencyId: 1);
    warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
  });

  tearDown(() => db.close);

  test('D-303/أ: الصف يحمل بيان الفاتورة وملاحظات أسطرها مجموعة', () async {
    // شراء ببيان وملاحظة سطر — ثم مرحّل ليقيس الصف كاملاً.
    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: supplierId,
      warehouseId: warehouseId,
      narration: 'دفعات الشهر الأولى',
      lines: [
        InvoiceLineDraft(
            itemId: oilId,
            unitId: unitId,
            qtyBase: 10,
            unitPriceMinor: 10000,
            note: 'تسليم لباب المخزن'),
      ],
    ));
    await db.postInvoice(purchaseId);

    final rows = await db.invoicesListReport();
    expect(rows, hasLength(1));
    expect(rows.single.narration, 'دفعات الشهر الأولى');
    expect(rows.single.lineNotes, 'تسليم لباب المخزن');
  });

  test('D-303/أ: الفارغ صادق — بلا بيان وبلا ملاحظات سطرية', () async {
    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 5, unitPriceMinor: 10000),
      ],
    ));
    await db.postInvoice(purchaseId);

    final rows = await db.invoicesListReport();
    expect(rows.single.narration, isNull);
    expect(rows.single.lineNotes, '');
  });

  test('D-303/أ: المحذوف منطقياً من الأسطر لا يدخل ملاحظات التجميع',
      () async {
    // مسودة بسطرين: ملاحظتان — ثم حذف أحد السطرين منطقياً فلا تظهر
    // ملاحظته بالمجموعة (عرف عدّادات الدفعة 21: is_deleted = 0).
    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId,
            unitId: unitId,
            qtyBase: 5,
            unitPriceMinor: 10000,
            note: 'السطر الباقي'),
        InvoiceLineDraft(
            itemId: oilId,
            unitId: unitId,
            qtyBase: 5,
            unitPriceMinor: 10000,
            note: 'السطر المحذوف منطقياً'),
      ],
    ));
    final lines = await db.invoiceLines(purchaseId);
    expect(lines, hasLength(2));
    // الحذف المنطقي بالعمود القائم مباشرة (لا مسار واجهة هنا):
    // نفس عمود is_deleted الذي يحرسه عدّاد الدفعة 21.
    final doomed = lines.last.id;
    await db.customStatement(
        'UPDATE invoice_lines SET is_deleted = 1 WHERE id = ?', [doomed]);

    final rows = await db.invoicesListReport();
    expect(rows.single.lineNotes, 'السطر الباقي');
    // وعدّاد الأسطر القائم يحرسه ذاته: السطر المحذوف خارج العد.
    expect(rows.single.linesTotal, 1);
  });

  test('D-303/ب: المبلغ القائم بالصف بلا مساس — مفتاح الواجهة يقرؤه',
      () async {
    // المفتاح ب (المبلغ) مطابقته بالواجهة على totalDocMinor القائم —
    // فالحقل لا يتغير بالتخزين، وهذا اختبار الربط: المجموع المعروض
    // هو مصدر المطابقة (بطاقة الأرشيف تعرضه بعملته).
    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: 10000),
      ],
    ));
    await db.postInvoice(purchaseId);

    final rows = await db.invoicesListReport();
    // 10 × 10,000 = 100,000 بوحدة صغرى — المبلغ المعروض بالبطاقة.
    expect(rows.single.totalDocMinor, 100000);
    expect(rows.single.currencyCode, isNotNull);
  });
}
