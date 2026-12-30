import 'package:test/test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

/// س275: اختبارات تخزين أجوبة تجربة 0.307 — الترحيلة v42 (D-298): عمود
/// خصم الفاتورة بالمبلغ نافذ والمكتوب يُقيَّد حرفاً بين الدفعتين وحرس
/// التجميد يكلأ المبلغ كنسبته — وD-296: سقف «آخر ثلاثة» لعرض قائمة
/// أسعار الطرف ومجاميع تاريخ الشراء كله بلا سقف (المسودة خارج والمردود
/// يخصم).
void main() {
  late DiqqahDatabase db;
  late String year;
  late int unitId;
  late int itemId;
  late int supplierId;
  late int customerId;
  late int warehouseId;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    unitId = await db.insertUnit(name: 'قطعة س275');
    supplierId = await db.insertParty(
        number: 'س275-م',
        name: 'مورد التاريخ',
        kind: 'supplier',
        defaultCurrencyId: 1);
    customerId = await db.insertParty(
        number: 'س275-ع',
        name: 'عميل التاريخ',
        kind: 'customer',
        defaultCurrencyId: 1);
    itemId = await db.insertItem(
        sku: 'س275-ز',
        name: 'زيت التاريخ',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 8000,
        salePriceMinor: 20000,
        priceCurrencyId: 1);
    warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
  });

  tearDown(() async => db.close());

  /// شراء مرحّل بكمية وسعر — لبناء التاريخ (اليوم بصفرة بادئة فالتاريخ
  /// ISO صحيح دوماً — درس جولة س275 الأولى).
  Future<int> purchase(int day, int qty, int price) async {
    final id = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-${day.toString().padLeft(2, '0')}',
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: qty,
            unitPriceMinor: price),
      ],
    ));
    await db.postInvoice(id);
    return id;
  }

  test('المخطط v42 — والعمود نافذ', () async {
    expect(DiqqahDatabase.schemaVersionValue, 60); // س454: v60 (قبله س453: v59) بعرف س387
    // س408 (ج-1 — بسند س408 بعرف س387): v53 — عمود القراءة فقط
    // وجدول سجل الرقابة permission_audit_log بحارسيه.
    // (كانت v52 بسند س405: جدول القوالب voucher_templates.)
    expect(db.schemaVersion, DiqqahDatabase.schemaVersionValue);
    final cols = await db.customSelect('PRAGMA table_info(invoices)').get();
    final names = [for (final c in cols) c.data['name'] as String];
    expect(names, contains('discount_fixed_doc_minor'),
        reason: 'v42 (س275/D-298): عمود خصم الفاتورة المبلغ');
  });

  test('D-298: المكتوب بالمبلغ يُقيَّد حرفاً بين الدفعتين — والنسبة صفر',
      () async {
    final purchaseId = await purchase(5, 10, 8000);
    final id = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '$year-01-10',
      partyId: customerId,
      warehouseId: warehouseId,
      discountFixedDocMinor: 1234,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 2,
            unitPriceMinor: 20000),
      ],
    ));
    // المسودة: المبلغ كما كُتب والمحسوب به حرفاً.
    final draft = await db.invoiceById(id);
    expect(draft!.discountFixedDocMinor, 1234);
    expect(draft.discountRate, 0);
    expect(draft.discountDocMinor, 1234,
        reason: 'المعروض مطابق المؤزر — لا ترجمة لنسبة');
    expect(draft.totalDocMinor, 40000 - 1234);

    await db.postInvoice(id);
    final posted = await db.invoiceById(id);
    expect(posted!.discountFixedDocMinor, 1234,
        reason: 'المبلغ بنصه بين الدفعتين — لا ثقب يبتلعه');
    expect(posted.discountDocMinor, 1234);
    expect(posted.totalDocMinor, 40000 - 1234);
    expect(posted.state, 'posted');
    // والشراء الأصلي لم يمسه شيء (purchaseId حي مرحّل).
    expect((await db.invoiceById(purchaseId))!.state, 'posted');
  });

  test('D-298: حرس التجميد يكلأ المبلغ كنسبته (DQ-0204)', () async {
    await purchase(5, 10, 8000);
    final id = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '$year-01-10',
      partyId: customerId,
      warehouseId: warehouseId,
      discountFixedDocMinor: 1000,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 1,
            unitPriceMinor: 20000),
      ],
    ));
    await db.postInvoice(id);
    await expectLater(
      db.customStatement(
          'UPDATE invoices SET discount_fixed_doc_minor = 999 WHERE id = $id'),
      throwsA(predicate((e) {
        final cause = e is DriftRemoteException ? e.remoteCause : e;
        return cause is SqliteException &&
            cause.message.contains('(DQ-0204)');
      })),
      reason: 'المرحّلة مجمدة — المبلغ كنسبته يُكلأ');
  });

  test('D-296: سقف «آخر ثلاثة» لعرض أسعار الطرف — الأحدث أولاً', () async {
    // بذرة مخزون تغطي مبيعات الاختبار (منع السالب F-042).
    await purchase(5, 50, 8000);
    final prices = [11000, 12000, 13000, 14000, 15000];
    for (var i = 0; i < prices.length; i++) {
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$year-01-${11 + i}',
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
    final map =
        await db.lastPricesForParty(partyId: customerId, salesSide: true);
    final list = map[itemId]!;
    expect(list.length, 3,
        reason: 'بكلمة المالك: عرض أسعار البيع كلها تحت السطر «قتل '
            'للشاشة» — فسقف العرض ثلاثة يعود');
    expect(list[0].priceMinor, 15000, reason: 'الأحدث أولاً');
    expect(list[1].priceMinor, 14000);
    expect(list[2].priceMinor, 13000);
  });

  test('D-296: مجاميع تاريخ الشراء كله بلا سقف — والمسودة خارج والمردود يخصم',
      () async {
    final first = await purchase(5, 10, 8000);
    await purchase(6, 5, 12000);
    // مردود 2 من الأول بسعره: يخصم من الصافي (ما دُفع فعلاً).
    final returnId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchaseReturn,
      dateText: '$year-01-07',
      partyId: supplierId,
      warehouseId: warehouseId,
      originalInvoiceId: first,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 2,
            unitPriceMinor: 8000),
      ],
    ));
    await db.postInvoice(returnId);
    // مسودة شراء رابعة — خارج التاريخ كله (لا تدخل المجاميع).
    await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-08',
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 7,
            unitPriceMinor: 9000),
      ],
    ));
    final totals = await db.purchaseHistoryTotalsByItem();
    final t = totals[itemId]!;
    // الصافي: (10×8,000 + 5×12,000) − 2×8,000 = 124,000 والكمية 13.
    expect(t.spendBaseMinor, 124000,
        reason: 'الشراء يخصم منه مردوده فالصافي ما دُفع فعلاً');
    expect(t.qtyBase, 13);
    // فالمتوسط 124,000 / 13 = 9,538.46 → 9,538 بمحرك المجال.
    expect(
        purchaseCostBasisMinor(
            purchaseSpendMinor: t.spendBaseMinor,
            purchaseQtyBase: t.qtyBase,
            cardPurchasePriceMinor: 8000),
        9538,
        reason: 'التخزين يجمع ولا يقرر — والمجال يحكم بالمتوسط');
  });
}
