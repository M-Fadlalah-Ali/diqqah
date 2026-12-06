import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// س276: مجموعة المجال — الربح بأربعته (D-300 بجواب المالك على تجربة
/// 0.308 «أعرض أربعة أرقام: حسب التكلفة الوسطي/آخر شراء/أعلى شراء/
/// أدنى شراء»): أسس التكلفة الأربعة من مجاميع التاريخ الخام (الوسطي
/// بمرجحية الكمية وآخر شراء بقيمة سطره الأحدث ÷ كميته وأقصاه وأدناه
/// بين أسطر الشراء — كل غائب فالبطاقة فبلا مصدرين فلا تخمين)، وهامش
/// الربح على صافي البيع (بصيغة المالك «الربح = صافي سعر البيع (سعر
/// البيع − الخصم) − الكلفة»).
void main() {
  group('D-300 (س276): أسس التكلفة الأربعة من التاريخ', () {
    test('الوسطي بمرجحية الكمية وآخر شراء بسطره الأحدث وأقصاه وأدناه', () {
      // تاريخ: 10×6,000 ثم 30×10,000 → الوسطي 360,000/40 = 9,000،
      // وآخر سطر 30×10,000 → 10,000، وأقصى 10,000 وأدنى 6,000.
      final bases = purchaseCostBasesMinor(
        purchaseSpendMinor: 360000,
        purchaseQtyBase: 40,
        lastPurchaseLineTotalMinor: 300000,
        lastPurchaseLineQtyBase: 30,
        highestPurchaseLineUnitCost: 10000,
        lowestPurchaseLineUnitCost: 6000,
        cardPurchasePriceMinor: 8000,
      );
      expect(bases.averageUnitCostMinor, 9000);
      expect(bases.lastPurchaseUnitCostMinor, 10000);
      expect(bases.highestPurchaseUnitCostMinor, 10000);
      expect(bases.lowestPurchaseUnitCostMinor, 6000);
      expect(bases.hasAnyKnownBasis, isTrue);
    });

    test('بلا تاريخ فالبطاقة للأربعة — وبلا مصدرين فلا تخمين', () {
      final card = purchaseCostBasesMinor(
        purchaseSpendMinor: null,
        purchaseQtyBase: 0,
        lastPurchaseLineTotalMinor: null,
        lastPurchaseLineQtyBase: 0,
        highestPurchaseLineUnitCost: null,
        lowestPurchaseLineUnitCost: null,
        cardPurchasePriceMinor: 7500,
      );
      expect(card.averageUnitCostMinor, 7500);
      expect(card.lastPurchaseUnitCostMinor, 7500);
      expect(card.highestPurchaseUnitCostMinor, 7500);
      expect(card.lowestPurchaseUnitCostMinor, 7500);

      final none = purchaseCostBasesMinor(
        purchaseSpendMinor: null,
        purchaseQtyBase: 0,
        lastPurchaseLineTotalMinor: null,
        lastPurchaseLineQtyBase: 0,
        highestPurchaseLineUnitCost: null,
        lowestPurchaseLineUnitCost: null,
        cardPurchasePriceMinor: null,
      );
      expect(none.averageUnitCostMinor, isNull);
      expect(none.lastPurchaseUnitCostMinor, isNull);
      expect(none.highestPurchaseUnitCostMinor, isNull);
      expect(none.lowestPurchaseUnitCostMinor, isNull);
      expect(none.hasAnyKnownBasis, isFalse,
          reason: 'بلا مصدر معروف لا ربح يُخمَّن (D-294 بحرفه)');
    });

    test('آخر سطر بكمية صفرية لا يقسم — فالبطاقة احتياطاً', () {
      final bases = purchaseCostBasesMinor(
        purchaseSpendMinor: 100000,
        purchaseQtyBase: 10,
        lastPurchaseLineTotalMinor: 30000,
        lastPurchaseLineQtyBase: 0,
        highestPurchaseLineUnitCost: 12000,
        lowestPurchaseLineUnitCost: 6000,
        cardPurchasePriceMinor: 7000,
      );
      expect(bases.lastPurchaseUnitCostMinor, 7000,
          reason: 'كمية صفرية لا قسمة عليها — فالبطاقة احتياطاً');
      expect(bases.highestPurchaseUnitCostMinor, 12000);
      expect(bases.lowestPurchaseUnitCostMinor, 6000);
    });

    test('الكسور الحقيقية تُقرَّب نصف بعيداً عن الصفر (س7)', () {
      // آخر سطر 95,000 / 10 = 9,500 حرفاً — وأقصى 9,500.4 → 9,500
      // وأدنى 6,499.5 → 6,500 (التخزين يجمع الخام والمجال يقرّب).
      final bases = purchaseCostBasesMinor(
        purchaseSpendMinor: 100000,
        purchaseQtyBase: 10,
        lastPurchaseLineTotalMinor: 95000,
        lastPurchaseLineQtyBase: 10,
        highestPurchaseLineUnitCost: 9500.4,
        lowestPurchaseLineUnitCost: 6499.5,
        cardPurchasePriceMinor: 8000,
      );
      expect(bases.lastPurchaseUnitCostMinor, 9500);
      expect(bases.highestPurchaseUnitCostMinor, 9500);
      expect(bases.lowestPurchaseUnitCostMinor, 6500);
    });
  });

  group('D-300 (س276): هامش الربح على صافي البيع', () {
    test('الربع الصادق — 24,000 من 40,000 = 60٪', () {
      expect(
          estimatedProfitMarginRate100(
              profitMinor: 24000, netSaleMinor: 40000),
          6000,
          reason: 'عرف س-117/D-112: النسبة مخزنة ×100');
    });

    test('الكسر يُقرَّب نصف بعيداً — 16,000 من 36,000 = 44.44٪', () {
      expect(
          estimatedProfitMarginRate100(
              profitMinor: 16000, netSaleMinor: 36000),
          4444);
    });

    test('الخسارة سالبة برقمها الصادق لا تُخفى', () {
      expect(
          estimatedProfitMarginRate100(
              profitMinor: -5000, netSaleMinor: 10000),
          -5000,
          reason: '−50٪ خسارة صادقة');
    });

    test('بلا صافي بيع موجب فلا نسبة — لا قسمة على صفر ولا صفر أعمى', () {
      expect(
          estimatedProfitMarginRate100(profitMinor: 1000, netSaleMinor: 0),
          isNull);
      expect(
          estimatedProfitMarginRate100(profitMinor: 1000, netSaleMinor: -5),
          isNull);
    });
  });
}
