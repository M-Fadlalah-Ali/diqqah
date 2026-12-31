// اختبارات س352 التخزينية (موجة م9 — المستندات والأوامر والقيود):
// ن-73 سند الأساسية بلقطة الأساس حصراً، ون-74 أوامر وعروض بعملة
// معروفة وتاريخ حقيقي وسعر موجب، ون-76 قيد تسوية الجرد بتاريخ
// الترحيل، ون-77 نوع مقابل الإخراج مصروف حصراً، ون-79 تنبيه مدة
// السداد يطرح مردودات البيع ويحسب المدة مرة ويرتب بالأقدم قبل حده.
import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'frozen_year.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  late Directory tempDir;
  late DiqqahDatabase db;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('diqqah_m9_test_');
    db = DiqqahDatabase(filePath: p.join(tempDir.path, 'diqqah.db'));
    // س484: تواريخ الشراء والجلسة الثابتة (مارس 2026) فتُضاف سنتها
    // بفتراتها بجوار سنة الساعة — وقيد التسوية بتاريخ اليوم ففترته
    // بسنة الساعة باقية (درس رأس السنة).
    await ensureFrozenYear(db);
    await db.insertUnit(name: 'قطعة');
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<int> firstWarehouseId() async => (await db.customSelect(
          'SELECT id FROM warehouses WHERE is_deleted = 0 '
          'AND is_active = 1 ORDER BY id LIMIT 1')
      .getSingle())
      .data['id'] as int;

  Future<int> accountIdByCode(String code) async =>
      (await db.customSelect(
        'SELECT id FROM accounts WHERE code = ? AND is_deleted = 0',
        variables: [Variable.withString(code)],
      ).getSingle())
          .data['id'] as int;

  int _isoOf(String ymd) => int.parse(ymd.replaceAll('-', ''));

  /// أقدم عهدة زمنية ثابتة للفحص — المدة تُقاس منها.
  final fixedNow = DateTime(2026, 11, 19);

  Future<int> insertRawParty(String name, {int? termDays}) async {
    await db.customStatement(
      'INSERT INTO parties (number, name, kind, default_currency_id, '
      'credit_limit_base_minor, payment_term_days, is_active, uuid, '
      'created_at, updated_at, is_deleted) '
      "VALUES (?1, ?1, 'customer', 1, NULL, ?2, 1, ?3, 0, 0, 0)",
      [name, termDays, 'party-uuid-$name'],
    );
    return (await db.customSelect(
      'SELECT id FROM parties WHERE name = ?1',
      variables: [Variable.withString(name)],
    ).getSingle())
        .data['id'] as int;
  }

  Future<int> insertPostedSale(int partyId, String dateText,
      {String? dueDate, int totalDoc = 1000}) async {
    await db.customStatement(
      'INSERT INTO invoices (kind, number, party_id, invoice_date, '
      'due_date, currency_id, fx_rate, total_doc_minor, state, uuid) '
      "VALUES ('sale', ?5, ?1, ?2, ?3, 1, 1, ?4, 'posted', ?6)",
      [
        partyId,
        dateText,
        dueDate,
        totalDoc,
        'س-$partyId-$dateText',
        'inv-uuid-$partyId-$dateText',
      ],
    );
    final row = await db.customSelect(
      'SELECT id FROM invoices WHERE uuid = ?1',
      variables: [Variable.withString('inv-uuid-$partyId-$dateText')],
    ).get();
    return row.single.data['id'] as int;
  }

  Future<void> insertPostedReturn(int partyId, int originalInvoiceId,
      int totalDoc) async {
    await db.customStatement(
      'INSERT INTO invoices (kind, number, party_id, invoice_date, '
      'due_date, currency_id, fx_rate, total_doc_minor, state, '
      'original_invoice_id, uuid) '
      "VALUES ('sale_return', ?5, ?1, '2026-11-10', NULL, 1, 1, ?4, "
      "'posted', ?2, ?3)",
      [
        partyId,
        originalInvoiceId,
        'ret-uuid-$partyId-$totalDoc',
        totalDoc,
        'م-$partyId-$totalDoc',
      ],
    );
  }

  // ═══ ن-73: سند الأساسية بلقطة الأساس ═════════════════════════════
  group('ن-73 — سند بعملة الأساسية يحمل سعر الأساس حصراً', () {
    test('لقطة أجنبية بسند الأساسية تُرفض برسالة فرق الصرف الوهمي',
        () async {
      final boxId = (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle())
          .data['id'] as int;
      final partyId = await db.insertParty(
          number: '0001', name: 'عميل', kind: 'customer',
          defaultCurrencyId: 1);
      final draft = VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '2026-03-10',
        partyId: partyId,
        cashBoxId: boxId,
        currencyId: 1,
        // لقطة دولارية غريبة بسند بالأساسية — كانت تمر فتنفخ مكافئه.
        fxRate: 15000 * fxRateScale,
        amountDocMinor: 5000,
      );
      try {
        await db.createVoucherDraft(draft);
        fail('كان يجب أن يُرفض السند بلقطة أجنبية عن عملته الأساسية');
      } on VoucherValidationException catch (e) {
        expect(
            e.errors.whereType<VoucherBaseCurrencyFxRateInvalid>(),
            hasLength(1));
        expect(
            describeVoucherValidationError(
                e.errors.whereType<VoucherBaseCurrencyFxRateInvalid>().single),
            contains('فرق صرف وهمياً'));
      }
    });

    test('سند الأساسية بلقطة الأساس يُنشأ كما كان — بلا توسع بالرفض',
        () async {
      final boxId = (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle())
          .data['id'] as int;
      final partyId = await db.insertParty(
          number: '0002', name: 'عميل ثان', kind: 'customer',
          defaultCurrencyId: 1);
      final id = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '2026-03-10',
        partyId: partyId,
        cashBoxId: boxId,
        currencyId: 1,
        fxRate: baseCurrencyFxRate,
        amountDocMinor: 5000,
      ));
      expect(id, greaterThan(0));
    });
  });

  // ═══ ن-74: الأوامر والعروض — العملة والتاريخ والسعر ═══════════════
  group('ن-74 — الأوامر والعروض: عملة معروفة وتاريخ حقيقي وسعر موجب',
      () {
    OrderDraft orderOf(
            {String orderDate = '2026-03-10',
            int price = 5000,
            int currencyId = 1}) =>
        OrderDraft(
          direction: OrderDirection.sale,
          partyId: 1,
          orderDate: orderDate,
          currencyId: currencyId,
          lines: [
            OrderLineDraft(
                itemId: 1, unitId: 1, qty: 2, qtyBase: 2,
                unitPriceMinor: price),
          ],
        );

    test('أمر بتاريخ وهمي يُرفض — لا سنة تسلسل من تاريخ لم يوجد',
        () async {
      try {
        await db.createOrderDraft(orderOf(orderDate: '2026-02-31'));
        fail('كان يجب أن يُرفض التاريخ الوهمي');
      } on OrderValidationException catch (e) {
        expect(e.errors.whereType<OrderDateInvalid>(), hasLength(1));
      }
    });

    test('أمر بسعر مرجعي سالب يُرفض بلسان سطره', () async {
      try {
        await db.createOrderDraft(orderOf(price: -5));
        fail('كان يجب أن يُرفض السعر السالب');
      } on OrderValidationException catch (e) {
        expect(e.errors.whereType<OrderPriceInvalid>(), hasLength(1));
        expect(e.errors.whereType<OrderPriceInvalid>().single.lineIndex, 1);
      }
    });

    test('أمر بعملة غريبة عن الجدول يُرفض صريحاً', () async {
      try {
        await db.createOrderDraft(orderOf(currencyId: 999));
        fail('كان يجب أن تُرفض العملة الغريبة');
      } on OrderValidationException catch (e) {
        expect(e.errors.whereType<OrderCurrencyInvalid>(), hasLength(1));
      }
    });

    test('عرض بعملة غريبة يُرفض — والعرض السليم يُنشأ كما كان',
        () async {
      final partyId = await db.insertParty(
          number: '0009', name: 'زبون العرض', kind: 'customer',
          defaultCurrencyId: 1);
      final unitId = (await db.customSelect(
        'SELECT id FROM units ORDER BY id LIMIT 1',
      ).getSingle())
          .data['id'] as int;
      final itemId = await _insertGood(db, unitId);
      final quote = QuotationDraft(
        direction: QuotationDirection.sale,
        partyId: partyId,
        quoteDate: '2026-03-10',
        validUntil: '2026-03-20',
        currencyId: 999,
        lines: [
          QuotationLineDraft(
              itemId: itemId, unitId: unitId, qty: 2, qtyBase: 2,
              unitPriceMinor: 5000),
        ],
      );
      try {
        await db.createQuotationDraft(quote);
        fail('كان يجب أن تُرفض العملة الغريبة');
      } on QuotationValidationException catch (e) {
        expect(e.errors.whereType<QuotationCurrencyInvalid>(), hasLength(1));
      }
      final okId = await db.createQuotationDraft(QuotationDraft(
        direction: QuotationDirection.sale,
        partyId: partyId,
        quoteDate: '2026-03-10',
        validUntil: '2026-03-20',
        currencyId: 1,
        lines: [
          QuotationLineDraft(
              itemId: itemId, unitId: unitId, qty: 2, qtyBase: 2,
              unitPriceMinor: 5000),
        ],
      ));
      expect(okId, greaterThan(0));
    });
  });

  // ═══ ن-76: قيد تسوية الجرد بتاريخ الترحيل ══════════════════════════
  group('ن-76 — قيد التسوية بتاريخ الترحيل لا بتاريخ فتح الجلسة', () {
    test('جلسة بتاريخ قديم تُرحَّل اليوم فقيدها بتاريخ اليوم', () async {
      final unitId = (await db.customSelect(
        'SELECT id FROM units ORDER BY id LIMIT 1',
      ).getSingle())
          .data['id'] as int;
      final itemId = await _insertGood(db, unitId);
      final supplierId = await db.insertParty(
          number: '0003', name: 'مورد', kind: 'supplier',
          defaultCurrencyId: 1);
      final warehouseId = await firstWarehouseId();
      final purchase = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '2026-03-10',
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId,
              qtyBase: 10, unitPriceMinor: 25000),
        ],
      ));
      await db.postInvoice(purchase);

      // جلسة بتاريخ قديم (فترته مفتوحة) وعدّه زيادة واحدة.
      final sessionId = await db.stockCountStart(StockCountStartDraft(
        dateText: '2026-03-15',
        warehouseId: warehouseId,
        scope: StockCountScope.all,
      ));
      final lines = await db.stockCountLinesOf(sessionId);
      expect(lines, isNotEmpty);
      await db.stockCountSaveCounts(
          sessionId, {for (final l in lines) l.itemId: l.systemQtyBase! + 1});
      await db.stockCountPost(sessionId);

      final move = await db.customSelect(
        'SELECT m.date_text FROM moves m '
        "WHERE m.ref_doc_type = 'stock_count' AND m.ref_doc_id = ?1 "
        'ORDER BY m.id DESC LIMIT 1',
        variables: [Variable.withInt(sessionId)],
      ).get();
      expect(move, isNotEmpty,
          reason: 'قيد التسوية وُلد — الفرق غير صفري بقيمة موجبة');
      final moveDate = move.single.data['date_text'] as String;
      expect(moveDate, todayIsoDate(),
          reason: 'ن-76: القيد بتاريخ الترحيل لا بتاريخ فتح الجلسة '
              '($moveDate مقابل ${todayIsoDate()})');
      expect(_isoOf(moveDate), greaterThan(_isoOf('2026-03-15')),
          reason: 'القيد أحدث من تاريخ فتح الجلسة — لا أثر رجعي');
    });
  });

  // ═══ ن-77: نوع مقابل الإخراج مصروف حصراً ═════════════════════════
  group('ن-77 — إذن الإخراج: مقابله مصروف حصراً لا باب مفتوح', () {
    test('مقابل أصل (113 المخزون نفسه) مرفوض — لا خروج بلا مقابل مالي',
        () async {
      final unitId = (await db.customSelect(
        'SELECT id FROM units ORDER BY id LIMIT 1',
      ).getSingle())
          .data['id'] as int;
      final supplierId = await db.insertParty(
          number: '0004', name: 'مورد الجرد', kind: 'supplier',
          defaultCurrencyId: 1);
      final warehouseId = await firstWarehouseId();
      final itemId = await _insertGood(db, unitId);
      final purchase = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: todayIsoDate(),
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId, unitId: unitId,
              qtyBase: 5, unitPriceMinor: 10000),
        ],
      ));
      await db.postInvoice(purchase);

      for (final (code, expectReject) in [
        ('113', true),
        ('43', true),
        ('596', false),
      ]) {
        final draft = StockIssueDraft(
          dateText: todayIsoDate(),
          warehouseId: warehouseId,
          reason: 'تالف',
          counterAccountId: await accountIdByCode(code),
          lines: [StockDocLineDraft(itemId: itemId, qtyBase: 1)],
        );
        if (expectReject) {
          try {
            await db.stockIssuePost(draft);
            fail('الحساب $code كان يجب ألا يُقبل مقابلًا للإخراج');
          } on StockDocValidationException catch (e) {
            expect(
                e.errors
                    .whereType<StockDocCounterAccountTypeInvalid>(),
                hasLength(1));
          }
        } else {
          final id = await db.stockIssuePost(draft);
          expect(id, greaterThan(0), reason: 'المصروف (596) مقبول');
        }
      }
    });
  });

  // ═══ ن-79: تنبيه مدة السداد ═══════════════════════════════════════
  group('ن-79 — المدة مرة والردود تُطرح والأقدم قبل الحد', () {
    test('المردود المرتبط الكامل يسقط الإنذار — والجزئي يبقيه بصافيه',
        () async {
      final fullyReturned =
          await insertRawParty('رد كامل', termDays: 30);
      final partlyReturned =
          await insertRawParty('رد جزئي', termDays: 30);
      final unlinkedReturned =
          await insertRawParty('رد يتيم كامل', termDays: 30);
      final anchorFresh = await insertRawParty('مرساة حديثة', termDays: 30);
      final heldCovered = await insertRawParty('مغطى معلقاً', termDays: 30);

      // القديم المستحق تجاوز مدته (مرساة 2026-06-01).
      final old1 = await insertPostedSale(fullyReturned, '2026-06-01');
      final old2 = await insertPostedSale(partlyReturned, '2026-06-01');
      // بيعٌ لا يُربط بمردوده: اليتيمة تخصم من صافي الطرف كله فلا
      // يحتاج الاختبار معرّفه — البيع ذاته لازم لخلق الذمة فلا يُحذف.
      await insertPostedSale(unlinkedReturned, '2026-06-01');
      final old4 = await insertPostedSale(anchorFresh, '2026-06-01');
      final old5 = await insertPostedSale(heldCovered, '2026-06-01');

      // مردود كامل مربوط بأصله — الذمة صفت فلا إنذار.
      await insertPostedReturn(fullyReturned, old1, 1000);
      // مردود جزئي مربوط — الباقي 700 ديناً قائماً فيبقى الإنذار.
      await insertPostedReturn(partlyReturned, old2, 300);
      // مردود كامل يتيم (بلا أصل) — يخصم من صافي الطرف كله.
      await insertPostedUnlinkedReturn(db, unlinkedReturned, 1000);
      // القديم رُد كاملاً والحي حديث — المرساة من الحديث فلا تجاوز.
      await insertPostedReturn(anchorFresh, old4, 1000);
      await insertPostedSale(anchorFresh, '2026-11-19');

      // تغطية سند معلق كاملة (ن-02: المعلق يحجز الذمة كالمرحّل) —
      // بالمسار المشروع عبر الحاجز: السند يُنشأ مسودة فتُضاف مطابقته
      // (DQ-0305 تجمّد ما فوق المسودة) ثم يُعلَّق.
      final heldVoucherId =
          await _insertVoucher(db, heldCovered, 'draft');
      await _allocate(db, heldVoucherId, old5, 1000);
      await db.customStatement(
        "UPDATE vouchers SET state = 'held' WHERE id = ?",
        [heldVoucherId],
      );

      final rows = await db.partiesOverPaymentTerm(nowLocal: fixedNow);
      final names = rows.map((r) => r.partyName).toList();
      expect(names, ['رد جزئي'],
          reason: 'الرد الكامل ربطاً ويتيمة يصفّيان الذمة، والقديم '
              'المردود لا يزحزح المرساة، والمعلق يحجز — وبقي الجزئي '
              'بصافي 700');
      expect(rows.single.oldestAgeDays, 171,
          reason: 'المدة حُسبت مرة بتقويم الاستعلام: من 2026-06-01 إلى '
              '2026-11-19 = 171');
      expect(rows.single.termDays, 30);
    });
  });
}

Future<int> _insertGood(DiqqahDatabase db, int unitId) async {
  final sku = 'G-${DateTime.now().microsecondsSinceEpoch}';
  await db.insertItem(
      sku: sku, name: 'صنف $sku', kind: 'good', baseUnitId: unitId,
      purchasePriceMinor: 10000, salePriceMinor: 15000,
      priceCurrencyId: 1);
  return (await db.customSelect(
    'SELECT id FROM items WHERE sku = ?',
    variables: [Variable.withString(sku)],
  ).getSingle())
      .data['id'] as int;
}

Future<void> insertPostedUnlinkedReturn(
    DiqqahDatabase db, int partyId, int totalDoc) async {
  await db.customStatement(
    'INSERT INTO invoices (kind, number, party_id, invoice_date, '
    'due_date, currency_id, fx_rate, total_doc_minor, state, uuid) '
    "VALUES ('sale_return', 'م-ي', ?1, '2026-11-10', NULL, 1, 1, ?2, "
    "'posted', ?3)",
    [partyId, totalDoc, 'unlinked-uuid-$partyId'],
  );
}

Future<int> _insertVoucher(
    DiqqahDatabase db, int partyId, String state) async {
  await db.customStatement(
    'INSERT INTO vouchers (kind, party_id, cash_box_id, voucher_date, '
    'currency_id, fx_rate, amount_doc_minor, state, uuid) '
    "VALUES ('receipt', ?1, 1, '2026-07-01', 1, 1, 1000, ?2, ?3)",
    [partyId, state, 'held-uuid-$partyId'],
  );
  return (await db.customSelect(
    'SELECT id FROM vouchers WHERE uuid = ?',
    variables: [Variable.withString('held-uuid-$partyId')],
  ).getSingle())
      .data['id'] as int;
}

Future<void> _allocate(DiqqahDatabase db, int voucherId, int invoiceId,
    int appliedDoc) async {
  await db.customStatement(
    'INSERT INTO voucher_allocations (voucher_id, invoice_id, '
    'applied_doc_minor, applied_base_minor, uuid) '
    'VALUES (?1, ?2, ?3, ?3, ?4)',
    [voucherId, invoiceId, appliedDoc, 'alloc-uuid-$voucherId-$invoiceId'],
  );
}
