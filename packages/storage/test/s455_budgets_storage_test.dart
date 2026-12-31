import 'package:test/test.dart';

import 'frozen_year.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س455 (تنفيذ D-222 — الوحدة الثالثة من موجة الوحدات): محرك
/// الموازنات التقديرية — ترحيلة v61 بجدولها، والسطر فريد
/// بالحساب×السنة (تحديث لا سطرين)، والفعلي محسوب من القيود القائمة.
void main() {
  late DiqqahDatabase db;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    // س484: شهر الاستحقاق الثابت (كانون الأول) لا يقع مستقبلاً في أوائل
    // السنة فتُضاف سنة 2026 بفتراتها وتصير أرضية الملف (درس رأس السنة).
    await ensureFrozenYear(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<String> seededYear() async {
    // س484: سنة الأرضية الثابتة (2026) المضافة بالعُدة أعلاه.
    return '2026';
  }

  Future<int> accountBalanceByCode(String code) async => (await db.customSelect(
        'SELECT COALESCE(SUM(debit_minor - credit_minor), 0) AS bal '
        'FROM move_lines WHERE account_id = '
        '(SELECT id FROM accounts WHERE code = ?)',
        variables: [Variable.withString(code)],
      ).getSingle()).data['bal'] as int;

  test('ترحيلة v61: جدول سطور الموازنة قائم — بلا قيود أصلاً', () async {
    expect(DiqqahDatabase.schemaVersionValue, 63); // س455 بعرف س387
    final tables = await db.customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name = "
      "'budget_lines'",
    ).get();
    expect(tables, hasLength(1), reason: 'س455: جدول الترحيلة v61');
    // الميزانية أرقام تخطيط لا تمس الدفتر: بلا سطور لا قيود جديدة.
    expect(await accountBalanceByCode('541'), 0,
        reason: 'س455: بلا قيود — الميزانية تخطيط');
  });

  test('السطر: فريد بالحساب×السنة — والتحديث يحدّث المبلغ لا يضيف',
      () async {
    final year = await seededYear();
    final id1 = await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      amountMinor: 6000000000, // ستون ألف ليرة شهرياً بسنة
    ));
    expect(id1, isPositive);
    // السطر القائم نفسه: التحديث يحدّث المبلغ.
    final id2 = await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      amountMinor: 7200000000, // رفع التقدير
    ));
    expect(id2, id1, reason: 'س455: تحديث السطر القائم لا سطر جديد');
    final rows = await db.budgetsOfYear(yearName: year);
    expect(rows, hasLength(1));
    expect(rows.single.budgetedMinor, 7200000000);
    expect(rows.single.accountName, 'الرواتب والأجور');

    // الحساب غير الورقة يُرفض صادقاً (رؤوس الدليل لا تخطَّط).
    try {
      await db.upsertBudgetLine(BudgetLineDraft(
        accountCode: '54',
        yearName: year,
        amountMinor: 100,
      ));
      fail('رئيس الدليل كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('ليس ورقة'));
    }
    // والحساب الغائب كذلك.
    try {
      await db.upsertBudgetLine(BudgetLineDraft(
        accountCode: '999',
        yearName: year,
        amountMinor: 100,
      ));
      fail('الحساب الغائب كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('غائب عن الدليل'));
    }
  });

  test('الفعلي المقارن: محسوب من القيود المُرحّلة القائمة', () async {
    final year = await seededYear();
    // موازنة على 541 — ثم استحقاق رواتب فعلي بقيد س454 القائم.
    await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '541',
      yearName: year,
      amountMinor: 500000000,
    ));
    await db.createRecurringAccrual(RecurringAccrualDraft(
      name: 'رواتب شهر كانون الأول',
      expenseAccountCode: '541',
      monthText: '$year-12-01',
      amountMinor: 50000000, // خمسمائة ألف ليرة فعلاً
    ));
    final rows = await db.budgetsOfYear(yearName: year);
    expect(rows.single.actualMinor, 50000000,
        reason: 'س455: الفعلي من القيود المُرحّلة — 541 مدين بها');
    // والانحراف محسوب بالمجال النقي (فوق الموازنة موجب).
    expect(
        budgetVarianceMinor(
            actualMinor: rows.single.actualMinor,
            budgetedMinor: rows.single.budgetedMinor),
        -450000000,
        reason: 'س455: الفعلي تحت التقدير فالانحراف سالب');
    // وبلا قيود على حساب آخر: فعليه صفر.
    await db.upsertBudgetLine(BudgetLineDraft(
      accountCode: '542',
      yearName: year,
      amountMinor: 200000000,
    ));
    final rows2 = await db.budgetsOfYear(yearName: year);
    final rent = rows2.firstWhere((r) => r.accountCode == '542');
    expect(rent.actualMinor, 0, reason: 'بلا قيود على الإيجارات بعد');
  });
}
