// اختبارات س323 التخزينية (موجة «ثالثاً» — الذمم من تصحيحات المراجعة
// المستقلة الموحدة v2.00 — عرف بوابات المستشار: اختبار فاشل أولاً ثم
// إصلاح):
//   - ن-29: عكس قيد بأسطر طرف على 112 كان يسقط الطرف والعملة فيمر
//     الميزان المجمل وينحرف M3 (112 مقابل مجموع الأطراف) — فحص M3 هو
//     الكاشف الموثق بطريقة كلود.
//   - ن-30: افتتاحية السنة الجديدة كانت تُرحَّل بلا طرف ولا عملة فتبدأ
//     السنة وأرصدة الأطراف الفرعية صفر — البوابة: أسطر الأطراف بعملاتها
//     ولقطاتها، وM3 نظيف بعد الإقفال.
//   - ن-34 (مؤكد تشغيلياً بم0): فرق الجرد كان يُحسب على الرصيد آن
//     الترحيل لا لقطة العدّ — بيع أثناء جلسة مفتوحة يصنع فائضاً وهمياً.
//   - ن-35: المتاح كان يتجاهل محجوز مسودات البيع في كل مسار إلا البيع
//     (التحويل والإخراج والتجميع والحد الأدنى).
//   - ن-50 (مؤكد تشغيلياً بم0): قيمة إدخال صنف رصيده صفر كانت سعر الشراء
//     × الكمية بلا تحويل عملة — صنف مسعّر بالدولار يُقيَّم بالسنتات ليرةً.
//   - ن-48 (س-أ2 بترجيحه المعروض: لا إقفال مباشراً في رأس المال):
//     الإقفال السنوي يقفل المسحوبات 321 إلى الأرباح المحتجزة 331.
//   - ن-33 (س-أ1 بكلمة المالك): فاتورة بعملة ثالثة من الجدول تُقبل
//     وتُرحَّل — والغائبة عن الجدول تُرفض برسالة صريحة.
import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  late DiqqahDatabase db;
  late int yearId;
  late String yearName;
  late int nextYear;
  late int generalJournalId;
  late int cashAccount;
  late int revenueAccount;
  late int arAccount;
  late int drawingsAccount;
  late int retainedAccount;
  late int warehouseId;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    final yearRows = await db
        .customSelect('SELECT id, name FROM fiscal_years')
        .getSingle();
    yearId = yearRows.data['id'] as int;
    yearName = yearRows.data['name'] as String;
    nextYear = int.parse(yearName) + 1;
    generalJournalId = (await db.customSelect(
      "SELECT id FROM journals WHERE code = 'general'",
    ).getSingle()).data['id'] as int;
    warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;

    Future<int> accountByCode(String code) async => (await db.customSelect(
          'SELECT id FROM accounts WHERE code = ?',
          variables: [Variable.withString(code)],
        ).getSingle()).data['id'] as int;

    cashAccount = await accountByCode('1111');
    revenueAccount = await accountByCode('411');
    arAccount = await accountByCode('112');
    drawingsAccount = await accountByCode('321');
    retainedAccount = await accountByCode('331');
  });

  tearDown(() => db.close());

  /// قيد يدوي مرحّل: صندوق مدين / إيراد دائن.
  Future<int> postIncomeMove(int amount, String date) async {
    final draftId = await db.createMoveDraft(
      journalId: generalJournalId,
      dateText: date,
      narration: 'إيراد نقدي $amount',
      lines: [
        MoveLineDraft(accountId: cashAccount, debitMinor: amount),
        MoveLineDraft(accountId: revenueAccount, creditMinor: amount),
      ],
    );
    await db.postMove(draftId);
    return draftId;
  }

  /// إقفال كل فترات السنة تمهيداً للإقفال السنوي.
  Future<void> closeAllPeriods() async {
    final periods = await db.ledgerPeriods();
    for (final period in periods) {
      await db.closePeriod(period.id, draftsConfirmed: true);
    }
  }

  group('ن-29: العكس يحمل الطرف — فحص M3 الكاشف', () {
    test('البوابة — عكس قيد ذمة عميل لا يكسر M3 ولا يفقد الطرف', () async {
      final customerId = await db.insertParty(
          number: '0001', name: 'عميل العكس', kind: 'customer',
          defaultCurrencyId: 1);
      final originalId = await db.createMoveDraft(
        journalId: generalJournalId,
        dateText: '$yearName-05-01',
        narration: 'بيع آجل يدوي',
        lines: [
          MoveLineDraft(
              accountId: arAccount,
              partyId: customerId,
              debitMinor: 60000,
              currencyId: 1,
              amountMinor: 60000),
          MoveLineDraft(
              accountId: revenueAccount,
              creditMinor: 60000,
              currencyId: 1,
              amountMinor: 60000),
        ],
      );
      await db.postMove(originalId);

      final reversalId = await db.createReversalDraft(
        originalId,
        reversalDateText: '$yearName-06-01',
      );
      await db.postMove(reversalId);

      // الأصل (العلّة): سطر العكس بلا طرف على 112 فيصبح الميزان المجمل
      // صفراً ومجموع الأطراف 60,000 — M3 يكشف الانحراف.
      final report = await db.integrityCheckReport();
      expect(report.violations.where((v) => v.checkCode == 'M3'), isEmpty,
          reason: 'ن-29: العكس يحمل الطرف فيبقى 112 مطابقاً مجموع الأطراف');

      // وسطر العكس يحمل الطرف والعملة حرفاً.
      final reversalLine = await db.customSelect(
        "SELECT l.party_id AS party_id, l.currency_id AS currency_id, "
        'l.amount_minor AS amount_minor, l.fx_rate AS fx_rate '
        'FROM move_lines l JOIN moves m ON m.id = l.move_id '
        "WHERE m.ref_doc_type = 'move' AND m.ref_doc_id = ? "
        'AND l.account_id = ?',
        variables: [Variable.withInt(originalId), Variable.withInt(arAccount)],
      ).getSingle();
      expect(reversalLine.data['party_id'], customerId,
          reason: 'طرف الذمة ينتقل إلى العكس');
      expect(reversalLine.data['currency_id'], 1);
      expect(reversalLine.data['amount_minor'], 60000);
    });
  });

  group('ن-30: الافتتاحية تفصّل الأطراف بعملاتهم — وM3 نظيف بعد الإقفال',
      () {
    test('البوابة — ذمة عميل دولارية تعبر الإقفال بطرفها وعملتها', () async {
      final customerId = await db.insertParty(
          number: '0002', name: 'عميل الدولار', kind: 'customer',
          defaultCurrencyId: 2);
      // ذمة دولارية: 600 دولار بسعر 15 = 9,000 أساسي.
      final incomeId = await db.createMoveDraft(
        journalId: generalJournalId,
        dateText: '$yearName-05-01',
        narration: 'بيع آجل دولاري يدوي',
        lines: [
          MoveLineDraft(
              accountId: arAccount,
              partyId: customerId,
              debitMinor: 9000,
              currencyId: 2,
              amountMinor: 600,
              fxRate: 15000000),
          MoveLineDraft(
              accountId: revenueAccount,
              creditMinor: 9000,
              currencyId: 2,
              amountMinor: 600,
              fxRate: 15000000),
        ],
      );
      await db.postMove(incomeId);

      await closeAllPeriods();
      final result = await db.fiscalYearClose(yearId);
      expect(result.openingMoveId, isNotNull);

      // الأصل (العلّة): سطر 112 بالافتتاحية بلا طرف ولا عملة —
      // والسنة الجديدة تبدأ وأرصدة الأطراف كلها صفر.
      final openingArLine = await db.customSelect(
        "SELECT l.party_id AS party_id, l.currency_id AS currency_id, "
        'l.amount_minor AS amount_minor, l.fx_rate AS fx_rate, '
        'l.debit_minor AS d '
        'FROM move_lines l JOIN moves m ON m.id = l.move_id '
        "WHERE m.ref_doc_type = 'fiscal_year_opening' "
        'AND l.account_id = ?',
        variables: [Variable.withInt(arAccount)],
      ).getSingle();
      expect(openingArLine.data['party_id'], customerId,
          reason: 'ن-30: افتتاحية الطرف تحمل طرفه');
      expect(openingArLine.data['currency_id'], 2,
          reason: 'وتحمل عملة ذمته');
      expect(openingArLine.data['amount_minor'], 600);
      expect(openingArLine.data['fx_rate'], 15000000);
      expect(openingArLine.data['d'], 9000);

      // ورصيد الطرف في السنة الجديدة قائم (كشف حسابه يفتح بما عليه).
      final partyRows = await db.customSelect(
        'SELECT COALESCE(SUM(l.debit_minor - l.credit_minor), 0) AS net '
        'FROM move_lines l JOIN moves m ON m.id = l.move_id '
        "WHERE m.state = 'posted' AND l.party_id = ? "
        "AND m.date_text >= '$nextYear-01-01'",
        variables: [Variable.withInt(customerId)],
      ).getSingle();
      expect(partyRows.data['net'], 9000,
          reason: 'كشف الطرف بالسنة الجديدة ينطلق برصيده لا من صفر');

      // وM3 نظيف بعد الإقفال كله.
      final report = await db.integrityCheckReport();
      expect(report.violations.where((v) => v.checkCode == 'M3'), isEmpty,
          reason: 'الافتتاحية المفصلة لا تدع مجمل 112 يشذ عن الأطراف');
    });
  });

  group('ن-34: فرق الجرد على لقطة العدّ لا رصيد الترحيل', () {
    test('البوابة — بيع أثناء جلسة جرد مطابقة لا يصنع فائضاً وهمياً',
        () async {
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'N34-100',
          name: 'صنف الجرد',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 10000,
          salePriceMinor: 15000,
          priceCurrencyId: 1);
      final customerId = await db.insertParty(
          number: '0003', name: 'عميل الجرد', kind: 'customer',
          defaultCurrencyId: 1);
      final receiptId = await db.stockReceiptPost(StockReceiptDraft(
        dateText: '$yearName-03-01',
        warehouseId: warehouseId,
        reason: 'افتتاحي',
        counterAccountId: await _accountCode(db, '43'),
        lines: [
          StockDocLineDraft(itemId: itemId, qtyBase: 10),
        ],
      ));
      expect(receiptId, greaterThan(0));

      // جلسة جرد: عُدّ 10 — مطابقة تماماً للرصيد لحظة العدّ.
      final sessionId = await db.stockCountStart(StockCountStartDraft(
        dateText: '$yearName-04-01',
        warehouseId: warehouseId,
        scope: StockCountScope.all,
      ));
      await db.stockCountSaveCounts(sessionId, {itemId: 10});

      // بيع 3 وحدات أثناء الجلسة المفتوحة (مشروع — لا منع حركة).
      final saleId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$yearName-04-05',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 3, unitPriceMinor: 15000),
        ],
      ));
      await db.postInvoice(saleId);

      // الأصل (العلّة): الترحيل يحسب الفرق على الرصيد الآني (7) فيرى
      // فائضاً وهمياً +3 ويقيده 113/43.
      await db.stockCountPost(sessionId);

      final lineRow = await db.customSelect(
        'SELECT system_qty_base, diff_qty_base, direction, value_base_minor '
        'FROM stock_count_lines WHERE count_id = ?',
        variables: [Variable.withInt(sessionId)],
      ).getSingle();
      expect(lineRow.data['system_qty_base'], 10,
          reason: 'اللقطة لحظة العدّ هي مرجع الفرق');
      expect(lineRow.data['diff_qty_base'], 0,
          reason: 'العدّ مطابق — البيع اللاحق حركة حقيقية لا فائض جرد');
      expect(lineRow.data['direction'], 'none');

      // الرصيد النهائي 7 (10 المعدودة − 3 المبيعة) لا 10 (الفائض الوهمي).
      final balance = await db.stockBalanceOf(
          itemId: itemId, warehouseId: warehouseId);
      expect(balance.$1, 7,
          reason: 'ن-34: الرصيد النهائي = المعدود − المبيع اللاحق');

      // ولا حركة تسوية جرد أصلاً.
      final countMoves = await db.customSelect(
        "SELECT COUNT(*) AS n FROM stock_moves WHERE ref_doc_type = 'stock_count'",
      ).getSingle();
      expect(countMoves.data['n'], 0,
          reason: 'جلسة مطابقة تماماً لا تكتب حركة تسوية');
    });
  });

  group('ن-35: المتاح الموحد يطرح محجوز مسودات البيع في كل مسار', () {
    test('البوابة — التحويل يرفض ابتلاع محجوز مسودة بيع', () async {
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'N35-100',
          name: 'صنف المحجوز',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 10000,
          salePriceMinor: 15000,
          priceCurrencyId: 1);
      final customerId = await db.insertParty(
          number: '0004', name: 'عميل الحجز', kind: 'customer',
          defaultCurrencyId: 1);
      final receiptId = await db.stockReceiptPost(StockReceiptDraft(
        dateText: '$yearName-03-01',
        warehouseId: warehouseId,
        reason: 'افتتاحي',
        counterAccountId: await _accountCode(db, '43'),
        lines: [
          StockDocLineDraft(itemId: itemId, qtyBase: 14),
        ],
      ));
      expect(receiptId, greaterThan(0));

      // تشغيل حجز مسودات البيع (س102) ثم مسودة بيع بـ4 وحدات.
      await db.customStatement(
        "INSERT OR REPLACE INTO app_meta (key, value) "
        "VALUES ('invoices.held_reserve_qty', '1')",
      );
      await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$yearName-03-05',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 4, unitPriceMinor: 15000),
        ],
      ));

      // مستودع ثانٍ للتحويل إليه.
      final toWarehouse = await db.warehouseCreate(name: 'مستودع التحويل');

      // الأصل (العلّة): التحويل يفحص الرصيد الخام (14) فيمر 12 وحدة
      // والمتاح بعد الحجز 10 — فالصحيح رفض 12 وقبول 10.
      await expectLater(
        db.stockTransferPost(StockTransferDraft(
          dateText: '$yearName-03-10',
          fromWarehouseId: warehouseId,
          toWarehouseId: toWarehouse,
          lines: [TransferLineDraft(itemId: itemId, qtyBase: 12)],
        )),
        throwsA(isA<StockTransferValidationException>()),
        reason: 'ن-35: تحويل 12 مع متاح 10 بعد الحجز يُرفض',
      );

      // والمتاح بالضبط (10) يمر كما كان.
      final transferId = await db.stockTransferPost(StockTransferDraft(
        dateText: '$yearName-03-11',
        fromWarehouseId: warehouseId,
        toWarehouseId: toWarehouse,
        lines: [TransferLineDraft(itemId: itemId, qtyBase: 10)],
      ));
      expect(transferId, greaterThan(0),
          reason: 'تحويل المتاح بعد الحجز يبقى مشروعاً');
    });

    test('البوابة — تنبيه الحد الأدنى يطرح المحجوز لا الرصيد الخام', () async {
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'N35-101',
          name: 'صنف الحد الأدنى',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 10000,
          salePriceMinor: 15000,
          priceCurrencyId: 1);
      final customerId = await db.insertParty(
          number: '0005', name: 'عميل الحد الأدنى', kind: 'customer',
          defaultCurrencyId: 1);
      await db.customStatement(
        'UPDATE items SET min_qty = 12 WHERE id = ?',
        [itemId],
      );
      final receiptId = await db.stockReceiptPost(StockReceiptDraft(
        dateText: '$yearName-03-01',
        warehouseId: warehouseId,
        reason: 'افتتاحي',
        counterAccountId: await _accountCode(db, '43'),
        lines: [
          StockDocLineDraft(itemId: itemId, qtyBase: 14),
        ],
      ));
      expect(receiptId, greaterThan(0));
      await db.customStatement(
        "INSERT OR REPLACE INTO app_meta (key, value) "
        "VALUES ('invoices.held_reserve_qty', '1')",
      );
      await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$yearName-03-05',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 4, unitPriceMinor: 15000),
        ],
      ));

      // الأصل (العلّة): التنبيه يجمع الأرصدة الخام (14 ≥ 12) فلا ينبه —
      // والمتاح بعد الحجز 10 تحت الحد.
      final rows = await db.itemsBelowMinimum();
      final row = rows.where((r) => r.itemId == itemId).toList();
      expect(row, hasLength(1),
          reason: 'ن-35: المتاح بعد الحجز (10) تحت الحد (12) يستوجب '
              'التنبيه');
      expect(row.single.availableQty, 10);
    });
  });

  group('ن-50: قيمة الإدخال بعملة سعر الصنف لا بعملتها الخام', () {
    Future<int> seedUsdPricedItem(String sku) async {
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: sku,
          name: 'صنف دولاري $sku',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 1050,
          salePriceMinor: 1200,
          priceCurrencyId: 2);
      // آخر سعر معروف للدولار: 15 ليرة للدولار الواحد (مكبَّر 10⁶).
      await db.customStatement(
        "INSERT OR REPLACE INTO exchange_rate "
        "(currency_id, date, rate_to_base, uuid) "
        "VALUES (2, '$yearName-01-01', 15000000, 'test-rate-usd')",
      );
      return itemId;
    }

    test('البوابة — إدخال 10 وحدات لصنف دولار رصيده صفر: القيمة بالتحويل '
        'لا بالسنتات ليرةً', () async {
      final itemId = await seedUsdPricedItem('N50-100');
      // الأصل (العلّة): القيمة = 1050 × 10 = 10,500 (سنتات الدولار
      // مكتوبة ليرةً) — والصحيح 10.50 دولار × 15 × 10 = 157,500.
      final receiptId = await db.stockReceiptPost(StockReceiptDraft(
        dateText: '$yearName-03-01',
        warehouseId: warehouseId,
        reason: 'افتتاحي دولاري',
        counterAccountId: await _accountCode(db, '43'),
        lines: [
          StockDocLineDraft(itemId: itemId, qtyBase: 10),
        ],
      ));
      expect(receiptId, greaterThan(0));

      final lineRow = await db.customSelect(
        'SELECT value_base_minor, unit_cost_base_minor '
        'FROM stock_receipt_lines WHERE doc_id = ?',
        variables: [Variable.withInt(receiptId)],
      ).getSingle();
      expect(lineRow.data['value_base_minor'], 157500,
          reason: 'ن-50: 10 × 10.50 دولار × 15 = 157,500 ليرة لا 10,500');
      expect(lineRow.data['unit_cost_base_minor'], 15750);

      // والقيد المجمع بالقيمة المحوَّلة.
      final journalRow = await db.customSelect(
        "SELECT COALESCE(SUM(l.debit_minor), 0) AS d113 "
        'FROM move_lines l JOIN moves m ON m.id = l.move_id '
        "WHERE m.ref_doc_type = 'stock_receipt' AND m.ref_doc_id = ? "
        'AND l.account_id = ?',
        variables: [
          Variable.withInt(receiptId),
          Variable.withInt(await _accountCode(db, '113')),
        ],
      ).getSingle();
      expect(journalRow.data['d113'], 157500);
    });

    test('البوابة — فائض جرد صنف دولار رصيده صفر كذلك بالتحويل', () async {
      final itemId = await seedUsdPricedItem('N50-101');
      final sessionId = await db.stockCountStart(StockCountStartDraft(
        dateText: '$yearName-04-01',
        warehouseId: warehouseId,
        scope: StockCountScope.all,
      ));
      // وجدنا 10 على الرف والرصيد صفر — زيادة من الصفر.
      await db.stockCountAddFoundItem(
          sessionId,
          StockCountLineDraft(
            itemId: itemId,
            countedQtyBase: 10,
          ));
      await db.stockCountPost(sessionId);

      final lineRow = await db.customSelect(
        'SELECT value_base_minor, direction, diff_qty_base '
        'FROM stock_count_lines WHERE count_id = ? AND item_id = ?',
        variables: [Variable.withInt(sessionId), Variable.withInt(itemId)],
      ).getSingle();
      expect(lineRow.data['diff_qty_base'], 10);
      expect(lineRow.data['direction'], 'surplus');
      expect(lineRow.data['value_base_minor'], 157500,
          reason: 'ن-50: الفائض الدولاري يُقيَّم بالتحويل لا بالسنتات');
    });
  });

  group('ن-48: الإقفال يقفل المسحوبات سنوياً إلى 331 (س-أ2)', () {
    test('البوابة — 321 يُصفَّر بقيد إلى 331 ويغيب عن الافتتاحية', () async {
      await postIncomeMove(100000, '$yearName-06-10');
      // سحب مالك نقدي: 321 مدين / الصندوق دائن 40,000.
      final drawingsMoveId = await db.createMoveDraft(
        journalId: generalJournalId,
        dateText: '$yearName-07-01',
        narration: 'سحب مالك نقدي',
        lines: [
          MoveLineDraft(accountId: drawingsAccount, debitMinor: 40000),
          MoveLineDraft(accountId: cashAccount, creditMinor: 40000),
        ],
      );
      await db.postMove(drawingsMoveId);

      await closeAllPeriods();
      final result = await db.fiscalYearClose(yearId);

      // رصيد 321 بعد الإقفال: صفر (قُفل إلى 331 لا رصيداً دائراً).
      final drawingsRow = await db.customSelect(
        "SELECT COALESCE(SUM(l.debit_minor - l.credit_minor), 0) AS net "
        'FROM move_lines l JOIN moves m ON m.id = l.move_id '
        "WHERE m.state = 'posted' AND l.account_id = ?",
        variables: [Variable.withInt(drawingsAccount)],
      ).getSingle();
      expect(drawingsRow.data['net'], 0,
          reason: 'ن-48/س-أ2: الإقفال السنوي يصفّر المسحوبات إلى 331');

      // والافتتاحية لا تحمل 321 أصلاً — و331 = النتيجة − المسحوبات.
      final openingHas321 = await db.customSelect(
        "SELECT COUNT(*) AS n FROM move_lines l "
        'JOIN moves m ON m.id = l.move_id '
        "WHERE m.ref_doc_type = 'fiscal_year_opening' "
        'AND l.account_id = ?',
        variables: [Variable.withInt(drawingsAccount)],
      ).getSingle();
      expect(openingHas321.data['n'], 0,
          reason: 'الأصل (العلّة): 321 كان يدخل الافتتاحية رصيداً دائراً');
      // رصيد 331 حتى نهاية السنة المقفلة (قبل افتتاحية السنة الجديدة
      // التي تعيد إثباته بميزانها): النتيجة 100,000 − المسحوبات 40,000.
      final retainedRow = await db.customSelect(
        "SELECT COALESCE(SUM(l.credit_minor - l.debit_minor), 0) AS net "
        'FROM move_lines l JOIN moves m ON m.id = l.move_id '
        "WHERE m.state = 'posted' AND l.account_id = ? "
        "AND m.date_text <= '$yearName-12-31'",
        variables: [Variable.withInt(retainedAccount)],
      ).getSingle();
      expect(retainedRow.data['net'], 60000,
          reason: 'الأرباح المحتجزة = صافي السنة 100,000 − المسحوبات 40,000');
      expect(result.openingMoveId, isNotNull);
    });
  });

  group('ن-33: الفوترة لكل عملات الجدول (س-أ1 — قرار المالك)', () {
    test('البوابة — فاتورة بعملة ثالثة من الجدول تُرحَّل بعملتها', () async {
      // عملة ثالثة بالجدول (اليورو) — الجدول مفتوح بلا حد (F-120/D-194).
      await db.customStatement(
        "INSERT INTO currencies (code, name, minor_units, is_base, uuid) "
        "VALUES ('EUR', 'يورو', 2, 0, 'test-eur')",
      );
      final eurId = (await db.customSelect(
        "SELECT id FROM currencies WHERE code = 'EUR'",
      ).getSingle()).data['id'] as int;

      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'N33-100',
          name: 'صنف اليورو',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 100,
          salePriceMinor: 150,
          priceCurrencyId: 1);
      final customerId = await db.insertParty(
          number: '0006', name: 'عميل اليورو', kind: 'customer',
          defaultCurrencyId: 1);
      final supplierId = await db.insertParty(
          number: '0007', name: 'مورد اليورو', kind: 'supplier',
          defaultCurrencyId: 1);
      await db.stockReceiptPost(StockReceiptDraft(
        dateText: '$yearName-02-01',
        warehouseId: warehouseId,
        reason: 'افتتاحي',
        counterAccountId: await _accountCode(db, '43'),
        lines: [
          StockDocLineDraft(itemId: itemId, qtyBase: 20),
        ],
      ));

      // شراء آجل باليورو أولاً (لرصيد قابل للبيع).
      final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '$yearName-02-10',
        partyId: supplierId,
        warehouseId: warehouseId,
        currencyId: eurId,
        fxRate: 56000000,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 10, unitPriceMinor: 100),
        ],
      ));
      await db.postInvoice(purchaseId);

      final saleId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$yearName-02-15',
        partyId: customerId,
        warehouseId: warehouseId,
        currencyId: eurId,
        fxRate: 57000000,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId, qtyBase: 4, unitPriceMinor: 150),
        ],
      ));
      // الأصل (العلّة): «InvoiceCurrencyInvalid — المعروفة الأساسية
      // والدولار» (قرار D-070 القديم يحصر الفوترة بالعملتين 1 و2).
      await db.postInvoice(saleId);

      final invoiceRow = await db.customSelect(
        'SELECT currency_id, fx_rate, total_doc_minor, total_base_minor '
        'FROM invoices WHERE id = ?',
        variables: [Variable.withInt(saleId)],
      ).getSingle();
      expect(invoiceRow.data['currency_id'], eurId);
      expect(invoiceRow.data['fx_rate'], 57000000);
      // 4 × 150 = 600 يورو؛ الأساسي 600 × 57 = 34,200.
      expect(invoiceRow.data['total_doc_minor'], 600);
      expect(invoiceRow.data['total_base_minor'], 34200);

      // وسطر ذمة الطرف بالفاتورة يحمل عملة الفاتورة ولقطة سعرها.
      final arLine = await db.customSelect(
        'SELECT l.currency_id AS c, l.amount_minor AS a, l.fx_rate AS fx '
        'FROM move_lines l JOIN moves m ON m.id = l.move_id '
        "WHERE m.ref_doc_type = 'invoice' AND m.ref_doc_id = ? "
        'AND l.account_id = ?',
        variables: [
          Variable.withInt(saleId),
          Variable.withInt(arAccount),
        ],
      ).getSingle();
      expect(arLine.data['c'], eurId);
      expect(arLine.data['a'], 600);
      expect(arLine.data['fx'], 57000000);
    });

    test('عملة غائبة عن الجدول تُرفض برسالة صريحة من المحرك', () async {
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'N33-101',
          name: 'صنف العملة الغائبة',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 100,
          salePriceMinor: 150,
          priceCurrencyId: 1);
      final customerId = await db.insertParty(
          number: '0008', name: 'عميل العملة الغائبة', kind: 'customer',
          defaultCurrencyId: 1);
      await db.stockReceiptPost(StockReceiptDraft(
        dateText: '$yearName-02-01',
        warehouseId: warehouseId,
        reason: 'افتتاحي',
        counterAccountId: await _accountCode(db, '43'),
        lines: [
          StockDocLineDraft(itemId: itemId, qtyBase: 10),
        ],
      ));
      // معرّف عملة غير موجود بجدول العملات (99) — الرفض صريح برسالة
      // المحرك لا بكسر قيد خارجي غامض.
      await expectLater(
        db.createInvoiceDraft(InvoiceDraft(
          kind: InvoiceKind.sale,
          dateText: '$yearName-02-15',
          partyId: customerId,
          warehouseId: warehouseId,
          currencyId: 99,
          fxRate: 15000000,
          lines: [
            InvoiceLineDraft(
                itemId: itemId, unitId: unitId, qtyBase: 2, unitPriceMinor: 150),
          ],
        )),
        throwsA(isA<InvoiceValidationException>().having(
            (e) => e.errors.whereType<InvoiceCurrencyInvalid>().length,
            'عملة غير معرفة',
            greaterThan(0))),
        reason: 'ن-33: فتح الفوترة لعملات الجدول لا يعني قبول غائب عنه');
    });
  });
}

/// معرّف حساب بالكود — مساعد الاختبارات.
Future<int> _accountCode(DiqqahDatabase db, String code) async =>
    (await db.customSelect(
      'SELECT id FROM accounts WHERE code = ?',
      variables: [Variable.withString(code)],
    ).getSingle()).data['id'] as int;
