// اختبارات س321 المجالية (موجة «أولاً» من تصحيحات المراجعة المستقلة
// الموحدة v2.00 — عرف بوابات المستشار: اختبار فشل أولاً ثم إصلاح):
//   - ن-32: تجاوز int64 الصامت في توزيع إجمالي الفاتورة على الأسطر
//     (ضربان بلا حرس: gross[i] × discount وgross[i] × totalBase) وفي
//     convertToBaseMinor وwacExitValue — فاتورة سطرين بمجموع 50 مليون
//     بعملة سعرها ضعف الأساسي تلف الأرقام التوزيعية سالبة (الالتفاف
//     مثبت رقمياً: 2.5×10⁹ × 10¹⁰ = 2.5×10¹⁹ خارج النطاق).
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  group('ن-32: الضرب المحروس في التوزيع والتحويل والخروج', () {
    test('البوابة — فاتورة سطرين متساويين (2.5 مليار لكل) بسعر ضعف '
        'الأساسي: التوزيع يظل صحيحاً دقيقاً بلا انعكاس', () {
      // 25,000,000.00 + 25,000,000.00 = 50,000,000.00 بوحدة صغرى
      // 5×10⁹، والسعر 2.0 (لقطة 2,000,000) فالأساسي 10¹⁰ — الضرب
      // التوزيعي 2.5×10⁹ × 10¹⁰ خارج int64.
      final draft = InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '2026-12-13',
        partyId: 1,
        fxRate: 2000000,
        lines: const [
          InvoiceLineDraft(
              itemId: 1, unitId: 1, qtyBase: 1, unitPriceMinor: 2500000000),
          InvoiceLineDraft(
              itemId: 2, unitId: 1, qtyBase: 1, unitPriceMinor: 2500000000),
        ],
      );
      final totals = computeInvoiceTotals(draft);
      expect(totals.subtotalDocMinor, 5000000000);
      expect(totals.totalDocMinor, 5000000000);
      expect(totals.totalBaseMinor, 10000000000,
          reason: '5×10⁹ × 2.0 = 10¹⁰ بالأساسي');
      // كل سطر يحمل نصيبه الصافي كاملاً: الصافي 2.5×10⁹ والأساسي
      // 5×10⁹ — لا انعكاس إشارة ولا اختلال مجموع.
      expect(totals.lines[0].netDocMinor, 2500000000);
      expect(totals.lines[1].netDocMinor, 2500000000);
      expect(totals.lines[0].baseMinor, 5000000000);
      expect(totals.lines[1].baseMinor, 5000000000);
      var sumBase = 0;
      for (final l in totals.lines) {
        sumBase += l.baseMinor;
      }
      expect(sumBase, totals.totalBaseMinor,
          reason: 'مجموع أسطر الأساسي يساوي الإجمالي حرفاً');
    });

    test('البوابة — wacExitValue بمخزون كبير: 5×10⁹ من 10¹⁰ قيمة 2.5×10⁹',
        () {
      // totalValue × qtyOut = 5×10⁹ × 5×10⁹ = 2.5×10¹⁹ خارج int64.
      expect(wacExitValue(5000000000, 10000000000, 5000000000), 2500000000);
      // والصغير المعتاد باقٍ حرفاً (F-047/D-067).
      expect(wacExitValue(1000, 10, 3), 300);
      expect(wacExitValue(1000, 10, 10), 1000);
      expect(wacExitValue(0, 5, 3), 0);
    });

    test('البوابة — convertToBaseMinor بسعر واقعي كبير: 5×10⁹ بسعر '
        '13,456.78 = 67,283,900,000,000', () {
      // 5×10⁹ × 13,456,780,000 = 6.7×10¹⁹ خارج int64.
      expect(convertToBaseMinor(5000000000, 13456780000), 67283900000000);
      // ولسقطة الأساسية المحايد: المبلغ نفسه (D-082).
      expect(convertToBaseMinor(12345, baseCurrencyFxRate), 12345);
    });

    test('التوزيع مع خصم الفاتورة الكبير يبقى مستوياً حرفاً', () {
      final draft = InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-12-13',
        partyId: 1,
        discountRate: 1000,
        lines: const [
          InvoiceLineDraft(
              itemId: 1, unitId: 1, qtyBase: 1, unitPriceMinor: 2000000000),
          InvoiceLineDraft(
              itemId: 2, unitId: 1, qtyBase: 1, unitPriceMinor: 2000000000),
        ],
      );
      final totals = computeInvoiceTotals(draft);
      expect(totals.discountDocMinor, 400000000);
      expect(totals.totalDocMinor, 3600000000);
      var sumNet = 0;
      for (final l in totals.lines) {
        sumNet += l.netDocMinor;
      }
      expect(sumNet, totals.totalDocMinor,
          reason: 'لا غبار تقريب ولا التفاف — المجموع مستوٍ');
      expect(totals.lines[0].netDocMinor, 1800000000);
      expect(totals.lines[1].netDocMinor, 1800000000);
    });
  });

  group('ن-31: خصم السطر يقارن بقيمة السطر قبل الخصم', () {
    InvoiceDraft withLineDiscount(int discountMinor) => InvoiceDraft(
          kind: InvoiceKind.sale,
          dateText: '2026-12-13',
          partyId: 1,
          lines: [
            InvoiceLineDraft(
                itemId: 1,
                unitId: 1,
                qtyBase: 1,
                unitPriceMinor: 100,
                discountMinor: discountMinor),
          ],
        );

    test('البوابة — خصم 49% و51% و60% و100% كلها مقبولة (خطأ الأصل: '
        'كل خصم فوق 50% كان يُرفض)', () {
      // 49 من سطر 100: كان مقبولاً في الأصل — يبقى.
      expect(validateInvoiceDraftStructure(withLineDiscount(49)),
          isNot(contains(isA<InvoiceLineDiscountInvalid>())));
      // 51 و60: كانا مرفوضين (قارن الخصم بما بعد الخصم) — قبول الآن.
      expect(validateInvoiceDraftStructure(withLineDiscount(51)), isEmpty);
      expect(validateInvoiceDraftStructure(withLineDiscount(60)), isEmpty);
      // 100%: تصفية السطر كاملاً مشروعة (بضاعة تالفة، هدية كاملة) —
      // مع سطر ثانٍ سليم فمجموع الفاتورة موجب (قاعدة الصافي قائمة).
      final fullLine = InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-12-13',
        partyId: 1,
        lines: const [
          InvoiceLineDraft(
              itemId: 1,
              unitId: 1,
              qtyBase: 1,
              unitPriceMinor: 100,
              discountMinor: 100),
          InvoiceLineDraft(
              itemId: 2, unitId: 1, qtyBase: 1, unitPriceMinor: 50),
        ],
      );
      expect(
          validateInvoiceDraftStructure(fullLine)
              .where((e) => e is InvoiceLineDiscountInvalid)
              .toList(),
          isEmpty,
          reason: 'خصم السطر الكامل ليس خطأ خصم — الصافي العام 50 موجب');
      // والتجاوز الفعلي: خصم 101 من سطر 100 مرفوض بلا تغيير.
      expect(validateInvoiceDraftStructure(withLineDiscount(101)),
          contains(isA<InvoiceLineDiscountInvalid>()));
      // والسالب مرفوض بلا تغيير.
      expect(validateInvoiceDraftStructure(withLineDiscount(-1)),
          contains(isA<InvoiceLineDiscountInvalid>()));
    });

    test('خصم كامل بمستوى تعبئة: 3 وحدات بـ 60 ليرة وخصم 180 (كل السطر)',
        () {
      final draft = InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-12-13',
        partyId: 1,
        lines: const [
          InvoiceLineDraft(
              itemId: 1,
              unitId: 1,
              qtyBase: 3,
              unitPriceMinor: 60,
              discountMinor: 180),
          InvoiceLineDraft(
              itemId: 2, unitId: 1, qtyBase: 1, unitPriceMinor: 40),
        ],
      );
      expect(
          validateInvoiceDraftStructure(draft)
              .where((e) => e is InvoiceLineDiscountInvalid)
              .toList(),
          isEmpty,
          reason: 'خصم السطر الكامل ليس خطأ خصم — الصافي العام 40 موجب');
      final totals = computeInvoiceTotals(draft);
      expect(totals.lines[0].netDocMinor, 0);
      expect(totals.totalDocMinor, 40);
    });
  });
}
