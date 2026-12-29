import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س443 (التحسينان المعتمدان — الجوابان 5 و7): الإجمالي
/// التقديري بمراكز العملات (النقد + المستحق لك − المستحق عليك
/// بالأساس) — وتقادم آخر سعر (ثلاثة أيام).
void main() {
  test('الإجمالي التقديري: النقد + المستحق لك − المستحق عليك', () {
    const row = CurrencyPositionRow(
      currencyId: 2,
      code: 'USD',
      name: 'دولار أمريكي',
      isBase: false,
      boxesCount: 2,
      boxesBaseMinor: 1000000,
      openInvoicesCount: 3,
      openReceivableDocMinor: 5000,
      openReceivableBaseMinor: 75000000,
      openPayableDocMinor: 2000,
      openPayableBaseMinor: 30000000,
    );
    expect(row.estimatedNetBaseMinor, 1000000 + 75000000 - 30000000);
  });

  test('الإجمالي التقديري بالسالب يمر كما هو (رصيد صندوق سالب واقع)', () {
    const row = CurrencyPositionRow(
      currencyId: 2,
      code: 'USD',
      name: 'دولار أمريكي',
      isBase: false,
      boxesCount: 1,
      boxesBaseMinor: -50000,
      openInvoicesCount: 0,
      openReceivableDocMinor: 0,
      openReceivableBaseMinor: 0,
      openPayableDocMinor: 0,
      openPayableBaseMinor: 20000,
    );
    expect(row.estimatedNetBaseMinor, -70000);
  });

  test('isRateStale: أقدم من ثلاثة أيام متقادم — والحديث لا', () {
    final today = DateTime.now();
    String isoDaysAgo(int days) {
      final d = today.subtract(Duration(days: days));
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';
    }

    expect(
        isRateStale(ExchangeRateEntry(
            currencyId: 2, date: isoDaysAgo(5), rateToBase: 15000000000)),
        isTrue,
        reason: 'س443: خمسة أيام متقادمة');
    expect(
        isRateStale(ExchangeRateEntry(
            currencyId: 2, date: isoDaysAgo(1), rateToBase: 15000000000)),
        isFalse,
        reason: 'س443: البارحة حديث');
    expect(isRateStale(null), isFalse, reason: 'بلا سعر شأن آخر');
    expect(
        isRateStale(ExchangeRateEntry(
            currencyId: 2, date: 'not-a-date', rateToBase: 15000000000)),
        isFalse,
        reason: 'تاريخ فاسد لا يُبنَّه');
  });
}
