import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س404 (ب-3 — بأمر المالك «انتقل إلى تنفيذ ب-3»):
/// وسم التعقب (سلسلة السندات والتحويلات) وإتاحة السلسلة بالتحويلات:
///
/// - الترحيلة v51: عمود الوسم `chain_uuid` بسجلي السند والتحويل.
/// - سلسلة التحويلات: كل سطر تحويل تام برقم مستقل من تسلسله، والحفظ
///   ذرّ (كله أو لا شيء) وفحص رصيد المصدر على المجموع مرة واحدة
///   (س393: «الصندوق المصدر أعلى النموذج وأسطره صناديق الاستقبال
///   وفحص الرصيد على المجموع») — وكل أسطر السلسلة وسم تعقب واحد.
/// - كشف السلسلة: صفوفها بترتيبها لعرضها وطباعتها.
void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  /// سنة النظام المزروعة — للتواريخ داخل فترتها المفتوحة.
  Future<String> inYear(String md) async =>
      '${(await db.customSelect('SELECT name FROM fiscal_years')
              .getSingle()).data['name'] as String}-$md';

  /// أرضية القائمة: الصندوق الرئيسي الممول 500,000 (ضخ 311) وصندوقا
  /// فرعين بالأساسية للاستقبال.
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
      amountDocMinor: 500000,
    ));
    await db.postVoucher(id);
    final b2 = await db.createCashBox(name: 'صندوق الفرع الأول', currencyId: 1);
    final b3 = await db.createCashBox(name: 'صندوق الفرع الثاني', currencyId: 1);
    return (boxId, b2, b3);
  }

  Future<int> countTransfers() async => (await db.customSelect(
        "SELECT COUNT(*) AS n FROM box_transfers WHERE is_deleted = 0",
      ).getSingle()).data['n'] as int;

  Future<int> lastSequence(String key) async => (await db.customSelect(
        'SELECT COALESCE(MAX(last_number), 0) AS n FROM sequences '
        'WHERE kind = ?',
        variables: [Variable.withString(key)],
      ).getSingle()).data['n'] as int;

  Future<int> boxBalance(int boxId) async => (await db.customSelect(
        'SELECT COALESCE(opening_balance_base_minor, 0) + '
        "(SELECT COALESCE(SUM(CASE WHEN kind IN ('in', 'transfer_in') "
        'THEN amount_base_minor ELSE -amount_base_minor END), 0) '
        'FROM cash_movements WHERE cash_box_id = ? AND is_deleted = 0) '
        'AS balance FROM cash_boxes WHERE id = ?',
        variables: [Variable.withInt(boxId), Variable.withInt(boxId)],
      ).getSingle()).data['balance'] as int;

  Future<int> countMoves() async => (await db.customSelect(
        'SELECT COUNT(*) AS n FROM cash_movements WHERE is_deleted = 0',
      ).getSingle()).data['n'] as int;

  group('س404 ب-3: الترحيلة v51 — عمود الوسم بسجلي السند والتحويل', () {
    test('عمود chain_uuid بسجل السند وسجل التحويل (pragma)', () async {
      await funded();
      for (final table in const ['vouchers', 'box_transfers']) {
        final cols = (await db
                .customSelect("SELECT name FROM pragma_table_info('$table')")
                .get())
            .map((r) => r.data['name'] as String)
            .toSet();
        expect(cols.contains('chain_uuid'), isTrue,
            reason: 'وسم السلسلة عمود ترحيلة v51 بسجل $table');
      }
    });

    test('سندات السلسلة تشترك بوسم واحد — والمفرد بلا وسم', () async {
      final (boxId, _, _) = await funded();
      final date = await inYear('03-16');
      final capitalId = (await db.customSelect(
        "SELECT id FROM accounts WHERE code = '311'",
      ).getSingle()).data['id'] as int;

      final out = await db.postVoucherChain([
        VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: date,
            directAccountId: capitalId,
            cashBoxId: boxId,
            amountDocMinor: 1000),
      ]);
      // سند مفرد منفصل — بلا وسم سلسلة.
      final singleId = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: date,
        directAccountId: (await db.customSelect(
          "SELECT id FROM accounts WHERE code = '311'",
        ).getSingle()).data['id'] as int,
        cashBoxId: boxId,
        amountDocMinor: 1000,
      ));
      await db.postVoucher(singleId);

      final chainTags = (await db.customSelect(
        'SELECT chain_uuid AS tag FROM vouchers WHERE id IN (?, ?)',
        variables: [
          Variable.withInt(out.voucherIds.first),
          Variable.withInt(out.voucherIds.last),
        ],
      ).get()).map((r) => r.data['tag'] as String?).toSet();
      expect(chainTags, hasLength(1));
      expect(chainTags.single, isNotNull, reason: 'السلسلة وسم تعقب واحد');

      final singleTag = (await db.customSelect(
        'SELECT chain_uuid AS tag FROM vouchers WHERE id = ?',
        variables: [Variable.withInt(singleId)],
      ).getSingle()).data['tag'];
      expect(singleTag, isNull, reason: 'المسار المفرد بلا وسم سلسلة');
    });

    test('كشف السلسلة: صفوفها بترتيبها وحدها لا سواها', () async {
      final (boxId, _, _) = await funded();
      final date = await inYear('03-16');

      final out = await db.postVoucherChain([
        VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: date,
            directAccountId: (await db.customSelect(
              "SELECT id FROM accounts WHERE code = '311'",
            ).getSingle()).data['id'] as int,
            cashBoxId: boxId,
            amountDocMinor: 20000),
        VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: date,
            directAccountId: (await db.customSelect(
              "SELECT id FROM accounts WHERE code = '311'",
            ).getSingle()).data['id'] as int,
            cashBoxId: boxId,
            amountDocMinor: 30000),
      ]);
      // سند مفرد خارج السلسلة — لا يدخل كشفها.
      final singleId = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: date,
        directAccountId: (await db.customSelect(
          "SELECT id FROM accounts WHERE code = '311'",
        ).getSingle()).data['id'] as int,
        cashBoxId: boxId,
        amountDocMinor: 1000,
      ));
      await db.postVoucher(singleId);

      final rows =
          await db.voucherChainListReport(out.voucherIds.first);
      expect(rows, hasLength(2), reason: 'سندا السلسلة وحدهما بكشفها');
      expect(rows.first.id, out.voucherIds.first);
      expect(rows.last.id, out.voucherIds.last);
      expect(rows.first.chainUuid, rows.last.chainUuid);
      expect(rows.first.number, out.firstNumber);
    });
  });

  group('س404 ب-3: سلسلة التحويلات — الترحيل الذرّ بالوسم', () {
    test('سلسلة تحويلين إلى فرعين: رقمان متتاليان ووسم واحد وأرصدة صادقة',
        () async {
      final (source, b2, b3) = await funded();
      final date = await inYear('03-16');

      final out = await db.postTransferChain([
        CashTransferDraft(
            dateText: date,
            fromBoxId: source,
            toBoxId: b2,
            amountDocMinor: 30000),
        CashTransferDraft(
            dateText: date,
            fromBoxId: source,
            toBoxId: b3,
            amountDocMinor: 20000),
      ]);

      expect(out.count, 2);
      expect(out.lastNumber.compareTo(out.firstNumber), 1,
          reason: 'أرقام متتالية من تسلسل box_transfer');
      expect(await countTransfers(), 2);
      expect(await boxBalance(source), 450000,
          reason: '500,000 - (30,000 + 20,000)');
      expect(await boxBalance(b2), 30000);
      expect(await boxBalance(b3), 20000);

      final tags = (await db.customSelect(
        'SELECT chain_uuid AS tag FROM box_transfers ORDER BY id',
      ).get()).map((r) => r.data['tag'] as String?).toSet();
      expect(tags, hasLength(1), reason: 'أسطر السلسلة وسم تعقب واحد');
      expect(tags.single, isNotNull);
    });

    test('فحص رصيد المصدر على المجموع مرة واحدة — كل سطر وحده يصح والمجموع فوقه',
        () async {
      final (source, b2, b3) = await funded();
      final date = await inYear('03-16');

      TransferChainException? caught;
      try {
        await db.postTransferChain([
          CashTransferDraft(
              dateText: date,
              fromBoxId: source,
              toBoxId: b2,
              amountDocMinor: 300000),
          CashTransferDraft(
              dateText: date,
              fromBoxId: source,
              toBoxId: b3,
              amountDocMinor: 300000),
        ]);
      } on TransferChainException catch (e) {
        caught = e;
      }
      expect(caught, isNotNull);
      final insufficient =
          caught!.chainErrors.whereType<TransferChainBoxInsufficient>();
      expect(insufficient, isNotEmpty);
      expect(insufficient.single.balanceBaseMinor, 500000);
      expect(insufficient.single.totalBaseMinor, 600000);
      expect(await countTransfers(), 0, reason: 'لا كتابة بلا كفاية');
    });

    test('الحفظ الذرّ: سطر معطوب يهدم السلسلة بلا أثر ولا رقم يهدر',
        () async {
      final (source, b2, b3) = await funded();
      final date = await inYear('03-16');

      await expectLater(
        () => db.postTransferChain([
          CashTransferDraft(
              dateText: date,
              fromBoxId: source,
              toBoxId: b2,
              amountDocMinor: 30000),
          CashTransferDraft(
              dateText: date,
              fromBoxId: source,
              toBoxId: b3,
              amountDocMinor: 0),
        ]),
        throwsA(isA<TransferChainException>()),
      );

      expect(await countTransfers(), 0);
      expect(await lastSequence('box_transfer'), 0,
          reason: 'التراجع أعاد العدّاد فلا رقم يهدر (07 §1.9)');
      expect(await boxBalance(source), 500000, reason: 'لا تغيير أرصدة');
      expect(await boxBalance(b2), 0);
      expect(await countMoves(), 1, reason: 'حركة ضخ البذرة وحدها');
    });

    test('رفض السلسلة يسمّي السطر المعطوب بموضعه', () async {
      final (source, b2, b3) = await funded();
      final date = await inYear('03-16');

      TransferChainException? caught;
      try {
        await db.postTransferChain([
          CashTransferDraft(
              dateText: date,
              fromBoxId: source,
              toBoxId: b2,
              amountDocMinor: 30000),
          CashTransferDraft(
              dateText: date,
              fromBoxId: source,
              toBoxId: source,
              amountDocMinor: 5000),
        ]);
      } on TransferChainException catch (e) {
        caught = e;
      }
      expect(caught, isNotNull);
      expect(caught!.lineErrors, hasLength(1));
      expect(caught.lineErrors.single.line, 1,
          reason: 'السطر الثاني المخالف (الاستقبال بصندوق المصدر نفسه)');
      expect(caught.lineErrors.single.errors
          .whereType<TransferSameBox>(), isNotEmpty);
    });

    test('سطر يخالف مشترك السلسلة (صندوق المصدر) مرفوض قبل أي كتابة',
        () async {
      final (source, b2, b3) = await funded();
      final date = await inYear('03-16');

      TransferChainException? caught;
      try {
        await db.postTransferChain([
          CashTransferDraft(
              dateText: date,
              fromBoxId: source,
              toBoxId: b2,
              amountDocMinor: 30000),
          CashTransferDraft(
              dateText: date,
              fromBoxId: b3,
              toBoxId: source,
              amountDocMinor: 5000),
        ]);
      } on TransferChainException catch (e) {
        caught = e;
      }
      expect(caught, isNotNull);
      final mismatch =
          caught!.chainErrors.whereType<TransferChainSharedMismatch>();
      expect(mismatch, isNotEmpty);
      expect(mismatch.single.line, 1);
      expect(mismatch.single.field, 'fromBoxId');
      expect(await countTransfers(), 0);
    });

    test('الفراغ سلسلة مرفوضة بلا كتابة', () async {
      await funded();
      await expectLater(
        db.postTransferChain(const []),
        throwsA(isA<TransferChainException>()),
      );
      expect(await countTransfers(), 0);
    });

    test('كشف سلسلة التحويلات: صفوفها بترتيبها ووسمها حيّ بالقائمة',
        () async {
      final (source, b2, b3) = await funded();
      final date = await inYear('03-16');

      final out = await db.postTransferChain([
        CashTransferDraft(
            dateText: date,
            fromBoxId: source,
            toBoxId: b2,
            amountDocMinor: 30000),
        CashTransferDraft(
            dateText: date,
            fromBoxId: source,
            toBoxId: b3,
            amountDocMinor: 20000),
      ]);
      // تحويل مفرد منفصل — بلا وسم ولا دخول بالكشف.
      final singleDraft = CashTransferDraft(
          dateText: date, fromBoxId: source, toBoxId: b2, amountDocMinor: 1000);
      final singleId = await db.createCashTransferDraft(singleDraft);
      await db.postCashTransfer(singleId);

      final rows = await db.transferChainListReport(out.transferIds.first);
      expect(rows, hasLength(2));
      expect(rows.first.id, out.transferIds.first);
      expect(rows.last.id, out.transferIds.last);
      expect(rows.first.chainUuid, isNotNull);
      expect(rows.first.chainUuid, rows.last.chainUuid);
      expect(rows.first.number, out.firstNumber);

      final singleTag = (await db.customSelect(
        'SELECT chain_uuid AS tag FROM box_transfers WHERE id = ?',
        variables: [Variable.withInt(singleId)],
      ).getSingle()).data['tag'];
      expect(singleTag, isNull, reason: 'المسار المفرد بلا وسم سلسلة');
    });
  });
}
