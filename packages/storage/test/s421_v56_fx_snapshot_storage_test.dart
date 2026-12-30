import 'dart:io';

import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س421 (ب — بأمر المالك «نفّذ ب و د: ترحيلة v56 وادفع لبناء
/// b129 وسد فجوة خريطة الحالة»): ترحيلة v56 — لقطة الصرف للعروض
/// والأوامر بالتخزين:
///
/// - عمود fx_rate بجدولي orders وquotations (NULL خالص — القائم لا
///   لقطة له فلا يُدَّعى له لقطة لم تُخذ) — والرقم الحاكم من الشيفرة 56.
/// - الجسر (قسم 7-11 المؤجل): بذرة التحويل عرض→أمر وبذرة الأمر→فاتورة
///   تحملان اللقطة — فالوعد بعملته سعرُه الذي وُعد به لا الأحدث اليوم.
///
/// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم (اختبار أحمر أولاً).
void main() {
  DiqqahDatabase newDb() =>
      DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);

  Future<(int, int, int)> seed(DiqqahDatabase db) async {
    await db.setCurrentUserId(null);
    final customerId = await db.insertParty(
        number: '0091', name: 'عميل س421', kind: 'customer',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة س421');
    final itemId = await db.insertItem(
        sku: 'S-921', name: 'خدمة س421', kind: 'service',
        baseUnitId: unitId,
        purchasePriceMinor: 25000, salePriceMinor: 40000,
        priceCurrencyId: 1);
    return (customerId, unitId, itemId);
  }

  /// يفتح قاعدة على إصدارها الخام 55 ثم يعيدها بعد فتحها — نمط س366
  /// (VACUUM INTO ثم تخفيض user_version فالفتح يمر بالترحيلة) — مع
  /// إسقاط عمودي اللقطة أولاً (ALTER TABLE DROP COLUMN) فتصير القاعدة
  /// المفرغة حرفاً كالقديم: لا عمود لقطة أصلاً فالترحيلة تضيفه وصفوف
  /// القديم كلها NULL (لا لقطة له فلا تُدَّعى) — محاكاة صادقة لقاعدة
  /// مالك قائمة قبل v56.
  Future<DiqqahDatabase> reopenAt55(DiqqahDatabase seedDb) async {
    final dir = Directory.systemTemp.createTempSync('s421');
    final path = '${dir.path}/v55.db';
    await seedDb.customStatement("VACUUM INTO '$path'");
    await seedDb.close();
    final raw = sqlite3.sqlite3.open(path);
    try {
      raw.execute('ALTER TABLE orders DROP COLUMN fx_rate');
      raw.execute('ALTER TABLE quotations DROP COLUMN fx_rate');
      raw.execute('PRAGMA user_version = 55');
    } finally {
      raw.close();
    }
    final upgraded = DiqqahDatabase(filePath: path);
    addTearDown(upgraded.close);
    return upgraded;
  }

  /// عملة أجنبية ثالثة بالجدول (نمط س323) — يعيد معرفها.
  Future<int> foreignCurrency(DiqqahDatabase db, String code) async {
    await db.customStatement(
        "INSERT INTO currencies (code, name, minor_units, is_base, uuid) "
        "VALUES ('$code', 'عملة س421', 2, 0, 'test-$code')",
    );
    return (await db.customSelect(
            "SELECT id FROM currencies WHERE code = '$code'")
            .getSingle())
        .data['id'] as int;
  }

  test('س421/ترحيلة v56: رقمان حاكمان من الشيفرة — وعمود fx_rate '
      'بجدولي العروض والأوامر', () async {
    final db = newDb();
    addTearDown(db.close);
    expect(DiqqahDatabase.schemaVersionValue, 60,
        reason: 'الرقم الحاكم من الشيفرة — س454 بعرف س387');
    for (final table in const ['orders', 'quotations']) {
      final cols = (await db
              .customSelect("SELECT name FROM pragma_table_info('$table')")
              .get())
          .map((r) => r.data['name'] as String);
      expect(cols, contains('fx_rate'),
          reason: 'عمود اللقطة بجدول $table');
    }
  });

  test('س421/ترحيلة v56: القاعدة القائمة (v55) ترقى بلا كاذبة — '
      'القديم NULL (لا لقطة له فلا تُدَّعى)', () async {
    final db = newDb();
    final (customerId, unitId, itemId) = await seed(db);
    // عرض وأمر قائمان قبل الترقية بعملة أجنبية بلا لقطة (الواقع قبل v56).
    final currencyId = await foreignCurrency(db, 'EUR');
    final quotationId = await db.createQuotationDraft(QuotationDraft(
      direction: QuotationDirection.sale,
      quoteDate: '2026-12-20',
      validUntil: '2026-12-30',
      partyId: customerId,
      currencyId: currencyId,
      lines: [
        QuotationLineDraft(
            itemId: itemId, unitId: unitId, qty: 2, qtyBase: 2,
            unitPriceMinor: 30000),
      ],
    ));
    final orderId = await db.createOrderDraft(OrderDraft(
      direction: OrderDirection.sale,
      orderDate: '2026-12-20',
      partyId: customerId,
      currencyId: currencyId,
      lines: [
        OrderLineDraft(
            itemId: itemId, unitId: unitId, qty: 1, qtyBase: 1,
            unitPriceMinor: 30000),
      ],
    ));

    final upgraded = await reopenAt55(db);
    expect(upgraded.schemaVersion, 60); // س454: v60 بعرف س387
    final qRate = (await upgraded.customSelect(
            'SELECT fx_rate FROM quotations WHERE id = ?',
            variables: [Variable.withInt(quotationId)])
        .getSingle())
        .data['fx_rate'];
    expect(qRate, isNull,
        reason: 'القديم بلا لقطة — لا تُدَّعى له لقطة لم تُخذ');
    final oRate = (await upgraded.customSelect(
            'SELECT fx_rate FROM orders WHERE id = ?',
            variables: [Variable.withInt(orderId)])
        .getSingle())
        .data['fx_rate'];
    expect(oRate, isNull, reason: 'عين العرض — القديم بلا لقطة');
    // والعمود قابل للكتابة بعدها (التعديل يكتب اللقطة).
    await upgraded.customStatement(
        'UPDATE quotations SET fx_rate = 15000000 WHERE id = ?',
        [quotationId]);
    expect(
        (await upgraded
                .customSelect('SELECT fx_rate FROM quotations WHERE id = ?',
                    variables: [Variable.withInt(quotationId)])
                .getSingle())
            .data['fx_rate'],
        15000000);
  });

  test('س421/الجذر المكتشف (ما قبل الجولة): تعديل مسودة العرض يعمل — '
      'زناد الانتقال كان يرفض البقاء مسودة (DQ-0903) خلافاً لقاعدة 2 '
      '«التعديل للمسودة وحدها» (docs/21 §2)', () async {
    final db = newDb();
    addTearDown(db.close);
    final (customerId, unitId, itemId) = await seed(db);
    final quotationId = await db.createQuotationDraft(QuotationDraft(
      direction: QuotationDirection.sale,
      quoteDate: '2026-12-28',
      validUntil: '2027-01-07',
      partyId: customerId,
      lines: [
        QuotationLineDraft(
            itemId: itemId, unitId: unitId, qty: 1, qtyBase: 1,
            unitPriceMinor: 30000),
      ],
    ));
    // التعديل يبقي المسودة مسودة — قاعدة 2: المسودة وحدها حرة التحرير
    // (كان زناد trg_quotations_transition_guard يرفضه بالبند المعيب
    // «OLD = draft AND NEW <> sent» فيكسر التعديل كله من س246 — كُشف
    // بجولة v56 الحمراء وعولج بجذره).
    await db.updateQuotationDraft(
        quotationId,
        QuotationDraft(
          direction: QuotationDirection.sale,
          quoteDate: '2026-12-28',
          validUntil: '2027-01-07',
          partyId: customerId,
          lines: [
            QuotationLineDraft(
                itemId: itemId, unitId: unitId, qty: 2, qtyBase: 2,
                unitPriceMinor: 30000),
          ],
        ));
    final lines = await db.customSelect(
        'SELECT qty_base FROM quotation_lines WHERE quotation_id = ? '
        'ORDER BY id', variables: [Variable.withInt(quotationId)]).get();
    expect((lines.single.data['qty_base'] as num).toInt(), 2,
        reason: 'التعديل كتب سطره — المسودة حرة التحرير');
    // والإرسال بعده صحيح (المسودة → المُرسَل زنادٌ سليم).
    expect(await db.sendQuotation(quotationId), isNotEmpty);
  });

  test('س421/الأمر: اللقطة تُكتب وتُقرأ — والأساسية لقطتها 1,000,000',
      () async {
    final db = newDb();
    addTearDown(db.close);
    final (customerId, unitId, itemId) = await seed(db);
    final currencyId = await foreignCurrency(db, 'EUR');
    final orderId = await db.createOrderDraft(OrderDraft(
      direction: OrderDirection.sale,
      orderDate: '2026-12-28',
      partyId: customerId,
      currencyId: currencyId,
      fxRate: 15000000,
      lines: [
        OrderLineDraft(
            itemId: itemId, unitId: unitId, qty: 1, qtyBase: 1,
            unitPriceMinor: 30000),
      ],
    ));
    final stored = (await db
            .customSelect('SELECT fx_rate FROM orders WHERE id = ?',
                variables: [Variable.withInt(orderId)])
            .getSingle())
        .data['fx_rate'];
    expect(stored, 15000000, reason: 'اللقطة المخزنة كما كُتبت');
    // والأساسية لقطتها الأساس حصراً.
    final baseOrderId = await db.createOrderDraft(OrderDraft(
      direction: OrderDirection.sale,
      orderDate: '2026-12-28',
      partyId: customerId,
      lines: [
        OrderLineDraft(
            itemId: itemId, unitId: unitId, qty: 1, qtyBase: 1,
            unitPriceMinor: 30000),
      ],
    ));
    expect(
        (await db
                .customSelect('SELECT fx_rate FROM orders WHERE id = ?',
                    variables: [Variable.withInt(baseOrderId)])
                .getSingle())
            .data['fx_rate'],
        baseCurrencyFxRate,
        reason: 'الأساسية لقطتها 1,000,000 حرفاً');
  });

  test('س421/الأمر: صف القائمة وبذرة التحويل تحملان اللقطة — فجسر '
      'الأمر→الفاتورة يبذر الفاتورة بسعر وعهده لا الأحدث', () async {
    final db = newDb();
    addTearDown(db.close);
    final (customerId, unitId, itemId) = await seed(db);
    final currencyId = await foreignCurrency(db, 'EUR');
    final orderId = await db.createOrderDraft(OrderDraft(
      direction: OrderDirection.sale,
      orderDate: '2026-12-28',
      partyId: customerId,
      currencyId: currencyId,
      fxRate: 13500000,
      lines: [
        OrderLineDraft(
            itemId: itemId, unitId: unitId, qty: 1, qtyBase: 1,
            unitPriceMinor: 30000),
      ],
    ));
    await db.confirmOrder(orderId);

    final rows = await db.listOrders(direction: OrderDirection.sale);
    expect(rows.first.fxRate, 13500000,
        reason: 'صف القائمة يحمل اللقطة');
    final preview = await db.prepareOrderConversion(orderId);
    expect(preview.order.fxRate, 13500000,
        reason: 'بذرة الأمر→فاتورة تحمل اللقطة — جسر الوعد');
  });

  test('س421/العرض: اللقطة تُكتب وتُقرأ بالقائمة وبذرة التحويل '
      'عرض→أمر — والتعديل يحدّثها', () async {
    final db = newDb();
    addTearDown(db.close);
    final (customerId, unitId, itemId) = await seed(db);
    final currencyId = await foreignCurrency(db, 'EUR');
    final quotationId = await db.createQuotationDraft(QuotationDraft(
      direction: QuotationDirection.sale,
      quoteDate: '2026-12-28',
      validUntil: '2027-01-07',
      partyId: customerId,
      currencyId: currencyId,
      fxRate: 15000000,
      lines: [
        QuotationLineDraft(
            itemId: itemId, unitId: unitId, qty: 2, qtyBase: 2,
            unitPriceMinor: 30000),
      ],
    ));
    expect(
        (await db
                .customSelect('SELECT fx_rate FROM quotations WHERE id = ?',
                    variables: [Variable.withInt(quotationId)])
                .getSingle())
            .data['fx_rate'],
        15000000);

    // التعديل يحدّث اللقطة (المسودة حرة التحرير — قاعدة 2).
    await db.updateQuotationDraft(
        quotationId,
        QuotationDraft(
          direction: QuotationDirection.sale,
          quoteDate: '2026-12-28',
          validUntil: '2027-01-07',
          partyId: customerId,
          currencyId: currencyId,
          fxRate: 14100000,
          lines: [
            QuotationLineDraft(
                itemId: itemId, unitId: unitId, qty: 2, qtyBase: 2,
                unitPriceMinor: 30000),
          ],
        ));
    expect(
        (await db
                .customSelect('SELECT fx_rate FROM quotations WHERE id = ?',
                    variables: [Variable.withInt(quotationId)])
                .getSingle())
            .data['fx_rate'],
        14100000,
        reason: 'التعديل يحدّث اللقطة');

    final rows = await db.listQuotations(direction: QuotationDirection.sale);
    expect(rows.first.fxRate, 14100000, reason: 'صف القائمة يحمل اللقطة');
    final withLines = await db.getQuotationWithLines(quotationId);
    expect(withLines!.$1.fxRate, 14100000, reason: 'التفصيل يحمل اللقطة');
    // التحويل للمقبول حصراً (docs/21 §2) — فتُرسَل فتُقبَل ثم تُبذر.
    await db.sendQuotation(quotationId);
    await db.acceptQuotation(quotationId);
    final preview = await db.prepareQuotationConversion(quotationId);
    expect(preview.quotation.fxRate, 14100000,
        reason: 'بذرة العرض→أمر تحمل اللقطة — جسر الوعد');
  });

  test('س421/الأمر: مدقق التخزين يرفض لقطة صفر بعملة أجنبية — '
      'وعين الفاتورة برسالة صريحة', () async {
    final db = newDb();
    addTearDown(db.close);
    final (customerId, unitId, itemId) = await seed(db);
    final currencyId = await foreignCurrency(db, 'EUR');
    expect(
        () => db.createOrderDraft(OrderDraft(
              direction: OrderDirection.sale,
              orderDate: '2026-12-28',
              partyId: customerId,
              currencyId: currencyId,
              fxRate: 0,
              lines: [
                OrderLineDraft(
                    itemId: itemId, unitId: unitId, qty: 1, qtyBase: 1,
                    unitPriceMinor: 30000),
              ],
            )),
        throwsA(isA<OrderValidationException>().having(
            (e) => e.errors, 'errors',
            contains(isA<OrderFxRateInvalid>()))));
  });
}
