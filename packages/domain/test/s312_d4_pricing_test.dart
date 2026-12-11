// اختبارات س312 المجال النقي (د4 — طابور ما بعد الهوية المعتمد
// 2026-12-10: زر «إدراج البذور الشائعة» والتقريب لكل شريحة):
//   - محرك التقريب: الخطوة والاتجاه (أقرب/أعلى/أدنى/بلا) فوق المشتق
//     النسبي — بالصيغة المضاعفة فالنصف الصحيح نصفٌ بعيد عن الصفر عرف س7.
//   - المدقق: الاتجاه 0..3 والخطوة موجبة حين يقوم الاتجاه وحرة حين
//     «بلا» — والسالب مرفوض في الحالين.
//   - البذور: الخمس بأسماء الطابور حرفاً ومراسيها الموثقة (مفرق 100
//     وجملة 90 وخاص 110) — واجتهاد الدفعة لنصف جملة 95 وعرض خاص 85
//     معروض للتصويب لا قيد.
//   - بذور الضريبة: «معفى» الموثقة واجتهاد الدفعة (15 و5) — سليمة
//     بالمدقق القائم.
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  group('س312/د4: محرك التقريب — الخطوة والاتجاه', () {
    test('بلا اتجاه (صفر) أو بلا خطوة: السعر المشتق كما هو حرفاً', () {
      expect(
          tierPriceMinor(
              basePriceMinor: 19999, rate100: 9000),
          17999,
          reason: 'القائم حرفاً بلا وسيطين (توافق خلفي عين س305)');
      expect(
          tierPriceMinor(
              basePriceMinor: 19999, rate100: 9000, roundMode: 1),
          17999,
          reason: 'اتجاه بلا خطوة: لا تقريب (الخطوة صفر)');
      expect(
          tierPriceMinor(
              basePriceMinor: 19999, rate100: 9000, roundStepMinor: 500),
          17999,
          reason: 'خطوة بلا اتجاه: لا تقريب (الاتجاه «بلا»)');
    });

    test('أقرب — بمضاعفات الخطوة والنصف بعيداً عن الصفر (عرف س7)', () {
      // 19,999 × 90% = 17,999.1 → 17,999 — ثم التقريب:
      expect(
          tierPriceMinor(
              basePriceMinor: 19999,
              rate100: 9000,
              roundStepMinor: 500,
              roundMode: 1),
          18000,
          reason: '17,999 أقرب مضاعف للخمس مئة هو 18,000');
      // 19,723 × 90% = 17,750.7 → 17,751 → النصف بالضبط بخطوة 500:
      // نصف بعيد عن الصفر يصعد إلى 18,000.
      expect(
          tierPriceMinor(
              basePriceMinor: 19723,
              rate100: 9000,
              roundStepMinor: 500,
              roundMode: 1),
          18000,
          reason: 'النصف الصحيح بعيداً عن الصفر — لا يسقط بخطوة زوجية');
      // 19,721 × 90% = 17,748.9 → 17,749 → دون نصف خطوة 500 (35.498):
      // يهبط إلى 17,500.
      expect(
          tierPriceMinor(
              basePriceMinor: 19721,
              rate100: 9000,
              roundStepMinor: 500,
              roundMode: 1),
          17500,
          reason: 'دون النصف يهبط للمضاعف السابق');
    });

    test('أعلى — سقف المضاعف التالي (خطوة 100)', () {
      // 19,999 × 90% = 17,999 → أعلى مضاعف مئة = 18,000.
      expect(
          tierPriceMinor(
              basePriceMinor: 19999,
              rate100: 9000,
              roundStepMinor: 100,
              roundMode: 2),
          18000,
          reason: '17,999 يصعد إلى 18,000');
      // 19,778 × 90% = 17,800.2 → 17,800 بالضبط مضاعف — لا حركة.
      expect(
          tierPriceMinor(
              basePriceMinor: 19778,
              rate100: 9000,
              roundStepMinor: 100,
              roundMode: 2),
          17800,
          reason: 'المضاعف التام لا يتحرك بالصعود');
    });

    test('أدنى — أرض المضاعف السابق (خطوة 100)', () {
      // 19,999 × 90% = 17,999 → أدنى مضاعف مئة = 17,900.
      expect(
          tierPriceMinor(
              basePriceMinor: 19999,
              rate100: 9000,
              roundStepMinor: 100,
              roundMode: 3),
          17900,
          reason: '17,999 يهبط إلى 17,900');
      expect(
          tierPriceMinor(
              basePriceMinor: 19778,
              rate100: 9000,
              roundStepMinor: 100,
              roundMode: 3),
          17800,
          reason: 'المضاعف التام لا يتحرك بالهبوط');
    });
  });

  group('س312/د4: مدقق التقريب', () {
    test('الاتجاه خارج 0..3 مرفوض', () {
      final errors = validatePriceTierDraft(const PriceTierDraft(
          name: 'جملة', rate100: 9000, roundStepMinor: 500, roundMode: 4));
      expect(errors.whereType<PriceTierRoundModeInvalid>(), isNotEmpty,
          reason: 'الاتجاه 4 غير معروف');
      expect(errors.whereType<PriceTierRoundStepInvalid>(), isEmpty,
          reason: 'الخطوة موجبة والاتجاه قائم — لا خطأ خطوة');
    });

    test('اتجاه قائم بخطوة صفر أو سالبة: تناقض صريح', () {
      for (final badStep in [0, -500]) {
        final errors = validatePriceTierDraft(PriceTierDraft(
            name: 'جملة', rate100: 9000, roundStepMinor: badStep, roundMode: 1));
        expect(errors.whereType<PriceTierRoundStepInvalid>(), isNotEmpty,
            reason: 'خطوة $badStep مع اتجاه أقرب: رفض');
      }
    });

    test('«بلا» بلا خطوة سليم — والسالب مرفوض حتى مع «بلا»', () {
      expect(
          validatePriceTierDraft(
              const PriceTierDraft(name: 'جملة', rate100: 9000)),
          isEmpty,
          reason: 'البذرة القائمة بلا تقريب: سليمة كما ولدت (توافق خلفي)');
      expect(
          validatePriceTierDraft(const PriceTierDraft(
              name: 'جملة', rate100: 9000, roundStepMinor: -1)),
          isNotEmpty,
          reason: 'خطوة سالبة حتى مع «بلا»: مرفوضة');
    });
  });

  group('س312/د4: بذور الشرائح الخمس الشائعة', () {
    test('أسماء الطابور حرفاً بترتيبه — وخمس لا غير', () {
      expect(kCommonPriceTierSeeds.map((s) => s.name).toList(), const [
        'مفرق',
        'جملة',
        'نصف جملة',
        'خاص',
        'عرض خاص',
      ], reason: 'الطابور: مفرق بدل تجزئة/جملة/نصف جملة/خاص/عرض خاص');
      expect(kCommonPriceTierSeeds, hasLength(5));
    });

    test('المراسي الموثقة واجتهاد الدفعة — كلها سليمة بالمدقق وبلا تقريب',
        () {
      // المراسي الموثقة: مفرق أساس المئة، جملة 90% (لسان الواجهة
      // والمحرك بس305)، خاص 110% (عرف السوق الموثق بس305).
      final byName = {
        for (final s in kCommonPriceTierSeeds) s.name: s.rate100
      };
      expect(byName['مفرق'], 10000, reason: 'مفرق أساس المئة');
      expect(byName['جملة'], 9000, reason: 'جملة 90% الموثقة بس305');
      expect(byName['خاص'], 11000, reason: 'خاص 110% عرف السوق الموثق');
      // اجتهاد الدفعة (معروض للتصويب بيد المالك من الإعدادات ذاتها).
      expect(byName['نصف جملة'], 9500, reason: 'نصف جملة 95% — اجتهاد الدفعة');
      expect(byName['عرض خاص'], 8500, reason: 'عرض خاص 85% — اجتهاد الدفعة');
      for (final s in kCommonPriceTierSeeds) {
        expect(validatePriceTierDraft(s), isEmpty,
            reason: 'البذرة «${s.name}» سليمة بالمدقق القائم');
        expect(s.roundMode, 0,
            reason: 'البذور بلا تقريب — التقريب بيد المالك لكل شريحة');
      }
    });
  });

  group('س312/د4: بذور النسب الضريبية الشائعة', () {
    test('«معفى» الموثقة واجتهاد الدفعة (15 و5) — سليمة بالمدقق', () {
      expect(kCommonTaxRateSeeds, hasLength(3));
      final byName = {
        for (final s in kCommonTaxRateSeeds) s.name: s.rate100
      };
      expect(byName['معفى'], 0,
          reason: '«معفى 0%» لسان موثق بمدقق النسبة (D-306)');
      expect(byName['ضريبة القيمة المضافة'], 1500,
          reason: '15% — اجتهاد الدفعة');
      expect(byName['ضريبة مخفضة'], 500, reason: '5% — اجتهاد الدفعة');
      for (final s in kCommonTaxRateSeeds) {
        expect(validateTaxRateDraft(s), isEmpty,
            reason: 'بذرة النسبة «${s.name}» سليمة بالمدقق القائم');
      }
    });
  });
}
