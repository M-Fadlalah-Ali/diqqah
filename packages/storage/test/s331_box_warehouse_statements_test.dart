import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

/// اختبارات س331 — كشفا الصندوق والمستودع (بكلمة المالك «إن كان بإمكانك
/// تنفيذ كشف الصندوق والمستودع وم7 قبل المزامنة دون تعارضات مع بناء
/// النسخة 0.314 فافعل» — وبقراره الموثق بس330 «يمكن إفراد كشف الصندوق
/// والمستودع بدفعة لاحقة» ومعهما لوحتا الشل):
///
/// **كشف الصندوق**: حركاته من سجل cash_movements بترتيب الزمن بتاريخ
/// مستندها المرحّل — والرصيد الجاري بعد كل حركة (س7: الرصيد التراكمي
/// يُعرض بجانب كل سطر في كشف الصندوق) — وخاتمته رصيد الصندوق بمعادلة
/// الصندوق ذاتها (الافتتاحي + الداخل − الخارج) حرفاً لا حساباً موازياً.
///
/// **كشف المستودع**: حركاته من سجل stock_moves بترتيب مستندها — كل سطر
/// صنفاً وكمية وقيمة مخزنة وقت الترحيل — والقيمة الجارية بعد كل حركة —
/// وخاتمته قيمة مخزون المستودع من stock_balances بعينها (ثابت المطابقة
/// D-067: رصيد 113 = قيمة المخزون).
///
/// كُتبت قبل التنفيذ فحالت دون الترجمة دونها (القارئتان لم تكونا
/// موجودتين) — نمط بوابات المستشار القائم.

/// أرضية السيناريو — بنمط voucher_flow_test: بذر v1 يزرع السنة والمستودع
/// والصندوق الافتراضيين، وصنف بأسعار معلومة، وعميل ومورد.
Future<int> _accountIdByCode(DiqqahDatabase db, String code) async {
  final rows = await db.customSelect(
    'SELECT id FROM accounts WHERE code = ?',
    variables: [Variable.withString(code)],
  ).get();
  expect(rows, hasLength(1), reason: 'كود الدليل $code فريد من البذر');
  return rows.first.data['id'] as int;
}

Future<int> _seededYear(DiqqahDatabase db) async {
  final rows = await db.customSelect('SELECT name FROM fiscal_years').get();
  expect(rows, hasLength(1));
  return int.parse(rows.first.data['name'] as String);
}

void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  test('س331-أ: كشف الصندوق — الحركات بترتيب الزمن برصيد جارٍ وخاتمته رصيد الصندوق بعينه', () async {
    final year = await _seededYear(db);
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
        number: '0001', name: 'عميل الأمل', kind: 'customer', defaultCurrencyId: 1);
    final supplierId = await db.insertParty(
        number: '0002', name: 'مورد الشرق', kind: 'supplier', defaultCurrencyId: 1);
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;

    // (1) ضخ رأس مال 500,000 — سند قبض مباشر داخل.
    final capitalId = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: date,
      directAccountId: await _accountIdByCode(db, '311'),
      cashBoxId: boxId,
      amountDocMinor: 500000,
    ));
    await db.postVoucher(capitalId);

    // (2) سند قبض من العميل 50,000 داخل.
    final receiptId = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: date,
      partyId: customerId,
      cashBoxId: boxId,
      amountDocMinor: 50000,
    ));
    await db.postVoucher(receiptId);

    // (3) سند دفع للمورد 30,000 خارج.
    final paymentId = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.payment,
      dateText: date,
      partyId: supplierId,
      cashBoxId: boxId,
      amountDocMinor: 30000,
    ));
    await db.postVoucher(paymentId);

    // (4) تحويل 100,000 إلى صندوق فرعي — خارج من هذا الصندوق.
    final branchBoxId = await db.createCashBox(name: 'صندوق الفرع', currencyId: 1);
    final transferId = await db.createCashTransferDraft(CashTransferDraft(
      dateText: date,
      fromBoxId: boxId,
      toBoxId: branchBoxId,
      amountDocMinor: 100000,
    ));
    await db.postCashTransfer(transferId);

    // (5) شراء آجل قطعتان بـ25,000 ثم بيع نقدي قطعة بسعر 40,000 —
    // الشراء أولاً فمسودة البيع تفحص الرصيد المتاح لحظة إنشائها
    // (حاجز منع السالب F-042 يحرس المسودة كالترحيل).
    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 2, unitPriceMinor: 25000),
      ],
    ));
    await db.postInvoice(purchaseId);
    final saleId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: date,
      partyId: customerId,
      warehouseId: warehouseId,
      cashBoxId: boxId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 1, unitPriceMinor: 40000),
      ],
    ));
    await db.postInvoice(saleId);

    final report = await db.boxStatementReport(boxId);
    expect(report.boxId, boxId);
    expect(report.boxName, isNotEmpty);
    expect(report.openingBalanceBaseMinor, 0,
        reason: 'الصندوق المزروع يولد برصيد افتتاحي صفر');
    expect(report.entries, hasLength(5));

    // ترتيب الزمن — كله بتاريخ واحد فالترتيب بترتيب الورود.
    expect(report.entries.map((e) => e.docType).toList(), [
      'voucher',
      'voucher',
      'voucher',
      'box_transfer',
      'invoice',
    ]);
    // الاتجاهات: قبض داخل وقبض داخل ودفع خارج وتحويل خارج وبيع نقدي داخل.
    expect(report.entries.map((e) => e.isIn).toList(),
        [true, true, false, false, true]);
    // الرصيد الجاري بعد كل حركة (س7).
    expect(report.entries.map((e) => e.runningBalanceMinor).toList(),
        [500000, 550000, 520000, 420000, 460000]);
    // المجاميع.
    expect(report.totalInMinor, 590000);
    expect(report.totalOutMinor, 130000);
    // الخاتمة = رصيد الصندوق بمعادلته حرفاً — لا حساباً موازياً.
    expect(report.closingBalanceMinor, 460000);
    expect(report.closingBalanceMinor,
        await db.cashBoxBalanceOf(boxId),
        reason: 'خاتمة الكشف رصيد الصندوق بعينه');
    // أرقام المستندات حاضرة بصفوفها.
    final transferNumber = (await db.customSelect(
      'SELECT number FROM box_transfers WHERE id = ?',
      variables: [Variable.withInt(transferId)],
    ).getSingle()).data['number'] as String;
    expect(report.entries[3].docNumber, transferNumber);
    final saleNumber = (await db.customSelect(
      'SELECT number FROM invoices WHERE id = ?',
      variables: [Variable.withInt(saleId)],
    ).getSingle()).data['number'] as String;
    expect(report.entries[4].docNumber, saleNumber);
    // نوع الفاتورة الفرعي حاضر ليصنع التسمية.
    expect(report.entries[4].docKind, isNotNull);
  });

  test('س331-ب: كشف الصندوق — الصندوق الفارغ بلا حركات وخاتمته افتتاحيه', () async {
    final report = await db.boxStatementReport(
        (await db.customSelect('SELECT id FROM cash_boxes ORDER BY id LIMIT 1')
                .getSingle())
            .data['id'] as int);
    expect(report.entries, isEmpty);
    expect(report.openingBalanceBaseMinor, 0);
    expect(report.closingBalanceMinor, 0);
  });

  test('س331-ج: كشف الصندوق — الصندوق الغائب مرفوض برسالة', () async {
    expect(() => db.boxStatementReport(999999),
        throwsStateError);
  });

  test('س331-د: كشف المستودع — الحركات بترتيبها بقيمة جارية وخاتمته قيمة مخزونه من الأرصدة بعينها', () async {
    final year = await _seededYear(db);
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
        number: '0001', name: 'عميل الأمل', kind: 'customer', defaultCurrencyId: 1);
    final supplierId = await db.insertParty(
        number: '0002', name: 'مورد الشرق', kind: 'supplier', defaultCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final secondWhId = await db.warehouseCreate(name: 'مستودع الفرع');

    // (1) شراء آجل قطعتان بـ25,000 — داخل بالفاتورة.
    final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 2, unitPriceMinor: 25000),
      ],
    ));
    await db.postInvoice(purchaseId);

    // (2) بيع نقدي قطعة — خارج بالفاتورة بتكلفة 25,000.
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final saleId = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: date,
      partyId: customerId,
      warehouseId: warehouseId,
      cashBoxId: boxId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 1, unitPriceMinor: 40000),
      ],
    ));
    await db.postInvoice(saleId);

    // (3) إذن إدخال ثلاث قطع بقيمة 90,000.
    final receiptDocId = await db.stockReceiptPost(StockReceiptDraft(
      dateText: date,
      warehouseId: warehouseId,
      reason: 'مشتريات نقدية',
      counterAccountId: await _accountIdByCode(db, '43'),
      lines: [
        StockDocLineDraft(itemId: oilId, qtyBase: 3, valueBaseMinor: 90000),
      ],
    ));

    // (4) إذن إخراج قطعة واحدة — بالمتوسط الجاري 28,750. (ن-77 بس352:
    //    مقابله مصروف حصراً — كانت البذرة تضع 43 إيراداً فصار مرفوضاً
    //    بقاعدة الجديدة: الخروج تالف أو استهلاك أو هدية كله مدين مصروف.)
    final issueDocId = await db.stockIssuePost(StockIssueDraft(
      dateText: date,
      warehouseId: warehouseId,
      reason: 'استعمال داخلي',
      counterAccountId: await _accountIdByCode(db, '596'),
      lines: [
        StockDocLineDraft(itemId: oilId, qtyBase: 1),
      ],
    ));

    // (5) تحويل قطعة إلى مستودع الفرع — خارج بالمتوسط 28,750.
    final transferDocId = await db.stockTransferPost(StockTransferDraft(
      dateText: date,
      fromWarehouseId: warehouseId,
      toWarehouseId: secondWhId,
      lines: [
        TransferLineDraft(itemId: oilId, qtyBase: 1),
      ],
    ));

    final report = await db.warehouseStatementReport(warehouseId);
    expect(report.warehouseId, warehouseId);
    expect(report.warehouseName, isNotEmpty);
    expect(report.entries, hasLength(5));

    // الترتيب بترتيب الورود (كله بتاريخ واحد).
    expect(report.entries.map((e) => e.docType).toList(), [
      'invoice',
      'invoice',
      'stock_receipt',
      'stock_issue',
      'stock_transfer',
    ]);
    // الاتجاهات: شراء داخل وبيع خارج وإذن إدخال داخل وإذن إخراج خارج
    // والتحويل خارج من هذا المستودع.
    expect(report.entries.map((e) => e.isIn).toList(),
        [true, false, true, false, false]);
    // القيمة الجارية بعد كل حركة.
    expect(report.entries.map((e) => e.runningValueMinor).toList(),
        [50000, 25000, 115000, 86250, 57500]);
    // الكميات المقدارية بأسطرها.
    expect(report.entries.map((e) => e.qtyBase).toList(),
        [2, 1, 3, 1, 1]);
    // أرقام المستندات حاضرة.
    final receiptNumber = (await db.customSelect(
      'SELECT number FROM stock_receipts WHERE id = ?',
      variables: [Variable.withInt(receiptDocId)],
    ).getSingle()).data['number'] as String;
    expect(report.entries[2].docNumber, receiptNumber);
    final issueNumber = (await db.customSelect(
      'SELECT number FROM stock_issues WHERE id = ?',
      variables: [Variable.withInt(issueDocId)],
    ).getSingle()).data['number'] as String;
    expect(report.entries[3].docNumber, issueNumber);
    final transferNumber = (await db.customSelect(
      'SELECT number FROM stock_transfers WHERE id = ?',
      variables: [Variable.withInt(transferDocId)],
    ).getSingle()).data['number'] as String;
    expect(report.entries[4].docNumber, transferNumber);
    // الصنف حاضر بأسطره.
    expect(report.entries.first.itemLabel, contains('زيت محلي'));
    // الخاتمة = قيمة مخزون المستودع من الأرصدة بعينها.
    final balancesValue = (await db.customSelect(
      'SELECT COALESCE(SUM(total_value_minor), 0) AS v '
      'FROM stock_balances WHERE warehouse_id = ?',
      variables: [Variable.withInt(warehouseId)],
    ).getSingle()).data['v'] as int;
    expect(report.closingValueMinor, 57500);
    expect(report.closingValueMinor, balancesValue,
        reason: 'خاتمة الكشف قيمة المخزون من الأرصدة بعينها');
    // المجاميع.
    expect(report.totalInValueMinor, 140000);
    expect(report.totalOutValueMinor, 82500);
    // الصنف ذو الرصيد واحد.
    expect(report.itemsWithStock, 1);
  });

  test('س331-هـ: كشف المستودع — المستودع الفارغ بلا حركات', () async {
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final report = await db.warehouseStatementReport(warehouseId);
    expect(report.entries, isEmpty);
    expect(report.closingValueMinor, 0);
    expect(report.itemsWithStock, 0);
  });

  test('س331-و: كشف المستودع — المستودع الغائب مرفوض برسالة', () async {
    expect(() => db.warehouseStatementReport(999999),
        throwsStateError);
  });
}
