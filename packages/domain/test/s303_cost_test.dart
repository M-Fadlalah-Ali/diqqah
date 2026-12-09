// اختبارات س303 (الموجة 6 — الدفعة الثالثة أ: الكلفة المشتقة الحية
// بآلية إعدادية — D-310/D-312): آلية الكلفة نقية بالمجال — الوسطي
// الافتراضي المعتمد (D-310 بحرفه: «الكلفة حقلاً بالبطاقة هي الوسطي
// المشتق حياً من الشراء»)، والقراءة من التخزين تقبل الغريب كالغائب
// (نمط SearchResultOrder.fromStorage ذاته — التخزين يحفظ ولا يفسّر)،
// والأساس بالآلية السارية من الأسس الأربعة (D-300) — محمولة بيانات
// خالصة بلا سلوك: الكلفة مشتقة حية وقت العرض فلا شيء يُعاد احتسابه
// أصلاً (D-312: لا زر إعادة احتساب — إعدادٌ من الإعدادات وحدها).
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  const bases = PurchaseCostBases(
    averageUnitCostMinor: 9000,
    lastPurchaseUnitCostMinor: 10000,
    highestPurchaseUnitCostMinor: 10000,
    lowestPurchaseUnitCostMinor: 6000,
  );

  group('س303/D-310: آلية الكلفة — الافتراضي الوسطي والقراءة الصادقة', () {
    test('الوسطي الافتراضي المعتمد — الغياب والغريب يعيدانه بلا كسر',
        () {
      expect(CostMechanism.fromStorage(null), CostMechanism.average,
          reason: 'D-310: الغياب الوسطي المشتق حياً من الشراء');
      expect(CostMechanism.fromStorage(''), CostMechanism.average);
      expect(CostMechanism.fromStorage('  '), CostMechanism.average);
      expect(CostMechanism.fromStorage('نص غريب'), CostMechanism.average,
          reason: 'الغريب كالغائب — التخزين يحفظ ولا يفسّر');
      expect(CostMechanism.fromStorage('AVG'), CostMechanism.average,
          reason: 'المفاتيح حرف دقيق لا متساهل');
    });

    test('المفاتيح الأربعة حرفاً — ذهاباً وعوداً', () {
      for (final m in CostMechanism.values) {
        expect(CostMechanism.fromStorage(m.storageKey), m,
            reason: 'المفتاح ${m.storageKey} يعيد آليته');
      }
      expect(CostMechanism.average.storageKey, 'avg');
      expect(CostMechanism.lastPurchase.storageKey, 'last');
      expect(CostMechanism.highestPurchase.storageKey, 'high');
      expect(CostMechanism.lowestPurchase.storageKey, 'low');
    });
  });

  group('س303/D-312: الأساس بالآلية السارية من الأسس الأربعة', () {
    test('كل آلية أساسُها — عين الأسس القائمة بلا حساب جديد', () {
      expect(
          costBasisByMechanismMinor(
              bases: bases, mechanism: CostMechanism.average),
          9000,
          reason: 'الوسطي — الافتراضي المعتمد');
      expect(
          costBasisByMechanismMinor(
              bases: bases, mechanism: CostMechanism.lastPurchase),
          10000,
          reason: 'آخر شراء');
      expect(
          costBasisByMechanismMinor(
              bases: bases, mechanism: CostMechanism.highestPurchase),
          10000,
          reason: 'أعلى شراء');
      expect(
          costBasisByMechanismMinor(
              bases: bases, mechanism: CostMechanism.lowestPurchase),
          6000,
          reason: 'أدنى شراء');
    });

    test('الأساس الغائب null فلا تخمين (عرف D-294)', () {
      const empty = PurchaseCostBases();
      for (final m in CostMechanism.values) {
        expect(costBasisByMechanismMinor(bases: empty, mechanism: m), isNull,
            reason: 'بلا أساس معروف لا كلفة تُخمَّن — ${m.storageKey}');
      }
    });
  });
}
