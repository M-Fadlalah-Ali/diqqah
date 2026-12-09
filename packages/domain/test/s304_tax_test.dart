// اختبارات س304 (الموجة 6 — الدفعة الثالثة ب: الضريبة بحسابها
// الرئيسي الواحد — D-304..D-307/D-314): النسبة معدل سطر على صافيه
// (D-307) — لقطة السطر تدقق بمجال 0..10000، وضريبة السطر على صافيه
// بعد خصمه ونصيبه من خصم الفاتورة بالنصف بعيداً عن الصفر (س7) —
// والمجاميع: الضريبة تجمع لا توزع (مجموع الأسطر هو مجموعها حرفاً)
// والإجمالي المستحق = الصافي + الضريبة (D-314: ما يُطلب من الطرف)،
// وبغياب الضريبة (نسب صفر كما القائم الأوسع — D-306 بلا افتراضات)
// الإجمالي المستحق هو الصافي القائم حرفاً فلا انقلاب بالقائم.
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  InvoiceLineDraft line({
    required int price,
    int qty = 1,
    int discount = 0,
    int taxRate = 0,
  }) =>
      InvoiceLineDraft(
        itemId: 1,
        unitId: 1,
        qtyBase: qty,
        unitPriceMinor: price,
        discountMinor: discount,
        taxRate: taxRate,
      );

  InvoiceDraft draft(
    List<InvoiceLineDraft> lines, {
    int discountRate = 0,
    int? discountFixedDocMinor,
    int fxRate = baseCurrencyFxRate,
  }) =>
      InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-12-09',
        partyId: 1,
        currencyId: 1,
        fxRate: fxRate,
        discountRate: discountRate,
        discountFixedDocMinor: discountFixedDocMinor,
        lines: lines,
      );

  group('س304/D-306: مدقق النسبة — الاسم والنطاق', () {
    test('الاسم الفارغ رفض والنسبة خارج 0..10000 رفض والصفر جائز', () {
      expect(validateTaxRateDraft(const TaxRateDraft(name: ' ', rate100: 500)),
          isNotEmpty, reason: 'الاسم لسان النسبة إلزام');
      expect(
          validateTaxRateDraft(
              const TaxRateDraft(name: 'ضريبة', rate100: 10001)),
          isNotEmpty,
          reason: 'فوق 100% مرفوض');
      expect(
          validateTaxRateDraft(
              const TaxRateDraft(name: 'ضريبة', rate100: -1)),
          isNotEmpty,
          reason: 'السالب مرفوض');
      expect(
          validateTaxRateDraft(const TaxRateDraft(name: 'معفى', rate100: 0)),
          isEmpty,
          reason: 'الصفر جائز: نسبة «معفى» لصنف فوق افتراض قائم');
      expect(
          validateTaxRateDraft(const TaxRateDraft(name: 'ضريبة', rate100: 10000)),
          isEmpty,
          reason: 'حد المئة جائز حده');
    });
  });

  group('س304/D-307: ضريبة السطر — الأساس الخاضع صافي السطر', () {
    test('النصف بعيداً عن الصفر (س7) والصفر محايد', () {
      expect(lineTaxMinor(netDocMinor: 100, rate100: 500), 5);
      expect(lineTaxMinor(netDocMinor: 99, rate100: 500), 5,
          reason: '99×500/10000 = 4.95 → النصف بعيداً عن الصفر 5');
      expect(lineTaxMinor(netDocMinor: 98, rate100: 500), 5,
          reason: '4.9 → 5');
      expect(lineTaxMinor(netDocMinor: 97, rate100: 500), 5,
          reason: '4.85 → النصف 5');
      expect(lineTaxMinor(netDocMinor: 96, rate100: 500), 5,
          reason: '4.8 → 5');
      expect(lineTaxMinor(netDocMinor: 94, rate100: 500), 5,
          reason: '4.7 → 5');
      expect(lineTaxMinor(netDocMinor: 93, rate100: 500), 5,
          reason: '4.65 → النصف 5');
      expect(lineTaxMinor(netDocMinor: 92, rate100: 500), 5,
          reason: '4.6 → 5');
      expect(lineTaxMinor(netDocMinor: 91, rate100: 500), 5,
          reason: '4.55 → النصف بعيداً عن الصفر 5');
      expect(lineTaxMinor(netDocMinor: 90, rate100: 500), 5,
          reason: '4.5 → النصف بعيداً عن الصفر 5');
      expect(lineTaxMinor(netDocMinor: 89, rate100: 500), 4,
          reason: '4.45 → 4');
      expect(lineTaxMinor(netDocMinor: 100, rate100: 0), 0,
          reason: 'نسبة صفر لا ضريبة');
      expect(lineTaxMinor(netDocMinor: 0, rate100: 500), 0,
          reason: 'أساس صفر لا ضريبة');
    });

    test('مدقق البنية يرفق نسبة السطر خارج المجال (لقطة تدقق)', () {
      final errors = validateInvoiceDraftStructure(draft([
        line(price: 100, taxRate: 10001),
      ]));
      expect(
          errors.where((e) => e is InvoiceLineTaxRateInvalid), isNotEmpty,
          reason: 'D-306: النسبة ×100 بمجال 0..10000 قبل أي كتابة');
      final ok = validateInvoiceDraftStructure(draft([
        line(price: 100, taxRate: 10000),
      ]));
      expect(ok.where((e) => e is InvoiceLineTaxRateInvalid), isEmpty,
          reason: 'حد المئة جائز');
    });
  });

  group('س304/D-314: المجاميع — الضريبة تجمع والإجمالي المستحق', () {
    test('بغياب الضريبة الإجمالي المستحق هو الصافي القائم حرفاً', () {
      final t = computeInvoiceTotals(draft([
        line(price: 1000, qty: 3),
        line(price: 500, qty: 2, discount: 100),
      ], discountRate: 1000));
      expect(t.taxDocMinor, 0);
      expect(t.taxBaseMinor, 0);
      expect(t.totalDocMinor, t.subtotalDocMinor - t.discountDocMinor);
      // عين الحساب القائم — لا انقلاب بالقائم الأوسع (D-306: بلا نسب
      // معرّفة فالصفر القائم).
      expect(t.totalDocMinor, 3510,
          reason: 'المجموع 3900 − خصم 10% (390) = 3510 الصافي القائم');
      expect(t.totalBaseMinor, 3510);
    });

    test('ضريبة السطر على صافيه بعد نصيبه من خصم الفاتورة — تجمع لا توزع',
        () {
      // السطران خام كل منهما 2250 (السعر 2500 − خصم السطر 250)
      // فالمجموع 4500 وخصم الفاتورة 10% = 450 — فصافي كل سطر 2025.
      final t = computeInvoiceTotals(draft([
        line(price: 2500, qty: 1, discount: 250, taxRate: 1100),
        line(price: 2500, qty: 1, discount: 250, taxRate: 1100),
      ], discountRate: 1000));
      expect(t.subtotalDocMinor, 4500);
      expect(t.discountDocMinor, 450);
      // 11% على صافي 2025 = 222.75 → النصف بعيداً عن الصفر 223 لكل سطر.
      expect(t.lines[0].netDocMinor, 2025);
      expect(t.lines[0].taxDocMinor, 223);
      expect(t.lines[1].netDocMinor, 2025);
      expect(t.lines[1].taxDocMinor, 223);
      expect(t.taxDocMinor, 446, reason: 'مجموع أسطرها حرفاً — لا توزيع');
      expect(t.totalDocMinor, 4050 + 446,
          reason: 'الإجمالي المستحق = الصافي + الضريبة (D-314)');
      expect(t.totalBaseMinor, 4050 + 446);
    });

    test('الضريبة بعملة أجنبية — مكافؤ أساسها بلقطة المستند', () {
      final t = computeInvoiceTotals(draft([
        line(price: 1000, qty: 1, taxRate: 500),
      ], fxRate: 1500000));
      expect(t.taxDocMinor, 50, reason: '5% على 1000 دولار');
      expect(t.taxBaseMinor, 75, reason: '50 × 1.5 = 75 بالأساسية');
      expect(t.totalDocMinor, 1050);
      expect(t.totalBaseMinor, 1575, reason: '1050 × 1.5 = 1575');
    });

    test('ضريبة السطر الحر كسطر البضاعة — معدل السطر عام', () {
      final t = computeInvoiceTotals(draft([
        InvoiceLineDraft(
          itemId: 0,
          unitId: 0,
          qtyBase: 1,
          unitPriceMinor: 2000,
          isFree: true,
          description: 'خدمة عرض',
          taxRate: 500,
        ),
      ]));
      expect(t.taxDocMinor, 100, reason: 'D-307: معدل السطر للحر كغيره');
      expect(t.totalDocMinor, 2100);
    });
  });
}
