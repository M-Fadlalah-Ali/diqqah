import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// س275: مجموعة المجال — أجوبة تجربة 0.307 (D-296..D-298): تطبيع
/// البحث بالأرقام العربية-الهندية والفارسية (D-297) بالكود والباركود
/// جزءً وامتداداً كاملاً والهاتف، وخصم الفاتورة بالمبلغ حرفاً بتوزيعه
/// النسبي وامتصاص السطر الأخير (D-298) والنسبة عند غياب المبلغ
/// والمدقق بأوجهه وأوصافه، وأساس تكلفة الشراء من التاريخ كله فالبطاقة
/// احتياطاً (D-296).
void main() {
  group('D-297 (س275): تطبيع البحث بالأرقام العربية-الهندية', () {
    test('٠-٩ توحَّد لاتينية والموسعة الفارسية ۰-۹ كذلك', () {
      expect(normalizeArabicForSearch('١٢٣٤'), '1234');
      expect(normalizeArabicForSearch('١٢٣٤'), '1234');
      expect(normalizeArabicForSearch('۰۹'), '09');
      expect(normalizeArabicForSearch('٠٠٠'), '000');
    });

    test('المخلوط بالحروف — الرقم يوحَّد وبقية التطبيع قائم بحرفه', () {
      expect(normalizeArabicForSearch('زيت ١٠٠١'), 'زيت 1001');
      expect(normalizeArabicForSearch('آ٣'), 'ا3',
          reason: 'الهمزة توحَّد والرقم كذلك — لا تعارض');
      expect(normalizeArabicForSearch('ABC-١٢'), 'abc-12',
          reason: 'اللاتيني الصغير قائم والرقم موحَّد');
    });

    test('الكود يجد نصه بأي لوحة — ولا اقتراح زائف بلا مطابقة', () {
      const fields = ItemSearchFields(name: 'زيت المحركات', sku: '1001');
      expect(fields.matchesQuery('١٠٠١'), isTrue,
          reason: 'بكلمة المالك: «البحث بعد الكتابة بالأرقام العربية ١٢٣٤»');
      expect(fields.matchesQuery('1001'), isTrue,
          reason: 'اللوحة اللاتينية بحالها — لا انكسار بالقائم');
      expect(fields.matchesQuery('١٠'), isTrue, reason: 'جزء الكلمة يجد جزء الكود');
      expect(fields.matchesQuery('٩٩٩٩'), isFalse,
          reason: 'بلا مطابقة لا اقتراح زائف');
    });

    test('الباركود جزءً وامتداداً كاملاً — والمطابقة الكاملة بأي لوحة', () {
      const fields = ItemSearchFields(
          name: 'زيت', sku: 'ز-1', barcodes: ['6281000123456']);
      expect(fields.matchesQuery('٦٢٨١٠٠٠'), isTrue,
          reason: 'جزء الرمز يجد نصه بالأرقام العربية-الهندية');
      expect(fields.matchesQuery('٦٢٨١٠٠٠١٢٣٤٥٦'), isTrue,
          reason: 'الرمز كاملاً كذلك');
      expect(
          itemIdByExactBarcode('٦٢٨١٠٠٠١٢٣٤٥٦', {
            7: ['6281000123456']
          }),
          7,
          reason: 'س-132: القارئ الكامل بأي لوحة يجلب الصنف');
      expect(
          itemIdByExactBarcode('6281000123456', {
            7: ['٦٢٨١٠٠٠١٢٣٤٥٦']
          }),
          7,
          reason: 'المرآة: المخزون بأرقام عربية والمكتوب لاتيني');
      expect(
          itemIdByExactBarcode('999', {
            7: ['6281000123456']
          }),
          isNull);
    });

    test('الهاتف والرقم بالتطبيع ذاته — كل حقل على حدة', () {
      const party = PartySearchFields(
          name: 'محمد الخالدي', number: '0053', phone: '0933123456');
      expect(party.matchesQuery('٠٩٣٣١٢٣٤٥٦'), isTrue,
          reason: 'الهاتف بأرقام عربية-هندية يجد اللاتيني المخزون');
      expect(party.matchesQuery('٥٣'), isTrue, reason: 'الرقم جزءً');
      expect(party.matchesQuery('٠٠٩٩'), isFalse);
    });
  });

  group('D-298 (س275): خصم الفاتورة بالمبلغ حرفاً — التوزيع والامتصاص', () {
    final draft = InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '2026-01-01',
      partyId: 5,
      discountFixedDocMinor: 1234,
      lines: [
        InvoiceLineDraft(
            itemId: 1, unitId: 1, qtyBase: 2, unitPriceMinor: 20000),
        InvoiceLineDraft(
            itemId: 2, unitId: 1, qtyBase: 3, unitPriceMinor: 20000),
      ],
    );

    test('المكتوب بالمبلغ يُقيَّد بالمبلغ حرفاً لا تقريباً بنسبة', () {
      final totals = computeInvoiceTotals(draft);
      expect(totals.subtotalDocMinor, 100000);
      expect(totals.discountDocMinor, 1234,
          reason: 'المعروض مطابق المؤزر — لا ترجمة لنسبة');
      expect(totals.totalDocMinor, 98766);
    });

    test('التوزيع نسبي والسطر الأخير يمتص الفارق فتستوي الأسطر حرفاً', () {
      final totals = computeInvoiceTotals(draft);
      // نصيب الأول: 1234 × 40,000 / 100,000 = 493.6 → 494
      expect(totals.lines.first.netDocMinor, 40000 - 494);
      // والأخير يمتص الباقي: 1234 − 494 = 740
      expect(totals.lines.last.netDocMinor, 60000 - 740);
      var sum = 0;
      for (final l in totals.lines) {
        sum += l.netDocMinor;
      }
      expect(sum, totals.totalDocMinor, reason: 'D-067: لا غبار تقريب');
    });

    test('بلا مبلغ موجب فالنسبة القائمة بحرفها — الحصر متبادل', () {
      final rate = InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-01-01',
        partyId: 5,
        discountRate: 1000,
        lines: [
          InvoiceLineDraft(
              itemId: 1, unitId: 1, qtyBase: 2, unitPriceMinor: 20000),
          InvoiceLineDraft(
              itemId: 2, unitId: 1, qtyBase: 3, unitPriceMinor: 20000),
        ],
      );
      expect(computeInvoiceTotals(rate).discountDocMinor, 10000,
          reason: '10% من 100,000 — القائم بحرفه');
      // والمبلغ غير الموجب (صفر) ليس مبلغاً فالنسبة صاحبة الحقل.
      final zeroFixed = InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-01-01',
        partyId: 5,
        discountRate: 500,
        discountFixedDocMinor: 0,
        lines: [
          InvoiceLineDraft(
              itemId: 1, unitId: 1, qtyBase: 1, unitPriceMinor: 10000),
        ],
      );
      expect(computeInvoiceTotals(zeroFixed).discountDocMinor, 500,
          reason: 'صفر ليس مبلغاً موجباً فالنسبة تعمل');
    });
  });

  group('D-298 (س275): مدقق المبلغ — الأوجه الثلاثة بأوصافها', () {
    InvoiceDraft withFixed(int? fixed, {int rate = 0}) => InvoiceDraft(
          kind: InvoiceKind.sale,
          dateText: '2026-01-01',
          partyId: 5,
          discountRate: rate,
          discountFixedDocMinor: fixed,
          lines: [
            InvoiceLineDraft(
                itemId: 1, unitId: 1, qtyBase: 2, unitPriceMinor: 20000),
            InvoiceLineDraft(
                itemId: 2, unitId: 1, qtyBase: 3, unitPriceMinor: 20000),
          ],
        );

    InvoiceDiscountFixedInvalid? fixedError(List<InvoiceValidationError> e) {
      for (final err in e) {
        if (err is InvoiceDiscountFixedInvalid) return err;
      }
      return null;
    }

    test('الموجب دون المجموع وبلا نسبة — سليم لا خطأ', () {
      expect(validateInvoiceDraftStructure(withFixed(1234)), isEmpty);
    });

    test('السالب مرفوض بوصفه', () {
      final errs = validateInvoiceDraftStructure(withFixed(-1));
      final err = fixedError(errs);
      expect(err, isNotNull);
      expect(describeInvoiceValidationError(err!), contains('سالب'));
    });

    test('المجاوِر للمجموع مرفوض بوصفه', () {
      final errs = validateInvoiceDraftStructure(withFixed(100001));
      final err = fixedError(errs);
      expect(err, isNotNull);
      expect(describeInvoiceValidationError(err!), contains('يتجاوز مجموع'));
    });

    test('الاجتماع مع النسبة مرفوض — أحدهما حصراً', () {
      final errs = validateInvoiceDraftStructure(withFixed(1000, rate: 500));
      final err = fixedError(errs);
      expect(err, isNotNull);
      expect(describeInvoiceValidationError(err!),
          contains('أحدهما حصراً'));
    });
  });

  group('D-296 (س275): أساس تكلفة الشراء — التاريخ كله فالبطاقة احتياطاً', () {
    test('متوسط أسعار الشراء الفعلية بمرجحية الكمية من التاريخ كله', () {
      expect(
          purchaseCostBasisMinor(
              purchaseSpendMinor: 100000,
              purchaseQtyBase: 10,
              cardPurchasePriceMinor: 5000),
          10000,
          reason: 'التاريخ أول البطاقة');
    });

    test('بلا تاريخ شراء فسعر البطاقة المرجعي', () {
      expect(
          purchaseCostBasisMinor(
              purchaseSpendMinor: null,
              purchaseQtyBase: 0,
              cardPurchasePriceMinor: 5000),
          5000);
    });

    test('تاريخ بلا كمية لا يقسم — الاحتياط البطاقة', () {
      expect(
          purchaseCostBasisMinor(
              purchaseSpendMinor: 100000,
              purchaseQtyBase: 0,
              cardPurchasePriceMinor: 7000),
          7000,
          reason: 'كمية صفرية (مردود كل التاريخ) لا قسمة عليها');
    });

    test('بلا مصدر معروف فلا تخمين — null', () {
      expect(
          purchaseCostBasisMinor(
              purchaseSpendMinor: null,
              purchaseQtyBase: 0,
              cardPurchasePriceMinor: null),
          isNull);
      expect(
          purchaseCostBasisMinor(
              purchaseSpendMinor: null,
              purchaseQtyBase: 0,
              cardPurchasePriceMinor: 0),
          isNull,
          reason: 'بطاقة بصفر «بلا سعر بعد» ليست مصدراً');
    });

    test('التقريب نصف بعيداً عن الصفر (س7)', () {
      // 95 / 10 = 9.5 → 10
      expect(
          purchaseCostBasisMinor(
              purchaseSpendMinor: 95,
              purchaseQtyBase: 10,
              cardPurchasePriceMinor: 1),
          10);
    });
  });
}
