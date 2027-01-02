// اختبارات س246 — عروض الأسعار بيعاً وشراءً (docs/21 §4 — التخزين):
// ترحيلة v40 المستقلة بعرف F-011، والترقيم عند الإرسال من التسلسل
// السنوي الواحد للجهتين، وآلة الحالات بأربع قواعدها، والفحص الخامل،
// والتحويل المحسوب من الأوامر الحية (لا قيد ولا حركة مخزون إطلاقاً —
// الوعد لا يُقيد).
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'test_dirs_s496.dart';

void main() {
  /// بذر مصغر بنمط اختبارات الطلبات القائمة: وحدة وصنف وزبون ومورد
  /// وسنة مفتوحة — والمعاملات بالقيم نفسها فلا اختلاق.
  Future<(DiqqahDatabase, String, int, int, int)> seed() async {
    final db = DiqqahDatabase.inMemorySyncClose();
    await db.deviceId();
    final year = int.parse(
        (await db.customSelect('SELECT name FROM fiscal_years').get())
            .first
            .data['name'] as String);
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
    final supplierId = await db.insertParty(
        number: '0002',
        name: 'مورد الشرق',
        kind: 'supplier',
        defaultCurrencyId: 1);
    return (db, '$year', oilId, customerId, supplierId);
  }

  /// مسودة عرض ناضجة للدورة الكاملة — الصلاحية 10 أيام (D-264).
  QuotationDraft draftOf(
    QuotationDirection direction,
    String year,
    int itemId,
    int partyId, {
    int qty = 10,
  }) =>
      QuotationDraft(
        direction: direction,
        quoteDate: '$year-03-15',
        validUntil: computeValidUntil('$year-03-15',
            kQuotationDefaultValidityDays),
        partyId: partyId,
        currencyId: 1,
        lines: [
          QuotationLineDraft(
              itemId: itemId,
              unitId: 1,
              qty: qty,
              qtyBase: qty,
              unitPriceMinor: 1000),
        ],
      );

  test('ترحيلة v40: القاعدة الجديدة تولد بالجداول — والقديمة تُرقّى '
      'بعمود المرجع والمحفزات حية', () async {
    // القاعدة الجديدة تولد كاملة (س275/D-298: المخطط صار 42 بعمود
    // خصم الفاتورة المبلغ — وما قبله س272/D-286 بعمودَي وسم العجالة).
    final fresh = DiqqahDatabase.inMemorySyncClose();
    addTearDown(fresh.close);
    expect(fresh.schemaVersion, DiqqahDatabase.schemaVersionValue);
    expect(
        await fresh.customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name IN ('quotations', 'quotation_lines')").get(),
        hasLength(2),
        reason: 'جدولا العروض من أول يوم — عرف F-011');
    expect(
        await fresh.customSelect(
            "SELECT name FROM pragma_table_info('orders') "
            "WHERE name = 'quotation_id'").get(),
        hasLength(1),
        reason: 'عمود المرجع المزدوج من أول يوم');

    // القاعدة القديمة (39) تُرقّى أمامنا.
    final tempDir = Directory.systemTemp.createTempSync('diqqah_v40_mig_');
    // س499: مسجل قبل إغلاقات القواعد فيعمل بعدها (ترتيب teardown عكسي) —
    // وكان المجلد يسرب بلا حذف أصلاً هنا.
    addTearDown(() => deleteTempDirWithRetry(tempDir));
    final dbPath = p.join(tempDir.path, 'migrate40.db');
    final seeded = DiqqahDatabase(filePath: dbPath);
    await seeded.deviceId();
    await seeded.close();
    final raw = sqlite3.open(dbPath);
    raw.execute('PRAGMA user_version = 39');
    raw.dispose();

    final migrated = DiqqahDatabase(filePath: dbPath);
    addTearDown(migrated.close);
    expect(migrated.schemaVersion, DiqqahDatabase.schemaVersionValue);
    expect(
        await migrated.customSelect(
            "SELECT name FROM pragma_table_info('orders') "
            "WHERE name = 'quotation_id'").get(),
        hasLength(1),
        reason: 'العمود ركب بالترحيلة v40 بحرس pragma');
    expect(
        await migrated.customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'trigger' "
            "AND name LIKE 'trg_quotation%'").get(),
        hasLength(6),
        reason: 'المحفزات الستة الحواجز حية بعد الترقية');
  });

  test('الترقيم عند الإرسال — تسلسل سنوي واحد للجهتين (docs/21 §4/2)',
      () async {
    final (db, year, oilId, customerId, supplierId) = await seed();
    addTearDown(db.close);

    final saleQ = await db.createQuotationDraft(
        draftOf(QuotationDirection.sale, year, oilId, customerId));
    final purchaseQ = await db.createQuotationDraft(
        draftOf(QuotationDirection.purchase, year, oilId, supplierId));

    // المسودة بلا رقم — الترقيم لحظة الإرسال حصراً (قاعدة 3).
    final drafts = await db.listQuotations(dateFrom: null, dateTo: null);
    for (final q in drafts) {
      expect(q.number, isEmpty, reason: 'المسودة بلا رقم');
      expect(q.state, 'draft');
    }

    final first = await db.sendQuotation(saleQ);
    final second = await db.sendQuotation(purchaseQ);
    final yy = year.substring(2);
    expect(first, '${yy}000001',
        reason: 'الصيغة D-169 — عدّاد مبطن من 1');
    expect(second, '${yy}000002',
        reason: 'مفتاح واحد للجهتين: عرض الشراء يواصل عدّاد عرض البيع');

    // الإرسال لا يُعاد على المُرسَل — قاعدة 1.
    expect(
      () => db.sendQuotation(saleQ),
      throwsA(isA<QuotationValidationException>()),
      reason: 'لا إرسال لغير المسودة',
    );
  });

  test('قاعدة 2: ما خرج للطرف لا يُمسّ — التجميد والحذف للمسودة حصراً',
      () async {
    final (db, year, oilId, customerId, _) = await seed();
    addTearDown(db.close);

    final qId = await db.createQuotationDraft(
        draftOf(QuotationDirection.sale, year, oilId, customerId));
    await db.sendQuotation(qId);

    expect(
      () => db.updateQuotationDraft(
          qId, draftOf(QuotationDirection.sale, year, oilId, customerId)),
      throwsA(isA<QuotationValidationException>()),
      reason: 'المُرسَل مجمّد — التراج الصحيح وثيقة جديدة',
    );
    expect(
      () => db.deleteQuotationDraft(qId),
      throwsA(isA<QuotationValidationException>()),
      reason: 'المُرسَل لا يحذف — الرفض والانتهاء نهاياته',
    );
    // والقبلول والرفض والتحويل كلها من مكانها الصحيح.
    expect(
      () => db.acceptQuotation(qId),
      returnsNormally,
      reason: 'المُرسَل يُقبل — قال الطرف نعم',
    );
    expect(
      () => db.acceptQuotation(qId),
      throwsA(isA<QuotationValidationException>()),
      reason: 'لا إعادة قبول — الاتفاق سجل مرة',
    );
    expect(
      () => db.rejectQuotation(qId),
      throwsA(isA<QuotationValidationException>()),
      reason: 'المقبول لا يُرفض بعده — لا انتقال إلا أماماً',
    );
  });

  test('قاعدة 4: الفحص الخامل — المُرسَل المنتهي يُقرأ «منتهياً»',
      () async {
    final (db, _, oilId, customerId, _) = await seed();
    addTearDown(db.close);

    // عرض مؤرَّخ خلفياً بصلاحيته المنقضية (قبل 30 يوماً بعشرة أيام صلاحية)
    // — لقطة المستند لا تُمسّ عند الإرسال فالفحص الخامل يتكفل بها.
    final backDate = DateTime.now()
        .subtract(const Duration(days: 30))
        .toIso8601String()
        .substring(0, 10);
    final qId = await db.createQuotationDraft(QuotationDraft(
      direction: QuotationDirection.sale,
      quoteDate: backDate,
      validUntil: computeValidUntil(backDate, 10),
      partyId: customerId,
      currencyId: 1,
      lines: [
        QuotationLineDraft(
            itemId: oilId,
            unitId: 1,
            qty: 10,
            qtyBase: 10,
            unitPriceMinor: 1000),
      ],
    ));
    await db.sendQuotation(qId);

    final rows = await db.listQuotations();
    expect(rows.single.state, 'expired',
        reason: 'القراءة نقلته «منتهياً» لحظتها — قاعدة 4');
    final detail = await db.getQuotationWithLines(qId);
    expect(detail!.$1.state, 'expired');
    expect(
      () => db.prepareQuotationConversion(qId),
      throwsA(isA<QuotationValidationException>()),
      reason: 'المنتهي لا يُحوَّل — والقبول بعده مرفوض (نهاية)',
    );
    expect(
      () => db.acceptQuotation(qId),
      throwsA(isA<QuotationValidationException>()),
      reason: 'مضت صلاحيته بلا جواب — قراءة فقط',
    );
  });

  test('التحويل (D-265): الجزئي لا يغلق العرض — والاكتمال يحوّله، '
      'وإلغاء الابن يعيد كلمته', () async {
    final (db, year, oilId, customerId, _) = await seed();
    addTearDown(db.close);

    final qId = await db.createQuotationDraft(
        draftOf(QuotationDirection.sale, year, oilId, customerId));
    await db.sendQuotation(qId);
    await db.acceptQuotation(qId);

    // لا تحويل من غير المقبول رُبّ مرة — والقبول تم: التحويل جزئي
    // بأمر يأخذ نصف الوعد (5 من 10).
    final child1 = await db.createOrderDraft(OrderDraft(
      direction: OrderDirection.sale,
      orderDate: '$year-03-16',
      partyId: customerId,
      quotationId: qId,
      lines: [
        OrderLineDraft(
            itemId: oilId,
            unitId: 1,
            qty: 5,
            qtyBase: 5,
            unitPriceMinor: 1000),
      ],
    ));
    var preview = await db.prepareQuotationConversion(qId);
    expect(preview.quotation.state, 'accepted',
        reason: 'الجزئي لا يغلق العرض — يبقى مقبولاً (docs/21 §3/1)');
    expect(preview.conversion.single.convertedQtyBase, 5);
    expect(preview.conversion.single.remainingQtyBase, 5);

    // الأبناء والأصل — المرجع المزدوج محسوباً.
    final children = await db.quotationChildOrders(qId);
    expect(children, hasLength(1));
    expect(children.single.state, 'draft');
    expect(await db.quotationNumberOf(qId), isNotNull);

    // اكتمال التحويل بأمر ثانٍ يأخذ الباقي — فيصير «محوَّلاً» نهائياً.
    await db.createOrderDraft(OrderDraft(
      direction: OrderDirection.sale,
      orderDate: '$year-03-17',
      partyId: customerId,
      quotationId: qId,
      lines: [
        OrderLineDraft(
            itemId: oilId,
            unitId: 1,
            qty: 5,
            qtyBase: 5,
            unitPriceMinor: 1000),
      ],
    ));
    final after = await db.getQuotationWithLines(qId);
    expect(after!.$1.state, 'converted',
        reason: 'حُوِّل آخر بنده فصار «محوَّلاً» نهائياً — بيد المحرك');
    expect(
      () => db.prepareQuotationConversion(qId),
      throwsA(isA<QuotationValidationException>()),
      reason: 'المحوَّل نهاية — لا تحويل بعده',
    );

    // وإلغاء الابن بعد الاكتمال لا يوقظ النهائي (قاعدة 1) — والملغاة
    // لا تُحسب تحويلاً.
    await db.cancelOrder(child1);
    expect(
      () => db.prepareQuotationConversion(qId),
      throwsA(isA<QuotationValidationException>()),
      reason: 'المحوَّل طرف نهائي — إلغاء الابن لا يرجعه',
    );
    // وعرضٌ آخر يقيم على «مقبول»: إلغاء ابنه يرد المتبقي له.
    final q2 = await db.createQuotationDraft(
        draftOf(QuotationDirection.sale, year, oilId, customerId,
            qty: 8));
    await db.sendQuotation(q2);
    await db.acceptQuotation(q2);
    final child2 = await db.createOrderDraft(OrderDraft(
      direction: OrderDirection.sale,
      orderDate: '$year-03-18',
      partyId: customerId,
      quotationId: q2,
      lines: [
        OrderLineDraft(
            itemId: oilId, unitId: 1, qty: 8, qtyBase: 8,
            unitPriceMinor: 1000),
      ],
    ));
    var q2After = await db.getQuotationWithLines(q2);
    expect(q2After!.$1.state, 'converted', reason: 'اكتمل فحُوِّل');
    await db.cancelOrder(child2);
    q2After = await db.getQuotationWithLines(q2);
    expect(q2After!.$1.state, 'converted',
        reason: 'النهاية لا تتحرك — قرار المالك أن الوعد انتهى');
  });

  test('إغلاق التحويل بكلمة صريحة — «محوَّل» ولو بقي متبقٍ (docs/21 '
      '§3/1)', () async {
    final (db, year, oilId, customerId, _) = await seed();
    addTearDown(db.close);

    final qId = await db.createQuotationDraft(
        draftOf(QuotationDirection.sale, year, oilId, customerId));
    await db.sendQuotation(qId);
    await db.acceptQuotation(qId);
    await db.markQuotationConverted(qId);

    final after = await db.getQuotationWithLines(qId);
    expect(after!.$1.state, 'converted',
        reason: 'الكلمة الصريحة تحسم — لا تحويل بعدها');
    expect(
      () => db.markQuotationConverted(qId),
      throwsA(isA<QuotationValidationException>()),
      reason: 'النهاية لا تتكرر',
    );
  });

  test('العرض وعد لا التزام — صفر قيود وصفر حركة مخزون طول الدورة',
      () async {
    final (db, year, oilId, customerId, _) = await seed();
    addTearDown(db.close);

    final qId = await db.createQuotationDraft(
        draftOf(QuotationDirection.sale, year, oilId, customerId));
    await db.sendQuotation(qId);
    await db.acceptQuotation(qId);
    await db.createOrderDraft(OrderDraft(
      direction: OrderDirection.sale,
      orderDate: '$year-03-18',
      partyId: customerId,
      quotationId: qId,
      lines: [
        OrderLineDraft(
            itemId: oilId,
            unitId: 1,
            qty: 10,
            qtyBase: 10,
            unitPriceMinor: 1000),
      ],
    ));
    // العرض ذاته لا يُقيد ولا يحرك — الأمر كذلك (س121) — فالرقمان
    // صفر قبل أي فاتورة.
    expect(
        (await db.customSelect('SELECT COUNT(*) AS n FROM moves')
                .getSingle())
            .data['n'],
        0,
        reason: 'لا قيد للعرض ولا لأمره حتى الفاتورة');
    expect(
        (await db.customSelect(
                'SELECT COUNT(*) AS n FROM stock_balances')
                .getSingle())
            .data['n'],
        0,
        reason: 'لا حركة مخزون للعرض');
  });

  test('مدى التاريخ بعقد سجلّي الفواتير والطلبات (D-261) — والقائمة '
      'الكاملة بلا مدى', () async {
    final (db, year, oilId, customerId, _) = await seed();
    addTearDown(db.close);

    await db.createQuotationDraft(
        draftOf(QuotationDirection.sale, year, oilId, customerId));
    final all = await db.listQuotations();
    expect(all, hasLength(1));
    expect(all.single.totalDocMinor, 10000,
        reason: 'المجموع بعملته: 10 × 1,000');

    final window = await db.listQuotations(
        dateFrom: '$year-04-01', dateTo: '$year-04-30');
    expect(window, isEmpty, reason: 'العرض بآذار والنافذة نيسان');
    expect(
      () => db.listQuotations(dateFrom: '$year-04-01'),
      throwsA(isA<ReportValidationException>()),
      reason: 'نصف الزوج خطأ إدخال — عرف مدى الفواتير حرفاً',
    );
  });
}
