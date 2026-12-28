// اختبارات س421 (ب — بأمر المالك «نفّذ ب و د: ترحيلة v56 وادفع لبناء b129
// وسد فجوة خريطة الحالة»): لقطة الصرف للعروض والأوامر — الوحدة بالمجال.
//
// القاعدة (قسم 7-11 من السجل المؤقت): العرض والأمر لا fx_rate لهما
// والجسر عرض→أمر→فاتورة بالسعر الأحدث اليوم — فترحيلة v56 تمنحهما
// اللقطة ذاتها التي للفاتورة (F-122/D-082: موجبة، والأساسية 1,000,000
// حصراً بعملتها).
//
// كُتبت حمراء قبل التنفيذ بعرف الدفعات القائم.
library;

import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

OrderSpec _orderSpec({int currencyId = 1, int fxRate = baseCurrencyFxRate}) =>
    OrderSpec(
      direction: OrderDirection.sale,
      orderDate: '2026-12-28',
      partyId: 7,
      lines: [
        OrderLineSpec(itemId: 1, unitId: 1, qty: 2, qtyBase: 2),
      ],
      currencyId: currencyId,
      fxRate: fxRate,
    );

QuotationSpec _quotationSpec(
        {int currencyId = 1, int fxRate = baseCurrencyFxRate}) =>
    QuotationSpec(
      direction: QuotationDirection.sale,
      quoteDate: '2026-12-28',
      validUntil: '2027-01-07',
      partyId: 7,
      lines: [
        QuotationLineSpec(itemId: 1, unitId: 1, qty: 2, qtyBase: 2),
      ],
      currencyId: currencyId,
      fxRate: fxRate,
    );

void main() {
  test('س421/أمر: اللقطة موجبة — صفر أو سالب مرفوض (عين الفاتورة D-082)',
      () {
    final errors = validateOrderSpec(
        _orderSpec(currencyId: 2, fxRate: 0));
    expect(errors, contains(isA<OrderFxRateInvalid>()));
    final errorsNeg = validateOrderSpec(
        _orderSpec(currencyId: 2, fxRate: -5));
    expect(errorsNeg, contains(isA<OrderFxRateInvalid>()));
  });

  test('س421/أمر: الأساسية لقطتها 1,000,000 حصراً — لا لقطة أجنبية '
      'بعملة الأساس (هوية D-082)', () {
    final errors = validateOrderSpec(
        _orderSpec(currencyId: 1, fxRate: 15000000));
    expect(errors, contains(isA<OrderFxRateInvalid>()));
    // والقيمة الصحيحة تمر.
    expect(
        validateOrderSpec(_orderSpec(currencyId: 1)), isEmpty);
  });

  test('س421/أمر: الأجنبية بلقطة موجبة سليمة تمر — والافتراضي '
      'الأساسية', () {
    expect(
        validateOrderSpec(_orderSpec(currencyId: 2, fxRate: 15000000)),
        isEmpty);
    // الافتراض لقطة الأساسية (نمط InvoiceDraft حرفاً).
    expect(_orderSpec().fxRate, baseCurrencyFxRate);
  });

  test('س421/عرض: اللقطة موجبة — صفر مرفوض (عين الفاتورة D-082)',
      () {
    final errors = validateQuotationSpec(
        _quotationSpec(currencyId: 2, fxRate: 0));
    expect(errors, contains(isA<QuotationFxRateInvalid>()));
  });

  test('س421/عرض: الأساسية لقطتها 1,000,000 حصراً — والأجنبية '
      'الموجبة تمر', () {
    expect(
        validateQuotationSpec(
            _quotationSpec(currencyId: 1, fxRate: 15000000)),
        contains(isA<QuotationFxRateInvalid>()));
    expect(
        validateQuotationSpec(
            _quotationSpec(currencyId: 2, fxRate: 15000000)),
        isEmpty);
    expect(_quotationSpec().fxRate, baseCurrencyFxRate);
  });
}
