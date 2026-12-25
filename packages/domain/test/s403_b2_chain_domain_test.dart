import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س403 (ب-2 — بأمر المالك «انتقل إلى تنفيذ ب-2»): مدقق بنية
/// سلسلة السندات النقي — سلسلة سندات بخطوطها تشترك في النوع والتاريخ
/// الواحد والصندوق الواحد وعملته ولوقطتها (قرار الجولة الثالثة س392
/// «التاريخ الواحد لكل الأسطر» وضمانات الجولة الأولى (هـ) «فحص الرصيد
/// على المجموع بسقوط مغلق») — والأنواع المحمولة بيانات لا ألسنا
/// (س369: المحرك مسودات مهيكلة فالشل يفسر).
void main() {
  VoucherDraft line({
    VoucherKind kind = VoucherKind.receipt,
    String dateText = '2026-03-16',
    int? partyId = 1,
    int cashBoxId = 2,
    int currencyId = 1,
    int fxRate = baseCurrencyFxRate,
    int amountDocMinor = 50000,
  }) =>
      VoucherDraft(
        kind: kind,
        dateText: dateText,
        partyId: partyId,
        cashBoxId: cashBoxId,
        currencyId: currencyId,
        fxRate: fxRate,
        amountDocMinor: amountDocMinor,
      );

  group('س403 ب-2: مدقق بنية السلسلة', () {
    test('سلسلة بلا أسطر مرفوضة — VoucherChainEmpty', () {
      final errors = validateVoucherChainStructure(const <VoucherDraft>[]);
      expect(errors, hasLength(1));
      expect(errors.single, isA<VoucherChainEmpty>());
    });

    test('أسطر متشاركة كلها تعود بلا أخطاء — التاريخ الواحد والصندوق '
        'الواحد', () {
      final errors = validateVoucherChainStructure([
        line(),
        line(amountDocMinor: 20000),
        line(amountDocMinor: 30000, partyId: 2),
      ]);
      expect(errors, isEmpty);
    });

    test('سطر يخالف الصندوق مرفوض بموضعه — الحقل cashBoxId', () {
      final errors = validateVoucherChainStructure([
        line(),
        line(cashBoxId: 3),
      ]);
      expect(errors, hasLength(1));
      final m = errors.single as VoucherChainSharedMismatch;
      expect(m.line, 1, reason: 'السطر الثاني بموضعه صفرياً');
      expect(m.field, 'cashBoxId');
    });

    test('سطر يخالف التاريخ الواحد مرفوض — الحقل dateText', () {
      final errors = validateVoucherChainStructure([
        line(),
        line(dateText: '2026-03-17'),
      ]);
      expect(errors, hasLength(1));
      expect((errors.single as VoucherChainSharedMismatch).field, 'dateText');
    });

    test('سطر يخالف النوع مرفوض — الحقل kind', () {
      final errors = validateVoucherChainStructure([
        line(),
        line(kind: VoucherKind.payment),
      ]);
      expect(errors, hasLength(1));
      expect((errors.single as VoucherChainSharedMismatch).field, 'kind');
    });

    test('مخالفتا العملة واللقطة تلتقطان معاً بحقلين', () {
      final errors = validateVoucherChainStructure([
        line(),
        line(currencyId: 2, fxRate: 1500000),
      ]);
      expect(errors, hasLength(2));
      expect(
          (errors[0] as VoucherChainSharedMismatch).field, 'currencyId');
      expect((errors[1] as VoucherChainSharedMismatch).field, 'fxRate');
    });
  });

  group('س403 ب-2: حصيلة السلسلة والأخطاء المحمولة', () {
    test('حصيلة مرحلة: العدد والأول والأخير — والسطر الواحد أولها آخرها',
        () {
      const one = VoucherChainPosted(
          voucherIds: [11], numbers: ['26000004']);
      expect(one.count, 1);
      expect(one.firstNumber, '26000004');
      expect(one.lastNumber, '26000004');

      const three = VoucherChainPosted(
          voucherIds: [11, 12, 13],
          numbers: ['26000004', '26000005', '26000006']);
      expect(three.count, 3);
      expect(three.firstNumber, '26000004');
      expect(three.lastNumber, '26000006');
    });

    test('رفض السلسلة يحمل أخطاءها بمستوييها — السلسلة والسطر بعينه', () {
      final e = VoucherChainException(
        chainErrors: const [VoucherChainBoxInsufficient(
            balanceBaseMinor: 100000, totalBaseMinor: 150000)],
        lineErrors: const [
          VoucherChainLineErrors(
              line: 1,
              errors: [VoucherAmountInvalid(), VoucherFxRateInvalid()]),
        ],
      );
      expect(e.chainErrors, hasLength(1));
      expect((e.chainErrors.single as VoucherChainBoxInsufficient)
          .balanceBaseMinor, 100000);
      expect((e.chainErrors.single as VoucherChainBoxInsufficient)
          .totalBaseMinor, 150000);
      expect(e.lineErrors, hasLength(1));
      expect(e.lineErrors.single.line, 1);
      expect(e.lineErrors.single.errors, hasLength(2));
    });
  });
}
