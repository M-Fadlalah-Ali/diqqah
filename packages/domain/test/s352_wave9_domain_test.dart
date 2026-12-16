// اختبارات س352 المجالية (موجة م9 — المستندات والأوامر والقيود):
// ن-74 فحص التاريخ والسعر والعملة بالأوامر والعروض، ون-63 عدّ أيام
// التقويم الموحد (لا فرق ساعات عبر التوقيت الصيفي)، ون-73 ولسان
// سند الأساسية بلقطة الأساس، ون-77 ولسان نوع مقابل الإخراج.
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  // ═══ ن-74: الأوامر — التاريخ والسعر والعملة ══════════════════════
  group('ن-74 — مدقق الأوامر: تاريخ حقيقي وسعر موجب وعملة معروفة',
      () {
    OrderLineSpec line({int price = 5000}) => OrderLineSpec(
          itemId: 1,
          unitId: 1,
          qty: 2,
          qtyBase: 2,
          unitPriceMinor: price,
        );

    OrderSpec specOf(
            {String orderDate = '2026-03-10',
            String? expectedDate,
            int price = 5000,
            int currencyId = 1}) =>
        OrderSpec(
          direction: OrderDirection.sale,
          partyId: 7,
          orderDate: orderDate,
          expectedDate: expectedDate,
          currencyId: currencyId,
          lines: [line(price: price)],
        );

    test('تاريخ أمر وهمي «2026-02-31» مرفوض بلسانه الصريح', () {
      final errors = validateOrderSpec(specOf(orderDate: '2026-02-31'));
      expect(errors.whereType<OrderDateInvalid>(), hasLength(1));
      // ن-74 عين ن-66: فبرائر غير الكبيس بطوله — 30 يوماً فحسب.
      expect(errors.whereType<OrderDateInvalid>().single.dateText,
          '2026-02-31');
    });

    test('تاريخ التوريد المتوقع الوهمي مرفوض — والفراغ صادق', () {
      expect(
          validateOrderSpec(specOf(expectedDate: '2026-02-31'))
              .whereType<OrderExpectedDateInvalid>(),
          hasLength(1));
      expect(
          validateOrderSpec(specOf(expectedDate: '2026-04-01'))
              .whereType<OrderExpectedDateInvalid>(),
          isEmpty,
          reason: 'الفراغ أو التاريخ الحقيقي يمر');
    });

    test('سعر مرجعي سالب مرفوض (روح س6) — والصفر «بلا سعر» يمر', () {
      expect(
          validateOrderSpec(specOf(price: -5))
              .whereType<OrderPriceInvalid>(),
          hasLength(1));
      expect(validateOrderSpec(specOf(price: 0)), isEmpty);
    });

    test('سعر فوق سقف ن-70 مرفوض بلسانه — والسقف نفسه يمر', () {
      expect(
          validateOrderSpec(specOf(price: kMaxInvoiceLinePriceMinor + 1))
              .whereType<OrderPriceAboveCeiling>(),
          hasLength(1));
      expect(
          validateOrderSpec(specOf(price: kMaxInvoiceLinePriceMinor)),
          isEmpty,
          reason: 'السقف عينه مقبول — الحارس للفوق لا للتمام');
    });

    test('عملة صفرية أو سالبة مرفوضة — والموجبة تمر', () {
      expect(
          validateOrderSpec(specOf(currencyId: 0))
              .whereType<OrderCurrencyInvalid>(),
          hasLength(1));
      expect(
          validateOrderSpec(specOf(currencyId: -1))
              .whereType<OrderCurrencyInvalid>(),
          hasLength(1));
      expect(validateOrderSpec(specOf(currencyId: 2)), isEmpty);
    });

    test('مسودة سليمة كلها تمر بلا أخطاء', () {
      expect(validateOrderSpec(specOf()), isEmpty);
    });
  });

  // ═══ ن-74: العروض — التاريخ والسعر والعملة ═══════════════════════
  group('ن-74 — مدقق العروض: تاريخه الصريح وسعره وعملته', () {
    QuotationSpec quoteOf(
            {String quoteDate = '2026-03-10',
            String? validUntil,
            int price = 5000,
            int currencyId = 1}) =>
        QuotationSpec(
          direction: QuotationDirection.sale,
          partyId: 7,
          quoteDate: quoteDate,
          validUntil: validUntil ?? '2026-03-20',
          currencyId: currencyId,
          lines: [
            QuotationLineSpec(
                itemId: 1, unitId: 1, qty: 2, qtyBase: 2,
                unitPriceMinor: price),
          ],
        );

    test('تاريخ عرض وهمي مرفوض بلسانه هو — لا بقناع الصلاحية وحدها',
        () {
      final errors = validateQuotationSpec(quoteOf(quoteDate: '2026-02-31'));
      expect(errors.whereType<QuotationDateInvalid>(), hasLength(1));
      // والصلاحية تُعجز عن الحساب من تاريخ لم يوجد فيصحّ خطؤها معه —
      // أما العلّة فمسمّاة باسمها لا مختفية خلف قناع الصلاحية وحده.
      expect(errors.whereType<QuotationValidityInvalid>(), hasLength(1));
    });

    test('سعر معروض سالب مرفوض — وفوق السقف بلسانه', () {
      expect(
          validateQuotationSpec(quoteOf(price: -1))
              .whereType<QuotationPriceInvalid>(),
          hasLength(1));
      expect(
          validateQuotationSpec(
                  quoteOf(price: kMaxInvoiceLinePriceMinor + 1))
              .whereType<QuotationPriceAboveCeiling>(),
          hasLength(1));
    });

    test('عملة صفرية مرفوضة — والسليم كله يمر', () {
      expect(
          validateQuotationSpec(quoteOf(currencyId: 0))
              .whereType<QuotationCurrencyInvalid>(),
          hasLength(1));
      expect(validateQuotationSpec(quoteOf()), isEmpty);
    });
  });

  // ═══ ن-63: أيام التقويم الموحدة ═══════════════════════════════════
  group('ن-63 — عدّ التقويم لا جمع الساعات', () {
    test('عدد الأيام عبر الشهور والسنة الكبيسة بتقويم صادق', () {
      expect(calendarDaysBetween('2026-02-28', '2026-03-01'), 1,
          reason: 'فبرائر غير الكبيس بطوله — 28 آخره');
      expect(calendarDaysBetween('2028-02-28', '2028-03-01'), 2,
          reason: 'كبيسة — 29 يومه فبينهما يومان');
      expect(calendarDaysBetween('2026-12-31', '2027-01-01'), 1);
      expect(calendarDaysBetween('2026-06-01', '2026-11-19'), 171,
          reason: 'عين رقم المتابعات القائم: 30+31+31+30+31+18');
    });

    test('الإضافة التقويمية تربع حدود الشهر والسنة — لا ساعة تزيحها',
        () {
      expect(addCalendarDays('2026-01-31', 1), '2026-02-01');
      expect(addCalendarDays('2026-02-28', 10), '2026-03-10');
      expect(addCalendarDays('2026-12-25', 10), '2027-01-04');
      expect(addCalendarDays('2028-02-28', 2), '2028-03-01');
    });

    test('المعاكس صادق: ما أُضيف يُعَدّ عائداً', () {
      final until = addCalendarDays('2026-03-25', 10);
      expect(until, '2026-04-04');
      expect(validityDaysBetween('2026-03-25', until), 10);
    });

    test('التاريخ الوهمي يُرفض برسالة لا يُطبَّع بالسؤال (ن-66)', () {
      expect(() => calendarDaysBetween('2026-02-31', '2026-03-01'),
          throwsArgumentError);
      expect(() => addCalendarDays('2026-13-01', 1), throwsArgumentError);
    });

    test('انتهاء صلاحية العرض بإضافة تقويمية — لا Duration ساعات',
        () {
      // كان add(Duration(days: 10)) — عبر حدود الساعة قد يهبط 23:00
      // فيزحزح اليوم؛ الإضافة التقويمية يومٌ صادق دوماً.
      expect(computeValidUntil('2026-12-25', 10), '2027-01-04');
      expect(computeValidUntil('2026-02-28', 1), '2026-03-01');
    });
  });

  // ═══ ن-73: لسان لقطة الأساس بسند الأساسية ════════════════════════
  group('ن-73 — سند الأساسية بلقطة الأساس حصراً', () {
    test('الخطأ محمول بلقطته ووصفه يسمّي فرق الصرف الوهمي', () {
      const err = VoucherBaseCurrencyFxRateInvalid(15000000);
      expect(err.fxRate, 15000000);
      expect(describeVoucherValidationError(err),
          contains('فرق صرف وهمياً'));
      expect(describeVoucherValidationError(err), contains('15000000'));
    });

    test('لقطة الأساس نفسها ليست خطأ — فحص البنية لا يعترضها', () {
      final draft = VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '2026-03-10',
        partyId: 1,
        cashBoxId: 1,
        currencyId: 1,
        fxRate: baseCurrencyFxRate,
        amountDocMinor: 5000,
      );
      expect(
          validateVoucherDraftStructure(draft)
              .whereType<VoucherBaseCurrencyFxRateInvalid>(),
          isEmpty,
          reason: 'فحص النوع بجدول العملات شأن المحرك (س-أ1) — البنية '
              'لا تعترض اللقطة الصحيحة');
    });
  });

  // ═══ ن-77: لسان نوع مقابل الإخراج ════════════════════════════════
  group('ن-77 — نوع الحساب المقابل بإذن الإخراج: مصروف حصراً', () {
    test('الخطأ محمول بلسانه ووصفه يسمّي القائمة ويشرح العلّة', () {
      const err = StockDocCounterAccountTypeInvalid(
          'المخزون (113)', 'أصول', direction: 'issue');
      expect(err.accountLabel, 'المخزون (113)');
      expect(err.typeLabel, 'أصول');
      final text = describeStockDocValidationError(err);
      expect(text, contains('مصروف حصراً'));
      expect(text, contains('بلا مقابل مالي'));
      expect(text, contains('إذن الإخراج'));
    });
  });
}
