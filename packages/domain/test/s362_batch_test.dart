// اختبارات دفعة س362 المجالية (جولة المالك 2026-12-18):
// 1. سقف قبول صور الأصناف 10 ميغا (كلمته «لنضع لها حداً 10 ميغا») —
//    ما فاقه يُرفض قبل أي فك فلا فحص لملف عملاق أصلاً (تخفيف س-ج1).
// 2. ن-57: ترميز أخطاء العروض بالسجل DQ-0901..0904 وربط استثناءها
//    برموزه (أولوية أخطاء الحالة ثم محتوى المسودة).
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  test('س362: سقف القبول 10 ميغا — ما فاقه يُرفض وما دونه يعبر', () {
    expect(kItemImageAcceptMaxBytes, 10 * 1024 * 1024);
    // فوق السقف بايتة واحدة: رفض فوري بنفس استثناء المحرك ولسانه.
    expect(
      () => ensureItemImageWithinAcceptLimit(
          List.filled(kItemImageAcceptMaxBytes + 1, 0)),
      throwsA(isA<ItemImageException>()),
    );
    // عين السقف يعبر الفحص (بقية فحوص الفك تتولاه لاحقاً) والفرغ كذلك.
    expect(
      () => ensureItemImageWithinAcceptLimit(
          List.filled(kItemImageAcceptMaxBytes, 0)),
      returnsNormally,
    );
    expect(() => ensureItemImageWithinAcceptLimit(const []),
        returnsNormally);
  });

  test('ن-57: أخطاء العروض برموزها — الحسم بأولوية أخطاء الحالة', () {
    expect(
      dqCodeForDomainError(
          const QuotationValidationException([QuotationFrozen()])),
      'DQ-0904',
    );
    expect(
      dqCodeForDomainError(QuotationValidationException(
          [QuotationNotConvertible(QuotationState.sent)])),
      'DQ-0903',
    );
    expect(
      dqCodeForDomainError(QuotationValidationException(
          [QuotationTransitionInvalid(QuotationState.draft, QuotationState.draft)])),
      'DQ-0902',
    );
    expect(
      dqCodeForDomainError(const QuotationValidationException(
          [QuotationLinesRequired(), QuotationPartyRequired()])),
      'DQ-0901',
    );
  });

  test('ن-57: الرموز الأربعة بالسجل حرفاً فتعرفها شاشة التشخيص والمرجع', () {
    for (final code in ['DQ-0901', 'DQ-0902', 'DQ-0903', 'DQ-0904']) {
      expect(diqqahErrorCodeOf(code)?.code, code);
    }
  });
}
