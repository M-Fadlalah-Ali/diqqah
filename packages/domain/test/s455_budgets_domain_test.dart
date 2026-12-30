import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س455 (تنفيذ D-222 — الوحدة الثالثة من موجة الوحدات): مدقق
/// سطر الموازنة النقي وحساب الانحراف — الميزانية أرقام تخطيط لا قيود.
void main() {
  test('المدقق: السليم يمر والأخطاء النوعية بأجناسها', () {
    expect(
        validateBudgetLineDraft(
          accountCode: '541',
          yearName: '2026',
          amountMinor: 6000000000,
        ),
        isEmpty,
        reason: 'س455: سطر الموازنة السليم بلا أخطاء');

    final bad = validateBudgetLineDraft(
      accountCode: '5',
      yearName: '26',
      amountMinor: 0,
    );
    expect(bad, hasLength(3));
    expect(bad[0], isA<BudgetLineAccountInvalid>());
    expect(bad[1], isA<BudgetLineYearInvalid>());
    expect(bad[2], isA<BudgetLineAmountInvalid>());

    // الحساب حر (411 المبيعات أو 541 الرواتب أو أخوهما).
    expect(
        validateBudgetLineDraft(
          accountCode: '411',
          yearName: '2027',
          amountMinor: 100,
        ),
        isEmpty);
  });

  test('الانحراف: الفعلي ناقص التقديري باتجاهيه الصادقين', () {
    // صرف فوق الموازنة: الفعلي فاق التقدير فالانحراف موجب.
    expect(budgetVarianceMinor(actualMinor: 500, budgetedMinor: 400), 100);
    // توفير تحت الموازنة: الفعلي قصر فالانحراف سالب.
    expect(budgetVarianceMinor(actualMinor: 300, budgetedMinor: 400), -100);
    // التطابق صفر.
    expect(budgetVarianceMinor(actualMinor: 400, budgetedMinor: 400), 0);
  });
}
