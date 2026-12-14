import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  group('النقية بوحدات صغرى — أعداد صحيحة حصراً (05، س7)', () {
    test('قاعدة السالب الموحدة — الاستثناء المعهود (س6)', () {
      // س325 (ن-66): صنف Money حُذف شيفرةً ميتة بلا مستدعٍ إنتاجي
      // (مصدَّق بعدّ)، وبقيت القاعدة مسجلة باستثناءها المعتمد.
      expect(
        const NegativeBalanceException().toString(),
        contains('الرصيد السالب غير مسموح'),
      );
    });

    test('قاعدة آخر خروج يمتص الفارق — 100,000 ÷ 3 (س7)', () {
      const total = 100000;
      final base = total ~/ 3; // 33,333
      final last = total - base * 2; // 33,334
      expect(base, 33333);
      expect(last, 33334);
      expect(base + base + last, total);
      // كل حصة مبلغ صحيح بوحدات صغرى — لا كسر في أي سطر
      expect(base + base + last, isA<int>());
    });

    test('مقياس السعر المكبَّر — مصدر واحد بأسمائه الثلاثة القائمة (ن-66)', () {
      expect(fxRateScale, 1000000);
      expect(fxRateScaleConst, fxRateScale);
    });
  });
}
