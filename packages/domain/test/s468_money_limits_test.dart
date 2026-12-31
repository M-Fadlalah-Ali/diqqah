import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س468 (حدّا المال بموافقة المالك): سقف الكتابة 999 تريليون
/// (15 خانة صحيحة) وحارس التخزين 2⁵³−1 — مستقلان طبقتين: ما يقبلُه
/// الكتابةَ قد يرفضه التخزين بخطأ مسمّى. والقيمة الواحدة 300.5 واحدة
/// بدقة عملتها: تخزين صحيح دقيق بلا تقريب ولا انزياح.
void main() {
  test('الحدان بدقتهما: 15 خانة كتابة و2⁵³−1 تخزيناً', () {
    expect(kMoneyWholeDigitsMax, 15, reason: 'س468: سقف الكتابة 999 تريليون');
    expect(kMoneyMinorSafeLimit, 9007199254740991,
        reason: 'س468: حارس التخزين 2⁵³−1');
  });

  test('القيمة الواحدة بدقة عملتها: 300.5 واحدة أينما كانت عملتها', () {
    // 300.5 ليرة (خانتان): 30050 قروشاً — و300.5 دينار (ثلاث): 300500
    // فلساً — القيمة ذاتها «ثلاثمئة ونصف» بدقة عملتها، لا تقريب ولا
    // انزياح (مثال المالك بعينه).
    expect(parseMoneyMinor('300.5', 2), 30050);
    expect(parseMoneyMinor('300.5', 3), 300500);
    expect(parseMoneyMinor('300.50', 2), 30050);
    expect(parseMoneyMinor('300.500', 3), 300500);
    // والعرض يعيد القيمة بلسانها الكامل حرفاً.
    expect(formatMoneyMinor(30050, 2), '300.50');
    expect(formatMoneyMinor(300500, 3), '300.500');
  });

  test('الجمع صحيح حرفاً: أعداد صحيحة لا انزياح فيها أبداً', () {
    // 300.5 + 200.25 = 500.75 — جمع أعداد صحيحة فلا فاصلة عائمة تتسرب.
    final sum = parseMoneyMinor('300.5', 2) + parseMoneyMinor('200.25', 2);
    expect(sum, 50075);
    expect(formatMoneyMinor(sum, 2), '500.75');
  });

  test('ما يقبله الحقل قد يرفضه التخزين — الحارسان مستقلان', () {
    // السقف 999 تريليون: 15 خانة يكتبها الحقل مقبولة.
    final big = parseMoneyMinor('999,999,999,999,999.99', 2);
    expect(big, 99999999999999999, reason: 'س468: الكتابة قُبلت');
    // والتخزين يرفضها بخطأ مسمّى — لليرة حارسها نحو 90 تريليون فقط.
    expect(moneyMinorSafe(big), isFalse,
        reason: 'س468: حارس التخزين يرفض ما فوق 2⁵³−1');
    // وحد الحارس نفسه يقبله.
    expect(moneyMinorSafe(kMoneyMinorSafeLimit), isTrue);
    expect(moneyMinorSafe(kMoneyMinorSafeLimit + 1), isFalse);
    expect(moneyMinorSafe(-kMoneyMinorSafeLimit), isTrue,
        reason: 'س468: السالب (فرق صرف حسابي) داخل الحارس كذلك');
  });
}
