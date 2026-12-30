/// محرك سجل الشيكات (س458 — الوحدة الخامسة من موجة الوحدات بأمر
/// المالك «أرى إنهاء تنفيذ موجة الوحدات الجديدة كاملة بخطواتها
/// الثمانية»): سدّ فجوة D-219 المسمّاة — «ولا سجل شيكات» — فوق
/// المنفَّذ بس236/د10 (الصندوق الجاري والتسوية والتحويل) — دوال
/// علوية بمعامل db بريادة bk_ (نمط fa_/pr_/bg_ القائم).
///
/// العقد:
/// - **السجل متابعة لا دفتر**: تسجيل الشيك وحسمه (تحصيل/سداد/إرجاع)
///   لا يكتب قيداً ولا يحرك حساباً حرفاً — D-219: «لا حساب جديد
///   بدليل الحسابات إلا بقرار لاحق عند التنفيذ» — فالترحيل المحاسبي
///   بيد المحاسب بسند القبض/الصرف القائم على الحساب الجاري، والسجل
///   يحفظ ما وعد به الشيك وتاريخه حتى لا يُنسى.
/// - الصندوق المعني جارٍ بنكي حصراً (رفض صادق إن كان نقدياً — الشيك
///   أداة بنك لا صندوق نقد).
/// - الحسم باتجاه واحد: قيد الانتظار → محصّل/مسدد أو مرتجع — ولا
///   عودة لحالة محسومة (عرف حالات المستندات القائم).
/// - كل عملية بحدث إلحاقي (07 §2.3): التسجيل والتحصيل/السداد
///   والارتداد أحداث بلقطاتها الخفيفة.
library;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart' show Value, Variable;
import 'package:uuid/uuid.dart';

import '../database.dart';

/// تسجيل شيك: المدقق النقي قبل أي كتابة (عرف currenciesAdd) — فالجهة
/// موجودة بالسجل والصندوق جارٍ بنكي حي. يعيد معرف الشيك.
Future<int> bkCreateCheque(DiqqahDatabase db, ChequeDraft draft) async {
  await db.requireSessionModule('boxes', moduleLabels['boxes']!);
  final errors = validateChequeDraft(
    number: draft.number,
    partyNumber: draft.partyNumber,
    direction: draft.direction,
    issueDateText: draft.issueDateText,
    dueDateText: draft.dueDateText,
    amountMinor: draft.amountMinor,
  );
  if (errors.isNotEmpty) {
    throw StateError('شيك غير سليم — ${errors.first.runtimeType}');
  }
  // الجهة موجودة بالسجل — والاسم لقطة يوم التسجيل (السجل أثر).
  final partyRows = await db.customSelect(
    'SELECT id, name FROM parties WHERE number = ? AND is_deleted = 0',
    variables: [Variable.withString(draft.partyNumber.trim())],
  ).get();
  if (partyRows.isEmpty) {
    throw StateError(
        'الجهة رقم ${draft.partyNumber.trim()} غير موجودة بالأطراف');
  }
  final partyId = partyRows.first.data['id'] as int;
  final partyName = partyRows.first.data['name'] as String;
  // الصندوق جارٍ بنكي حي حصراً — الشيك أداة بنك.
  final boxRows = await db.customSelect(
    'SELECT id, kind FROM cash_boxes WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(draft.cashBoxId)],
  ).get();
  if (boxRows.isEmpty || boxRows.first.data['kind'] != 'bank') {
    throw StateError('سجل الشيكات لصناديق الحساب الجاري البنكية حصراً — '
        'الصندوق المحدد نقدي أو غائب');
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  await db.customStatement(
    'INSERT INTO cheques (number, direction, party_id, party_name, '
    'cash_box_id, issue_date_text, due_date_text, amount_minor, status, '
    'uuid, created_at, updated_at, is_deleted) '
    "VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?, ?, ?, 0)",
    [
      draft.number.trim(),
      draft.direction,
      partyId,
      partyName,
      draft.cashBoxId,
      draft.issueDateText,
      draft.dueDateText,
      draft.amountMinor,
      const Uuid().v4(),
      now,
      now,
    ],
  );
  final chequeId = (await db
          .customSelect('SELECT last_insert_rowid() AS id')
          .getSingle())
      .data['id'] as int;
  // حدث التسجيل (07 §2.3: لا عملية بلا حدث) — اللقطة خفيفة بعناصرها
  // الحاكمة (الرقم والاتجاه والجهة والمبلغ والاستحقاق).
  await db.into(db.events).insert(
    EventsCompanion.insert(
      eventAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: await db.deviceId(),
      entityType: 'cheque',
      entityId: Value(chequeId),
      action: 'created',
      payload: await db.sealLogText(
          '{"number": "${draft.number.trim()}", '
          '"direction": "${draft.direction}", '
          '"party": "$partyName", '
          '"amount_minor": ${draft.amountMinor}, '
          '"due": "${draft.dueDateText}"}'),
      uuid: const Uuid().v4(),
    ),
  );
  return chequeId;
}

/// شيكات السجل للعرض — الأقرب استحقاقاً أولاً (السجل تشغيلي: ما
/// يحين أولاً يُعرض أولاً)، ثم الأحدث تسجيلاً (قراءة خالصة).
Future<List<ChequeRow>> bkChequesOf(DiqqahDatabase db,
    {String? status}) async {
  final filter = (status == null || status.isEmpty)
      ? ''
      : 'AND c.status = ?';
  final rows = await db.customSelect(
    'SELECT c.id AS id, c.number AS number, c.direction AS direction, '
    'c.party_name AS party, c.cash_box_id AS box_id, '
    'cb.name AS box_name, c.issue_date_text AS issue, '
    'c.due_date_text AS due, c.amount_minor AS amount, c.status AS status, '
    'c.settled_date_text AS settled '
    'FROM cheques c JOIN cash_boxes cb ON cb.id = c.cash_box_id '
    'WHERE c.is_deleted = 0 $filter '
    'ORDER BY (c.status = \'pending\') DESC, c.due_date_text ASC, c.id DESC',
    variables: [
      if (filter.isNotEmpty) Variable.withString(status!),
    ],
  ).get();
  return [
    for (final r in rows)
      ChequeRow(
        id: r.data['id'] as int,
        number: r.data['number'] as String,
        direction: r.data['direction'] as String,
        partyName: r.data['party'] as String,
        cashBoxId: r.data['box_id'] as int,
        boxName: r.data['box_name'] as String,
        issueDateText: r.data['issue'] as String,
        dueDateText: r.data['due'] as String,
        amountMinor: r.data['amount'] as int,
        status: r.data['status'] as String,
        settledDateText: r.data['settled'] as String?,
      ),
  ];
}

/// حسم الشيك: قيد الانتظار → محصّل/مسدد أو مرتجع بتاريخه — باتجاه
/// واحد لا رجعة فيه (عرف حالات المستندات) — وحدثه يكتب أثره.
Future<void> bkSettleCheque(
  DiqqahDatabase db, {
  required int chequeId,
  required String status,
  required String dateText,
}) async {
  await db.requireSessionModule('boxes', moduleLabels['boxes']!);
  if (!chequeStatusKnown(status)) {
    throw StateError('حالة حسم غير معروفة: $status');
  }
  if (!isValidIsoDate(dateText)) {
    throw StateError('تاريخ الحسم $dateText بصيغة YYYY-MM-DD غير صالح');
  }
  final rows = await db.customSelect(
    'SELECT id, number, amount_minor, status FROM cheques '
    'WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(chequeId)],
  ).get();
  if (rows.isEmpty) {
    throw StateError('الشيك رقم $chequeId غائب عن السجل');
  }
  if (rows.first.data['status'] != 'pending') {
    throw StateError('الشيك ليس قيد الانتظار — حالته محسومة');
  }
  final number = rows.first.data['number'] as String;
  final amountMinor = rows.first.data['amount_minor'] as int;
  await db.customStatement(
    'UPDATE cheques SET status = ?, settled_date_text = ?, '
    'updated_at = ? WHERE id = ?',
    [
      status,
      dateText,
      DateTime.now().millisecondsSinceEpoch,
      chequeId,
    ],
  );
  // حدث الحسم — اللقطة خفيفة (الرقم والمبلغ والحالة الجديدة).
  await db.into(db.events).insert(
    EventsCompanion.insert(
      eventAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: await db.deviceId(),
      entityType: 'cheque',
      entityId: Value(chequeId),
      action: status,
      payload: await db.sealLogText(
          '{"number": "$number", '
          '"amount_minor": $amountMinor, '
          '"status": "$status", '
          '"settled_date": "$dateText"}'),
      uuid: const Uuid().v4(),
    ),
  );
}
