import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س439 (بأمر المالك — «الموافقة الأربعة»/بند الدولرة الأول):
/// التحويل بين عملتين برِجل استقبال تامة:
///
/// - الترحيلة v57: عمودا رِجل الاستقبال الثلاثة بجدول box_transfers
///   (المبلغ المستلَم بعملة صندوق الاستقبال ولقطة صرفه ومكافئه).
/// - القيد: رِجلان بلسانين وفرق الصرف آلياً على 44/55 — عين سابقة
///   السندات (D-085: الربح دائن 44 والخسارة مدين 55) — والعملة
///   الواحدة سطراها المتقابلان حرفاً كما كانا.
/// - الحركات: كل حركة بعملة صندوقها ومكافئها الأساسي.
/// - الفحوص: الخلط يوجب الرجل والعملة الواحدة تنفيها — ورصيد المرسل
///   برِجل الإرسال (منع السالب).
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

  /// أرضية الجولة: الصندوق الرئيسي المموَّل 3,000,000.00 (ضخ 311)
  /// وصندوق دولار جديد للاستقبال.
  Future<(int, int, int)> funded() async {
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final capitalId = (await db.customSelect(
      "SELECT id FROM accounts WHERE code = '311'",
    ).getSingle()).data['id'] as int;
    final id = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: await inYear('03-15'),
      directAccountId: capitalId,
      cashBoxId: boxId,
      amountDocMinor: 300000000,
    ));
    await db.postVoucher(id);
    final usdId = (await db.customSelect(
      "SELECT id FROM currencies WHERE code = 'USD'",
    ).getSingle()).data['id'] as int;
    final usdBox =
        await db.createCashBox(name: 'صندوق الدولار', currencyId: usdId);
    return (boxId, usdBox, usdId);
  }

  /// أسطر قيد التحويل المرحَّل بصيغة (كود الحساب، مدين، دائن، عملة،
  /// مبلغ، لقطة) — بترتيب كتابتها.
  Future<List<(String, int, int, int, int, int?)>> moveLinesOf(
      int transferId) async {
    final rows = await db.customSelect(
      'SELECT a.code AS code, l.debit_minor AS d, l.credit_minor AS c, '
      'l.currency_id AS cur, l.amount_minor AS amt, l.fx_rate AS fx '
      'FROM move_lines l JOIN accounts a ON a.id = l.account_id '
      'WHERE l.move_id = '
      '(SELECT move_id FROM box_transfers WHERE id = ?1) '
      'ORDER BY l.id',
      variables: [Variable.withInt(transferId)],
    ).get();
    return [
      for (final r in rows)
        (
          r.data['code'] as String,
          r.data['d'] as int,
          r.data['c'] as int,
          r.data['cur'] as int,
          r.data['amt'] as int,
          r.data['fx'] as int?,
        ),
    ];
  }

  Future<int> boxBalance(int boxId) async => (await db.customSelect(
        'SELECT COALESCE(opening_balance_base_minor, 0) + '
        "(SELECT COALESCE(SUM(CASE WHEN kind IN ('in', 'transfer_in') "
        'THEN amount_base_minor ELSE -amount_base_minor END), 0) '
        'FROM cash_movements WHERE cash_box_id = ? AND is_deleted = 0) '
        'AS balance FROM cash_boxes WHERE id = ?',
        variables: [Variable.withInt(boxId), Variable.withInt(boxId)],
      ).getSingle()).data['balance'] as int;

  /// لقطة صرف 15,000 (سعر الدولار إلى الليرة) بلسان المقياس 10⁶.
  const int fx15000 = 15000 * fxRateScale;

  group('س439: الترحيلة v57 — أعمدة رِجل الاستقبال', () {
    test('المخطط v57 والأعمدة الثلاثة نافذة (pragma)', () async {
      expect(DiqqahDatabase.schemaVersionValue, 58); // س441: v58 بعرف س387 (عقب س439: v57)
      final cols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('box_transfers')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(cols.containsAll(
          ['to_amount_doc_minor', 'to_fx_rate', 'to_amount_base_minor']), isTrue);
    });

    test('التحويل بعملة واحدة يخلو من الرجل (NULL خالصاً)', () async {
      final (boxId, _, _) = await funded();
      final b2 = await db.createCashBox(name: 'صندوق فرعي', currencyId: 1);
      final id = await db.createCashTransferDraft(CashTransferDraft(
        dateText: await inYear('03-16'),
        fromBoxId: boxId,
        toBoxId: b2,
        amountDocMinor: 100000,
      ));
      final row = (await db.customSelect(
        'SELECT to_amount_doc_minor AS a, to_fx_rate AS f, '
        'to_amount_base_minor AS b FROM box_transfers WHERE id = ?',
        variables: [Variable.withInt(id)],
      ).getSingle()).data;
      expect(row['a'], isNull);
      expect(row['f'], isNull);
      expect(row['b'], isNull);
    });
  });

  group('س439: التحويل بين عملتين — القيد والحركات', () {
    test('الخسارة: ثلاثة أسطر والفرق مدين 55 — والحركات بلسانين', () async {
      final (boxId, usdBox, _) = await funded();
      final id = await db.createCashTransferDraft(CashTransferDraft(
        dateText: await inYear('03-16'),
        fromBoxId: boxId,
        toBoxId: usdBox,
        amountDocMinor: 150000000, // 1,500,000.00 ليرة
        toAmountDocMinor: 9500, // 95.00 دولار
        toFxRate: fx15000,
      ));
      final postedId = await db.postCashTransfer(id);
      expect(postedId, id);
      // القيد: مستلَم مدين 142,500,000 — مرسَل دائن 150,000,000 —
      // وخسارة الصرف 7,500,000 مدينة على 55.
      final usdBoxAccount = (await db.customSelect(
        'SELECT account_id FROM cash_boxes WHERE id = ?',
        variables: [Variable.withInt(usdBox)],
      ).getSingle()).data['account_id'] as int;
      final mainAccount = (await db.customSelect(
        'SELECT account_id FROM cash_boxes WHERE id = ?',
        variables: [Variable.withInt(boxId)],
      ).getSingle()).data['account_id'] as int;
      final lines = await moveLinesOf(id);
      expect(lines.length, 3);
      expect(lines[0].$1, '1112'); // حساب صندوق الدولار الورقي
      expect(lines[0].$2, 142500000);
      expect(lines[0].$4, isNot(1)); // بعملة الدولار لا الأساس
      expect(lines[0].$5, 9500);
      expect(lines[0].$6, fx15000);
      expect(lines[1].$1, '1111'); // حساب الصندوق الرئيسي
      expect(lines[1].$3, 150000000);
      expect(lines[2].$1, '55');
      expect(lines[2].$2, 7500000);
      // توازن القيد ذاته: المدين = الدائن.
      final debit =
          lines.fold(0, (sum, l) => sum + l.$2);
      final credit = lines.fold(0, (sum, l) => sum + l.$3);
      expect(debit, credit);
      expect(debit, 150000000);
      // أرصدة الصندوقين بالأساس: المرسل نقص والمستقبِل زاد.
      expect(await boxBalance(boxId), 150000000);
      expect(await boxBalance(usdBox), 142500000);
      // حركتا الصندوق كلٌّ بعملة صندوقه.
      final usdMove = (await db.customSelect(
        'SELECT amount_minor, amount_base_minor, fx_rate FROM cash_movements '
        'WHERE cash_box_id = ? AND ref_doc_type = \'box_transfer\'',
        variables: [Variable.withInt(usdBox)],
      ).getSingle()).data;
      expect(usdMove['amount_minor'], 9500);
      expect(usdMove['fx_rate'], fx15000);
      expect(usdMove['amount_base_minor'], 142500000);
      // الرجل المسجلة بالمستند ذاته.
      final row = (await db.customSelect(
        'SELECT to_amount_doc_minor AS a, to_fx_rate AS f, '
        'to_amount_base_minor AS b FROM box_transfers WHERE id = ?',
        variables: [Variable.withInt(id)],
      ).getSingle()).data;
      expect(row['a'], 9500);
      expect(row['f'], fx15000);
      expect(row['b'], 142500000);
      // حسابا الصندوقين أُشيرا بالقيد (لا حساب وسيط).
      expect(lines.every((l) => l.$2 + l.$3 > 0), isTrue);
      expect(mainAccount, greaterThan(0));
      expect(usdBoxAccount, greaterThan(0));
    });

    test('الربح: الفرق دائن 44', () async {
      final (boxId, usdBox, _) = await funded();
      final id = await db.createCashTransferDraft(CashTransferDraft(
        dateText: await inYear('03-16'),
        fromBoxId: boxId,
        toBoxId: usdBox,
        amountDocMinor: 150000000,
        toAmountDocMinor: 10500, // 105.00 دولار → 157,500,000 أساس
        toFxRate: fx15000,
      ));
      await db.postCashTransfer(id);
      final lines = await moveLinesOf(id);
      expect(lines.length, 3);
      expect(lines[2].$1, '44');
      expect(lines[2].$3, 7500000);
      expect(await boxBalance(usdBox), 157500000);
      expect(await boxBalance(boxId), 150000000);
    });

    test('تساوي المكافئين: سطران فقط بلا 44/55', () async {
      final (boxId, usdBox, _) = await funded();
      final id = await db.createCashTransferDraft(CashTransferDraft(
        dateText: await inYear('03-16'),
        fromBoxId: boxId,
        toBoxId: usdBox,
        amountDocMinor: 15000000, // 150,000.00 ليرة
        toAmountDocMinor: 1000, // 10.00 دولار → 15,000,000 أساس
        toFxRate: fx15000,
      ));
      await db.postCashTransfer(id);
      final lines = await moveLinesOf(id);
      expect(lines.length, 2);
      expect(lines[0].$2, 15000000);
      expect(lines[1].$3, 15000000);
      expect(await boxBalance(boxId), 285000000);
      expect(await boxBalance(usdBox), 15000000);
    });

    test('العملة الواحدة على الطرفين: سطرا القيد المتقابلان حرفاً كما كانا',
        () async {
      final (boxId, _, _) = await funded();
      final b2 = await db.createCashBox(name: 'صندوق فرعي', currencyId: 1);
      final id = await db.createCashTransferDraft(CashTransferDraft(
        dateText: await inYear('03-16'),
        fromBoxId: boxId,
        toBoxId: b2,
        amountDocMinor: 5000000,
      ));
      await db.postCashTransfer(id);
      final lines = await moveLinesOf(id);
      expect(lines.length, 2);
      expect(lines[0].$2, 5000000);
      expect(lines[1].$3, 5000000);
      expect(lines[0].$4, 1); // بالأساس بلا لقطة أجنبية
      expect(await boxBalance(boxId), 295000000);
      expect(await boxBalance(b2), 5000000);
    });
  });

  group('س439: فحوص الرِجل', () {
    test('الخلط بلا رِجل → TransferCrossCurrencyLegRequired', () async {
      final (boxId, usdBox, _) = await funded();
      try {
        await db.createCashTransferDraft(CashTransferDraft(
          dateText: await inYear('03-16'),
          fromBoxId: boxId,
          toBoxId: usdBox,
          amountDocMinor: 1000,
        ));
        fail('الخلط بلا رِجل كان سيُقبل');
      } on CashTransferValidationException catch (e) {
        expect(e.errors.whereType<TransferCrossCurrencyLegRequired>(),
            isNotEmpty);
      }
    });

    test('العملة الواحدة مع رِجل → TransferSameCurrencyLegRedundant', () async {
      final (boxId, _, _) = await funded();
      final b2 = await db.createCashBox(name: 'صندوق فرعي 2', currencyId: 1);
      try {
        await db.createCashTransferDraft(CashTransferDraft(
          dateText: await inYear('03-16'),
          fromBoxId: boxId,
          toBoxId: b2,
          amountDocMinor: 1000,
          toAmountDocMinor: 900,
          toFxRate: fxRateScale,
        ));
        fail('الرِجل الزائدة كانت ستُقبل');
      } on CashTransferValidationException catch (e) {
        expect(e.errors.whereType<TransferSameCurrencyLegRedundant>(),
            isNotEmpty);
      }
    });

    test('رصيد المرسل يُحرس برِجل الإرسال (منع السالب)', () async {
      final (boxId, usdBox, _) = await funded();
      try {
        await db.createCashTransferDraft(CashTransferDraft(
          dateText: await inYear('03-16'),
          fromBoxId: boxId,
          toBoxId: usdBox,
          amountDocMinor: 400000000, // فوق الرصيد 300,000,000
          toAmountDocMinor: 25000,
          toFxRate: fx15000,
        ));
        fail('التحويل فوق الرصيد كان سيُقبل');
      } on CashTransferValidationException catch (e) {
        expect(e.errors.whereType<TransferSenderInsufficient>(), isNotEmpty);
      }
    });
  });
}
