import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

/// س276: اختبارات تخزين أسس التكلفة الأربعة (D-300 — بجواب المالك على
/// تجربة 0.308 «أعرض أربعة أرقام: حسب التكلفة الوسطي/آخر شراء/أعلى
/// شراء/أدنى شراء»): مجاميع التاريخ الأربعة من أسطر الشراء حصراً —
/// الوسطي بمرجحية الكمية والمردود يخصمه وحده (عرف D-296)، وآخر شراء
/// بسطر الشراء الأحدث **معرفاً** (عرف الترتيب المعتمد — عرف
/// lastPricesForParty ذاته) قيمةً وكميةً خامَّين (التقريب بيد المجال)،
/// وأقصى/أدنى كلفة وحدة فعلية بين أسطر الشراء (كسران حقيقيان يجمعهما
/// التخزين ولا يقررهما) — والمسودة خارج الكل.
void main() {
  late DiqqahDatabase db;
  late String year;
  late int unitId;
  late int itemId;
  late int supplierId;
  late int warehouseId;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    unitId = await db.insertUnit(name: 'قطعة س276');
    supplierId = await db.insertParty(
        number: 'س276-م',
        name: 'مورد الأسس',
        kind: 'supplier',
        defaultCurrencyId: 1);
    itemId = await db.insertItem(
        sku: 'س276-ز',
        name: 'زيت الأسس',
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

  test('D-300: الأسس الأربعة من أسطر الشراء حصراً — المردود والمسودة خارجان',
      () async {
    final first = await purchase(5, 10, 6000);
    await purchase(6, 30, 10000);
    // مردود 5 من الأول بسعره: يخصم الوسطي وحده (D-296 — فالصافي ما
    // دُفع فعلاً) ولا يدخل أسس آخر/أعلى/أدنى شراء (من أسطر الشراء
    // حصراً) مع أنه أحدث معرفاً.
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
            qtyBase: 5,
            unitPriceMinor: 6000),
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
    final t = (await db.purchaseHistoryTotalsByItem())[itemId]!;
    // الوسطي: (10×6,000 + 30×10,000 − 5×6,000) / (40 − 5) = 330,000/35.
    expect(t.spendBaseMinor, 330000);
    expect(t.qtyBase, 35);
    // آخر شراء: سطر الشراء الأحدث (المردود الأحدث لا يدخل) — 30×10,000.
    expect(t.lastLineTotalBaseMinor, 300000);
    expect(t.lastLineQtyBase, 30);
    // وأقصى/أدنى كلفة وحدة فعلية بين أسطر الشراء حصراً (كسران خامّان).
    expect(t.highestLineUnitCostBase, 10000.0);
    expect(t.lowestLineUnitCostBase, 6000.0);
    // وبمحرك المجال (التخزين يجمع ولا يقرر): الوسطي 9,428.57 → 9,429
    // وآخر شراء 10,000 وأقصاه 10,000 وأدناه 6,000.
    final bases = purchaseCostBasesMinor(
      purchaseSpendMinor: t.spendBaseMinor,
      purchaseQtyBase: t.qtyBase,
      lastPurchaseLineTotalMinor: t.lastLineTotalBaseMinor,
      lastPurchaseLineQtyBase: t.lastLineQtyBase,
      highestPurchaseLineUnitCost: t.highestLineUnitCostBase,
      lowestPurchaseLineUnitCost: t.lowestLineUnitCostBase,
      cardPurchasePriceMinor: 8000,
    );
    expect(bases.averageUnitCostMinor, 9429);
    expect(bases.lastPurchaseUnitCostMinor, 10000);
    expect(bases.highestPurchaseUnitCostMinor, 10000);
    expect(bases.lowestPurchaseUnitCostMinor, 6000);
  });

  test('D-300: آخر شراء بأحدث معرف لا بأحدث تاريخ — عرف الترتيب المعتمد',
      () async {
    await purchase(5, 10, 6000);
    // فاتورة أحدث معرفاً بتاريخ أقدم — الترتيب بالمعرف (عرف
    // lastPricesForParty ذاته: inv.id DESC ثم il.id DESC) لا بالتاريخ.
    final id = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-03',
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 30,
            unitPriceMinor: 7000),
      ],
    ));
    await db.postInvoice(id);
    final t = (await db.purchaseHistoryTotalsByItem())[itemId]!;
    // الوسطي: (10×6,000 + 30×7,000) / 40 = 270,000/40 = 6,750.
    expect(t.spendBaseMinor, 270000);
    expect(t.qtyBase, 40);
    // آخر شراء: سطر الفاتورة الأحدث معرفاً (7,000) لا الأحدث تاريخاً
    // (6,000) — قيمة السطر وكميته خامّان (التقريب بيد المجال).
    expect(t.lastLineTotalBaseMinor, 210000);
    expect(t.lastLineQtyBase, 30);
    expect(t.highestLineUnitCostBase, 7000.0);
    expect(t.lowestLineUnitCostBase, 6000.0);
    // وبمحرك المجال: الوسطي 6,750 وآخر شراء 210,000/30 = 7,000.
    final bases = purchaseCostBasesMinor(
      purchaseSpendMinor: t.spendBaseMinor,
      purchaseQtyBase: t.qtyBase,
      lastPurchaseLineTotalMinor: t.lastLineTotalBaseMinor,
      lastPurchaseLineQtyBase: t.lastLineQtyBase,
      highestPurchaseLineUnitCost: t.highestLineUnitCostBase,
      lowestPurchaseLineUnitCost: t.lowestLineUnitCostBase,
      cardPurchasePriceMinor: 8000,
    );
    expect(bases.averageUnitCostMinor, 6750);
    expect(bases.lastPurchaseUnitCostMinor, 7000);
    expect(bases.highestPurchaseUnitCostMinor, 7000);
    expect(bases.lowestPurchaseUnitCostMinor, 6000);
  });
}
