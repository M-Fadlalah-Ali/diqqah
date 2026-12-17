// اختبارات ن-75 المجالية (س358): مخطط عكس التجميع «المرآة النسبية»
// (توزيع قيمة خروج الجاهز على المكونات بأوزان أسطر مستنده الأصلية
// والمجموع عين القيمة حرفاً — F-178) ومدقق الإغلاق الجزئي للأمر
// (لا إغلاق جزئي إلا لأمر نُفِّذ بعضه) وألسنة أخطاء العكس الجديدة.
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';

void main() {
  group('ن-75 — مخطط عكس التجميع (المرآة النسبية)', () {
    test('حصص متناسبة مع الأوزان والمجموع عين قيمة الخروج', () {
      final plan = planAssemblyReverse(
        bundleQty: 2,
        bundleExitValueMinor: 1000,
        lines: const [
          AssemblyReverseLineInput(
              componentItemId: 1, qtyBack: 4, weightMinor: 300),
          AssemblyReverseLineInput(
              componentItemId: 2, qtyBack: 2, weightMinor: 700),
        ],
      );
      expect(plan.components, hasLength(2));
      expect(plan.components[0].componentItemId, 1);
      expect(plan.components[0].qtyBack, 4);
      expect(plan.components[0].valueMinor, 300);
      expect(plan.components[1].componentItemId, 2);
      expect(plan.components[1].qtyBack, 2);
      expect(plan.components[1].valueMinor, 700);
      final total = plan.components.fold<int>(
          0, (sum, c) => sum + c.valueMinor);
      expect(total, 1000, reason: 'ثابت 113: المجموع عين قيمة الخروج');
    });

    test('فرق التقريب يمتصه صاحب أكبر وزن فلا يضيع شيء', () {
      // ثلاثة أوزان متساوية وقيمة لا تقسم بالعدد: 100/3 → 34/33/33
      // (الأول صاحب أكبر وزن عند التعادل — قرار حتمي لا قرعة).
      final plan = planAssemblyReverse(
        bundleQty: 3,
        bundleExitValueMinor: 100,
        lines: const [
          AssemblyReverseLineInput(
              componentItemId: 10, qtyBack: 3, weightMinor: 1),
          AssemblyReverseLineInput(
              componentItemId: 20, qtyBack: 3, weightMinor: 1),
          AssemblyReverseLineInput(
              componentItemId: 30, qtyBack: 3, weightMinor: 1),
        ],
      );
      final total = plan.components.fold<int>(
          0, (sum, c) => sum + c.valueMinor);
      expect(total, 100, reason: 'امتصاص الفرق يحفظ المجموع حرفاً');
      expect(plan.components[0].valueMinor, 34);
      expect(plan.components[1].valueMinor, 33);
      expect(plan.components[2].valueMinor, 33);
    });

    test('مكون بلا قيمة أصلية يعود بلا حصة (وزن صفر)', () {
      final plan = planAssemblyReverse(
        bundleQty: 2,
        bundleExitValueMinor: 200,
        lines: const [
          AssemblyReverseLineInput(
              componentItemId: 5, qtyBack: 4, weightMinor: 0),
          AssemblyReverseLineInput(
              componentItemId: 6, qtyBack: 2, weightMinor: 500),
        ],
      );
      expect(plan.components[0].valueMinor, 0);
      expect(plan.components[1].valueMinor, 200);
    });

    test('قيمة خروج صفر: كل الحصص صفر فلا تسريب', () {
      final plan = planAssemblyReverse(
        bundleQty: 2,
        bundleExitValueMinor: 0,
        lines: const [
          AssemblyReverseLineInput(
              componentItemId: 7, qtyBack: 4, weightMinor: 900),
        ],
      );
      expect(plan.components[0].valueMinor, 0);
      expect(plan.bundleExitValueMinor, 0);
    });

    test('أوزان عكس العكس (قيم مطلقة لأسطر سالبة) بعين المنطق', () {
      // مستند العكس أسطره سالبة — أوزانه بمطلقها فعين الحساب.
      final plan = planAssemblyReverse(
        bundleQty: 2,
        bundleExitValueMinor: 44000,
        lines: const [
          AssemblyReverseLineInput(
              componentItemId: 1, qtyBack: 4, weightMinor: 40000),
          AssemblyReverseLineInput(
              componentItemId: 2, qtyBack: 2, weightMinor: 4000),
        ],
      );
      expect(plan.components[0].valueMinor, 40000);
      expect(plan.components[1].valueMinor, 4000);
    });

    test('أرقام كبيرة تعبر مسار BigInt الدقيق بلا انحراض', () {
      const big = 1000000000000000; // 10^15
      final plan = planAssemblyReverse(
        bundleQty: 2,
        bundleExitValueMinor: big,
        lines: const [
          AssemblyReverseLineInput(
              componentItemId: 1, qtyBack: 1, weightMinor: big),
          AssemblyReverseLineInput(
              componentItemId: 2, qtyBack: 1, weightMinor: big),
        ],
      );
      expect(plan.components[0].valueMinor, big ~/ 2);
      expect(plan.components[1].valueMinor, big ~/ 2);
      final total = plan.components.fold<int>(
          0, (sum, c) => sum + c.valueMinor);
      expect(total, big);
    });

    test('المكونات الفارغة مع قيمة صفر: خطة فارغة سليمة', () {
      // تجميع وصفته خدمات حصراً: أسطره معدومة والناتج دخل بلا قيمة.
      final plan = planAssemblyReverse(
        bundleQty: 2,
        bundleExitValueMinor: 0,
        lines: const [],
      );
      expect(plan.components, isEmpty);
    });
  });

  group('ن-75 — مدقق الإغلاق الجزئي للأمر', () {
    test('أمر لم يُنفَّذ منه شيء: رفض لا إغلاق جزئياً', () {
      final errors = validateOrderPartialClose(const [
        OrderItemFulfilment(
            itemId: 1, orderedQtyBase: 10, fulfilledQtyBase: 0),
      ]);
      expect(errors, hasLength(1));
      expect(errors.single,
          isA<OrderPartialCloseNothingFulfilled>());
    });

    test('أمر نُفِّذ بعضه: القائمة فارغة صحةً', () {
      final errors = validateOrderPartialClose(const [
        OrderItemFulfilment(
            itemId: 1, orderedQtyBase: 10, fulfilledQtyBase: 4),
        OrderItemFulfilment(
            itemId: 2, orderedQtyBase: 5, fulfilledQtyBase: 0),
      ]);
      expect(errors, isEmpty);
    });

    test('أمر اكتمل وفاؤه: الإغلاق الجزئي لا يمنعه (بابه الأصيل الكامل)', () {
      final errors = validateOrderPartialClose(const [
        OrderItemFulfilment(
            itemId: 1, orderedQtyBase: 10, fulfilledQtyBase: 10),
      ]);
      expect(errors, isEmpty);
    });
  });

  group('ن-75 — ألسنة أخطاء العكس (سجل الوصاف الواحد)', () {
    test('أخطاء عكس التحويل تسمّي معرفها ورقمها', () {
      expect(
          describeStockTransferValidationError(
              const StockTransferReverseTargetMissing(77)),
          contains('77'));
      expect(
          describeStockTransferValidationError(
              const StockTransferReverseAlreadyReversed('26000001')),
          contains('26000001'));
      expect(
          firstStockTransferError(
              const [StockTransferReverseAlreadyReversed('26000001')]),
          contains('عُكس من قبل'));
    });

    test('أخطاء عكس التجميع تسمّي معرفها ورقمها وجاهزها', () {
      expect(
          describeAssemblyValidationError(
              const AssemblyReverseTargetMissing(88)),
          contains('88'));
      expect(
          describeAssemblyValidationError(
              const AssemblyReverseAlreadyReversed('26000002')),
          contains('26000002'));
      expect(
          describeAssemblyValidationError(
              const AssemblyReverseBundleInsufficient(
                  bundleLabel: 'سلّة', neededQty: 5, onHandQty: 2)),
          allOf(contains('سلّة'), contains('5'), contains('2')));
      expect(
          describeAssemblyValidationError(
              const AssemblyReverseZeroValueConflict()),
          contains('ثبات قيمة المخزون'));
      expect(firstAssemblyError(const [AssemblyReverseTargetMissing(88)]),
          contains('88'));
    });
  });
}
