// اختبارات س305 المجالية (الموجة 6 — الدفعة الثالثة ج: الشرائح
// السعرية — D-308 بجولات المالك س279/س281): محرك سعر الشريحة النقي
// (نسبة من سعر الأساس بالمقام 10000 بالنصف بعيداً عن الصفر — عرف س7
// ومحرك roundHalfAwayFromZeroRatio ذاته) ومدقق الشريحة (الاسم إلزام
// والنسبة فوق الصفر إلى سقف 1000% — فوق المئة جائز «خاص» والصفر ليس
// تسعيراً).
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  group('س305/D-308: محرك سعر الشريحة النقي', () {
    test('النسبة من سعر الأساس — الجملة 90% من 20,000 = 18,000', () {
      expect(
          tierPriceMinor(basePriceMinor: 20000, rate100: 9000),
          18000,
          reason: 'D-308: نسبة افتراضية من سعر الأساس تولّد سعرها آلياً');
    });

    test('فوق المئة جائز — «خاص» 110% من 100,000 = 110,000', () {
      expect(tierPriceMinor(basePriceMinor: 100000, rate100: 11000),
          110000,
          reason: 'شريحة فوق سعر الأساس عرف السوق — ليس حصراً دونه');
    });

    test('التقريب نصف بعيداً عن الصفر — عرف س7 بمحركه ذاته', () {
      expect(tierPriceMinor(basePriceMinor: 5, rate100: 5000), 3,
          reason: '5 × 50% = 2.5 → 3 بالنصف بعيداً عن الصفر');
      expect(tierPriceMinor(basePriceMinor: 3, rate100: 5000), 2,
          reason: '3 × 50% = 1.5 → 2');
      expect(tierPriceMinor(basePriceMinor: 999, rate100: 3333), 333,
          reason: '999 × 33.33% = 332.9667 → 333');
    });

    test('الأساس الصفر سعره صفر — «بلا سعر بعد» عرف س6', () {
      expect(tierPriceMinor(basePriceMinor: 0, rate100: 9000), 0,
          reason: 'بلا سعر أساس لا شريحة تسعّر — الصفر الصادق');
    });
  });

  group('س305/D-308: مدقق الشريحة', () {
    test('الاسم إلزام — الفارغ والأبيض مرفوضان', () {
      expect(validatePriceTierDraft(const PriceTierDraft(name: '', rate100: 9000)),
          hasLength(1),
          reason: 'لسان الشريحة إلزام');
      expect(
          validatePriceTierDraft(
              const PriceTierDraft(name: '   ', rate100: 9000)),
          hasLength(1));
      expect(
          validatePriceTierDraft(
                  const PriceTierDraft(name: '', rate100: 9000))
              .first,
          isA<PriceTierNameRequired>());
    });

    test('الصفر ليس شريحة تسعير — سعر صفر لا يُباع به', () {
      expect(
          validatePriceTierDraft(
              const PriceTierDraft(name: 'جملة', rate100: 0)),
          hasLength(1),
          reason: 'D-308: الحد الأدنى 0.01% — الصفر ليس نسبة تسعير');
      expect(
          validatePriceTierDraft(
                  const PriceTierDraft(name: 'جملة', rate100: 0))
              .first,
          isA<PriceTierRateOutOfRange>());
    });

    test('السقف 1000% — والنطاق بينهما سليم وفوق المئة جائز', () {
      expect(
          validatePriceTierDraft(
              const PriceTierDraft(name: 'خاص', rate100: 100000)),
          isEmpty,
          reason: 'السقف الأعلى 1000% جائز حرساً من العبث');
      expect(
          validatePriceTierDraft(
              const PriceTierDraft(name: 'مفرق', rate100: 10000)),
          isEmpty,
          reason: 'المفرق 100% من سعر الأساس');
      expect(
          validatePriceTierDraft(
              const PriceTierDraft(name: 'خاص', rate100: 100001)),
          hasLength(1),
          reason: 'فوق السقف مرفوض');
    });
  });
}
