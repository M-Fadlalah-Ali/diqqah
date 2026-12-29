import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س439 (بأمر المالك — «الموافقة الأربعة»/بند الدولرة الأول):
/// المدقق البنيوي لرِجل استقبال التحويل بين عملتين — معاً أو خالٍ
/// معاً حصراً، وكلٌّ موجب إن حضر — والقديم بلا رِجل كما كان.
void main() {
  test('رِجل ناقصة (مبلغ بلا لقطة) → TransferReceivedLegInvalid', () {
    final errors = validateCashTransferStructure(CashTransferDraft(
      dateText: '2026-03-16',
      fromBoxId: 1,
      toBoxId: 2,
      amountDocMinor: 1000,
      currencyId: 1,
      fxRate: fxRateScale,
      toAmountDocMinor: 50,
    ));
    expect(errors.whereType<TransferReceivedLegInvalid>(), isNotEmpty);
    expect(errors.whereType<TransferToAmountInvalid>(), isEmpty);
  });

  test('لقطة بلا مبلغ → TransferReceivedLegInvalid أيضاً', () {
    final errors = validateCashTransferStructure(CashTransferDraft(
      dateText: '2026-03-16',
      fromBoxId: 1,
      toBoxId: 2,
      amountDocMinor: 1000,
      currencyId: 1,
      fxRate: fxRateScale,
      toFxRate: fxRateScale,
    ));
    expect(errors.whereType<TransferReceivedLegInvalid>(), isNotEmpty);
  });

  test('مبلغ استقبال غير موجب → TransferToAmountInvalid', () {
    final errors = validateCashTransferStructure(CashTransferDraft(
      dateText: '2026-03-16',
      fromBoxId: 1,
      toBoxId: 2,
      amountDocMinor: 1000,
      currencyId: 1,
      fxRate: fxRateScale,
      toAmountDocMinor: 0,
      toFxRate: fxRateScale,
    ));
    expect(errors.whereType<TransferToAmountInvalid>(), isNotEmpty);
  });

  test('لقطة استقبال غير موجبة → TransferToFxRateInvalid', () {
    final errors = validateCashTransferStructure(CashTransferDraft(
      dateText: '2026-03-16',
      fromBoxId: 1,
      toBoxId: 2,
      amountDocMinor: 1000,
      currencyId: 1,
      fxRate: fxRateScale,
      toAmountDocMinor: 50,
      toFxRate: 0,
    ));
    expect(errors.whereType<TransferToFxRateInvalid>(), isNotEmpty);
  });

  test('الرِجل التامة سليمة — ولا خطأ بنيوي', () {
    final errors = validateCashTransferStructure(CashTransferDraft(
      dateText: '2026-03-16',
      fromBoxId: 1,
      toBoxId: 2,
      amountDocMinor: 1000,
      currencyId: 1,
      fxRate: fxRateScale,
      toAmountDocMinor: 50,
      toFxRate: 15000 * fxRateScale,
    ));
    expect(errors, isEmpty);
  });

  test('بلا رِجل إطلاقاً: كما كان دائماً (بعملة واحدة)', () {
    final errors = validateCashTransferStructure(CashTransferDraft(
      dateText: '2026-03-16',
      fromBoxId: 1,
      toBoxId: 2,
      amountDocMinor: 1000,
      currencyId: 1,
      fxRate: fxRateScale,
    ));
    expect(errors, isEmpty);
  });

  test('ألسنة الأخطاء الخمسة الجديدة حاضرة (ن-78: الرسائل تُسمّي)', () {
    for (final e in const [
      TransferReceivedLegInvalid(),
      TransferToAmountInvalid(),
      TransferToFxRateInvalid(),
      TransferCrossCurrencyLegRequired(),
      TransferSameCurrencyLegRedundant(),
    ]) {
      final text = describeCashTransferValidationError(e);
      expect(text.trim(), isNotEmpty);
      expect(text.contains('استقبال') || text.contains('الصندوقان'), isTrue,
          reason: e.runtimeType.toString());
    }
  });
}
