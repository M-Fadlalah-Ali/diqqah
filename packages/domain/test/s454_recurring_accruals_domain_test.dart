import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س454 (تنفيذ D-221 — الوحدة الثانية من موجة الوحدات): مدقق
/// الاستحقاق المتكرر النقي — الشهر بيومه الأول غير المستقبلي، والحساب
/// والاسم والمبلغ بحدودها الصادقة.
void main() {
  test('المدقق: السليم يمر والأخطاء النوعية بأجناسها', () {
    expect(
        validateRecurringAccrualDraft(
          name: 'رواتب الموظفين',
          expenseAccountCode: '541',
          monthText: '2026-12-01',
          amountMinor: 500000000,
          todayIso: '2026-12-30',
        ),
        isEmpty,
        reason: 'س454: الاستحقاق السليم بلا أخطاء');

    final bad = validateRecurringAccrualDraft(
      name: 'ر',
      expenseAccountCode: '',
      monthText: '2026-13-01',
      amountMinor: 0,
      todayIso: '2026-12-30',
    );
    expect(bad, hasLength(4));
    expect(bad[0], isA<RecurringAccrualNameInvalid>());
    expect(bad[1], isA<RecurringAccrualAccountInvalid>());
    expect(bad[2], isA<RecurringAccrualMonthInvalid>());
    expect(bad[3], isA<RecurringAccrualAmountInvalid>());

    // الشهر بغير يومه الأول مرفوض — والمستقبلي كذلك.
    expect(
        validateRecurringAccrualDraft(
          name: 'إيجار',
          expenseAccountCode: '542',
          monthText: '2026-12-15',
          amountMinor: 100000,
          todayIso: '2026-12-30',
        ),
        everyElement(isA<RecurringAccrualMonthInvalid>()),
        reason: 'س454: الاستحقاق بيوم الشهر الأول حرفاً');
    expect(
        validateRecurringAccrualDraft(
          name: 'إيجار',
          expenseAccountCode: '542',
          monthText: '2027-01-01',
          amountMinor: 100000,
          todayIso: '2026-12-30',
        ),
        everyElement(isA<RecurringAccrualMonthInvalid>()),
        reason: 'س454: لا استحقاق لشهر لم يبدأ');
  });

  test('حساب المصروف حر (541 الرواتب أو أخوه) — المدقق لا يعرف الدليل',
      () {
    // D-221 بقالبه الخفيف: سطر الاستحقاق المتكرر لا يقيّد حساب المصروف
    // برواتب حصراً — 542 الإيجارات و543 الكهرباء وغيرهما قيود متكررة
    // بالقالب ذاته، والمدقق النقي شكلاني حصراً (الدليل تفتيش التخزين).
    expect(
        validateRecurringAccrualDraft(
          name: 'إيجار المحل الشهري',
          expenseAccountCode: '542',
          monthText: '2026-12-01',
          amountMinor: 250000000,
          todayIso: '2026-12-30',
        ),
        isEmpty);
  });
}
