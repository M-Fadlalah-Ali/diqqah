// اختبارات س324 التخزينية (الشطر الثاني من موجة «الذمم» — تصحيحات
// المراجعة المستقلة الموحدة v2.00 — عرف بوابات المستشار):
//   - ن-36 (أ): الرصيد الدفتري للتسوية البنكية لقطة **بتاريخ الكشف** لا
//     رصيد اليوم — فكشف الشهر الماضي يقارن برصيد نهايته.
//   - ن-36 (ب): صندوق بنكي بعملة أجنبية بلا سعر مسجل يُرفض صريحاً —
//     الرصيد الأساسي لا يُسمّى بعملة الصندوق — وبسعر مسجل يُقارن
//     بمقياس عملته.
//   - ن-36 (ج): البنود المعلقة (إيداع في الطريق/شيك لم يُصرف) تُخزّن
//     مع مسودتها — وما طابقته البنود يُرحَّل مستنداً بلا قيد على 57.
//   - ن-37: مراكز العملات مفكّكة — المستحق لك (بيع ومردوده يخصمه)
//     والمستحق عليك (شراء ومردوده يخصمه) كلٌّ بوجهيه.
//   - ن-39: حد الائتمان بالمقياس الأساسي الواحد — من الاستيراد
//     بالدولار يتحوّل بآخر سعر (بوابة: 5000 دولار بسعر 15,000 =
//     7,500,000,000 لا 500,000).
//   - ن-41: الكود الواحد بصفَّي عميل ومورد — طرف واحد «both» برصيدين
//     على 112/211 ومقابله 332 (بوابة: كان يُرفض «تكراراً داخلياً»).
//   - ن-49: رصيد افتتاحي واقعي بأسعار كسرية يُقبل بالتقريب الموحد مع
//     الفواتير (بوابة: 100.37 دولاراً بسعر 13,456.78 كانت تُرفض).
//   - اختبار «التقارير تطابق الدفتر» الدوري — يغلق عائلة ن-01/ن-02/
//     ن-06/ن-47 دفعة واحدة: الميزان والميزانية والدخل والأعمار والذمم
//     ومراكز العملات كلها من المرحّل نفسه فتطابقه.
import 'dart:convert';

import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  late DiqqahDatabase db;
  late String yearName;
  late int warehouseId;
  late int itemId;
  late int unitId;
  late int customerId;
  late int supplierId;
  late int usdId;
  late int bankBoxId;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    yearName = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String;
    warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    usdId = (await db.customSelect(
      "SELECT id FROM currencies WHERE code = 'USD'",
    ).getSingle()).data['id'] as int;

    // صنف بعملة أساسية ووحدته (F-042: البيع يتطلب مخزوناً).
    unitId = await db.insertUnit(name: 'قطعة');
    itemId = await db.insertItem(
      sku: 'IT-100',
      name: 'صنف التسوية',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 1000,
      salePriceMinor: 2000,
      priceCurrencyId: 1,
    );
    customerId = await db.insertParty(
        number: '0001', name: 'عميل س324', kind: 'customer',
        defaultCurrencyId: 1);
    supplierId = await db.insertParty(
        number: '0002', name: 'مورد س324', kind: 'supplier',
        defaultCurrencyId: 1);
    bankBoxId = await db.createCashBox(
        name: 'البنكي', currencyId: 1, kind: 'bank', bankName: 'بنك دِقَّة');
    await db.exchangeRateRecord(
        // س484: أول السنة لا يقع مستقبلاً بأي شهر (درس رأس السنة).
        currencyId: usdId, date: '$yearName-01-01', rateToBase: 15000000000);
  });

  tearDown(() => db.close());

  /// سند قبض مرحّل على الصندوق البنكي بتاريخه.
  Future<void> postBankReceipt(int amount, String date) async {
    final id = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: date,
      partyId: customerId,
      cashBoxId: bankBoxId,
      amountDocMinor: amount,
    ));
    await db.postVoucher(id);
  }

  group('ن-36 (أ): الرصيد الدفتري بتاريخ الكشف لا رصيد اليوم', () {
    test('كشف الشهر الماضي يقارن برصيد نهايته — لا بحركات اليوم', () async {
      await postBankReceipt(100000, '$yearName-10-05');
      await postBankReceipt(50000, '$yearName-11-20');

      // الرصيد الآني الكامل 150,000 — لكن كشف أكتوبر يرى 100,000.
      final today = await db.bankBoxBookBalanceDocMinor(bankBoxId);
      expect(today, 150000);
      final endOfOctober = await db.bankBoxBookBalanceDocMinor(bankBoxId,
          asOfText: '$yearName-10-31');
      expect(endOfOctober, 100000,
          reason: 'لقطة نهاية أكتوبر لا تتأثر بسند نوفمبر');
      final endOfSeptember = await db.bankBoxBookBalanceDocMinor(bankBoxId,
          asOfText: '$yearName-09-30');
      expect(endOfSeptember, 0);
    });
  });

  group('ن-36 (ب): صندوق العملة الأجنبية بمقياس عملته', () {
    test('بلا سعر مسجل — رفض صريح يسمّي العلّة لا مقياس أساسياً', () async {
      // صندوق بنكي باليورو (عملة أجنبية بلا سعر مسجل).
      final eurId = await db.currenciesAdd(
          code: 'EUR', name: 'يورو', minorUnits: 2);
      final eurBox = await db.createCashBox(
          name: 'بنكي يورو', currencyId: eurId, kind: 'bank');

      expect(
        () => db.createBankReconciliationDraft(BankReconciliationDraft(
              dateText: '$yearName-11-30',
              cashBoxId: eurBox,
              currencyId: eurId,
              statementBalanceDocMinor: 100,
              bookBalanceDocMinor: 100,
              reason: 'بلا سعر',
            )),
        throwsA(isA<BankReconciliationValidationException>().having(
            (e) => e.errors,
            'errors',
            contains(isA<BankReconForeignRateMissing>()))),
        reason: 'الرصيد الأساسي لا يُسمّى بعملة الصندوق');
    });

    test('بسعر مسجل — التسوية بعملة الصندوق ومقياسها', () async {
      final usdBox = await db.createCashBox(
          name: 'بنكي دولار', currencyId: usdId, kind: 'bank');
      // إيداع 200 دولار (سند قبض على صندوق الدولار).
      final v = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '$yearName-11-10',
        partyId: customerId,
        cashBoxId: usdBox,
        currencyId: usdId,
        fxRate: 15000000000,
        amountDocMinor: 20000,
      ));
      await db.postVoucher(v);

      // الكشف 190 دولاراً والدفتري 200 — عجز 10 دولاراً بمقياس عملته
      // لا بالرصيد الأساسي المسمّى به.
      final reconId = await db.createBankReconciliationDraft(
          BankReconciliationDraft(
        dateText: '$yearName-11-30',
        cashBoxId: usdBox,
        currencyId: usdId,
        fxRate: 15000000000,
        statementBalanceDocMinor: 19000,
        bookBalanceDocMinor: 20000,
        reason: 'عمولة بنكية',
      ));
      expect(reconId, greaterThan(0));
      final book = await db.bankBoxBookBalanceDocMinor(usdBox,
          fxRate: 15000000000, asOfText: '$yearName-11-30');
      expect(book, 20000, reason: '200.00 دولار بمقياس عملته لا الأساس');
      final rows = await db.bankReconciliationsOf(cashBoxId: usdBox);
      expect(rows.single.amountDocMinor, 1000,
          reason: 'العجز 10.00 دولار بمقياس الكشف لا بالأساس');
    });
  });

  group('ن-36 (ج): البنود المعلقة تخزّن وتفسّر الفرق', () {
    test('ما فسّرته البنود يُرحَّل مستنداً بلا قيد على 57 حصراً', () async {
      await postBankReceipt(100000, '$yearName-11-05');
      // دفتري 100,000 — الكشف 75,000: إيداع 25,000 في الطريق يفسّره كله.
      final reconId = await db.createBankReconciliationDraft(
          BankReconciliationDraft(
        dateText: '$yearName-11-30',
        cashBoxId: bankBoxId,
        currencyId: 1,
        statementBalanceDocMinor: 75000,
        bookBalanceDocMinor: 100000,
        pendingItems: const [
          BankReconPendingItem(
            kind: BankReconPendingKind.depositInTransit,
            label: 'إيداع 25-11 في الطريق',
            amountDocMinor: 25000,
          ),
        ],
        reason: 'إيداع في الطريق',
      ));

      // البنود مخزّنة بمسودتها.
      final pending = await db.customSelect(
        'SELECT kind, label, amount_doc_minor FROM '
        'bank_recon_pending_items WHERE bank_recon_id = ? '
        'AND is_deleted = 0 ORDER BY id',
        variables: [Variable.withInt(reconId)],
      ).get();
      expect(pending, hasLength(1));
      expect(pending.single.data['kind'], 'deposit_in_transit');
      expect(pending.single.data['amount_doc_minor'], 25000);

      await db.postBankReconciliation(reconId);

      // لا قيد على 57 ولا حركة صندوق — اثبات مطابقة فحسب.
      final acc57 = (await db.customSelect(
        "SELECT id FROM accounts WHERE code = '57'",
      ).getSingle()).data['id'] as int;
      final move57 = await db.customSelect(
        "SELECT COUNT(*) AS c FROM move_lines ml "
        "JOIN moves m ON m.id = ml.move_id "
        "WHERE m.state = 'posted' AND ml.account_id = ?",
        variables: [Variable.withInt(acc57)],
      ).getSingle();
      expect(move57.data['c'], 0, reason: 'ما طابقته البنود لا يُقيد على 57');
      final cashMoves = await db.customSelect(
        "SELECT COUNT(*) AS c FROM cash_movements "
        "WHERE ref_doc_type = 'bank_reconciliation'",
      ).getSingle();
      expect(cashMoves.data['c'], 0, reason: 'لا حركة صندوق بلا مقابل');

      // والقائمة تعرض عدّ بنوده المعلقة.
      final rows = await db.bankReconciliationsOf(cashBoxId: bankBoxId);
      expect(rows.single.pendingItemsCount, 1);
      expect(rows.single.state, 'posted');
    });

    test('الفرق المتبقي بعد البنود يُقيد على 57 بنمط التسوية', () async {
      await postBankReceipt(100000, '$yearName-11-05');
      // الكشف 70,000 + إيداع معلق 20,000 = معدّل 90,000 — عجز 10,000
      // هو المتبقي الذي يُقيد وحده.
      final reconId = await db.createBankReconciliationDraft(
          BankReconciliationDraft(
        dateText: '$yearName-11-30',
        cashBoxId: bankBoxId,
        currencyId: 1,
        statementBalanceDocMinor: 70000,
        bookBalanceDocMinor: 100000,
        pendingItems: const [
          BankReconPendingItem(
            kind: BankReconPendingKind.depositInTransit,
            label: 'إيداع في الطريق',
            amountDocMinor: 20000,
          ),
        ],
        reason: 'عجز متبقٍ بعد البنود',
      ));
      await db.postBankReconciliation(reconId);

      final acc57 = (await db.customSelect(
        "SELECT id FROM accounts WHERE code = '57'",
      ).getSingle()).data['id'] as int;
      final debit57 = await db.customSelect(
        "SELECT COALESCE(SUM(debit_minor), 0) AS d FROM move_lines ml "
        "JOIN moves m ON m.id = ml.move_id "
        "WHERE m.state = 'posted' AND ml.account_id = ?",
        variables: [Variable.withInt(acc57)],
      ).getSingle();
      expect(debit57.data['d'], 10000,
          reason: 'العجز المتبقي 10,000 وحده مدين على 57');
    });
  });

  group('ن-37: مراكز العملات مفكّكة باتجاه الذمة', () {
    test('مستحق لك = بيع − مردوده، ومستحق عليك = شراء، كلٌّ بوجهيه',
        () async {
      // تمهيد المخزون بشراء بالأساسية (F-042).
      final purchase = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '$yearName-01-10',
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 10,
              unitPriceMinor: 1000),
        ],
      ));
      await db.postInvoice(purchase);

      const usdFx = 15000 * fxRateScale;
      // بيع دولاري مفتوح: 1 × 10,000 سنت (100.00 دولار).
      final sale = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$yearName-02-01',
        partyId: customerId,
        warehouseId: warehouseId,
        currencyId: usdId,
        fxRate: usdFx,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 1,
              unitPriceMinor: 10000),
        ],
      ));
      await db.postInvoice(sale);
      // مردود بيع دولاري مفتوح: 1 × 3,000 سنت (30.00 دولار).
      final saleReturn = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.saleReturn,
        dateText: '$yearName-02-05',
        partyId: customerId,
        warehouseId: warehouseId,
        currencyId: usdId,
        fxRate: usdFx,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 1,
              unitPriceMinor: 3000),
        ],
      ));
      await db.postInvoice(saleReturn);
      // شراء دولاري مفتوح: 2 × 2,500 سنت (50.00 دولار).
      final usdPurchase = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '$yearName-02-10',
        partyId: supplierId,
        warehouseId: warehouseId,
        currencyId: usdId,
        fxRate: usdFx,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 2,
              unitPriceMinor: 2500),
        ],
      ));
      await db.postInvoice(usdPurchase);

      final positions = await db.currencyPositions();
      final usd =
          positions.firstWhere((p) => p.code == 'USD');
      // المستحق لك: 100.00 − 30.00 = 70.00 دولاراً (7,000 سنتاً).
      expect(usd.openReceivableDocMinor, 7000);
      // أساسه بلقطتي الفاتورتين: 150,000,000 − 45,000,000.
      expect(usd.openReceivableBaseMinor, 105000000);
      // المستحق عليك: 50.00 دولاراً (5,000 سنتاً).
      expect(usd.openPayableDocMinor, 5000);
      expect(usd.openPayableBaseMinor, 75000000);
      expect(usd.openInvoicesCount, 3, reason: 'الثلاثة المفتوحة معاً');

      // والحساب النقي يحمل الثلاثة كما دخلت — لا رقماً مجموعاً.
      final rows = currencyPositionsCompute(positions);
      final usdRow = rows.firstWhere((r) => r.code == 'USD');
      expect(usdRow.openReceivableDocMinor, 7000);
      expect(usdRow.openPayableDocMinor, 5000);
    });
  });

  group('ن-39: حد الائتمان بالمقياس الواحد من الاستيراد', () {
    test('5000 دولار بسعر 15,000 = 7,500,000,000 أساساً لا 500,000', () async {
      const csv = 'dq-import:parties,1\n'
          'الكود,الاسم,النوع,العملة,حد الائتمان\n'
          'C901,عميل تجريبي دولار,عميل,USD,5000\n';
      final parse = parsePartiesFile(utf8.encode(csv));
      final plan = await db.planPartiesImportFromDb(
          parse, policy: ImportExistingPolicy.addNew);
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.creates, hasLength(1));
      // البوابة الرقمية: كان الاستيراد يخزن 500,000 (سنتات دولار باسم
      // أساس) — والواجهة تخزن 5000 — والصواب أساس واحد بآخر سعر.
      expect(plan.creates.single.creditLimitBaseMinor, 7500000000);

      final result = await db.executePartiesImport(plan,
          eventBackupName: 'نسخة ن-39');
      expect(result.created, 1);
      final stored = await db.customSelect(
        'SELECT credit_limit_base_minor AS cap FROM parties '
        "WHERE number = 'C901'",
      ).getSingle();
      expect(stored.data['cap'], 7500000000);
    });
  });

  group('ن-41: طرف واحد بوجهين عميل ومورد', () {
    test('الصفان بالكود نفسه — طرف both واحد وقيد متوازن بمقابله 332',
        () async {
      const csv = 'dq-import:party_balances,1\n'
          'الكود,الاسم,النوع,الرصيد,العملة,سعر الصرف\n'
          'C910,طرف تجريبي,عميل,100,USD,15000\n'
          'C910,طرف تجريبي,مورد,50,USD,15000\n';
      final parse = parsePartyBalancesFile(utf8.encode(csv));
      final plan = await db.planPartyBalancesImportFromDb(
        parse,
        openingDateText: '$yearName-01-01',
      );
      // البوابة: كان يُرفض «الكود مكرر داخل الملف — خطأ فادح».
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.partyCreates, hasLength(1));
      expect(plan.partyCreates.single.kindStorage, 'both');

      final result = await db.executePartyBalancesImport(plan,
          eventBackupName: 'نسخة ن-41');
      expect(result.partiesCreated, 1, reason: 'طرف واحد لا اثنان');
      expect(result.moveNumber, isNotNull);

      final party = await db.customSelect(
        "SELECT id, kind FROM parties WHERE number = 'C910'",
      ).getSingle();
      expect(party.data['kind'], 'both');

      // أسطراه: 112 مدين 150,000,000 و211 دائن 75,000,000 بطرفه
      // وعملته ولقطة سعره — ومقابله 332 دائن 75,000,000.
      final lines = await db.customSelect(
        "SELECT a.code AS code, ml.debit_minor AS d, ml.credit_minor AS c, "
        'ml.party_id AS party FROM move_lines ml '
        'JOIN moves m ON m.id = ml.move_id '
        'JOIN accounts a ON a.id = ml.account_id '
        "WHERE m.state = 'posted' AND a.code IN ('112', '211', '332') "
        'ORDER BY a.code',
      ).get();
      expect(lines, hasLength(3));
      expect(lines[0].data['code'], '112');
      expect(lines[0].data['d'], 150000000);
      expect(lines[0].data['party'], party.data['id']);
      expect(lines[1].data['code'], '211');
      expect(lines[1].data['c'], 75000000);
      expect(lines[2].data['code'], '332');
      expect(lines[2].data['c'], 75000000);
    });
  });

  group('ن-49: رصيد افتتاحي واقعي بأسعار كسرية', () {
    test('100.37 دولاراً بسعر 13,456.78 تُقبل وتقرب كالفاتورة', () async {
      const csv = 'dq-import:party_balances,1\n'
          'الكود,الاسم,النوع,الرصيد,العملة,سعر الصرف\n'
          'C920,عميل السعر الكسري,عميل,100.37,USD,13456.78\n';
      final parse = parsePartyBalancesFile(utf8.encode(csv));
      final plan = await db.planPartyBalancesImportFromDb(
        parse,
        openingDateText: '$yearName-01-01',
      );
      // البوابة: كانت تُرفض «تحويل الرصيد غير تام — بلا باقٍ قسمة»
      // بينما الفاتورة تقبل السعر ذاته.
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.lines, hasLength(1));
      // 10037 × 13456.78 = 135,065,700.86 — النصف بعيداً عن الصفر 701.
      expect(plan.lines.single.baseMinor, 135065701);
      expect(plan.lines.single.docMinor, 10037);
      expect(plan.lines.single.fxRate, 13456780000);

      final result = await db.executePartyBalancesImport(plan,
          eventBackupName: 'نسخة ن-49');
      expect(result.partiesCreated, 1);
    });
  });

  group('اختبار «التقارير تطابق الدفتر» الدوري (عائلة ن-01/02/06/47)', () {
    test('الميزان والميزانية والدخل والأعمار والذمم من مصدر واحد', () async {
      // المشهد: شراء نقدي بالأساسية + بيع دولاري آجل + سداد جزئي
      // + مردود + سند معلق لا — لا سندات معلقة هنا فالمطابقة بالمرحّل.
      final purchase = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '$yearName-03-01',
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 10,
              unitPriceMinor: 1000),
        ],
      ));
      await db.postInvoice(purchase);

      const usdFx = 15000 * fxRateScale;
      final sale = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$yearName-04-01',
        partyId: customerId,
        warehouseId: warehouseId,
        currencyId: usdId,
        fxRate: usdFx,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 4,
              unitPriceMinor: 10000),
        ],
      ));
      await db.postInvoice(sale);

      // سداد جزئي 100.00 دولار من صندوق بنكي بعملته (D-086: سند كل
      // صندوق بعملته).
      final usdBankBox = await db.createCashBox(
          name: 'البنكي دولار', currencyId: usdId, kind: 'bank');
      final receipt = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '$yearName-05-01',
        partyId: customerId,
        cashBoxId: usdBankBox,
        currencyId: usdId,
        fxRate: usdFx,
        amountDocMinor: 10000,
        allocations: [
          VoucherAllocationDraft(invoiceId: sale, appliedDocMinor: 10000),
        ],
      ));
      await db.postVoucher(receipt);

      // ── 1) الميزان متوازن ويساوي أرجل المرحّل حساباً حساباً.
      final trial = await db.trialBalanceReport();
      expect(trial.isBalanced, isTrue);
      final rawByAccount = {
        for (final r in await db.customSelect(
          'SELECT l.account_id AS id, SUM(l.debit_minor) AS d, '
          'SUM(l.credit_minor) AS c FROM move_lines l '
          'JOIN moves m ON m.id = l.move_id '
          "WHERE m.state = 'posted' GROUP BY l.account_id",
        ).get())
          r.data['id'] as int: (r.data['d'] as int, r.data['c'] as int),
      };
      for (final row in trial.rows) {
        final raw = rawByAccount[row.account!.id];
        expect(raw, isNotNull,
            reason: 'حساب الميزان ${row.account!.code} من المرحّل حصراً');
        expect(row.debitSumMinor, raw!.$1,
            reason: 'مدين ${row.account!.code} يطابق الدفتر');
        expect(row.creditSumMinor, raw.$2,
            reason: 'دائن ${row.account!.code} يطابق الدفتر');
      }
      expect(
          trial.totalDebitMinor,
          rawByAccount.values
              .fold(0, (a, v) => a + v.$1),
          reason: 'إجمالي المدين = مجموع أرجل المرحّل');

      // ── 2) الذمم بالتقارير = الدفتر لكل طرف (112/211 بالطرف).
      final receivablesPayables =
          await db.receivablesPayablesReport();
      for (final row in receivablesPayables) {
        final raw = await db.customSelect(
          'SELECT COALESCE(SUM(ml.debit_minor - ml.credit_minor), 0) '
          'AS net FROM move_lines ml '
          'JOIN moves m ON m.id = ml.move_id '
          'JOIN accounts a ON a.id = ml.account_id '
          "WHERE m.state = 'posted' AND ml.party_id = ? "
          "AND a.code IN ('112', '211')",
          variables: [Variable.withInt(row.partyId)],
        ).getSingle();
        // اتجاه التقرير يوقّع الرقم: المدين موجب والدائن بالاتجاه الآخر
        // (Direction مع المقدار — والدفتر بإشارته الخام).
        final net = raw.data['net'] as int;
        final signed = row.direction == PartyBalanceDirection.theyOweUs
            ? net
            : -net;
        expect(signed, row.amountMinor,
            reason: 'ذمة ${row.partyName} بالتقرير تطابق الدفتر');
      }

      // ── 3) أعمار الذمم تطابق رصيد الطرف المفتوح (عائلة ن-02).
      final aging = await db.agingReport(thresholds: const [30, 60]);
      final customerAging = aging.parties
          .firstWhere((p) => p.partyId == customerId);
      final saleRow = trial.rows
          .firstWhere((r) => r.account!.code == '112');
      // صافي 112 عند هذا الطرف: 400 − 100 دولاراً = 300 × 15,000
      // = 450,000,000 أساساً — والأعمار بالمفتوح المتبقي لا الإجمالي.
      expect(customerAging.totalMinor, 450000000,
          reason: 'الأعمار بالمفتوح المتبقي لا الإجمالي');
      expect(
          receivablesPayables
              .firstWhere((r) => r.partyId == customerId)
              .amountMinor,
          customerAging.totalMinor,
          reason: 'الأعمار وكشف الذمم من المصدر ذاته');
      expect(saleRow.balanceMinor, greaterThan(0));

      // ── 4) الميزانية متوازنة ونتيجتها الجارية = صافي الدخل
      //    (عائلة ن-06/ن-47: لا قيم مطلقة ولا افتتاحية مفقودة).
      final balanceSheet = await db.balanceSheetReport(
          asOfText: '$yearName-12-31');
      expect(balanceSheet.isBalanced, isTrue,
          reason: 'المعادلة بشارتها الظاهرة (D-092)');
      final income = await db.incomeStatementReport(
          fromText: '$yearName-01-01', toText: '$yearName-12-31');
      expect(balanceSheet.currentResultMinor,
          income.totalRevenueMinor - income.totalExpenseMinor,
          reason: 'نتيجة الميزانية الجارية = قائمة الدخل');

      // ── 5) مراكز العملات: المستحق لك = المفتوح من الفاتورة نفسها
      //    (ربط ن-37 بالدفتر عبر لقطات الفواتير المخزنة).
      final positions = await db.currencyPositions();
      final usdPos = positions.firstWhere((p) => p.code == 'USD');
      expect(usdPos.openReceivableDocMinor, 30000,
          reason: '400 − 100 دولاراً مسدداً');
      expect(usdPos.openReceivableBaseMinor, 450000000,
          reason: 'بلقطة سعر الفاتورة 15,000');

      // ── 6) تقرير الصناديق يطابق رصيد الدفتر لكل صندوق.
      final boxes = await db.cashBoxesReport();
      for (final box in boxes) {
        final book = await db.cashBoxBalanceOf(box.boxId);
        expect(book, box.balanceBaseMinor,
            reason: 'رصيد صندوق ${box.name} بالتقرير يطابق الدفتر');
      }
    });
  });
}
