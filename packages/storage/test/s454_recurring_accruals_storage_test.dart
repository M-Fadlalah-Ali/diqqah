import 'package:test/test.dart';

import 'frozen_year.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س454 (تنفيذ D-221 — الوحدة الثانية من موجة الوحدات): محرك
/// الاستحقاقات المتكررة — ترحيلة v60 بجدولها، والاستحقاق قيد عام
/// 541/213 يفعّل 213، والفهرس الفريد يحرم شهرين لحساب واحد.
void main() {
  late DiqqahDatabase db;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    // س484: شهر الاستحقاق لا يقع مستقبلاً في أوائل السنة فتُضاف سنة 2026
    // بفتراتها وتصير أرضية الملف (درس رأس السنة).
    await ensureFrozenYear(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<String> inYear(String md) async {
    // س484: سنة الأرضية الثابتة (2026) المضافة بالعُدة أعلاه.
    return '2026-$md';
  }

  Future<int> accountActiveByCode(String code) async => (await db.customSelect(
        'SELECT is_active AS a FROM accounts WHERE code = ?',
        variables: [Variable.withString(code)],
      ).getSingle()).data['a'] as int;

  Future<int> accountBalanceByCode(String code) async => (await db.customSelect(
        'SELECT COALESCE(SUM(debit_minor - credit_minor), 0) AS bal '
        'FROM move_lines WHERE account_id = '
        '(SELECT id FROM accounts WHERE code = ?)',
        variables: [Variable.withString(code)],
      ).getSingle()).data['bal'] as int;

  test('ترحيلة v60: الجدول قائم و213 معطل حتى أول استحقاق (D-221)', () async {
    expect(DiqqahDatabase.schemaVersionValue, 63); // س463: v63 (عقب س454: v60) بعرف س387
    final tables = await db.customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name = "
      "'recurring_accruals'",
    ).get();
    expect(tables, hasLength(1), reason: 'س454: جدول الترحيلة v60');
    expect(await accountActiveByCode('213'), 0,
        reason: 'D-221: 213 معطل حتى أول استحقاق — والآن بسند تنفيذ');
    expect(await accountActiveByCode('541'), 1,
        reason: '541 كان يدوياً بحصر الدليل — لا تعطيل فيه');
  });

  test('الاستحقاق: قيد عام 541/213 يفعّل 213 — والشهر مرة واحدة', () async {
    final month = await inYear('12-01');
    final moveId = await db.createRecurringAccrual(RecurringAccrualDraft(
      name: 'رواتب الموظفين',
      expenseAccountCode: '541',
      monthText: month,
      amountMinor: 500000000, // خمسة آلاف ليرة (خانتان صغريتان)
    ));
    expect(moveId, isPositive);
    // 213 فُعّل — والقيد: 541 مدين و213 دائن بالمبلغ ذاته.
    expect(await accountActiveByCode('213'), 1);
    expect(await accountBalanceByCode('541'), 500000000);
    expect(await accountBalanceByCode('213'), -500000000);
    // الصف يشير لقيده.
    final rows = await db.recurringAccrualsOf();
    expect(rows, hasLength(1));
    expect(rows.single.expenseAccountCode, '541');
    expect(rows.single.monthText, month);
    expect(rows.single.moveId, isPositive);
    // التكرار ممنوع (الفهرس الفريد ظهره — والرسالة صادقة).
    try {
      await db.createRecurringAccrual(RecurringAccrualDraft(
        name: 'رواتب مكررة',
        expenseAccountCode: '541',
        monthText: month,
        amountMinor: 1,
      ));
      fail('الشهر المكرر كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('مسجل من قبل'));
    }
    // حساب مصروف آخر بالشهر ذاته مقبول — الفهرس للحساب×الشهر.
    final move2 = await db.createRecurringAccrual(RecurringAccrualDraft(
      name: 'إيجار المحل',
      expenseAccountCode: '542',
      monthText: month,
      amountMinor: 250000000,
    ));
    expect(move2, isPositive);
    expect(await accountBalanceByCode('542'), 250000000);
    expect((await db.recurringAccrualsOf()), hasLength(2));
  });

  test('الفترة المقفلة ترفض الاستحقاق صادقاً (عرف الفواتير)', () async {
    final month = await inYear('11-01'); // شهر سابق مفتوح
    await db.createRecurringAccrual(RecurringAccrualDraft(
      name: 'رواتب تشرين الثاني',
      expenseAccountCode: '541',
      monthText: month,
      amountMinor: 100000,
    ));
    // إقفال فترة تشرين الثاني فالاستحقاق الثاني عليها يُرفض.
    final period = (await db.ledgerPeriods())
        .firstWhere((p) => p.startDateText == month);
    await db.closePeriod(period.id, draftsConfirmed: true);
    try {
      await db.createRecurringAccrual(RecurringAccrualDraft(
        name: 'مصروف آخر مقفلة',
        expenseAccountCode: '545',
        monthText: month,
        amountMinor: 50000,
      ));
      fail('الاستحقاق على فترة مقفلة كان سيقبل');
    } on StateError catch (e) {
      expect('$e', contains('مقفلة'));
    }
  });
}
