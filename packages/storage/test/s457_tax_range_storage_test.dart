import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س457 (الوحدة الرابعة من موجة الوحدات — جهوزية القيمة
/// المضافة): كشف الضريبة بمدى الفترة — إقرار الشهر/الربع يقرأ فترته
/// وحدها، ورصيد 215 داخل الفترة من قيوده المرحّلة فيطابق المركز
/// الصافي بنيوياً — وبلا مدى الحالة الراهنة الكاملة كما كان.
void main() {
  late DiqqahDatabase db;
  late String year;
  late int unitId;
  late int itemId;
  late int customerId;
  late int supplierId;
  late int warehouseId;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle()).data['name'] as String;
    unitId = await db.insertUnit(name: 'قطعة س457');
    itemId = await db.insertItem(
        sku: 'س457-أ',
        name: 'صنف الإقرار',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 2000,
        priceCurrencyId: 1);
    customerId = await db.insertParty(
        number: 'س457-ع',
        name: 'عميل الإقرار',
        kind: 'customer',
        defaultCurrencyId: 1);
    supplierId = await db.insertParty(
        number: 'س457-م',
        name: 'مورد الإقرار',
        kind: 'supplier',
        defaultCurrencyId: 1);
    warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    // زرع المخزون أولاً بشراء بلا ضريبة (عين س304 القائم).
    final pid = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-01',
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 10,
            unitPriceMinor: 1000),
      ],
    ));
    await db.postInvoice(pid);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> postedSale(String md, int qty, int rate100) async {
    final id = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '$year-$md',
      partyId: customerId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: qty,
            unitPriceMinor: 1000000, // مليون ليرة
            taxRate: rate100),
      ],
    ));
    await db.postInvoice(id);
  }

  test('المدى: كشف الفترة يقرأ فترته وحدها — ورصيد 215 داخلها مطابق',
      () async {
    await postedSale('01-15', 2, 1000); // 2×1,000,000 = 2 مليون أساس
    await postedSale('03-15', 3, 1000); // 3 مليون أساس

    // بلا مدى: الكل (الحالة الراهنة الكاملة كما كان).
    final all = await db.taxStatementReport();
    expect(all.rows, hasLength(1), reason: 'نسبة واحدة فصف واحد');
    expect(all.rows.single.invoiceCount, 2);

    // مدى كانون الثاني وحده: فاتورته وحدها — ضريبة 10% على مليونين.
    final jan = await db.taxStatementReport(
        fromText: '$year-01-01', toText: '$year-01-31');
    expect(jan.rows.single.invoiceCount, 1,
        reason: 'س457: الإقرار الشهري يقرأ شهره وحده');
    expect(jan.rows.single.taxMinor, 200000,
        reason: 'س457: 10% على أساس 2,000,000 = 200,000');
    // رصيد 215 داخل الفترة من قيوده المرحّلة — مطابقة بنيوية
    // (كاتبه واحد: دائن الضريبة بفاتورة الفترة = ضريبة صفها).
    expect(jan.ledgerBalanceMinor, 200000,
        reason: 'س457: رصيد 215 داخل الفترة = ضريبتها');

    // وآذار وحده كذلك.
    final mar = await db.taxStatementReport(
        fromText: '$year-03-01', toText: '$year-03-31');
    expect(mar.rows.single.invoiceCount, 1);
    expect(mar.ledgerBalanceMinor, 300000,
        reason: 'س457: 10% على أساس 3,000,000');

    // وفبراوا بلا فواتير — إقراره فارغ صدقاً.
    final feb = await db.taxStatementReport(
        fromText: '$year-02-01', toText: '$year-02-28');
    expect(feb.rows, isEmpty,
        reason: 'س457: فبراوا بلا فواتير — إقراره فارغ صدقاً');
    expect(feb.ledgerBalanceMinor, 0,
        reason: 'س457: بلا قيود 215 داخل فبراوا فصفر');
  });

  test('المدى نصف مفتوح: من دون إلى — وإلى دون من', () async {
    await postedSale('01-15', 1, 500);
    await postedSale('04-15', 1, 500);
    // من فقط: كل ما بعده (فاتورة نيسان).
    final fromOnly =
        await db.taxStatementReport(fromText: '$year-03-01');
    expect(fromOnly.rows.single.invoiceCount, 1,
        reason: 'س457: من دون إلى — ما بعد التاريخ');
    // إلى فقط: كل ما قبله (فاتورة كانون الثاني).
    final toOnly = await db.taxStatementReport(toText: '$year-02-28');
    expect(toOnly.rows.single.invoiceCount, 1,
        reason: 'س457: إلى دون من — ما قبل التاريخ');
    // والكل معاً.
    final both = await db.taxStatementReport(
        fromText: '$year-01-01', toText: '$year-12-31');
    expect(both.rows.single.invoiceCount, 2);
  });
}
