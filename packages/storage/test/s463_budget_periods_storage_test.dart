import 'package:test/test.dart';

import 'frozen_year.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س463 (الموازنات التقديرية بالدورات — بأمر المالك «اجعل
/// الموازنات التقديرية شهرية أو ربعية أو نصفية أو سنوية»): ترحيلة v63
/// بعمودي الدورة — والسطر فريد بالحساب×السنة×الدورة — والفعلي محسوب
/// داخل مدى الدورة وحده من قيوده المرحّلة — والقديم كله «سنة كاملة».
void main() {
  late DiqqahDatabase db;
  late String year;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    // س484: أشهر الاستحقاق لا تقع مستقبلاً في أوائل السنة فتُضاف سنة
    // 2026 بفتراتها وتصير سنة الملف كله (درس رأس السنة).
    await ensureFrozenYear(db);
    year = '2026';
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> balanceOf(String code, String from, String to) async =>
      (await db.customSelect(
        'SELECT COALESCE(SUM(ml.debit_minor - ml.credit_minor), 0) AS bal '
        'FROM move_lines ml JOIN moves mv ON ml.move_id = mv.id '
        'JOIN accounts a ON a.id = ml.account_id '
        'WHERE a.code = ? AND mv.is_deleted = 0 AND ml.is_deleted = 0 '
        'AND mv.date_text >= ? AND mv.date_text <= ?',
        variables: [
          Variable.withString(code),
          Variable.withString(from),
          Variable.withString(to),
        ],
      ).getSingle()).data['bal'] as int;

  Future<void> accrual(String month, int amount) async {
    await db.createRecurringAccrual(RecurringAccrualDraft(
      name: 'رواتب $month',
      expenseAccountCode: '541',
      monthText: '$year-$month',
      amountMinor: amount,
    ));
  }

  test('ترحيلة v63: عمودا الدورة قائمان والقديم كله «سنة كاملة»', () async {
    expect(DiqqahDatabase.schemaVersionValue, 63); // س463 بعرف س387
    final cols = (await db.customSelect(
            "SELECT name FROM pragma_table_info('budget_lines')")
        .get())
        .map((r) => r.data['name'] as String)
        .toSet();
    expect(cols.containsAll({'period_kind', 'period_index'}), isTrue,
        reason: 'س463: عمودا الدورة بترحيلة v63');
    // سطر سنوي بالقائم (بلا دورة صريحة) — يُخزَّن «سنة كاملة».
    await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      amountMinor: 7200000000,
    ));
    final row = (await db.customSelect(
      'SELECT period_kind, period_index FROM budget_lines',
    ).getSingle());
    expect(row.data['period_kind'], 'year');
    expect(row.data['period_index'], 0);
    // ويُقرأ بقراءة السنة الكاملة القائمة حرفاً.
    expect((await db.budgetsOfYear(yearName: year)), hasLength(1));
  });

  test('الدورات: فريدها بالحساب×السنة×الدورة — والفعلي بمدى الدورة وحده',
      () async {
    // استحقاقات رواتب بأشهر متفرقة: كانون الثاني 100 وآذار 200
    // وحزيران 300 (كلها قيود عامة على 541 بتواريخها).
    await accrual('01-01', 100000000);
    await accrual('03-01', 200000000);
    await accrual('06-01', 300000000);

    // موازنة شهرية لكانون الثاني ولمرد التحويل نفسه بآذار — فريدهما
    // بالدورة (حساب واحد بسنة واحدة بدورتين مختلفتين).
    final m1 = await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      periodKind: kBudgetPeriodMonth,
      periodIndex: 1,
      amountMinor: 90000000,
    ));
    final m3 = await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      periodKind: kBudgetPeriodMonth,
      periodIndex: 3,
      amountMinor: 250000000,
    ));
    expect(m1, isPositive);
    expect(m3, isPositive);

    // قراءة شهر كانون الثاني: سطره وحده وفعليه كانون الثاني وحده.
    final jan = await db.budgetsOfYear(
        yearName: year,
        periodKind: kBudgetPeriodMonth,
        periodIndex: 1);
    expect(jan, hasLength(1));
    expect(jan.single.budgetedMinor, 90000000);
    expect(jan.single.actualMinor, 100000000,
        reason: 'س463: الفعلي داخل مدى الدورة (كانون الثاني وحده)');

    // وآذار وحده كذلك.
    final mar = await db.budgetsOfYear(
        yearName: year,
        periodKind: kBudgetPeriodMonth,
        periodIndex: 3);
    expect(mar.single.actualMinor, 200000000);

    // سطور الدورات الأعلى تُدرج فتُقرأ — الربع والنصف والسنة.
    await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      periodKind: kBudgetPeriodQuarter,
      periodIndex: 1,
      amountMinor: 350000000,
    ));
    await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      periodKind: kBudgetPeriodHalf,
      periodIndex: 1,
      amountMinor: 700000000,
    ));
    await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      amountMinor: 1400000000,
    ));

    // الربع الأول (01..03): فعليه كانون الثاني وآذار معاً.
    final q1 = await db.budgetsOfYear(
        yearName: year,
        periodKind: kBudgetPeriodQuarter,
        periodIndex: 1);
    expect(q1.single.actualMinor, 300000000,
        reason: 'س463: الربع الأول = كانون الثاني + آذار');

    // النصف الأول (01..06): الثلاثة كلها.
    final h1 = await db.budgetsOfYear(
        yearName: year,
        periodKind: kBudgetPeriodHalf,
        periodIndex: 1);
    expect(h1.single.actualMinor, 600000000,
        reason: 'س463: النصف الأول = الثلاثة أشهر');

    // والسنة الكاملة كذلك.
    final annual = await db.budgetsOfYear(yearName: year);
    expect(annual.single.actualMinor, 600000000);

    // السطر الواحل بحساب واحد بسنة واحدة بدورتين — لا تعارض
    // (برهان الفهرس الفريد الجديد) والتحديث يحدّث سطر دوره وحده.
    final m1Again = await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      periodKind: kBudgetPeriodMonth,
      periodIndex: 1,
      amountMinor: 95000000,
    ));
    expect(m1Again, m1, reason: 'س463: تحديث سطر دوره لا سطراً جديداً');
    final janAgain = await db.budgetsOfYear(
        yearName: year,
        periodKind: kBudgetPeriodMonth,
        periodIndex: 1);
    expect(janAgain.single.budgetedMinor, 95000000);
  });

  test('مدى الدورة بلسان التاريخ: القيود داخل مداه وحده', () async {
    await accrual('07-01', 50000000);
    // النصف الثاني (07..12): فعليه حزيران؟ لا — حزيران بالنصف الأول —
    // فالنصف الثاني يقرأ تموز وحده (وحزيران وشباط وآذار خارجه).
    await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      periodKind: kBudgetPeriodHalf,
      periodIndex: 2,
      amountMinor: 48000000,
    ));
    final h2 = await db.budgetsOfYear(
        yearName: year,
        periodKind: kBudgetPeriodHalf,
        periodIndex: 2);
    expect(h2.single.actualMinor, 50000000,
        reason: 'س463: تموز وحده داخل النصف الثاني — حزيران خارجه');
    // وبرهان المدى الموازي: رصيد الحساب داخل مدى النصف الثاني
    // (تموز وحده) يطابق فعلي دوره.
    expect(await balanceOf('541', '$year-07-01', '$year-12-31'),
        50000000,
        reason: 'س463: المدى النصي للنصف الثاني — تموز وحده داخله');
  });
}
