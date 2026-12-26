import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س404 (ب-3 — بأمر المالك «انتقل إلى تنفيذ ب-3»): مدقق بنية
/// سلسلة التحويلات بالمجال النقي — أسطر السلسلة تشترك في مشتركاتها
/// الأربعة (التاريخ الواحد وصندوق المصدر الواحد وعملته ولقطته — س393:
/// «الصندوق المصدر أعلى النموذج وأسطره صناديق الاستقبال وفحص الرصيد
/// على المجموع») — والأنواع محمولة بيانات لا ألسن (س369) فالشل يفسرها.
void main() {
  CashTransferDraft draft({
    String dateText = '2026-03-16',
    int fromBoxId = 1,
    int toBoxId = 2,
    int amountDocMinor = 5000,
    int currencyId = 1,
    int fxRate = baseCurrencyFxRate,
  }) =>
      CashTransferDraft(
        dateText: dateText,
        fromBoxId: fromBoxId,
        toBoxId: toBoxId,
        amountDocMinor: amountDocMinor,
        currencyId: currencyId,
        fxRate: fxRate,
      );

  group('س404 ب-3: بنية سلسلة التحويلات', () {
    test('الفراغ سلسلة مرفوضة', () {
      final errors = validateTransferChainStructure(const []);
      expect(errors, hasLength(1));
      expect(errors.single, isA<TransferChainEmpty>());
    });

    test('مشتركات السلسلة الأربعة: التاريخ وصندوق المصدر والعملة واللقطة',
        () {
      expect(kTransferChainSharedFields,
          ['dateText', 'fromBoxId', 'currencyId', 'fxRate']);
    });

    test('سطر يخالف التاريخ الواحد بموضعه وباسم حرفه', () {
      final errors = validateTransferChainStructure([
        draft(),
        draft(dateText: '2026-03-17'),
      ]);
      expect(errors, hasLength(1));
      final mismatch = errors.single as TransferChainSharedMismatch;
      expect(mismatch.line, 1);
      expect(mismatch.field, 'dateText');
    });

    test('سطر يخالف صندوق المصدر الواحد (من)، وباسم حرفه', () {
      final errors = validateTransferChainStructure([
        draft(),
        draft(toBoxId: 3),
        draft(fromBoxId: 9),
      ]);
      expect(errors, hasLength(1));
      final mismatch = errors.single as TransferChainSharedMismatch;
      expect(mismatch.line, 2);
      expect(mismatch.field, 'fromBoxId');
    });

    test('سطر يخالف العملة أو اللقطة — كلٌّ باسم حرفه', () {
      final currencyErrors = validateTransferChainStructure([
        draft(),
        draft(currencyId: 2),
      ]);
      expect(currencyErrors.single, isA<TransferChainSharedMismatch>());
      expect((currencyErrors.single as TransferChainSharedMismatch).field,
          'currencyId');

      final fxErrors = validateTransferChainStructure([
        draft(),
        draft(fxRate: 1500000),
      ]);
      expect((fxErrors.single as TransferChainSharedMismatch).field, 'fxRate');
    });

    test('السلسلة المتسقة بلا أخطاء — صندوقا الاستقبال مختلفان جائزان',
        () {
      final errors = validateTransferChainStructure([
        draft(),
        draft(toBoxId: 3),
        draft(toBoxId: 4, amountDocMinor: 7000),
      ]);
      expect(errors, isEmpty,
          reason: 'أسطر السلسلة صناديق استقبال مختلفة وأسطرها متعددة');
    });

    test('صناديق الاستقبال ليست مشتركة — تخالفها لا يخطئ البنية', () {
      final errors = validateTransferChainStructure([
        draft(toBoxId: 2),
        draft(toBoxId: 2),
      ]);
      expect(errors, isEmpty,
          reason: 'توثّب أسطر إلى الصندوق المستقبل نفسه مسألة فحوص '
              'التخزين (الرصيد الحي) لا بنية السلسلة');
    });
  });

  group('س404 ب-3: استثناء السلسلة بمستوييها وحصيلتها', () {
    test('الاستثناء يحمل مستوييه: السلسلة والسطر بموضعه', () {
      final e = TransferChainException(
        chainErrors: const [TransferChainEmpty()],
        lineErrors: const [
          TransferChainLineErrors(line: 1, errors: [TransferAmountInvalid()]),
        ],
      );
      expect(e.chainErrors.single, isA<TransferChainEmpty>());
      expect(e.lineErrors.single.line, 1);
      expect(e.lineErrors.single.errors.single, isA<TransferAmountInvalid>());
    });

    test('الحصيلة: العدد ونطاق الأرقام (الأول والآخر)', () {
      final out = TransferChainPosted(
        transferIds: const [11, 12],
        numbers: const ['2026/000001', '2026/000002'],
      );
      expect(out.count, 2);
      expect(out.firstNumber, '2026/000001');
      expect(out.lastNumber, '2026/000002');
      expect(out.transferIds, [11, 12]);
    });

    test('رصيد المصدر لا يكفي المجموع — يحمل الرصيد والمجموع', () {
      const e = TransferChainBoxInsufficient(
          balanceBaseMinor: 1000, totalBaseMinor: 9000);
      expect(e.balanceBaseMinor, 1000);
      expect(e.totalBaseMinor, 9000);
    });
  });
}
