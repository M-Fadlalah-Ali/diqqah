import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:uuid/uuid.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س441 (بند الدولرة الثاني — بأمر المالك): إعادة تقييم
/// العملات غير المحققة — الصناديق والذمم المفتوحة معاً:
///
/// - الترحيلة v58: جدول سجل التقييم وحاجز السالب الموسع
///   (reval_in عين الداخل في ميزان الرصيد).
/// - المعاينة: لكل عملة أجنبية بآخر سعر — الصناديق بموضعها الأصلي
///   والذمم بوثائقها المفتوحة، والفرق صافياً.
/// - الترحيل: قيد واحد لكل عملة — تعديلات الصناديق بحركاتها
///   (reval_in/reval_out) وأسطر الأطراف بمعرفها على 112/211 والصافي
///   على 44/55 — وبلا تكرار فرق (الموضع الأصلي والدفتري يحسمان
///   كلَّ تقييم تالٍ).
void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  Future<String> inYear(String md) async =>
      '${(await db.customSelect('SELECT name FROM fiscal_years')
              .getSingle()).data['name'] as String}-$md';

  Future<void> setUsdRate(String day, int rate) async {
    await db.customStatement(
      'INSERT INTO exchange_rate (currency_id, date, rate_to_base, uuid, '
      'created_at, updated_at, is_deleted) '
      "SELECT id, ?, ?, ?, 0, 0, 0 FROM currencies WHERE code = 'USD'",
      [day, rate, const Uuid().v4()],
    );
  }

  Future<int> usdId() async => (await db.customSelect(
        "SELECT id FROM currencies WHERE code = 'USD'",
      ).getSingle()).data['id'] as int;

  Future<int> boxBalance(int boxId) async => (await db.customSelect(
        'SELECT COALESCE(opening_balance_base_minor, 0) + '
        "(SELECT COALESCE(SUM(CASE WHEN kind IN ('in', 'transfer_in', "
        "'reval_in') THEN amount_base_minor ELSE -amount_base_minor END), 0) "
        'FROM cash_movements WHERE cash_box_id = ? AND is_deleted = 0) '
        'AS balance FROM cash_boxes WHERE id = ?',
        variables: [Variable.withInt(boxId), Variable.withInt(boxId)],
      ).getSingle()).data['balance'] as int;

  Future<int> accountBalanceByCode(String code) async => (await db.customSelect(
        'SELECT COALESCE(SUM(debit_minor - credit_minor), 0) AS bal '
        'FROM move_lines WHERE account_id = '
        '(SELECT id FROM accounts WHERE code = ?)',
        variables: [Variable.withString(code)],
      ).getSingle()).data['bal'] as int;

  Future<List<Map<String, Object?>>> moveLinesOfMove(int moveId) async =>
      (await db.customSelect(
        'SELECT account_id, debit_minor, credit_minor, party_id, amount_minor '
        'FROM move_lines WHERE move_id = ? ORDER BY id',
        variables: [Variable.withInt(moveId)],
      ).get())
          .map((r) => r.data)
          .toList();

  /// أرضية: صندوق رئيسي مموَّل + صندوق دولار يستقبل تحويلاً بين
  /// عملتين (س439) فيصير له موضع أصلي بالدولار وقيمة دفترية.
  Future<(int, int)> fundedUsd(
      {required int sentDoc, required int receivedDoc}) async {
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final capitalId = (await db.customSelect(
      "SELECT id FROM accounts WHERE code = '311'",
    ).getSingle()).data['id'] as int;
    final fund = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: await inYear('03-10'),
      directAccountId: capitalId,
      cashBoxId: boxId,
      amountDocMinor: 300000000,
    ));
    await db.postVoucher(fund);
    final usdBox = await db.createCashBox(
        name: 'صندوق الدولار', currencyId: await usdId());
    final t = await db.createCashTransferDraft(CashTransferDraft(
      dateText: await inYear('03-11'),
      fromBoxId: boxId,
      toBoxId: usdBox,
      amountDocMinor: sentDoc,
      toAmountDocMinor: receivedDoc,
      toFxRate: 15000 * fxRateScale,
    ));
    await db.postCashTransfer(t);
    return (boxId, usdBox);
  }

  group('س441: الترحيلة v58', () {
    test('جدول سجل التقييم نافذ والمخطط v58', () async {
      expect(DiqqahDatabase.schemaVersionValue, 59); // س453: v59 بعرف س387
      final cols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('fx_revaluations')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(cols.containsAll(
          ['id', 'currency_id', 'reval_date', 'rate_to_base', 'move_id']), isTrue);
    });

    test('بلا أسعار مسجلة: العملة حاضر بلا أسطر ولا ترحيل (صدق العرض)',
        () async {
      // الدولار مزروع بالبذر دائماً — فبلا سعر مسجل تُعرض بلا أسطر
      // وبلا صافٍ ولا يُرحَّل شيء.
      final reports = await db.fxRevaluationPreview();
      expect(reports.length, 1);
      expect(reports.single.code, 'USD');
      expect(reports.single.hasRate, isFalse);
      expect(reports.single.boxLines, isEmpty);
      expect(reports.single.partyLines, isEmpty);
      expect(await db.postFxRevaluation(), isEmpty);
    });
  });

  group('س441: جانب الصناديق', () {
    test('المعاينة: الموضع الأصلي بالدولار والدفتري بالأساس والفرق',
        () async {
      final (_, usdBox) = await fundedUsd(
          sentDoc: 150000000, receivedDoc: 10000); // 100.00 دولار
      await setUsdRate(await inYear('03-12'), 16000 * fxRateScale);
      final reports = await db.fxRevaluationPreview();
      expect(reports.length, 1);
      final r = reports.single;
      expect(r.code, 'USD');
      expect(r.rateToBase, 16000 * fxRateScale);
      // الموضع الأصلي 10,000 دولار-وحدة × 16,000 = 160,000,000 —
      // والدفتري 150,000,000 — فالفرق +10,000,000 ربحاً (صافٍ مدين).
      expect(r.boxLines.length, 1);
      final b = r.boxLines.single;
      expect(b.boxId, usdBox);
      expect(b.movementBaseMinor, 150000000);
      expect(b.targetBaseMinor, 160000000);
      expect(b.diffMinor, 10000000);
      expect(r.netDebitMinor, 10000000);
      expect(r.partyLines, isEmpty);
    });

    test('الترحيل: قيد الصندوق مديناً و44 دائناً وحركة reval_in — '
        'والحاجز يقبلها والرصيد يتحدث', () async {
      final (_, usdBox) = await fundedUsd(sentDoc: 150000000, receivedDoc: 10000);
      await setUsdRate(await inYear('03-12'), 16000 * fxRateScale);
      final ids = await db.postFxRevaluation();
      expect(ids, hasLength(1));
      // رصيد الصندوق الدولاري صار 160,000,000 بالدفتر.
      expect(await boxBalance(usdBox), 160000000);
      // حساب الصندوق الدولاري (1112) مدين بالفرق — و44 دائن به.
      // حساب الصندوق الدولاري (1112): 150,000,000 من التحويل +
      // 10,000,000 من التقييم — و44 دائن بالفرق وحده (حساب جديد نقي).
      expect(await accountBalanceByCode('1112'), 160000000);
      expect(await accountBalanceByCode('44'), -10000000);
      // حركة التعديل: reval_in بمكافئ أساسي 10,000,000 وأصلها صفر.
      final mv = (await db.customSelect(
        "SELECT kind, amount_minor, amount_base_minor FROM cash_movements "
        "WHERE cash_box_id = ? AND ref_doc_type = 'fx_reval'",
        variables: [Variable.withInt(usdBox)],
      ).getSingle()).data;
      expect(mv['kind'], 'reval_in');
      expect(mv['amount_minor'], 0);
      expect(mv['amount_base_minor'], 10000000);
      // السجل: التاريخ واللقطة والقيد مرتبطان.
      final row = (await db.customSelect(
        'SELECT reval_date, rate_to_base, move_id FROM fx_revaluations',
      ).getSingle()).data;
      expect(row['rate_to_base'], 16000 * fxRateScale);
      expect(row['move_id'], isNotNull);
      // القيد متوازن: أسطره مدين 10,000,000 (الصندوق) ودائن 10,000,000 (44).
      final lines = await moveLinesOfMove(row['move_id'] as int);
      expect(lines.length, 2);
      expect(lines[0]['debit_minor'], 10000000);
      expect(lines[1]['credit_minor'], 10000000);
    });

    test('لا تكرار فرق: تقييم ثانٍ بعد هبوط السعر يعيد الرصيد لا يضاعفه',
        () async {
      final (_, usdBox) = await fundedUsd(sentDoc: 150000000, receivedDoc: 10000);
      // تقييم أول بالصعود إلى 16,000.
      await setUsdRate(await inYear('03-12'), 16000 * fxRateScale);
      await db.postFxRevaluation();
      expect(await boxBalance(usdBox), 160000000);
      // تقييم ثانٍ بالعودة إلى 15,000: الموضع الأصلي 100$ × 15,000 =
      // 150,000,000 — والدفتري 160,000,000 — فرق سالب 10,000,000
      // (reval_out) فيعود الرصيد إلى 150,000,000 حرفاً لا يضاعف شيئاً.
      await setUsdRate(await inYear('03-13'), 15000 * fxRateScale);
      await db.postFxRevaluation();
      expect(await boxBalance(usdBox), 150000000);
      expect(await accountBalanceByCode('55'), 10000000);
      expect(await accountBalanceByCode('44'), -10000000);
      final nRevals = (await db.customSelect(
        'SELECT COUNT(*) AS n FROM fx_revaluations',
      ).getSingle()).data['n'] as int;
      expect(nRevals, 2);
    });

    test('بلا سعر مسجل: لا معاينة أسطر ولا ترحيل (صدق العرض)', () async {
      await fundedUsd(sentDoc: 150000000, receivedDoc: 10000);
      final reports = await db.fxRevaluationPreview();
      expect(reports.length, 1);
      expect(reports.single.hasRate, isFalse);
      expect(reports.single.boxLines, isEmpty);
      expect(await db.postFxRevaluation(), isEmpty);
    });
  });

  group('س441: جانب الذمم المفتوحة', () {
    test('مدين بفاتورة دولارية مفتوحة: سطر الطرف على 112 والفرق على 44',
        () async {
      final boxId = (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final capitalId = (await db.customSelect(
        "SELECT id FROM accounts WHERE code = '311'",
      ).getSingle()).data['id'] as int;
      final fund = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: await inYear('03-10'),
        directAccountId: capitalId,
        cashBoxId: boxId,
        amountDocMinor: 300000000,
      ));
      await db.postVoucher(fund);
      // صنف وعميل وشراء تمويني بالأساس كي يصح البيع الآجل الدولاري.
      final unitId = await db.insertUnit(name: 'قطعة');
      final oilId = await db.insertItem(
          sku: 'Z-100', name: 'زيت', kind: 'good', baseUnitId: unitId,
          purchasePriceMinor: 25000, salePriceMinor: 40000, priceCurrencyId: 1);
      final customerId = await db.insertParty(
          number: '0001', name: 'عميل الأمل', kind: 'customer', defaultCurrencyId: 1);
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses LIMIT 1',
      ).getSingle()).data['id'] as int;
      final buy = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: await inYear('03-10'),
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: 25000)],
      ));
      await db.postInvoice(buy);
      // بيع آجل بالدولار: 10 قطع بسعر 10.00$ للقطعة = 100$ بلقطة 15,000.
      final sale = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: await inYear('03-11'),
        partyId: customerId,
        warehouseId: warehouseId,
        currencyId: await usdId(),
        fxRate: 15000 * fxRateScale,
        lines: [InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: 1000)],
      ));
      await db.postInvoice(sale);
      // التقييم بالصعود إلى 16,000: المستند 100$ × 16,000 = 160,000,000 —
      // المخزن 150,000,000 — فرق +10,000,000 على مدين الطرف (112).
      await setUsdRate(await inYear('03-12'), 16000 * fxRateScale);
      final reports = await db.fxRevaluationPreview();
      final r = reports.singleWhere((x) => x.code == 'USD');
      expect(r.partyLines, hasLength(1));
      final p = r.partyLines.single;
      expect(p.isReceivable, isTrue);
      expect(p.partyId, customerId);
      expect(p.openDocMinor, 10000); // 100.00 دولار
      expect(p.openBaseMinor, 150000000);
      expect(p.diffMinor, 10000000);
      expect(r.netDebitMinor, 10000000);
      // الترحيل: 112 مدين بمعرف الطرف و44 دائن — ورصيد 112 الكلي
      // يحمل أصل الفاتورة (150,000,000) فوق فرق التقييم (10,000,000).
      await db.postFxRevaluation();
      expect(await accountBalanceByCode('112'), 160000000);
      expect(await accountBalanceByCode('44'), -10000000);
      // سطر الطرف بالتقييم ذاته يحمل معرفه (لا مجملاً أعمى) — سطر
      // الفاتورة الأصلي على 112 يحمله أيضاً فالنظر في قيد التقييم.
      final revalMove = (await db.customSelect(
        'SELECT move_id FROM fx_revaluations',
      ).getSingle()).data['move_id'] as int;
      final partyLine = (await db.customSelect(
        'SELECT party_id FROM move_lines WHERE move_id = ? '
        "AND account_id = (SELECT id FROM accounts WHERE code = '112') "
        'AND party_id IS NOT NULL',
        variables: [Variable.withInt(revalMove)],
      ).getSingle()).data['party_id'] as int;
      expect(partyLine, customerId);
    });
  });
}
