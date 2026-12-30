/// محرك الرواتب والاستحقاقات المتكررة (س454 — الوحدة الثانية من
/// موجة الوحدات بأمر المالك «سننقل موجة الوحدات الجديدة كاملة إلى
/// التنفيذ»): تنفيذ القرار D-221 المؤجل بقالبه الخفيف («سطر استحقاق
/// متكرر») — دوال علوية بمعامل db بريادة pr_ (نمط fa_ بس453 القائم).
///
/// العقد المحاسبي:
/// - **الاستحقاق قيد عام شهري**: مدين حساب المصروف (541 الرواتب أو
///   أخوه) / دائن 213 «مصروفات مستحقة» — بلا صندوق ولا رقم سند:
///   استحقاقٌ لا دفع (الدفع لاحقاً بسند دفع عادي على 213 فتنكسر ذمة
///   الاستحقاق بالسداد).
/// - الحساب 213 يُفعَّل عند أول استحقاق (D-221: «يبقى بحالته» حتى
///   التنفيذ — والآن نُفِّذ) — عين فاعلية 121/122/599 بس453.
/// - الشهر مرة واحدة: تكرار الشهر نفسه لحساب المصروف مرفوض بفهرس
///   فريد — والفترة مفتوحة حارساً (عرف الفواتير والسندات).
library;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart' show Value, Variable;
import 'package:uuid/uuid.dart';

import '../database.dart';
import 'vouchers.dart'
    show v_journalIdByCodeTx, v_insertMoveDraftWithinTx, v_postMoveWithinTx;

/// تفعيل حساب الاستحقاق 213 عند أول استحقاق — بذر فاحص الحالة آمن
/// التكرار (عين faEnsureFixedAssetAccounts بس453).
Future<void> prEnsureAccrualAccounts(DiqqahDatabase db) async {
  await db.customStatement(
      "UPDATE accounts SET is_active = 1, updated_at = ? "
      "WHERE code IN ('213') AND is_active = 0 AND is_deleted = 0",
      [DateTime.now().millisecondsSinceEpoch]);
}

/// معرف حساب بالكود — الحي حصراً (رفض صادق إن غاب).
Future<int> prAccountIdByCode(DiqqahDatabase db, String code) async {
  final rows = await db.customSelect(
    'SELECT id FROM accounts WHERE code = ? AND is_deleted = 0',
    variables: [Variable.withString(code)],
  ).get();
  if (rows.isEmpty) {
    throw StateError('حساب $code غائب عن الدليل');
  }
  return rows.first.data['id'] as int;
}

/// تسجيل استحقاق متكرر: تفعيل 213 فقيد عام مدين المصروف / دائن 213
/// فصف يشير لقيده — والمدقق النقي قبل أي كتابة (عرف currenciesAdd:
/// رسالة واحدة أول خطأ). يعيد معرف القيد.
Future<int> prCreateAccrual(
    DiqqahDatabase db, RecurringAccrualDraft draft) async {
  await db.requireSessionModule('payroll', moduleLabels['payroll']!);
  final errors = validateRecurringAccrualDraft(
    name: draft.name,
    expenseAccountCode: draft.expenseAccountCode,
    monthText: draft.monthText,
    amountMinor: draft.amountMinor,
    todayIso: todayIsoDate(),
  );
  if (errors.isNotEmpty) {
    throw StateError('استحقاق غير سليم — ${errors.first.runtimeType}');
  }
  return db.transaction(() async {
    await prEnsureAccrualAccounts(db);
    final expenseId = await prAccountIdByCode(db, draft.expenseAccountCode);
    final accrualId = await prAccountIdByCode(db, '213');
    // حارس التكرار قبل القيد: الشهر نفسه لحساب المصروف مرة واحدة
    // (الفهرس الفريد ظهره الأخير — والرسالة صادقة مسمّية الشهر).
    final dupe = await db.customSelect(
      'SELECT id FROM recurring_accruals '
      'WHERE expense_account_code = ? AND month_text = ? AND is_deleted = 0',
      variables: [
        Variable.withString(draft.expenseAccountCode.trim()),
        Variable.withString(draft.monthText),
      ],
    ).get();
    if (dupe.isNotEmpty) {
      throw StateError('استحقاق ${draft.expenseAccountCode.trim()} لشهر '
          '${draft.monthText} مسجل من قبل');
    }
    final period =
        findPeriodForDate(await db.ledgerPeriods(), draft.monthText);
    if (period == null) {
      throw StateError('لا فترة حاضنة لشهر الاستحقاق ${draft.monthText}');
    }
    if (!period.isOpen) {
      throw StateError('فترة شهر الاستحقاق ${draft.monthText} مقفلة');
    }
    final journalId = await v_journalIdByCodeTx(db, 'general');
    final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
      journalId: journalId,
      dateText: draft.monthText,
      narration: 'استحقاق متكرر: ${draft.name.trim()} — '
          '${draft.monthText.substring(0, 7)}',
      refDocType: 'recurring_accrual',
      lines: [
        MoveLineDraft(
            accountId: expenseId,
            debitMinor: draft.amountMinor,
            creditMinor: 0),
        MoveLineDraft(
            accountId: accrualId, debitMinor: 0, creditMinor: draft.amountMinor),
      ],
    ));
    await v_postMoveWithinTx(db, moveId, sequenceKind: ledgerMoveSequenceKind);
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      'INSERT INTO recurring_accruals (name, expense_account_code, '
      'month_text, amount_minor, move_id, uuid, created_at, updated_at, '
      'is_deleted) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0)',
      [
        draft.name.trim(),
        draft.expenseAccountCode.trim(),
        draft.monthText,
        draft.amountMinor,
        moveId,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    // حدث الاستحقاق (07 §2.3: لا عملية بلا حدث) — اللقطة خفيفة
    // بعناصرها الحاكمة (البيان والحساب والشهر والمبلغ والقيد).
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: DateTime.now().millisecondsSinceEpoch,
        deviceId: await db.deviceId(),
        entityType: 'recurring_accrual',
        entityId: Value(
            (await db.customSelect('SELECT last_insert_rowid() AS id')
                    .getSingle())
                .data['id'] as int),
        action: 'created',
        payload: await db.sealLogText(
            '{"name": "${draft.name.trim()}", '
            '"account": "${draft.expenseAccountCode.trim()}", '
            '"month": "${draft.monthText}", '
            '"amount_minor": ${draft.amountMinor}}'),
        uuid: const Uuid().v4(),
      ),
    );
    return moveId;
  });
}

/// استحقاقات المنشأة للعرض — الأحدث أولاً (قراءة خالصة).
Future<List<RecurringAccrualRow>> prRecurringAccrualsOf(
    DiqqahDatabase db) async {
  final rows = await db.customSelect(
    'SELECT id, name, expense_account_code, month_text, amount_minor, '
    'move_id FROM recurring_accruals '
    'WHERE is_deleted = 0 ORDER BY month_text DESC, id DESC',
  ).get();
  return [
    for (final r in rows)
      RecurringAccrualRow(
        id: r.data['id'] as int,
        name: r.data['name'] as String,
        expenseAccountCode: r.data['expense_account_code'] as String,
        monthText: r.data['month_text'] as String,
        amountMinor: r.data['amount_minor'] as int,
        moveId: r.data['move_id'] as int?,
      ),
  ];
}
