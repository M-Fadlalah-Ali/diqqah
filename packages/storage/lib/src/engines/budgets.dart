/// محرك الموازنات التقديرية (س455 — الوحدة الثالثة من موجة الوحدات
/// بأمر المالك «سننقل موحدة الوحدات الجديدة كاملة إلى التنفيذ»):
/// تنفيذ القرار D-222 المؤجل بقالبه الخفيف — دوال علوية بمعامل db
/// بريادة bg_ (نمط fa_/pr_ القائم).
///
///
/// س463 (بأمره «اجعل الموازنات التقديرية شهرية أو ربعية أو نصفية
/// أو سنوية»): السطر بدورته — فريده بالحساب×السنة×الدورة (وعنصرها)
/// والفعلي محسوب داخل مدى الدورة من قيوده المرحّلة.
///
/// العقد المحاسبي:
/// - **بلا قيود**: الميزانية أرقام تخطيط لا تمس الدفتر حرفاً —
///   والفعلي يقرأ من القيود المُرحّلة القائمة لحظة العرض (D-089:
///   قراءة محسوبة لا أرقام مخزنة).
/// - الحساب الهدف حر (411 المبيعات أو 541 الرواتب أو أخوهما) لكنه
///   ورقة قائمة بالدليل (رفض صادق إن غاب أو لم يكن ورقة).
library;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:uuid/uuid.dart';

import '../database.dart';

/// معرف حساب بالكود — الورقة الحية حصراً (رفض صادق إن غاب أو لم يكن
/// ورقة: الموازنة تخطيط على ورق الدليل لا رؤوسه).
Future<int> bgAccountIdByCode(DiqqahDatabase db, String code) async {
  final rows = await db.customSelect(
    'SELECT id, is_leaf FROM accounts WHERE code = ? AND is_deleted = 0',
    variables: [Variable.withString(code)],
  ).get();
  if (rows.isEmpty || rows.first.data['is_leaf'] != 1) {
    throw StateError('حساب $code غائب عن الدليل أو ليس ورقة');
  }
  return rows.first.data['id'] as int;
}

/// حفظ سطر موازنة (إدراج أو تحديث): المدقق النقي قبل أي كتابة —
/// والحساب ورقة قائمة — والسطر فريد بالحساب×السنة (تحديث المبلغ
/// بالسطر القائم لا سطرين). يعيد معرف السطر.
Future<int> bgUpsertBudgetLine(
    DiqqahDatabase db, BudgetLineDraft draft) async {
  await db.requireSessionModule('budgets', moduleLabels['budgets']!);
  final errors = validateBudgetLineDraft(
    accountCode: draft.accountCode,
    yearName: draft.yearName,
    amountMinor: draft.amountMinor,
    periodKind: draft.periodKind,
    periodIndex: draft.periodIndex,
  );
  if (errors.isNotEmpty) {
    throw StateError('سطر موازنة غير سليم — ${errors.first.runtimeType}');
  }
  // الحساب ورقة قائمة قبل أي كتابة (رفض صادق مسمّياً).
  await bgAccountIdByCode(db, draft.accountCode.trim());
  final now = DateTime.now().millisecondsSinceEpoch;
  final code = draft.accountCode.trim();
  final year = draft.yearName.trim();
  final existing = await db.customSelect(
    'SELECT id FROM budget_lines WHERE account_code = ? AND year_name = ? '
    'AND period_kind = ? AND period_index = ? AND is_deleted = 0',
    variables: [
      Variable.withString(code),
      Variable.withString(year),
      Variable.withString(draft.periodKind),
      Variable.withInt(draft.periodIndex),
    ],
  ).get();
  if (existing.isNotEmpty) {
    await db.customStatement(
      'UPDATE budget_lines SET amount_minor = ?, updated_at = ? '
      'WHERE id = ?',
      [draft.amountMinor, now, existing.first.data['id'] as int],
    );
    return existing.first.data['id'] as int;
  }
  await db.customStatement(
    'INSERT INTO budget_lines (account_code, year_name, period_kind, '
    'period_index, amount_minor, '
    'uuid, created_at, updated_at, is_deleted) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0)',
    [
      code,
      year,
      draft.periodKind,
      draft.periodIndex,
      draft.amountMinor,
      const Uuid().v4(),
      now,
      now,
    ],
  );
  return (await db.customSelect('SELECT last_insert_rowid() AS id')
          .getSingle())
      .data['id'] as int;
}

/// سطور موازنة سنة مع الفعلي المقارن — القلب المحسوب للوحدة: الفعلي
/// من القيود المُرحّلة على الحساب ضمن سنته المالية (قراءة خالصة).
Future<List<BudgetRow>> bgBudgetsOfYear(DiqqahDatabase db,
    {required String yearName,
    String periodKind = kBudgetPeriodYear,
    int periodIndex = 0}) async {
  final year = yearName.trim();
  // س463: مدى الدورة بحدّيه النصيين — شهورها المحسوبة بالمجال النقي
  // فأولها أولُه وآخرها آخرُه (مقارنة النصوص بالحد الآمن 31).
  final months = budgetPeriodMonths(
      periodKind: periodKind, periodIndex: periodIndex);
  final fromText = '$year-${_twoDigits(months.first)}-01';
  final toText = '$year-${_twoDigits(months.last)}-31';
  final rows = await db.customSelect(
    'SELECT bl.id AS id, bl.account_code AS code, bl.amount_minor AS amount, '
    'a.name AS acc_name, '
    'a.normal_side AS normal_side, '
    'COALESCE((SELECT SUM(ml.debit_minor - ml.credit_minor) '
    'FROM move_lines ml JOIN moves mv ON ml.move_id = mv.id '
    'WHERE ml.account_id = a.id AND mv.is_deleted = 0 AND ml.is_deleted = 0 '
    'AND mv.date_text >= ? AND mv.date_text <= ?), 0) AS actual '
    'FROM budget_lines bl '
    'JOIN accounts a ON a.code = bl.account_code AND a.is_deleted = 0 '
    'WHERE bl.year_name = ? AND bl.period_kind = ? AND bl.period_index = ? '
    'AND bl.is_deleted = 0 '
    'ORDER BY bl.account_code',
    variables: [
      Variable.withString(fromText),
      Variable.withString(toText),
      Variable.withString(year),
      Variable.withString(periodKind),
      Variable.withInt(periodIndex),
    ],
  ).get();
  return [
    for (final r in rows)
      BudgetRow(
        id: r.data['id'] as int,
        accountCode: r.data['code'] as String,
        accountName: r.data['acc_name'] as String,
        yearName: year,
        periodKind: periodKind,
        periodIndex: periodIndex,
        budgetedMinor: r.data['amount'] as int,
        actualMinor: (r.data['actual'] as int).abs(),
      ),
  ];
}

/// الشهر برقمين — مدى الدورة النصي (عرف تواريخ القيود — س463).
String _twoDigits(int n) => n < 10 ? '0$n' : '$n';
