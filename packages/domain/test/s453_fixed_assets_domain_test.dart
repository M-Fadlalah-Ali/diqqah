import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س453 (تنفيذ D-220 — موجة الوحدات بأمر المالك): مدقق
/// الأصل النقي وخطة القسط الثابت وتسلسل الأشهر — الباقي بالقسط
/// الأخير فالمجموع حرفاً.
void main() {
  test('المدقق: السليم يمر والأخطاء النوعية بأجناسها', () {
    expect(
        validateFixedAssetDraft(
          name: 'سيارة نقل',
          costMinor: 100000000,
          salvageValueMinor: 1000000,
          usefulLifeMonths: 60,
          purchaseDateText: '2026-01-15',
          todayIso: '2026-12-30',
        ),
        isEmpty,
        reason: 'س453: الأصل السليم بلا أخطاء');

    final short = validateFixedAssetDraft(
      name: 'سي',
      costMinor: 0,
      salvageValueMinor: -5,
      usefulLifeMonths: 0,
      purchaseDateText: 'ليس تاريخاً',
      todayIso: '2026-12-30',
    );
    expect(short, hasLength(5));
    expect(short[0], isA<FixedAssetNameInvalid>());
    expect(short[1], isA<FixedAssetCostInvalid>());
    expect(short[2], isA<FixedAssetSalvageInvalid>());
    expect(short[3], isA<FixedAssetLifeInvalid>());
    expect(short[4], isA<FixedAssetDateInvalid>());

    // المستقبلي جنسه المستقل — والإنقاذ مساوٍ الكلفة مرفوض (لا عمر
    // بلا إهلاك).
    expect(
        validateFixedAssetDraft(
          name: 'جهاز',
          costMinor: 100,
          salvageValueMinor: 100,
          usefulLifeMonths: 12,
          purchaseDateText: '2026-01-15',
          todayIso: '2026-12-30',
        ),
        everyElement(isA<FixedAssetSalvageInvalid>()));
    expect(
        validateFixedAssetDraft(
          name: 'جهاز',
          costMinor: 100,
          salvageValueMinor: 0,
          usefulLifeMonths: 12,
          purchaseDateText: '2027-01-15',
          todayIso: '2026-12-30',
        ),
        everyElement(isA<FixedAssetDateFuture>()));
  });

  test('خطة القسط الثابت: الباقي بالقسط الأخير فالمجموع حرفاً', () {
    // مليون ليرة على 3 أشهر: 333,333 شهرياً والباقي 1 بالقسط الأخير
    // فمجموع الأقساط الثلاثة = 1,000,000 حرفاً.
    final p = straightLinePlan(
        costMinor: 1000000, salvageValueMinor: 0, usefulLifeMonths: 3);
    expect(p.installments, 3);
    expect(p.monthlyMinor, 333333);
    expect(p.lastMonthlyMinor, 333334);
    var total = 0;
    for (var i = 1; i <= 3; i++) {
      total += p.installmentMinor(i);
    }
    expect(total, 1000000, reason: 'س453: مجموع الأقساط = الكلفة حرفاً');
    // بالإنقاذ القسمة السوية: كل الأقساط الشهري ذاته (الباقي صفر).
    final p2 = straightLinePlan(
        costMinor: 1000000, salvageValueMinor: 40000, usefulLifeMonths: 48);
    expect(p2.monthlyMinor, 20000);
    expect(p2.lastMonthlyMinor, 20000);
    expect(p2.totalMinor, 960000);
  });

  test('تسلسل الأشهر: أول قسط الشهر التالي بيومه الأول', () {
    expect(firstDepreciationMonth('2026-01-15'), '2026-02-01');
    expect(firstDepreciationMonth('2026-12-02'), '2027-01-01',
        reason: 'عبور السنة');
    expect(nextDepreciationMonth('2026-02-01'), '2026-03-01');
    expect(nextDepreciationMonth('2026-12-01'), '2027-01-01');
  });
}
