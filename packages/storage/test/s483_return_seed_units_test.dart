// س483 (IS-1/IS-9 من مراجعة 0.311): بذرة المردود بلسان الوحدة الأساسية
// — كان سعر سطر الأصل (بلسان مستواه: الكرتونة) يُبذر مع كمية بالأساسية
// فيتضاعف المردود بعامل المستوى، ومعه رقم الأصل المعروض لا معرّفه.
library;

import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  late DiqqahDatabase db;
  setUp(() async {
    db = DiqqahDatabase.inMemory();
    // مستودع وفترة مفتوحة — عقد مدقق الفواتير (بضاعة بمستودع وتاريخه
    // بفترة مفتوحة).
    await db.customStatement(
        "INSERT INTO warehouses (name, is_active, uuid, created_at) "
        "VALUES ('رئيسي', 1, 'w1', 0)");
    await db.customStatement(
        "INSERT INTO periods (fiscal_year_id, start_date_text, "
        "end_date_text, state, uuid, created_at, updated_at) VALUES "
        "(1, '2026-01-01', '2026-12-31', 'open', 's483-y', 0, 0)");
  });
  tearDown(() async {
    await db.close();
  });


  /// تموين المستودع — شراء مرحّل يسبق البيع (عقد منع السالب).
  Future<void> stockUp(int partyId, int itemId, int unitId,
      {int qtyBase = 50, int price = 1000}) async {
    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '2026-11-01',
      partyId: partyId,
      warehouseId: 1,
      lines: [
        InvoiceLineDraft(
          itemId: itemId,
          unitId: unitId,
          qtyBase: qtyBase,
          unitPriceMinor: price,
        ),
      ],
    ));
    await db.postInvoice(purchaseId);
  }

  test('س483 (IS-1): كرتونة 12 بسعرها → البذرة بالوحدة الأساسية (سعرها '
      '÷ العامل) لا مضاعفة المردود', () async {
    // تجهيز: وحدة أساسية + مجموعة مستويات كرتونة×12 + صنف بطرف.
    final unitId = await db.insertUnit(name: 'قطعة');
    final groupId = await db.insertUnitGroup(
        name: 'تعبئة', levels: [(name: 'كرتونة', factor: 12)]);
    final levelId = (await db.levelsOfGroup(groupId)).first.id;
    final partyId = await db.insertParty(
        number: 'C-1', name: 'عميل',
        kind: PartyKind.customer.storageValue, defaultCurrencyId: 1);
    final itemId = await db.insertItem(
      sku: 'SKU-1',
      name: 'ماء',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 1000,
      salePriceMinor: 1200,
      priceCurrencyId: 1,
      unitGroupId: groupId,
    );

    await stockUp(partyId, itemId, unitId);
    // فاتورة بيع مرحّلة: كرتونة واحدة (12 أساساً) بسعر 14,400 للكرتونة
    // (= 1,200 للأساس × 12 — نمط الأسعار المشتقة بالمستويات).
    final draftId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '2026-12-01',
      partyId: partyId,
      warehouseId: 1,
      lines: [
        InvoiceLineDraft(
          itemId: itemId,
          unitId: unitId,
          qtyBase: 12,
          qty: 1,
          unitLevelId: levelId,
          unitPriceMinor: 14400,
        ),
      ],
    ));
    final invoiceId = await db.postInvoice(draftId);

    final seed = await db.invoiceReturnSeedOf(
        originalInvoiceId: invoiceId, returnKind: InvoiceKind.saleReturn);
    expect(seed, isNotNull);
    expect(seed!.lines, hasLength(1));
    final line = seed.lines.single;
    // الكمية المتبقية بالأساس كما كانت.
    expect(line.remainingQtyBase, 12);
    // س483: السعر بلسان الأساس — 14,400 ÷ 12 = 1,200 (كان 14,400
    // فيتضاعف المردود 12 ضعفاً).
    expect(line.unitPriceMinor, 1200,
        reason: 'سعر الكرتونة يُعاد بلسان الوحدة الأساسية');
  });

  test('س483 (IS-1): سطر بلا مستوى (الأساس) — سعره كما هو حرفاً', () async {
    final unitId = await db.insertUnit(name: 'قطعة');
    final partyId = await db.insertParty(
        number: 'C-1', name: 'عميل',
        kind: PartyKind.customer.storageValue, defaultCurrencyId: 1);
    final itemId = await db.insertItem(
      sku: 'SKU-2',
      name: 'صابون',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 500,
      salePriceMinor: 700,
      priceCurrencyId: 1,
    );
    await stockUp(partyId, itemId, unitId);
    final draftId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '2026-12-01',
      partyId: partyId,
      warehouseId: 1,
      lines: [
        InvoiceLineDraft(
          itemId: itemId,
          unitId: unitId,
          qtyBase: 3,
          unitPriceMinor: 700,
        ),
      ],
    ));
    final invoiceId = await db.postInvoice(draftId);
    final seed = await db.invoiceReturnSeedOf(
        originalInvoiceId: invoiceId, returnKind: InvoiceKind.saleReturn);
    expect(seed!.lines.single.unitPriceMinor, 700);
    expect(seed.lines.single.remainingQtyBase, 3);
  });

  test('س483 (IS-9): البذرة تحمل رقم الأصل المعروض لا معرّفه الداخلي',
      () async {
    final unitId = await db.insertUnit(name: 'قطعة');
    final partyId = await db.insertParty(
        number: 'C-1', name: 'عميل',
        kind: PartyKind.customer.storageValue, defaultCurrencyId: 1);
    final itemId = await db.insertItem(
      sku: 'SKU-3',
      name: 'سكر',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 100,
      salePriceMinor: 150,
      priceCurrencyId: 1,
    );
    await stockUp(partyId, itemId, unitId);
    final draftId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '2026-12-02',
      partyId: partyId,
      warehouseId: 1,
      lines: [
        InvoiceLineDraft(
          itemId: itemId,
          unitId: unitId,
          qtyBase: 2,
          unitPriceMinor: 150,
        ),
      ],
    ));
    final invoiceId = await db.postInvoice(draftId);
    final number =
        (await db.invoiceById(invoiceId))?.number ?? '';
    expect(number, isNotEmpty, reason: 'الترحيل منح الرقم');
    final seed = await db.invoiceReturnSeedOf(
        originalInvoiceId: invoiceId, returnKind: InvoiceKind.saleReturn);
    expect(seed!.originalId, invoiceId);
    expect(seed.originalNumber, number,
        reason: 'س483: الرقم يسافر مع البذرة فيعرض لا المعرّف');
  });
}
