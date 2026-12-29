import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س441 (بند الدولرة الثاني): حساب المجال النقي لمعاينة
/// إعادة التقييم — الأهداف والفروق والصافي باتجاهاته، وبلا سعر لا
/// أسطر (صدق العرض).
void main() {
  test('صندوق بموضع أصلي: الهدف بالسعر الجديد والفرق موجباً', () {
    final r = computeFxRevalCurrency(FxRevalCurrencyInput(
      currencyId: 2,
      code: 'USD',
      rateToBase: 16000 * fxRateScale,
      rateDate: '2026-03-12',
      boxes: const [
        FxRevalBoxInput(
            boxId: 5,
            accountId: 9,
            nativeDocMinor: 10000,
            movementBaseMinor: 150000000),
      ],
      parties: const [],
    ));
    expect(r.boxLines, hasLength(1));
    final b = r.boxLines.single;
    expect(b.targetBaseMinor, 160000000);
    expect(b.diffMinor, 10000000);
    expect(r.netDebitMinor, 10000000);
  });

  test('هبوط السعر: الفرق سالباً (خسارة) وصافٍ مدين سالباً', () {
    final r = computeFxRevalCurrency(FxRevalCurrencyInput(
      currencyId: 2,
      code: 'USD',
      rateToBase: 14000 * fxRateScale,
      rateDate: '2026-03-12',
      boxes: const [
        FxRevalBoxInput(
            boxId: 5,
            accountId: 9,
            nativeDocMinor: 10000,
            movementBaseMinor: 150000000),
      ],
      parties: const [],
    ));
    expect(r.boxLines.single.diffMinor, -10000000);
    expect(r.netDebitMinor, -10000000);
  });

  test('مدين ودائن معاً: المدين يزيد الصافي المدين والدائن ينقصه', () {
    final r = computeFxRevalCurrency(FxRevalCurrencyInput(
      currencyId: 2,
      code: 'USD',
      rateToBase: 16000 * fxRateScale,
      rateDate: '2026-03-12',
      boxes: const [],
      parties: const [
        FxRevalPartyInput(
            partyId: 1,
            isReceivable: true,
            openDocMinor: 10000,
            openBaseMinor: 150000000),
        FxRevalPartyInput(
            partyId: 2,
            isReceivable: false,
            openDocMinor: 5000,
            openBaseMinor: 75000000),
      ],
    ));
    // المدين: 100$×16,000 − 150,000,000 = +10,000,000 — والدائن:
    // 50$×16,000 − 75,000,000 = +5,000,000 (التزام أعلى فينقص الصافي)
    // — فالصافي 10,000,000 − 5,000,000 = 5,000,000.
    expect(r.partyLines, hasLength(2));
    expect(r.partyLines[0].diffMinor, 10000000);
    expect(r.partyLines[1].diffMinor, 5000000);
    expect(r.netDebitMinor, 5000000);
  });

  test('تساوي الهدف بالدفتري: لا سطر ولا صافٍ', () {
    final r = computeFxRevalCurrency(FxRevalCurrencyInput(
      currencyId: 2,
      code: 'USD',
      rateToBase: 15000 * fxRateScale,
      rateDate: '2026-03-12',
      boxes: const [
        FxRevalBoxInput(
            boxId: 5,
            accountId: 9,
            nativeDocMinor: 10000,
            movementBaseMinor: 150000000),
      ],
      parties: const [],
    ));
    expect(r.boxLines, isEmpty);
    expect(r.netDebitMinor, 0);
  });

  test('بلا سعر: لا أسطر ولا صافٍ ولا hasRate', () {
    final r = computeFxRevalCurrency(FxRevalCurrencyInput(
      currencyId: 2,
      code: 'USD',
      rateToBase: null,
      rateDate: null,
      boxes: const [
        FxRevalBoxInput(
            boxId: 5,
            accountId: 9,
            nativeDocMinor: 10000,
            movementBaseMinor: 150000000),
      ],
      parties: const [],
    ));
    expect(r.hasRate, isFalse);
    expect(r.boxLines, isEmpty);
    expect(r.netDebitMinor, 0);
  });
}
