import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:drift/drift.dart' show Variable;

/// اختبارات س244 — دفعة محرك D-253/D-256: المردود بلا أصل (نسخُ س-05/
/// س-11/F-056) — مردود البيع بلا أصل يدخل المخزون بالمتوسط المرجح الجاري
/// ومردود الشراء يخرج به، وكل فرق قيمة عن الطرف يقيد على 58 فروق التكلفة
/// (D-256 بكلمة المالك «أوافق») — ولا حارس متبقٍ بلا أصل، ومرشحو المنتقي
/// يحملون أسماء المواد للبحث بالاسم/المادة (D-253).
void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> accId(String code) async {
    final rows = await db.customSelect(
      'SELECT id FROM accounts WHERE code = ?',
      variables: [Variable.withString(code)],
    ).get();
    expect(rows, hasLength(1), reason: 'كود الدليل $code فريد من البذر');
    return rows.first.data['id'] as int;
  }

  Future<int> seededYear() async {
    final rows =
        await db.customSelect('SELECT name FROM fiscal_years').get();
    return int.parse(rows.single.data['name'] as String);
  }

  test('D-256: مردود بيع بلا أصل يدخل بالمتوسط الجاري — ولا فرق 58',
      () async {
    final year = await seededYear();
    final date = '$year-03-15';
    final unitId = await db.insertUnit(name: 'قطعة');
    final oilId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final customerId = await db.insertParty(
        number: '0001',
        name: 'عميل الأمل',
        kind: 'customer',
        defaultCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;

    // أصل التكلفة: شراء 10 × 25,000 → متوسط جارٍ 25,000.
    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: customerId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: 25000),
      ],
    ));
    await db.postInvoice(purchaseId);

    // مردود بيع بلا أصل (D-253): 3 × 30,000 = 90,000 إشعار دائن —
    // يدخل المخزون بالمتوسط الجاري 3 × 25,000 = 75,000.
    final returnId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.saleReturn,
      dateText: date,
      partyId: customerId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 3, unitPriceMinor: 30000),
      ],
    ));
    await db.postInvoice(returnId);

    final inv = (await db.invoiceById(returnId))!;
    expect(inv.state, 'posted', reason: 'المردود بلا أصل جائز (D-253)');

    // المخزون: 10 + 3 دخولاً بقيمة 250,000 + 75,000.
    expect(
        await db.stockBalanceOf(
            itemId: oilId, warehouseId: warehouseId),
        (13, 325000),
        reason: 'الدخول بالمتوسط الجاري 25,000 لا بصفر ولا بلقطة أصل');

    // القيد: 42 مدين 90,000 / 112 دائن 90,000 / 113 مدين 75,000 /
    // 51 دائن 75,000 — ولا سطر 58 أصلاً (الاستعادة = النظير = المتوسط).
    final acc42 = await accId('42');
    final acc112 = await accId('112');
    final acc113 = await accId('113');
    final acc51 = await accId('51');
    final acc58 = await accId('58');
    final lines = await db.customSelect(
      'SELECT account_id, debit_minor, credit_minor FROM move_lines '
      'WHERE move_id = ? ORDER BY id',
      variables: [Variable.withInt(inv.moveId!)],
    ).get();
    final byAccount = <int, List<Map<String, Object?>>>{};
    for (final r in lines) {
      byAccount.putIfAbsent(r.data['account_id'] as int, () => []).add(r.data);
    }
    expect(byAccount[acc42]!.first['debit_minor'], 90000);
    expect(byAccount[acc112]!.first['credit_minor'], 90000);
    expect(byAccount[acc113]!.first['debit_minor'], 75000);
    expect(byAccount[acc51]!.first['credit_minor'], 75000);
    expect(byAccount[acc58], isNull,
        reason: 'لا فرق 58 — الدخول بالنظير الجاري ذاته (D-256)');

    final (debit, credit) = await db.trialBalanceTotalsOf();
    expect(debit, credit, reason: 'الميزان متوازن');
  });

  test('D-256: مردود شراء بلا أصل يخرج بالمتوسط الجاري والفرق على 58',
      () async {
    final year = await seededYear();
    final date = '$year-03-15';
    final unitId = await db.insertUnit(name: 'قطعة');
    final oilId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final supplierId = await db.insertParty(
        number: '0002',
        name: 'مورد الشرق',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;

    // شراءان بسعرين: 10 × 10,000 ثم 10 × 14,000 → متوسط جارٍ 12,000.
    for (final price in [10000, 14000]) {
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: date,
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: price),
        ],
      ));
      await db.postInvoice(id);
    }

    // مردود شراء بلا أصل (D-253): 4 × 15,000 = 60,000 قيمة الطرف —
    // والخروج بالمتوسط الجاري 4 × 12,000 = 48,000 فالفرق 12,000 على 58.
    final returnId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchaseReturn,
      dateText: date,
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 4, unitPriceMinor: 15000),
      ],
    ));
    await db.postInvoice(returnId);

    final inv = (await db.invoiceById(returnId))!;
    expect(inv.state, 'posted', reason: 'المردود بلا أصل جائز (D-253)');

    expect(
        await db.stockBalanceOf(itemId: oilId, warehouseId: warehouseId),
        (16, 192000),
        reason: 'الخروج بالمتوسط الجاري 12,000 (240,000 − 48,000 = 192,000)');

    final acc211 = await accId('211');
    final acc113 = await accId('113');
    final acc58 = await accId('58');
    final lines = await db.customSelect(
      'SELECT account_id, debit_minor, credit_minor FROM move_lines '
      'WHERE move_id = ? ORDER BY id',
      variables: [Variable.withInt(inv.moveId!)],
    ).get();
    final byAccount = <int, List<Map<String, Object?>>>{};
    for (final r in lines) {
      byAccount.putIfAbsent(r.data['account_id'] as int, () => []).add(r.data);
    }
    expect(byAccount[acc211]!.first['debit_minor'], 60000,
        reason: 'ذمة المورد مدينة بقيمة الطرف');
    expect(byAccount[acc113]!.first['credit_minor'], 48000,
        reason: 'المخزون دائن بالمتوسط الجاري');
    expect(byAccount[acc58]!.first['credit_minor'], 12000,
        reason: 'فرق القيمة عن الطرف على 58 فروق التكلفة (D-256)');

    final (debit, credit) = await db.trialBalanceTotalsOf();
    expect(debit, credit, reason: 'الميزان متوازن');
  });

  test('D-253: لا حارس متبقٍ بلا أصل — كميات تفوق كل أصل جائزة', () async {
    final year = await seededYear();
    final date = '$year-03-15';
    final unitId = await db.insertUnit(name: 'قطعة');
    final oilId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final customerId = await db.insertParty(
        number: '0001',
        name: 'عميل الأمل',
        kind: 'customer',
        defaultCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;

    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: customerId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: 25000),
      ],
    ));
    await db.postInvoice(purchaseId);

    // مردود بيع بلا أصل بكمية 100 — لا أصل فلا متبقٍ يُحرس (D-253).
    final returnId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.saleReturn,
      dateText: date,
      partyId: customerId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 100, unitPriceMinor: 1000),
      ],
    ));
    await db.postInvoice(returnId);

    final inv = (await db.invoiceById(returnId))!;
    expect(inv.state, 'posted',
        reason: 'لا أصل فلا حارس متبقٍ — الكمية حرة (D-253)');
    expect(
        await db.stockBalanceOf(itemId: oilId, warehouseId: warehouseId),
        (110, 2750000),
        reason: 'الدخول 100 × 25,000 بالمتوسط الجاري فوق أصل العشرة');
  });

  test('D-253: مرشحو المنتقي يحملون أسماء المواد للبحث', () async {
    final year = await seededYear();
    final date = '$year-03-15';
    final unitId = await db.insertUnit(name: 'قطعة');
    final oilId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final customerId = await db.insertParty(
        number: '0001',
        name: 'عميل الأمل',
        kind: 'customer',
        defaultCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final supplierId2 = await db.insertParty(
        number: '0003',
        name: 'مورد إضافي',
        kind: 'supplier',
        defaultCurrencyId: 1);

    // شراء يسبق البيع فلا منع سالب — فاتورة البيع أصل المردود.
    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: supplierId2,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: 10000),
      ],
    ));
    await db.postInvoice(purchaseId);

    final saleId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: date,
      partyId: customerId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 6, unitPriceMinor: 15000),
      ],
    ));
    await db.postInvoice(saleId);

    final candidates = await db.invoiceReturnCandidatesOf('sale');
    expect(candidates, hasLength(1));
    expect(candidates.single.itemNames, contains('زيت محلي'),
        reason: 'اسم المادة بالمرشح — البحث بالاسم/المادة (D-253)');
    expect(candidates.single.partyName, 'عميل الأمل');
  });
}
