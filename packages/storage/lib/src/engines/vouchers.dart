// مكتبة محرك النقدية — الوحدة الحقيقية الثالثة بدفعة ج3 من الطبقة ب
// (وثيقة 17 §2-2/§3-ب — تنفيذ 2026-12-08). كانت خلطة خاصة جزءاً من
// مكتبة database.dart منذ ب3، واليوم مكتبة حقيقية مستقلة تستورد
// درِفت والمجال وdatabase.dart — استيراد دائري قانوني أثبتته التجربة
// الحدّية الرابعة (عرف ب3/ب4 — س285).
//
// القرار الهندسي الفرعي (عرف §6-4 — يُعرض مع دفعته): أجساد العنقود
// الـ61 (49 عضواً + 10 متطلبات من 12 — أُبقيت sealLogText/openLogText
// بجسد الصنف لاعتمادهما الحقل الخاص _p3LogCipher + سلسلة عمق:
// _recordMoveEvent و_moveSnapshot — وعاد _postMoveWithinTx رابعاً بدليل الخصوصية) صارت دوال علوية عامة
// بمعامل واحد db من نوع DiqqahDatabase — يقدم بالوراثة جداول درِفت
// وبأعضاء الجسد عبر جسوره — بأسماء مميزة بسابقة v+كبير تمنع تصادم
// فضاء الأسماء مع الجسور بجسد الصنف، وكل استدعاء داخلي بينها صار
// db.X — فالوصول للقاعدة بمعامل واحد حيث لسلوك يُنقل.
//
// العائقان البنيويان الموثقان بالتجارب (س285): الرابع (ج2) الخلطات
// لا تنتقل لمكتبة أخرى، والخامس (ج3) خلطة على الصنف العام يطبقها
// الصنف ذاته دوران تناسلي ممنوع (recursive_interface_inheritance).
import 'dart:convert';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
const String custodyCapMetaKey = 'vouchers.custody_cap_minor';

const String counterWidthMetaKey = 'numbering.counter_width';

Future<CashBoxRow?> v_cashBoxByIdTx(DiqqahDatabase db, int id) async {
final rows = await db.customSelect(
  'SELECT id, name, currency_id, account_id, opening_balance_base_minor '
  'FROM cash_boxes WHERE id = ? AND is_deleted = 0',
  variables: [Variable.withInt(id)],
).get();
if (rows.isEmpty) return null;
final d = rows.first.data;
return CashBoxRow(
  id: d['id'] as int,
  name: d['name'] as String,
  currencyId: d['currency_id'] as int,
  accountId: d['account_id'] as int,
  openingBalanceBaseMinor: d['opening_balance_base_minor'] as int,
);
}

/// رصيد صندوق بالأساسية: الافتتاحي + الداخل − الخارج (05 §5) —
/// ن-36 (س324 — أ): بلا تاريخ فهو الرصيد الآني كاملاً، وبتاريخ كشف
/// فحركة الصندوق تُحتسب بتاريخ مستندها المرحّل (لقطة تاريخ الكشف لا
/// تاريخ اليوم) — فكشف نهاية الشهر الماضي يُقارن برصيد لحظة نهاية
/// الشهر لا ب today. حركة الافتتاح المستوردة مرجعها القيد ذاته
/// (import_opening بمعرّف القيد)، وسائر الحركات بمرجع مستندها
/// (سند/تحويل/تسوية/فاتورة) — والحركة اليتيمة (بلا مستند مرحّل — خرق
/// T3) تُحتسب بالرصيد إدراجاً (لا تاريخ لها فيُعجز استثناءها).
Future<int> v_cashBoxBalanceTx(DiqqahDatabase db, int boxId,
    {String? asOfText}) async {
  final rows = await db.customSelect(
    "SELECT (SELECT COALESCE(opening_balance_base_minor, 0) FROM cash_boxes "
    "WHERE id = ?1) + "
    "(SELECT COALESCE(SUM(CASE WHEN kind IN ('in', 'transfer_in', 'reval_in') THEN amount_base_minor "
    "ELSE -amount_base_minor END), 0) FROM cash_movements "
    "WHERE cash_box_id = ?1"
    "${asOfText == null ? '' : _cashMovementDateFilter()}"
    ") AS balance",
    variables: [
      Variable.withInt(boxId),
      if (asOfText != null) Variable.withString(asOfText),
    ],
  ).get();
  return rows.first.data['balance'] as int;
}

/// ن-36 (س324 — أ): شرط فلتر تاريخ حركات الصندوق — تاريخ الحركة هو
/// تاريخ مستندها المرحّل (أقدم قيد مطابق للمرجع حصراً فلا يلتقط عكساً
/// بمرجع آخر)، والحركة اليتيمة بلا تاريخ تُدرج (رصيد متحفظ لا يُسقط
/// ما لا تاريخ له).
String _cashMovementDateFilter() =>
    " AND COALESCE((SELECT MIN(m.date_text) FROM moves m WHERE "
    "(cash_movements.ref_doc_type = 'import_opening' AND m.id = cash_movements.ref_doc_id) "
    "OR (cash_movements.ref_doc_type <> 'import_opening' "
    "AND m.ref_doc_type = cash_movements.ref_doc_type "
    "AND m.ref_doc_id = cash_movements.ref_doc_id)), '') <= ?2";

/// رصيد صندوق بالأساسية (الافتتاحي + الداخل − الخارج).
Future<int> vCashBoxBalanceOf(DiqqahDatabase db, int boxId) => v_cashBoxBalanceTx(db, boxId);

Future<CashBoxRow?> vCashBoxById(DiqqahDatabase db, int id) => v_cashBoxByIdTx(db, id);

  /// س-62: إنشاء صندوق جديد بحسابه الورقي 111x التالي (03 §3: «يُنشأ معه
  /// حساب ورقي لكل صندوق جديد (1112, 1113...)» — D-086 معروض): حساب ورقي
  /// مفعّل تحت 111 بعمته اسم الصندوق، وصندوق برصيد افتتاحي صفر وعملة
  /// واحدة لا تتغير (سند كل صندوق بعملته).
Future<int> vCreateCashBox(DiqqahDatabase db, {
  required String name,
  required int currencyId,

  /// س236 (د10 — النوع الجارٍ): 'cash' نقدي افتراضاً و'bank' جارٍ
  /// بنكي (ومعه اسم البنك ورقم الحساب — بيتان بيانيان للصندوق
  /// البنكي لا حقول إلزام فالاسم يكفي، والرقم لاحقاً).
  String kind = 'cash',
  String? bankName,
  String? accountNumber,
}) async {
  final trimmed = name.trim();
  if (trimmed.isEmpty) {
    throw StateError('اسم الصندوق إلزامي');
  }
  final cur = await db.customSelect(
    'SELECT id FROM currencies WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(currencyId)],
  ).get();
  if (cur.isEmpty) {
    throw StateError('عملة الصندوق غير معروفة (س-03: «صندوق غير معرف»)');
  }
  final dup = await db.customSelect(
    'SELECT id FROM cash_boxes WHERE name = ? AND is_deleted = 0',
    variables: [Variable.withString(trimmed)],
  ).get();
  if (dup.isNotEmpty) {
    throw StateError('اسم الصندوق «$trimmed» مستخدم سلفاً');
  }
  if (kind != 'cash' && kind != 'bank') {
    throw StateError('نوع صندوق غير معروف: $kind');
  }
  return db.transaction(() => v_createCashBoxWithinTx(db, 
      name: trimmed,
      currencyId: currencyId,
      kind: kind,
      bankName: bankName?.trim(),
      accountNumber: accountNumber?.trim()));
}

  /// س141 (الوحدة 5 — 05 §3.3): الشطر الداخلي لإنشاء الصندوق — حساب
  /// ورقي آلي تحت 111 (F-199) وصندوقه بعملته الواحدة؛ يستدعى داخل
  /// معاملة قائمة حصراً: استيراد الأرصدة الكاملة يفتح صناديق عملاته
  /// النقد بمعاملته الواحدة فلا مسار ثاني ولا صندوق بلا قيده.
Future<int> v_createCashBoxWithinTx(DiqqahDatabase db, {
  required String name,
  required int currencyId,
  String kind = 'cash',
  String? bankName,
  String? accountNumber,
}) async {
  final trimmed = name.trim();
  final now = DateTime.now().millisecondsSinceEpoch;
  final maxRow = await db.customSelect(
    "SELECT MAX(CAST(code AS INTEGER)) AS m FROM accounts "
    "WHERE is_leaf = 1 AND code LIKE '111_'",
  ).getSingle();
  final nextCode = (maxRow.data['m'] as int? ?? 1110) + 1;
  final parentId = await v_accountIdByCodeTx(db, '111');
  final accountId = await db.into(db.accounts).insert(
    AccountsCompanion.insert(
      code: '$nextCode',
      name: trimmed,
      type: 'asset',
      normalSide: 'debit',
      parentId: Value(parentId),
      isLeaf: true,
      isActive: true,
      uuid: const Uuid().v4(),
      createdAt: Value(now),
      updatedAt: Value(now),
    ),
  );
  await db.customStatement(
    'INSERT INTO cash_boxes (name, currency_id, account_id, kind, '
    'bank_name, account_number, opening_balance_base_minor, uuid, '
    'created_at, updated_at, is_deleted) '
    "VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, ?, 0)",
    [
      trimmed,
      currencyId,
      accountId,
      kind,
      kind == 'bank' ? (bankName == null || bankName.isEmpty ? null : bankName) : null,
      kind == 'bank' ? (accountNumber == null || accountNumber.isEmpty ? null : accountNumber) : null,
      const Uuid().v4(),
      now,
      now,
    ],
  );
  return (await db.customSelect('SELECT last_insert_rowid() AS id')
          .getSingle())
      .data['id'] as int;
}

  /// س-62: تعطيل صندوق آمن — بلا رصيد (03 §6-3: التعطيل آمن بلا أرصدة
  /// قائمة) فيعطَّل حسابه الورقي فيختفي من الاختيار ولا يقيد عليه
  /// (D-086 معروض).
Future<void> vDisableCashBox(DiqqahDatabase db, int boxId) async {
  final box = await v_cashBoxByIdTx(db, boxId);
  if (box == null) {
    throw StateError('لا صندوق بالمعرف $boxId');
  }
  final balance = await v_cashBoxBalanceTx(db, boxId);
  if (balance != 0) {
    throw StateError(
        'الصندوق «${box.name}» برصيد قائم — تعطيله غير آمن (03 §6-3): '
        'يُصفَّر أولاً بمستند قبض أو صرف أو تحويل أو تسوية');
  }
  await db.customStatement(
    'UPDATE accounts SET is_active = 0, updated_at = ? WHERE id = ?',
    [DateTime.now().millisecondsSinceEpoch, box.accountId],
  );
}

  /// ن-28 (م7/س332): بوابة القبض المعلق محركية مشتركة — دور الجلسة
/// الحامل لبوابة التعليق لا يرحّل قبضه مباشرة بل يحفظه معلقاً من بابه
/// (كان حراسة واجهة بس104 — والجلسة الخالية تمر كالجهاز الواحد) —
/// فالسند المفرد وأسطر السلسلة يشتركان بالباب الواحد بلا ازدواج.
Future<void> _vAssertReceiptNotHeldTx(
    DiqqahDatabase db, VoucherKind kind) async {
  if (!kind.isReceipt) return;
  final perms = await db.sessionPermissions();
  if (perms != null && roleHoldsReceiptsForApproval(perms)) {
    throw StateError('قبض هذا الدور يُحفظ معلقاً للاعتماد — سجّله '
        'من باب التحصيل المعلق (بوابة الدور التعليق)');
  }
}

/// س-63..س-67: إنشاء مسودة سند — المدقق البنيوي ثم الفحوص المحركية،
  /// وصفوف المطابقة صفوف مسودة تُثبت مكافئاتها عند الترحيل (عرف المسودات
  /// والترقيم لحظة الترحيل حصراً — 07 §1.9).
Future<int> vCreateVoucherDraft(DiqqahDatabase db, VoucherDraft draft) async {
  return db.transaction(() async {
    final errors =
        await v_collectVoucherErrors(db, draft, forPosting: false);
    if (errors.isNotEmpty) {
      throw VoucherValidationException(errors);
    }
    return _vInsertVoucherDraftRowsTx(db, draft);
  });
}

/// س403 (ب-2): كتابة صفوف مسودة السند وحدها داخل معاملة جارية — بلا
/// فحص (فُحصت المسودة لتوّها بمستدعيها) — الإدراج والمطابقات وحدث
/// الإنشاء — يرجع معرف المسودة الجديدة.
Future<int> _vInsertVoucherDraftRowsTx(
    DiqqahDatabase db, VoucherDraft draft,
    {String? chainUuid}) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  await db.customStatement(
    "INSERT INTO vouchers (kind, number, party_id, direct_account_id, "
    "cash_box_id, voucher_date, currency_id, fx_rate, amount_doc_minor, "
    "amount_base_minor, state, move_id, narration, chain_uuid, uuid, "
    "created_at, updated_at, is_deleted) "
    "VALUES (?, '', ?, ?, ?, ?, ?, ?, ?, ?, 'draft', NULL, ?, ?, ?, ?, ?, 0)",
    [
      draft.kind.storageValue,
      draft.partyId,
      draft.directAccountId,
      draft.cashBoxId,
      draft.dateText,
      draft.currencyId,
      draft.fxRate,
      draft.amountDocMinor,
      convertToBaseMinor(draft.amountDocMinor, draft.fxRate),
      draft.narration,
      chainUuid,
      const Uuid().v4(),
      now,
      now,
    ],
  );
  final voucherId = (await db
          .customSelect('SELECT last_insert_rowid() AS id')
          .getSingle())
      .data['id'] as int;
  await v_replaceVoucherAllocationsTx(db, voucherId, draft.allocations, now);
  await v_recordVoucherEventTx(db, voucherId: voucherId, action: 'created');
  return voucherId;
}

  /// كتابة صفوف مطابقة السند — الإدراج والمسح معاً كي يوافق المدقق دائماً
  /// ما خُزّن (المطابقات صفوف المسودة المعدَّلة قبل الترحيل).
Future<void> v_replaceVoucherAllocationsTx(DiqqahDatabase db, 
  int voucherId,
  List<VoucherAllocationDraft> allocations,
  int now,
) async {
  await db.customStatement(
    'DELETE FROM voucher_allocations WHERE voucher_id = ?',
    [voucherId],
  );
  for (final a in allocations) {
    await db.customStatement(
      'INSERT INTO voucher_allocations (voucher_id, invoice_id, '
      'applied_doc_minor, applied_base_minor, uuid, created_at, updated_at, '
      "is_deleted) VALUES (?, ?, ?, 0, ?, ?, ?, 0)",
      [
        voucherId,
        a.invoiceId,
        a.appliedDocMinor,
        const Uuid().v4(),
        now,
        now,
      ],
    );
  }
}

  /// س-63..س-68: ترحيل السند — معاملة واحدة: الرقم من تسلسل نوعه ثم القيد
  /// من دفتر النقدية (move_cash) بأرجل اللقطات ثم مكافئات المطابقة بلقطة
  /// الفاتورة وآخر ما يغطيها يمتص الفارق (D-067 نمط) ثم الفائض «رصيداً
  /// مقدّماً» وفرق اللقطات صرفاً محققاً على 44/55 (F-123/D-085 معروضان)
  /// ثم حركة الصندوق ثم الحالة والرقم والقيد ثم اشتقاق حالات الفواتير
  /// المُطابَقة آلياً (F-063/D-084 معروضان) ثم حدث «posted» بلقطة السند.
Future<int> vPostVoucher(DiqqahDatabase db, int voucherId) async {
  return db.transaction(() async {
    final v = await v_voucherRowTx(db, voucherId);
    if (v == null) {
      throw StateError('لا سند بالمعرف $voucherId');
    }
    if (v['state'] != 'draft') {
      throw VoucherValidationException(
          [VoucherStateNotDraft(v['state'] as String)]);
    }
    final allocRows = await v_voucherAllocationsTx(db, voucherId);
    final draft = v_voucherDraftFromRows(db, v, allocRows);
    await _vAssertReceiptNotHeldTx(db, draft.kind);
    final errors =
        await v_collectVoucherErrors(db, draft, forPosting: true);
    if (errors.isNotEmpty) {
      throw VoucherValidationException(errors);
    }
    await _vPostVoucherCoreTx(db, voucherId);
    return voucherId;
  });
}

/// س403 (ب-2): جسم الترحيل وحده داخل معاملة جارية — بعد فحوصه وبواباته
/// (فُحصت المسودة لتوّها بمستدعيها) — يرجع رقم السند المرحّل. استخرج
/// من جسد vPostVoucher القائم حرفاً بلا مساس لسلوكه: الرقم من تسلسل
/// نوعه ثم القيد من دفتر النقدية بأرجل اللقطات ثم مكافئات المطابقات
/// بلقطة الفاتورة وحركة الصندوق ثم الحالة والرقم والقيد فاشتقاق حالات
/// الفواتير وحدث «posted» — فمسار السند المفرد ومسار السلسلة يشتركان
/// في الجسم الواحد بلا ازدواج (درس الجولة #385).
Future<String> _vPostVoucherCoreTx(
    DiqqahDatabase db, int voucherId) async {
    final v = await v_voucherRowTx(db, voucherId);
    final allocRows = await v_voucherAllocationsTx(db, voucherId);
    final draft = v_voucherDraftFromRows(db, v!, allocRows);
    final now = DateTime.now().millisecondsSinceEpoch;
    final year = yearOfIsoDate(draft.dateText);
    final voucherNumber = formatDocumentNumber(year,
        await v_advanceSequenceWithinTx(db, voucherSequenceKind(draft.kind), year),
        counterWidth: await v_counterWidth(db, ));
    final journalId = await v_journalIdByCodeTx(db, 'cash');
    final acc112 = await v_accountIdByCodeTx(db, '112');
    final acc211 = await v_accountIdByCodeTx(db, '211');
    final acc44 = await v_accountIdByCodeTx(db, '44');
    final acc55 = await v_accountIdByCodeTx(db, '55');
    final box = (await v_cashBoxByIdTx(db, draft.cashBoxId))!;
    final totalDoc = draft.amountDocMinor;
    final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);

    // مكافئ كل مطابقة بلقطة فاتورتها — وآخر ما يغطي الفاتورة يمتص فارق
    // التقريب فمجموع مطابقاتها الأساسي يساوي قيمتها المسجلة حرفاً
    // (D-084: لا غبار تقريب — نمط D-067).
    final invCache = <int, InvoiceDocument>{};
    // صفوف المطابقة خاماً من القاعدة — تُعرَّب سجلاً مكتوباً مرة واحدة
    // كي تكون حواملها نمطاً لا خرائط (درس جولة س32 الثانية).
    final allocations = [
      for (final r in allocRows)
        (
          id: r['id'] as int,
          invoiceId: r['invoice_id'] as int,
          appliedDocMinor: r['applied_doc_minor'] as int,
        ),
    ];
    final coverage =
        await v_coverageByInvoiceTx(db, [for (final a in allocations) a.invoiceId]);
    var allocatedDocTotal = 0;
    var allocatedBaseTotal = 0;
    final baseByAllocationRow = <int, int>{};
    for (final a in allocations) {
      final inv =
          invCache[a.invoiceId] ??= (await v_invoiceRowTx(db, a.invoiceId))!;
      final remainingDoc = inv.totalDocMinor - (coverage[a.invoiceId]?.$1 ?? 0);
      final int base;
      if (a.appliedDocMinor >= remainingDoc) {
        base = inv.totalBaseMinor - (coverage[a.invoiceId]?.$2 ?? 0);
      } else {
        base = convertToBaseMinor(a.appliedDocMinor, inv.fxRate);
      }
      baseByAllocationRow[a.id] = base;
      allocatedDocTotal += a.appliedDocMinor;
      allocatedBaseTotal += base;
    }
    final advanceDoc = totalDoc - allocatedDocTotal;
    final advanceBase = convertToBaseMinor(advanceDoc, draft.fxRate);
    // فرق اللقطات على المطبَّق: ربح 44 دائناً أو خسارة 55 مديناً —
    // ولعملة الأساسية محايد صفراً حرفاً (D-085 معروض).
    final fxDiff = totalBase - allocatedBaseTotal - advanceBase;

    final docCur = draft.currencyId;
    final lines = <MoveLineDraft>[];
    if (draft.partyId != null) {
      if (draft.kind.isReceipt) {
        lines.add(MoveLineDraft(
          accountId: box.accountId,
          debitMinor: totalBase,
          currencyId: docCur,
          amountMinor: totalDoc,
          fxRate: draft.fxRate,
        ));
        for (final a in allocations) {
          final inv = invCache[a.invoiceId]!;
          lines.add(MoveLineDraft(
            accountId: acc112,
            creditMinor: baseByAllocationRow[a.id]!,
            partyId: draft.partyId,
            currencyId: inv.currencyId,
            amountMinor: a.appliedDocMinor,
            fxRate: inv.fxRate,
          ));
        }
        if (advanceDoc > 0) {
          lines.add(MoveLineDraft(
            accountId: acc112,
            creditMinor: advanceBase,
            partyId: draft.partyId,
            currencyId: docCur,
            amountMinor: advanceDoc,
            fxRate: draft.fxRate,
          ));
        }
        if (fxDiff > 0) {
          lines.add(MoveLineDraft(
              accountId: acc44,
              creditMinor: fxDiff,
              currencyId: 1,
              amountMinor: fxDiff));
        } else if (fxDiff < 0) {
          lines.add(MoveLineDraft(
              accountId: acc55,
              debitMinor: -fxDiff,
              currencyId: 1,
              amountMinor: -fxDiff));
        }
      } else {
        for (final a in allocations) {
          final inv = invCache[a.invoiceId]!;
          lines.add(MoveLineDraft(
            accountId: acc211,
            debitMinor: baseByAllocationRow[a.id]!,
            partyId: draft.partyId,
            currencyId: inv.currencyId,
            amountMinor: a.appliedDocMinor,
            fxRate: inv.fxRate,
          ));
        }
        if (advanceDoc > 0) {
          lines.add(MoveLineDraft(
            accountId: acc211,
            debitMinor: advanceBase,
            partyId: draft.partyId,
            currencyId: docCur,
            amountMinor: advanceDoc,
            fxRate: draft.fxRate,
          ));
        }
        if (fxDiff > 0) {
          lines.add(MoveLineDraft(
              accountId: acc55,
              debitMinor: fxDiff,
              currencyId: 1,
              amountMinor: fxDiff));
        } else if (fxDiff < 0) {
          lines.add(MoveLineDraft(
              accountId: acc44,
              creditMinor: -fxDiff,
              currencyId: 1,
              amountMinor: -fxDiff));
        }
        lines.add(MoveLineDraft(
          accountId: box.accountId,
          creditMinor: totalBase,
          currencyId: docCur,
          amountMinor: totalDoc,
          fxRate: draft.fxRate,
        ));
      }
    } else {
      // السند بغير طرف على حسابه المباشر (س-13/س-15): ضخ رأس مال
      // 311 ومسحوبات 321 ومصروفات 54x — بلا مطابقات ولا فروق صرفية.
      final direct = draft.directAccountId!;
      if (draft.kind.isReceipt) {
        lines.add(MoveLineDraft(
          accountId: box.accountId,
          debitMinor: totalBase,
          currencyId: docCur,
          amountMinor: totalDoc,
          fxRate: draft.fxRate,
        ));
        lines.add(MoveLineDraft(
          accountId: direct,
          creditMinor: totalBase,
          currencyId: docCur,
          amountMinor: totalDoc,
          fxRate: draft.fxRate,
        ));
      } else {
        lines.add(MoveLineDraft(
          accountId: direct,
          debitMinor: totalBase,
          currencyId: docCur,
          amountMinor: totalDoc,
          fxRate: draft.fxRate,
        ));
        lines.add(MoveLineDraft(
          accountId: box.accountId,
          creditMinor: totalBase,
          currencyId: docCur,
          amountMinor: totalDoc,
          fxRate: draft.fxRate,
        ));
      }
    }

    final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
      journalId: journalId,
      dateText: draft.dateText,
      narration: draft.narration ?? draft.kind.label,
      refDocType: 'voucher',
      refDocId: voucherId,
      lines: lines,
    ));
    await v_postMoveWithinTx(db, moveId, sequenceKind: 'move_cash');

    // مكافئات صفوف المطابقة تُكتب قبل تجميد السند كي لا يجمد المُشغِّل
    // تحديثها (نمط الحواجز: الترتيب جزء من الصحة).
    for (final a in allocations) {
      await db.customStatement(
        'UPDATE voucher_allocations SET applied_base_minor = ?, '
        'updated_at = ? WHERE id = ?',
        [baseByAllocationRow[a.id]!, now, a.id],
      );
    }

    // حركة الصندوق بمصدرها المعلن (05 §4.2): القبض «داخل» والدفع «خارج» (D-105)
    await db.customStatement(
      "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
      "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
      "uuid, created_at, updated_at, is_deleted) "
      "VALUES (?, ?, ?, ?, ?, 'voucher', ?, NULL, ?, ?, ?, 0)",
      [
        box.id,
        draft.kind.isReceipt ? 'in' : 'out',
        totalDoc,
        totalBase,
        draft.fxRate,
        voucherId,
        const Uuid().v4(),
        now,
        now,
      ],
    );

    await db.customStatement(
      "UPDATE vouchers SET state = 'posted', number = ?, move_id = ?, "
      'amount_base_minor = ?, updated_at = ? WHERE id = ?',
      [voucherNumber, moveId, totalBase, now, voucherId],
    );

    // اشتقاق حالات الفواتير المُطابَقة آلياً بالمطابقات حصراً (F-063/
    // D-084 معروضان): غطت صافيها «مدفوعة» وجزءاً منه «جزئية» — والسند
    // صار مرحّلاً فتُحسب مطابقاته في التغطية.
    for (final iid in invCache.keys) {
      final inv = invCache[iid]!;
      final covered = await v_coveredDocSingleTx(db, iid);
      final newState =
          covered >= inv.totalDocMinor ? 'paid' : 'partially_paid';
      await db.customStatement(
        'UPDATE invoices SET state = ?, updated_at = ? WHERE id = ?',
        [newState, now, iid],
      );
    }

    await v_recordVoucherEventTx(db, voucherId: voucherId, action: 'posted');
    // س403 (ب-2): الجسم يرجع رقم السند المرحّل — فمسار السند المفرد
    // يرجع معرفه من غلافه ومسار السلسلة يجمّع أرقام أسطرها.
    return voucherNumber;
}

/// س403 (ب-2) — ترحيل سلسلة السندات (بأمر المالك «انتقل إلى تنفيذ ب-2»):
/// نموذج الإدخال المتعدد بقرار الجولة الثالثة (202): الطرف الأساسي أعلى
/// النموذج (الصندوق المشترك بسقوطه المغلق) وسطر لكل حركة، وعند الحفظ
/// يتولد لكل سطر سند برقم مستقل — والحفظ الذرّ: كله أو لا شيء بالترحيل
/// (فالكل أو لا شيء حكم الترحيل لا حكم الإدخال — الجولة الخامسة).
///
/// معاملة واحدة تحرس الخطوات كلها ففشل سطر يهدم السلسلة بلا كتابة ولا
/// رقم يهدر (التراجع يعيد العدّاد — 07 §1.9):
/// 1. بنية السلسلة: أسطرها تشترك في النوع والتاريخ الواحد (قرار (4))
///    والصندوق الواحد وعملته ولقطته (ضمان (هـ)).
/// 2. بوابة القبض المعلق (ن-28/س104): دور الجلسة الحامل للتعليق لا
///    يرحّل قبضه سلسلةً بل سنداً سنداً بمساره الأحادي.
/// 3. فحص رصيد الصندوق على المجموع مرة واحدة (ضمان (هـ)) — الدفع حصراً:
///    كل سطر وحده قد يصح والمجموع هو الذي يحرس (القبض مال داخل فلا
///    رصيد يحرسه).
/// 4. لكل سطر بذاته: فحوص السند القائمة كاملة بموضعه (فترة وصندوق
///    ومطابقات س104 — والقاعدة حية فالأسطر المتأخرة ترى تغطية من
///    قبلها) ثم كتابة صفوفه وجسم ترحيله برقمه المستقل.
///
/// والرجوع [VoucherChainPosted]: معرفات السندات وأرقامها المتتالية —
/// فالعدد ونطاق الأرقام لسان رسالة النجاح (ضمان (هـ)).
Future<VoucherChainPosted> vPostVoucherChain(
    DiqqahDatabase db, List<VoucherDraft> drafts) async {
  return db.transaction(() async {
    final chainErrors = validateVoucherChainStructure(drafts);
    if (chainErrors.isNotEmpty) {
      throw VoucherChainException(chainErrors: chainErrors);
    }
    final head = drafts.first;
    await _vAssertReceiptNotHeldTx(db, head.kind);
    if (!head.kind.isReceipt) {
      var totalBase = 0;
      for (final d in drafts) {
        totalBase += convertToBaseMinor(d.amountDocMinor, d.fxRate);
      }
      final balance = await v_cashBoxBalanceTx(db, head.cashBoxId);
      if (totalBase > balance) {
        throw VoucherChainException(chainErrors: [
          VoucherChainBoxInsufficient(
              balanceBaseMinor: balance, totalBaseMinor: totalBase),
        ]);
      }
    }
    // س404 (ب-3): وسم التعقب — واحد لأسطر السلسلة كلها (حقل chain_uuid
    // بسجل السند بترحيلة v51) — وسم تعقب حصراً لا عقد محاسبي.
    final chainUuid = const Uuid().v4();
    final ids = <int>[];
    final numbers = <String>[];
    for (var i = 0; i < drafts.length; i++) {
      final line = drafts[i];
      final errors =
          await v_collectVoucherErrors(db, line, forPosting: true);
      if (errors.isNotEmpty) {
        throw VoucherChainException(lineErrors: [
          VoucherChainLineErrors(line: i, errors: errors),
        ]);
      }
      final id = await _vInsertVoucherDraftRowsTx(db, line,
          chainUuid: chainUuid);
      numbers.add(await _vPostVoucherCoreTx(db, id));
      ids.add(id);
    }
    return VoucherChainPosted(voucherIds: ids, numbers: numbers);
  });
}

  /// حذف مسودة سند — المسودة حصراً وباللقطة الكاملة في سجل الأحداث
  /// (نمط س-59)، والترقيم لحظة الترحيل فلا رقم يهدر (07 §1.9).
Future<void> vDeleteVoucherDraft(DiqqahDatabase db, int voucherId) async {
  return db.transaction(() async {
    final v = await v_voucherRowTx(db, voucherId);
    if (v == null) return;
    if (v['state'] != 'draft') {
      throw VoucherValidationException(
          [VoucherStateNotDraft(v['state'] as String)]);
    }
    final snapshot = await v_voucherSnapshotTx(db, voucherId);
    await db.customStatement(
      'DELETE FROM voucher_allocations WHERE voucher_id = ?',
      [voucherId],
    );
    await db.customStatement('DELETE FROM vouchers WHERE id = ?', [voucherId]);
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: DateTime.now().millisecondsSinceEpoch,
        deviceId: await db.deviceId(),
        entityType: 'voucher',
        entityId: Value(voucherId),
        action: 'draft_deleted',
        payload: await db.sealLogText(snapshot),
        uuid: const Uuid().v4(),
      ),
    );
  });
}

  /// حفظ تحصيل معلق بهوية المانِح — معاملة واحدة: القبض الطرفي حصراً،
  /// وفحوص الترحيل كاملة (فترة مفتوحة وصندوق نشط بعملته ومطابقات فواتير
  /// مرحّلة مفتوحة)، وقيدُ الطريق (مدين 116 / دائن 112 بالمطابقات
  /// بلقطاتها والفائض رصيداً مقدّماً وفرق اللقطات 44/55 بعرف الترحيل)
  /// يُقيد لحظة الحفظ فتصفو ذمة الطرف بوقوع القبض لا بوقوع التسليم.
  /// وترتيب المعاملة حاكم (درس المشغلات): السند يُبذر مسودةً ثم مطابقاته
  /// ثم قيد الطريق ومكافئات المطابقة كلها بحالة draft (حاجز «مطابقات
  /// المرحّل لا تضاف» حارسٌ حقيقي) ثم يُقلب إلى held آخراً — والتغطية
  /// أثناء الحساب تستثني المسودة ذاتها فلا يحجز تحصيلُه حجزَه (نمط
  /// postVoucher بعينه)، واشتقاق حالات الفواتير بعد القلب فيشمل التغطية
  /// المعلق. والرقم لا يُمنح إلا بالاعتماد (07 §1.9)، وحدثا created
  /// وsubmitted_for_approval بهوية المانِح (عرف س101).
Future<int> vCreateHeldVoucher(DiqqahDatabase db, 
  VoucherDraft draft, {
  required int userId,
  required String userName,
  required String roleName,
}) async {
  if (!draft.kind.isReceipt) {
    throw VoucherValidationException(
        [VoucherHoldKindInvalid(draft.kind.label)]);
  }
  // ن-28 (م7/س332): حرس محركي — حفظ التحصيل المعلق بيد دور يحمل
  /// بوابة التعليق حصراً (كان حراسة واجهة — والجلسة الخالية تمر
  /// كالجهاز الواحد).
  {
    final perms = await db.sessionPermissions();
    if (perms != null && !roleHoldsReceiptsForApproval(perms)) {
      throw StateError('حفظ التحصيل المعلق بيد دور يحمل بوابة التعليق '
          'حصراً — ودور جلسة المستخدم لا يحملها');
    }
  }
  if (draft.partyId == null) {
    throw const VoucherValidationException([VoucherHoldRequiresParty()]);
  }
  return db.transaction(() async {
    final errors = await v_collectVoucherErrors(db, draft, forPosting: true);
    if (errors.isNotEmpty) {
      throw VoucherValidationException(errors);
    }
    // س105: سقف العهدة — عهدة المانِح الحالية زائد القبض الجديد
    // (بالوحدات الصغرى من العملة الأساسية) لا تجاوز السقف إن كان
    // مفروضاً، فرُفضٌ بلسانه قبل أي كتابة (بوابة المحرك ذاتها لا
    // الواجهة — نمط كل بوابات التخزين)، والقراءة بهوية المانِح من
    // حدث تقديمه (عرف العهدة المحسوبة س104).
    final cap = await db.heldReceiptCustodyCap();
    if (cap > 0) {
      final custody = await db.heldCustodyTotalOf(userId);
      final incoming =
          convertToBaseMinor(draft.amountDocMinor, draft.fxRate);
      if (custody + incoming > cap) {
        throw VoucherValidationException([
          VoucherCustodyCapExceeded(
            custodyBaseMinor: custody,
            capBaseMinor: cap,
            incomingBaseMinor: incoming,
          ),
        ]);
      }
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      "INSERT INTO vouchers (kind, number, party_id, direct_account_id, "
      "cash_box_id, voucher_date, currency_id, fx_rate, amount_doc_minor, "
      "amount_base_minor, state, move_id, narration, uuid, created_at, "
      "updated_at, is_deleted) "
      "VALUES (?, '', ?, ?, ?, ?, ?, ?, ?, ?, 'draft', NULL, ?, ?, ?, ?, 0)",
      [
        draft.kind.storageValue,
        draft.partyId,
        draft.directAccountId,
        draft.cashBoxId,
        draft.dateText,
        draft.currencyId,
        draft.fxRate,
        draft.amountDocMinor,
        convertToBaseMinor(draft.amountDocMinor, draft.fxRate),
        draft.narration,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    final voucherId = (await db.customSelect('SELECT last_insert_rowid() AS id')
            .getSingle())
        .data['id'] as int;
    await v_replaceVoucherAllocationsTx(db, voucherId, draft.allocations, now);

    // قيد الطريق — مرآة أرجل الترحيل الطرفي (postVoucher) والحساب
    // الوسيط 116 محل حساب الصندوق: ما بيدي المندوب الآن لا ما بالصندوق.
    final allocRows = await v_voucherAllocationsTx(db, voucherId);
    final journalId = await v_journalIdByCodeTx(db, 'cash');
    final acc112 = await v_accountIdByCodeTx(db, '112');
    final accTransit = await v_accountIdByCodeTx(db, transitAccountCode);
    final acc44 = await v_accountIdByCodeTx(db, '44');
    final acc55 = await v_accountIdByCodeTx(db, '55');
    final totalDoc = draft.amountDocMinor;
    final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);
    final invCache = <int, InvoiceDocument>{};
    final allocations = [
      for (final r in allocRows)
        (
          invoiceId: r['invoice_id'] as int,
          appliedDocMinor: r['applied_doc_minor'] as int,
        ),
    ];
    final coverage =
        await v_coverageByInvoiceTx(db, [for (final a in allocations) a.invoiceId]);
    var allocatedDocTotal = 0;
    var allocatedBaseTotal = 0;
    final baseByAllocationRow = <int, int>{};
    for (final a in allocations) {
      final inv =
          invCache[a.invoiceId] ??= (await v_invoiceRowTx(db, a.invoiceId))!;
      final remainingDoc = inv.totalDocMinor - (coverage[a.invoiceId]?.$1 ?? 0);
      final int base;
      if (a.appliedDocMinor >= remainingDoc) {
        base = inv.totalBaseMinor - (coverage[a.invoiceId]?.$2 ?? 0);
      } else {
        base = convertToBaseMinor(a.appliedDocMinor, inv.fxRate);
      }
      baseByAllocationRow[a.invoiceId] = base;
      allocatedDocTotal += a.appliedDocMinor;
      allocatedBaseTotal += base;
    }
    final advanceDoc = totalDoc - allocatedDocTotal;
    final advanceBase = convertToBaseMinor(advanceDoc, draft.fxRate);
    final fxDiff = totalBase - allocatedBaseTotal - advanceBase;
    final docCur = draft.currencyId;
    final lines = <MoveLineDraft>[
      MoveLineDraft(
        accountId: accTransit,
        debitMinor: totalBase,
        currencyId: docCur,
        amountMinor: totalDoc,
        fxRate: draft.fxRate,
      ),
      for (final a in allocations)
        MoveLineDraft(
          accountId: acc112,
          creditMinor: baseByAllocationRow[a.invoiceId]!,
          partyId: draft.partyId,
          currencyId: invCache[a.invoiceId]!.currencyId,
          amountMinor: a.appliedDocMinor,
          fxRate: invCache[a.invoiceId]!.fxRate,
        ),
      if (advanceDoc > 0)
        MoveLineDraft(
          accountId: acc112,
          creditMinor: advanceBase,
          partyId: draft.partyId,
          currencyId: docCur,
          amountMinor: advanceDoc,
          fxRate: draft.fxRate,
        ),
      if (fxDiff > 0)
        MoveLineDraft(
            accountId: acc44,
            creditMinor: fxDiff,
            currencyId: 1,
            amountMinor: fxDiff)
      else if (fxDiff < 0)
        MoveLineDraft(
            accountId: acc55,
            debitMinor: -fxDiff,
            currencyId: 1,
            amountMinor: -fxDiff),
    ];
    final transitMoveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
      journalId: journalId,
      dateText: draft.dateText,
      narration: draft.narration == null || draft.narration!.isEmpty
          ? 'تحصيل معلق — بانتظار الاعتماد والتسليم'
          : 'تحصيل معلق — ${draft.narration}',
      refDocType: 'voucher',
      refDocId: voucherId,
      lines: lines,
    ));
    await v_postMoveWithinTx(db, transitMoveId, sequenceKind: 'move_cash');

    // مكافئات صفوف المطابقة تُكتب قبل قلب الحالة (نمط الترحيل — والترتيب
    // جزء من الصحة) فتكتمل تغطية المعلق لمن يأتي بعده.
    for (final a in allocations) {
      await db.customStatement(
        'UPDATE voucher_allocations SET applied_base_minor = ?, '
        'updated_at = ? WHERE voucher_id = ? AND invoice_id = ?',
        [baseByAllocationRow[a.invoiceId]!, now, voucherId, a.invoiceId],
      );
    }

    // قلب الحالة آخر الخطوات الكتابية — بعد المطابقات والقيد والمكافئات
    // (حاجز «مطابقات المرحّل» حارس حقيقي فالبذر بحالة draft حصراً).
    await db.customStatement(
      "UPDATE vouchers SET state = 'held', move_id = ?, updated_at = ? "
      'WHERE id = ?',
      [transitMoveId, now, voucherId],
    );

    // اشتقاق حالات الفواتير المُطابَقة — التغطية تشمل المعلق الآن فتصفو
    // الذمة بوقوع القبض (عرف الترحيل ذاته — F-063/D-084).
    for (final iid in invCache.keys) {
      final inv = invCache[iid]!;
      final covered = await v_coveredDocSingleTx(db, iid);
      final newState =
          covered >= inv.totalDocMinor ? 'paid' : 'partially_paid';
      await db.customStatement(
        'UPDATE invoices SET state = ?, updated_at = ? WHERE id = ?',
        [newState, now, iid],
      );
    }

    await v_recordVoucherEventTx(db, voucherId: voucherId, action: 'created');
    // حدث التقديم بهوية المانِح — عرف س101 حرفاً: الحدث تدقيقٌ لا شرط
    // اعتماد (المحرك يتحقق بحالة السند)، وموضعه داخل المعاملة فلا
    // معلَّق بلا تقديمه.
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: now,
        deviceId: await db.deviceId(),
        entityType: 'voucher',
        entityId: Value(voucherId),
        userId: Value(userId),
        action: 'submitted_for_approval',
        payload: await db.sealLogText(jsonEncode(<String, Object?>{
          'by_user_id': userId,
          'by_user_name': userName,
          'by_role_name': roleName,
        })),
        uuid: const Uuid().v4(),
      ),
    );
    return voucherId;
  });
}

  /// اعتماد التحصيل المعلق وتسليمه للصندوق — معاملة واحدة على المعلق
  /// حصراً (VoucherStateNotHeld برسالة المدقق): فحوص الصندوق والفترة
  /// مركزة (المطابقات لا تُعاد فحصاً — حجزها بالتغطية باقٍ والفواتير
  /// صارت مدفوعة/جزئية بالتعليق ففحصُها الكامل يكذب)، ثم قيدُ الصندوق
  /// (مدين حساب الصندوق / دائن 116) وحركة النقد «داخل» والرقم من تسلسل
  /// نوعه لحظة الاعتماد (07 §1.9) وتحديث move_id بقيد الصندوق — وقيدُ
  /// الطريق السابق باقٍ بمرجعيته (moves.ref_doc_type/ref_doc_id) جزء
  /// القصة المحاسبية، وحدث posted بلقطة السند.
Future<int> vApproveHeldVoucher(DiqqahDatabase db, int voucherId,
    {required int userId, required String userName, required String roleName}) async {
  return db.transaction(() async {
    // ن-28 (م7/س332): حرس محركي — بوابة الاعتماد بدور الجلسة،
    // والمانح لا يعتمد تحصيله هو (هوية التقديم من حدثه — عرف س101:
    // كانت حراسة واجهة بالجلسة، واليوم حرس المحرك كذلك).
    {
      final perms = await db.sessionPermissions();
      if (perms != null) {
        if (!roleCanApproveHeldReceipts(perms)) {
          throw StateError('اعتماد التحصيلات المعلقة ببوابة دور الجلسة '
              'حصراً — وليست بصلاحيته');
        }
        final submitter = await vVoucherSubmissionOf(db, voucherId);
        final sessionUser = await db.currentUserId();
        if (submitter != null && sessionUser == submitter.userId) {
          throw StateError('المانح لا يعتمد تحصيله هو — بيد صاحب بوابة '
              'الاعتماد غير المانح');
        }
      }
    }
    final v = await v_voucherRowTx(db, voucherId);
    if (v == null) {
      throw StateError('لا سند بالمعرف $voucherId');
    }
    if (v['state'] != 'held') {
      throw VoucherValidationException(
          [VoucherStateNotHeld(v['state'] as String)]);
    }
    final kind = VoucherKind.fromStorage(v['kind'] as String);
    final dateText = v['voucher_date'] as String;
    final currencyId = v['currency_id'] as int;
    final fxRate = v['fx_rate'] as int;
    final totalDoc = v['amount_doc_minor'] as int;
    final totalBase = v['amount_base_minor'] as int;
    final boxId = v['cash_box_id'] as int;
    // فحوص التسليم المركزة — بنفس رسائل المدقق (نمط _collectVoucherErrors
    // بعينها بلا مطابقات).
    final errors = <VoucherValidationError>[];
    final period = findPeriodForDate(await db.ledgerPeriods(), dateText);
    if (period == null) {
      errors.add(VoucherNoPeriod(dateText));
    } else if (!period.isOpen) {
      errors.add(VoucherClosedPeriod(dateText));
    }
    final box = await v_cashBoxByIdTx(db, boxId);
    if (box == null) {
      errors.add(const VoucherBoxMissing());
    } else {
      if (!await v_accountActiveTx(db, box.accountId)) {
        errors.add(VoucherBoxInactive('${box.name} (حساب الصندوق)'));
      }
      if (box.currencyId != currencyId) {
        errors.add(const VoucherBoxCurrencyMismatch());
      }
    }
    if (errors.isNotEmpty) {
      throw VoucherValidationException(errors);
    }
    // الصندوق مقرَّر بعد سقوط الأخطاء — والتحليل النقي يطلب التصريح
    // (نمط postVoucher: (!) بعد الفحص).
    final resolvedBox = box!;
    final now = DateTime.now().millisecondsSinceEpoch;
    final year = yearOfIsoDate(dateText);
    final voucherNumber = formatDocumentNumber(
        year,
        await v_advanceSequenceWithinTx(db, voucherSequenceKind(kind), year),
        counterWidth: await v_counterWidth(db, ));
    final journalId = await v_journalIdByCodeTx(db, 'cash');
    final accTransit = await v_accountIdByCodeTx(db, transitAccountCode);
    final approvalMoveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
      journalId: journalId,
      dateText: dateText,
      narration: 'اعتماد تحصيل معلق وتسليمه للصندوق',
      refDocType: 'voucher',
      refDocId: voucherId,
      lines: [
        MoveLineDraft(
          accountId: resolvedBox.accountId,
          debitMinor: totalBase,
          currencyId: currencyId,
          amountMinor: totalDoc,
          fxRate: fxRate,
        ),
        MoveLineDraft(
          accountId: accTransit,
          creditMinor: totalBase,
          currencyId: currencyId,
          amountMinor: totalDoc,
          fxRate: fxRate,
        ),
      ],
    ));
    await v_postMoveWithinTx(db, approvalMoveId, sequenceKind: 'move_cash');
    // حركة الصندوق بمصدرها المعلن — النقد دخل فعلاً الآن (05 §4.2/D-105)
    // — س386/VC-1: وبصاحبها المعتمِِد لا NULL صامتاً (لا فعل بلا أثر).
    await db.customStatement(
      "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
      "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
      "uuid, created_at, updated_at, is_deleted) "
      "VALUES (?, 'in', ?, ?, ?, 'voucher', ?, NULL, ?, ?, ?, 0)",
      [
        resolvedBox.id,
        totalDoc,
        totalBase,
        fxRate,
        voucherId,
        const Uuid().v4(),
        now,
        now,
      ],
    );
    await db.customStatement(
      "UPDATE vouchers SET state = 'posted', number = ?, move_id = ?, "
      'updated_at = ? WHERE id = ?',
      [voucherNumber, approvalMoveId, now, voucherId],
    );
    // س386 (VC-1): حدث الاعتماد بهوية المعتمِِد — لقطة السند كاملة
    // ومعها هوية من اعتمد (عقد الرفض والتقديم ذاته: by_user_*) فلا
    // اعتماد بلا صاحب، والقارئ يجد الهوية بلا فك اللقطة.
    final snapshot = jsonDecode(
        await v_voucherSnapshotTx(db, voucherId)) as Map<String, dynamic>;
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: now,
        deviceId: await db.deviceId(),
        entityType: 'voucher',
        entityId: Value(voucherId),
        userId: Value(userId),
        action: 'posted',
        payload: await db.sealLogText(jsonEncode(<String, Object?>{
          ...snapshot,
          'by_user_id': userId,
          'by_user_name': userName,
          'by_role_name': roleName,
        })),
        uuid: const Uuid().v4(),
      ),
    );
    return voucherId;
  });
}

  /// رفض التحصيل المعلق — عكسٌ حرف لقيد الطريق (كل سطر يُقلب مديناً
  /// دائناً بعينه فتعود ذمة الطرف بما قُيّد عليها ويعود ميزان 116
  /// صفراً لهذا التحصيل) وحالة rejected واضحةً بالتدقيق لا محذوفة
  /// (حاجز «المرحّل لا يحذف» يمنع حذف كل غير مسودة والمرفض منها)،
  /// وحالات الفواتير تُشتق من جديد بالتغطية (المرفض خارجها فتبقى
  /// الذمة كما كانت قبل التعليق)، وحدث rejected بهوية الرافع والسبب.
Future<void> vRejectHeldVoucher(DiqqahDatabase db, 
  int voucherId, {
  required int userId,
  required String userName,
  required String roleName,
  String? reason,
}) async {
  return db.transaction(() async {
    final v = await v_voucherRowTx(db, voucherId);
    if (v == null) {
      throw StateError('لا سند بالمعرف $voucherId');
    }
    if (v['state'] != 'held') {
      throw VoucherValidationException(
          [VoucherStateNotHeld(v['state'] as String)]);
    }
    final transitMoveId = v['move_id'] as int?;
    if (transitMoveId == null) {
      throw StateError(
          'التحصيل المعلق بلا قيد طريق — حالة فاسدة تُرفض صادقاً');
    }
    final moveRows = await db.customSelect(
      'SELECT account_id, party_id, debit_minor, credit_minor, '
      'currency_id, amount_minor, fx_rate, ref_stock_move_id '
      'FROM move_lines WHERE move_id = ? ORDER BY id',
      variables: [Variable.withInt(transitMoveId)],
    ).get();
    final dateText = v['voucher_date'] as String;
    final journalId = await v_journalIdByCodeTx(db, 'cash');
    final lines = <MoveLineDraft>[
      for (final r in moveRows)
        MoveLineDraft(
          accountId: r.data['account_id'] as int,
          partyId: r.data['party_id'] as int?,
          debitMinor: r.data['credit_minor'] as int,
          creditMinor: r.data['debit_minor'] as int,
          currencyId: r.data['currency_id'] as int?,
          amountMinor: r.data['amount_minor'] as int?,
          fxRate: r.data['fx_rate'] as int?,
          refStockMoveId: r.data['ref_stock_move_id'] as int?,
        ),
    ];
    final reversalId = await v_insertMoveDraftWithinTx(db, MoveDraft(
      journalId: journalId,
      dateText: dateText,
      narration: reason == null || reason.trim().isEmpty
          ? 'عكس تحصيل معلق — رفض الاعتماد'
          : 'عكس تحصيل معلق — رفض الاعتماد: ${reason.trim()}',
      refDocType: 'voucher',
      refDocId: voucherId,
      lines: lines,
    ));
    await v_postMoveWithinTx(db, reversalId, sequenceKind: 'move_cash');
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      "UPDATE vouchers SET state = 'rejected', updated_at = ? WHERE id = ?",
      [now, voucherId],
    );
    // اشتقاق حالات الفواتير من جديد — المرفض خارج التغطية فتعود الذمة
    // بما كانت عليه قبل التعليق (posted إن خلت تماماً وجزئية إن بقي
    // منها ومدفوعة إن غير هذا التحصيل غطاها).
    final allocRows = await v_voucherAllocationsTx(db, voucherId);
    final invIds = [
      for (final r in allocRows) r['invoice_id'] as int,
    ];
    for (final iid in invIds.toSet()) {
      final inv = await v_invoiceRowTx(db, iid);
      if (inv == null) continue;
      final covered = await v_coveredDocSingleTx(db, iid);
      final String newState;
      if (covered <= 0) {
        newState = 'posted';
      } else if (covered >= inv.totalDocMinor) {
        newState = 'paid';
      } else {
        newState = 'partially_paid';
      }
      await db.customStatement(
        'UPDATE invoices SET state = ?, updated_at = ? WHERE id = ?',
        [newState, now, iid],
      );
    }
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: now,
        deviceId: await db.deviceId(),
        entityType: 'voucher',
        entityId: Value(voucherId),
        userId: Value(userId),
        action: 'rejected',
        payload: await db.sealLogText(jsonEncode(<String, Object?>{
          'by_user_id': userId,
          'by_user_name': userName,
          'by_role_name': roleName,
          if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        })),
        uuid: const Uuid().v4(),
      ),
    );
  });
}

  /// آخر تقديم معلق لسند — من أحداثه بالأحدث فوزاً (عرف invoiceSubmissionOf
  /// س101)، والغائب null (معلَّق بحالة فاسدة بلا تقديم لا يحدث بالمسار
  /// المعتمد — والقراءة الصادقة لا تخترع هوية).
Future<VoucherSubmissionInfo?> vVoucherSubmissionOf(DiqqahDatabase db, int voucherId) async {
  final rows = await db.customSelect(
    "SELECT user_id, payload, event_at FROM events "
    "WHERE entity_type = 'voucher' AND entity_id = ? "
    "AND action = 'submitted_for_approval' "
    'ORDER BY event_at DESC, id DESC LIMIT 1',
    variables: [Variable.withInt(voucherId)],
  ).get();
  if (rows.isEmpty) return null;
  final r = rows.single;
  final payload =
      jsonDecode(await db.openLogText(r.data['payload'] as String))
          as Map<String, dynamic>;
  return VoucherSubmissionInfo(
    voucherId: voucherId,
    userId: (payload['by_user_id'] as num).toInt(),
    userName: (payload['by_user_name'] as String?) ?? '',
    roleName: (payload['by_role_name'] as String?) ?? '',
    submittedAtMs: r.data['event_at'] as int,
  );
}

  /// عهدة المندوبين — تحصيلات القبض المعلقة مجمّعة بهوية مقدمها من حدث
  /// التقديم (قراءة خالصة لا حالة مخزنة — عرف الحجز المحسوب س102): كل
  /// معلّق بلا حدث تقديم (مستحيل بالمسار المعتمد) يجتمع تحت «غير معروف»
  /// صادقاً لا صامتاً، والمجموع العام يساوي ميزان 116 فعلياً. وس105
  /// يلحق كل صف طابعَي أقدم تقديم وأحدثه — لسان أعمار العهدة يصوغه
  /// التطبيق من الطابعين لا من نص مخزن (نمط القلب).
Future<List<HeldCollectionCustodyRow>> vHeldReceiptCustody(DiqqahDatabase db, ) async {
  final rows = await db.customSelect(
    "SELECT id, amount_base_minor FROM vouchers "
    "WHERE kind = 'receipt' AND state = 'held' AND is_deleted = 0 "
    'ORDER BY id',
  ).get();
  final byUser = <int, HeldCollectionCustodyRow>{};
  for (final r in rows) {
    final voucherId = r.data['id'] as int;
    final amountBase = r.data['amount_base_minor'] as int;
    final sub = await db.voucherSubmissionOf(voucherId);
    final key = sub?.userId ?? -1;
    final prev = byUser[key];
    final stamp = sub?.submittedAtMs;
    final prevOldest = prev?.oldestSubmittedAtMs;
    final prevNewest = prev?.newestSubmittedAtMs;
    byUser[key] = HeldCollectionCustodyRow(
      userId: key,
      userName: sub?.userName ?? prev?.userName ?? 'غير معروف',
      roleName: sub?.roleName ?? prev?.roleName ?? '—',
      count: (prev?.count ?? 0) + 1,
      totalBaseMinor: (prev?.totalBaseMinor ?? 0) + amountBase,
      oldestSubmittedAtMs: stamp == null
          ? prevOldest
          : (prevOldest == null || stamp < prevOldest ? stamp : prevOldest),
      newestSubmittedAtMs: stamp == null
          ? prevNewest
          : (prevNewest == null || stamp > prevNewest ? stamp : prevNewest),
    );
  }
  return byUser.values.toList();
}

  /// مدخلات العهدة صفّاً صفّاً (س162 — بقية فكرة المندوب: شرائح الأعمار
  /// بكلمة المالك — التوثيق نص س105 «توزيع الأعمار بشرائح (0-7/8-15/…)»):
  /// كل تحصيل معلق بهوية آخر تقديم له وطابعه، والتوزيع النقي بالتطبيق
  /// (custodyAgeSliceDistribution بالمجال) فلا شرائح مخزنة ولا إعداد —
  /// والغائب (لا حدث تقديم) «غير معروف» صادقاً بنمط heldReceiptCustody
  /// وعمره null فلا شريحة له.
Future<List<HeldCustodyEntry>> vHeldReceiptCustodyEntries(DiqqahDatabase db, ) async {
  final rows = await db.customSelect(
    "SELECT id, amount_base_minor FROM vouchers "
    "WHERE kind = 'receipt' AND state = 'held' AND is_deleted = 0 "
    'ORDER BY id',
  ).get();
  final out = <HeldCustodyEntry>[];
  for (final r in rows) {
    final sub = await db.voucherSubmissionOf(r.data['id'] as int);
    out.add(HeldCustodyEntry(
      voucherId: r.data['id'] as int,
      amountBaseMinor: r.data['amount_base_minor'] as int,
      userId: sub?.userId ?? -1,
      userName: sub?.userName ?? 'غير معروف',
      submittedAtMs: sub?.submittedAtMs,
    ));
  }
  return out;
}

  /// معرفات السندات التي آخر تقديم لها بهوية المستخدم (س162 — القصر
  /// التفصيلي «تحصيلاتي» بنص س104 «عرض فوق القراءة مؤجل بترتيب المالك»):
  /// لا شرط SQL جديد ولا حالة مخزنة — أحداث التقديم تُقرأ كلها بالأحدث
  /// فوزاً والفكّ بالدارت (الحمولة مختومة بlog_cipher فلا LIKE بالSQL)
  /// وآخر تقديم لكل سند هو هويته عرف voucherSubmissionOf.
Future<Set<int>> vVoucherIdsSubmittedBy(DiqqahDatabase db, int userId) async {
  final rows = await db.customSelect(
    "SELECT entity_id, payload, event_at, id FROM events "
    "WHERE entity_type = 'voucher' AND action = 'submitted_for_approval' "
    'ORDER BY event_at DESC, id DESC',
  ).get();
  final judged = <int>{};
  final ids = <int>{};
  for (final r in rows) {
    final voucherId = r.data['entity_id'] as int;
    if (judged.contains(voucherId)) continue;
    judged.add(voucherId);
    final payload =
        jsonDecode(await db.openLogText(r.data['payload'] as String))
            as Map<String, dynamic>;
    if ((payload['by_user_id'] as num).toInt() == userId) {
      ids.add(voucherId);
    }
  }
  return ids;
}

  /// عهدة مانِح بعينه — مجموع تحصيلاته المعلقة (بالوحدات الصغرى من
  /// العملة الأساسية) بهوية آخر تقديم له: عليها يُفرض سقف العهدة
  /// (س105) عند كل تعليق جديد. ومن لا حدث تقديم له فليس بعهدته شيء
  /// (قراءة صادقة لا صامتة — نمط heldReceiptCustody بعينه).
Future<int> vHeldCustodyTotalOf(DiqqahDatabase db, int userId) async {
  final rows = await db.customSelect(
    "SELECT id, amount_base_minor FROM vouchers "
    "WHERE kind = 'receipt' AND state = 'held' AND is_deleted = 0 "
    'ORDER BY id',
  ).get();
  var total = 0;
  for (final r in rows) {
    final sub = await db.voucherSubmissionOf(r.data['id'] as int);
    if (sub?.userId == userId) {
      total += r.data['amount_base_minor'] as int;
    }
  }
  return total;
}

  /// فحوص السند المحركية — المشتركة بين الإنشاء والترحيل: الفترة المفتوحة
  /// عند الترحيل حصراً (المسودات على أي تاريخ — نمط الفواتير)، والصندوق
  /// ونشاط حسابه وعملته، والحساب المباشر ورقياً نشطاً غير صندوق، وصفوف
  /// المطابقة لفواتير الطرف المرحّلة المفتوحة بعملة السند (D-084 معروض).
Future<List<VoucherValidationError>> v_collectVoucherErrors(DiqqahDatabase db, 
  VoucherDraft draft, {
  required bool forPosting,
}) async {
  final errors = validateVoucherDraftStructure(draft);
  if (errors.isNotEmpty) return errors;

  if (forPosting) {
    final period = findPeriodForDate(await db.ledgerPeriods(), draft.dateText);
    if (period == null) {
      errors.add(VoucherNoPeriod(draft.dateText));
    } else if (!period.isOpen) {
      errors.add(VoucherClosedPeriod(draft.dateText));
    }
  }

  final box = await v_cashBoxByIdTx(db, draft.cashBoxId);
  if (box == null) {
    errors.add(const VoucherBoxMissing());
  } else {
    if (!await v_accountActiveTx(db, box.accountId)) {
      errors.add(VoucherBoxInactive('${box.name} (حساب الصندوق)'));
    }
    if (box.currencyId != draft.currencyId) {
      errors.add(const VoucherBoxCurrencyMismatch());
    }
  }

  // ن-73 (م9): سند بعملة الأساسية لقطته سعرُ الأساس حصراً (D-082:
  // التحويل المحايد 1,000,000 دائماً) — لقطة أجنبية تضخم مكافئه الأساسي
  // أضعافاً فيولّد فرق صرف وهمياً عند المطابقة (المطبَّق يصفو بلقطة
  // فاتورته والسند بلقطته المخالفة). فحص النوع بجدول العملات شأن
  // المحرك حصراً (البنية لا تعرف الجدول — نمط س-أ1).
  {
    final curRow = await db.customSelect(
      'SELECT is_base FROM currencies WHERE id = ? AND is_deleted = 0',
      variables: [Variable.withInt(draft.currencyId)],
    ).get();
    if (curRow.isNotEmpty &&
        (curRow.first.data['is_base'] as int) == 1 &&
        draft.fxRate != baseCurrencyFxRate) {
      errors.add(VoucherBaseCurrencyFxRateInvalid(draft.fxRate));
    }
  }

  if (draft.directAccountId != null) {
    final acc = await v_accountByIdTx(db, draft.directAccountId!);
    final label = acc == null
        ? 'معرّف ${draft.directAccountId}'
        : '${acc.$2} (${acc.$1})';
    if (acc == null || !acc.$3 || !acc.$4) {
      errors.add(VoucherDirectAccountNotLedgerable(label));
    } else if (await v_isBoxAccountTx(db, draft.directAccountId!)) {
      errors.add(VoucherDirectAccountIsBox(label));
    }
  }

  if (draft.partyId != null && errors.isEmpty) {
    final expectedKind = draft.kind.isReceipt ? 'sale' : 'purchase';
    final coverage = await v_coverageByInvoiceTx(db, 
        [for (final a in draft.allocations) a.invoiceId]);
    for (final a in draft.allocations) {
      final inv = await v_invoiceRowTx(db, a.invoiceId);
      if (inv == null) {
        // ن-78 (م10): الرقم الظاهر الذي ادّعته المسودة — والمعرف
        // الصادق حين تغيب (بذور الاختبارات القائمة).
        errors.add(VoucherAllocationInvoiceUnknown(a.invoiceId,
            invoiceNumber: a.invoiceNumber));
        continue;
      }
      if (inv.state == 'draft') {
        errors.add(VoucherAllocationInvoiceNotCommitted(a.invoiceId,
            inv.state,
            // ن-78 (م10): رقم الفاتورة الظاهر — لسان رسائل المدقق.
            invoiceNumber: inv.number));
        continue;
      }
      if (inv.state == 'paid') {
        errors.add(VoucherAllocationInvoicePaid(a.invoiceId,
            // ن-78 (م10): رقم الفاتورة الظاهر — لسان رسائل المدقق.
            invoiceNumber: inv.number));
        continue;
      }
      if (inv.partyId != draft.partyId) {
        errors.add(VoucherAllocationWrongParty(a.invoiceId,
            invoiceNumber: inv.number));
        continue;
      }
      if (inv.kind != expectedKind) {
        errors.add(VoucherAllocationWrongKind(a.invoiceId,
            invoiceNumber: inv.number));
        continue;
      }
      if (inv.currencyId != draft.currencyId) {
        errors.add(VoucherAllocationCurrencyMismatch(a.invoiceId,
            invoiceNumber: inv.number));
        continue;
      }
      final remaining = inv.totalDocMinor - (coverage[a.invoiceId]?.$1 ?? 0);
      if (a.appliedDocMinor > remaining) {
        // س369: المسودة تُركّب التسمية من الأنماط المجمدة (نص مطابق
        // للمساعد المحذوف حرفاً) — اللسان الثنائي بيد الشل للمستخدم.
        errors.add(VoucherAllocationExceedsRemaining(
            a.invoiceId,
            '${InvoiceKind.fromStorage(inv.kind).label} ${inv.number}',
            remaining));
      }
    }
  }
  return errors;
}

  /// س-63: التوزيع الآلي بالأقدمية على فواتير الطرف المفتوحة بعملة السند
  /// (02 §8/س-12) — اقتراح معدَّل قبل الترحيل لا قرار نهائي.
Future<List<VoucherAllocationDraft>> vProposeVoucherAllocations(DiqqahDatabase db, {
  required VoucherKind kind,
  required int partyId,
  required int currencyId,
  required int amountDocMinor,
}) async {
  final open = await db.openInvoicesForParty(
      kind: kind, partyId: partyId, currencyId: currencyId);
  return proposeOldestAllocations(
      amountDocMinor: amountDocMinor, openInvoices: open);
}

  /// فواتير الطرف المفتوحة (المرحّلة غير المغطاة كلياً بمطابقات السندات
  /// المرحّلة) بعملة السند — مرشحات التوزيع الآلي (المسودات مقترحات
  /// لا تُحسب).
Future<List<OpenInvoiceCandidate>> vOpenInvoicesForParty(DiqqahDatabase db, {
  required VoucherKind kind,
  required int partyId,
  required int currencyId,
}) async {
  final docKind = kind.isReceipt ? 'sale' : 'purchase';
  final rows = await db.customSelect(
    "SELECT id, number, invoice_date, due_date, total_doc_minor "
    "FROM invoices WHERE party_id = ?1 AND kind = ?2 AND currency_id = ?3 "
    "AND state IN ('posted', 'partially_paid') AND is_deleted = 0 "
    // أقدمية المطابقات (02 §8: الاستحقاق ثم التاريخ ثم الرقم) — والرقم
    // يُرتب بسنته وعدّاده المستخلصين لا بالنص الخام (D-169): الفترة
    // الانتقالية تعيش صيغتين («2026/000001» القديمة و«26000001» الجديدة)
    // والفرز النصي الخام يقلب الترتيب بينهما لأطوال وفواصل مختلفة.
    // القديمة: السنة قبل المائل والعدّاد بعده؛ الجديدة: رقما السنة
    // ثم العدّاد.
    "ORDER BY COALESCE(due_date, '9999-12-31'), invoice_date, "
    "CASE WHEN number LIKE '%/%' "
    "THEN CAST(substr(number, 1, instr(number, '/') - 1) AS INTEGER) "
    "ELSE 2000 + CAST(substr(number, 1, 2) AS INTEGER) END, "
    "CASE WHEN number LIKE '%/%' "
    "THEN CAST(substr(number, instr(number, '/') + 1) AS INTEGER) "
    "ELSE CAST(substr(number, 3) AS INTEGER) END",
    variables: [
      Variable.withInt(partyId),
      Variable.withString(docKind),
      Variable.withInt(currencyId),
    ],
  ).get();
  final out = <OpenInvoiceCandidate>[];
  for (final r in rows) {
    final covered = await v_coveredDocSingleTx(db, r.data['id'] as int);
    final remaining = (r.data['total_doc_minor'] as int) - covered;
    if (remaining <= 0) continue;
    out.add(OpenInvoiceCandidate(
      invoiceId: r.data['id'] as int,
      remainingDocMinor: remaining,
      dateText: r.data['invoice_date'] as String,
      dueDateText: r.data['due_date'] as String?,
      number: r.data['number'] as String,
    ));
  }
  return out;
}

  /// س-69: إنشاء مسودة تحويل بين صندوقين (س-16/F-068) — والفحوص المحركية
  /// كاملة: صندوقان مختلفان بنفس العملة وحساباهما نشطان ورصيد المرسل
  /// يكفي (منع السالب الموحد — 05 §7-2).
Future<int> vCreateCashTransferDraft(DiqqahDatabase db, CashTransferDraft draft) async {
  return db.transaction(() async {
    final errors = await v_collectTransferErrors(db, draft, forPosting: false);
    if (errors.isNotEmpty) {
      throw CashTransferValidationException(errors);
    }
    return _vInsertTransferDraftRowsTx(db, draft);
  });
}

/// س404 (ب-3): كتابة صفوف مسودة التحويل وحدها داخل معاملة جارية — بلا
/// فحص (فُحصت المسودة لتوّها بمستدعيها) — الإدراج وحدث الإنشاء بوسم
/// سلسلته إن كان من سلسلة (حقل chain_uuid بترحيلة v51) — يرجع معرف
/// المسودة الجديدة — استخرج من جسد vCreateCashTransferDraft القائم
/// حرفاً بلا مساس لسلوكه فمسار التحويل المفرد وسلسلته يشتركان في
/// الجسم الواحد (درس الجولة #385 بعرف ب-2 نفسه).
Future<int> _vInsertTransferDraftRowsTx(
    DiqqahDatabase db, CashTransferDraft draft,
    {String? chainUuid}) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  // س439: رِجل الاستقبال — تكتب معاً إن حضرت ومعها مكافئها الأساسي،
  // وخالصة NULL في التحويل بعملة واحدة (عمود v57 — القديم لا رجل له).
  final toAmount = draft.toAmountDocMinor;
  final toFx = draft.toFxRate;
  final hasToLeg = toAmount != null && toFx != null;
  await db.customStatement(
    "INSERT INTO box_transfers (number, from_box_id, to_box_id, "
    "transfer_date, currency_id, fx_rate, amount_doc_minor, "
    "amount_base_minor, to_amount_doc_minor, to_fx_rate, "
    "to_amount_base_minor, state, move_id, narration, chain_uuid, uuid, "
    "created_at, updated_at, is_deleted) "
    "VALUES ('', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'draft', NULL, ?, ?, ?, ?, ?, 0)",
    [
      draft.fromBoxId,
      draft.toBoxId,
      draft.dateText,
      draft.currencyId,
      draft.fxRate,
      draft.amountDocMinor,
      convertToBaseMinor(draft.amountDocMinor, draft.fxRate),
      toAmount,
      toFx,
      hasToLeg ? convertToBaseMinor(toAmount, toFx) : null,
      draft.narration,
      chainUuid,
      const Uuid().v4(),
      now,
      now,
    ],
  );
  final transferId = (await db.customSelect('SELECT last_insert_rowid() AS id')
          .getSingle())
      .data['id'] as int;
  await v_recordDocEventTx(db, 
      entityType: 'box_transfer',
      table: 'box_transfers',
      entityId: transferId,
      action: 'created',
  );
  return transferId;
}

  /// س-69: ترحيل التحويل — قيد متوازن بسطرين «صندوق المستلم مدين / صندوق
  /// المرسل دائن» يجسد القيدين المتكاملين (خروج/دخول) بلا حساب وسيط ولا
  /// رصيد معلق (D-087 معروض — توازن الطرفين لحظياً معيار F-068)، وحركتا
  /// صندوق بمرجعية المستند المتبادلة، والرقم من تسلسل «box_transfer».
Future<int> vPostCashTransfer(DiqqahDatabase db, int transferId) async {
  return db.transaction(() async {
    final t = await v_transferRowTx(db, transferId);
    if (t == null) {
      throw StateError('لا تحويل بالمعرف $transferId');
    }
    if (t['state'] != 'draft') {
      throw CashTransferValidationException(
          [TransferStateNotDraft(t['state'] as String)]);
    }
    final draft = CashTransferDraft(
      dateText: t['transfer_date'] as String,
      fromBoxId: t['from_box_id'] as int,
      toBoxId: t['to_box_id'] as int,
      amountDocMinor: t['amount_doc_minor'] as int,
      currencyId: t['currency_id'] as int,
      fxRate: t['fx_rate'] as int,
      narration: t['narration'] as String?,
      // س439: رِجل الاستقبال من عموديها — والقديم NULL فلا رجل (التحويل
      // بعملة واحدة كما كان حرفاً).
      toAmountDocMinor: t['to_amount_doc_minor'] as int?,
      toFxRate: t['to_fx_rate'] as int?,
    );
    final errors = await v_collectTransferErrors(db, draft, forPosting: true);
    if (errors.isNotEmpty) {
      throw CashTransferValidationException(errors);
    }
    await _vPostTransferCoreTx(db, transferId, draft);
    return transferId;
  });
}

/// س404 (ب-3): جسم ترحيل التحويل وحده داخل معاملة جارية — بعد فحوصه
/// (فُحصت المسودة لتوّها بمستدعيها) بمسودتها نفسها فلا إعادة قراءة —
/// يرجع رقم التحويل المرحّل. استخرج من جسد vPostCashTransfer القائم
/// حرفاً بلا مساس لسلوكه — فمسار التحويل المفرد وسلسلته يشتركان في
/// الجسم الواحد (درس الجولة #385 بعرف ب-2 نفسه).
Future<String> _vPostTransferCoreTx(
    DiqqahDatabase db, int transferId, CashTransferDraft draft) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final year = yearOfIsoDate(draft.dateText);
    final number = formatDocumentNumber(year,
        await v_advanceSequenceWithinTx(db, 'box_transfer', year),
        counterWidth: await v_counterWidth(db, ));
    final journalId = await v_journalIdByCodeTx(db, 'cash');
    final fromBox = (await v_cashBoxByIdTx(db, draft.fromBoxId))!;
    final toBox = (await v_cashBoxByIdTx(db, draft.toBoxId))!;
    final totalDoc = draft.amountDocMinor;
    final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);

    // س439: رِجل الاستقبال — بعملة واحدة على الطرفين هي رِجل الإرسال
    // نفسها حرفاً (لا فرق صرف بعملة واحدة)؛ وبعملتين مختلفتين المبلغ
    // المستلَم بعملة صندوق الاستقبال بلقطته — وفرق الصرف على 44/55
    // عين سابقة السندات (D-085: الربح دائن 44 والخسارة مدين 55).
    final hasToLeg =
        draft.toAmountDocMinor != null && draft.toFxRate != null;
    final toDoc = hasToLeg ? draft.toAmountDocMinor! : totalDoc;
    final toFx = hasToLeg ? draft.toFxRate! : draft.fxRate;
    final toBase = hasToLeg ? convertToBaseMinor(toDoc, toFx) : totalBase;
    final fxDiff = toBase - totalBase;
    final acc44 = await v_accountIdByCodeTx(db, '44');
    final acc55 = await v_accountIdByCodeTx(db, '55');

    final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
      journalId: journalId,
      dateText: draft.dateText,
      narration: draft.narration ?? 'تحويل بين صناديق',
      refDocType: 'box_transfer',
      refDocId: transferId,
      lines: [
        MoveLineDraft(
          accountId: toBox.accountId,
          debitMinor: toBase,
          currencyId: hasToLeg ? toBox.currencyId : draft.currencyId,
          amountMinor: toDoc,
          fxRate: toFx,
        ),
        MoveLineDraft(
          accountId: fromBox.accountId,
          creditMinor: totalBase,
          currencyId: draft.currencyId,
          amountMinor: totalDoc,
          fxRate: draft.fxRate,
        ),
        if (fxDiff > 0)
          MoveLineDraft(
              accountId: acc44,
              creditMinor: fxDiff,
              currencyId: 1,
              amountMinor: fxDiff)
        else if (fxDiff < 0)
          MoveLineDraft(
              accountId: acc55,
              debitMinor: -fxDiff,
              currencyId: 1,
              amountMinor: -fxDiff),
      ],
    ));
    await v_postMoveWithinTx(db, moveId, sequenceKind: 'move_cash');

    // حركتا الصندوق بمرجعية متبادلة عبر مرجع المستند المشترك (03 §4)
    // — وكل حركة بعملة صندوقها: الخروج بعملة المرسل والدخول بعملة
    // المستقبِل، وكلاهما بمكافئه الأساسي (س439).
    for (final entry in [
      (fromBox.id, 'transfer_out', totalDoc, totalBase, draft.fxRate),
      (toBox.id, 'transfer_in', toDoc, toBase, toFx),
    ]) {
      await db.customStatement(
        "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
        "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
        "uuid, created_at, updated_at, is_deleted) "
        "VALUES (?, ?, ?, ?, ?, 'box_transfer', ?, NULL, ?, ?, ?, 0)",
        [
          entry.$1,
          entry.$2,
          entry.$3,
          entry.$4,
          entry.$5,
          transferId,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }

    await db.customStatement(
      "UPDATE box_transfers SET state = 'posted', number = ?, move_id = ?, "
      'updated_at = ? WHERE id = ?',
      [number, moveId, now, transferId],
    );
    await v_recordDocEventTx(db, 
      entityType: 'box_transfer',
      table: 'box_transfers',
      entityId: transferId,
      action: 'posted',
    );
    return number;
}

/// س404 (ب-3 — بأمر المالك «انتقل إلى تنفيذ ب-3»): ترحيل سلسلة
/// التحويلات — الصندوق المصدر أعلى النموذج وأسطره صناديق الاستقبال
/// (س393 — «إتاحة السلسلة بالتحويلات [قرر: نعم]»): معاملة واحدة تحرس
/// الخطوات كلها ففشل سطر يهدم السلسلة بلا كتابة ولا رقم يهدر
/// (التراجع يعيد العدّاد — 07 §1.9 بعرف ب-2 نفسه):
///
/// 1. مدقق البنية: مشتركات الأسطر الأربعة (التاريخ الواحد وصندوق
///    المصدر الواحد وعملته ولقطته) قبل أي كتابة.
/// 2. فحص رصيد المصدر على المجموع مرة واحدة (س393: «وفحص الرصيد
///    على المجموع») — كل سطر وحده قد يصح والمجموع هو الذي يحرس.
/// 3. لكل سطر بذاته فحوص التحويل القائمة كاملة بموضعه (حارس الفترة
///    وعملة الصندوقين وسلامة الصندوقين ورصيد المصدر بالقاعدة الحية
///    فأسطر السلسلة المتأخرة ترى أثر ما قبلها).
/// 4. وسم س404 (وسم التعقب): واحد لأسطر السلسلة كلها — وكل سطر
///    تحويل تام برقمه المستقل من تسلسله ووسمه المشترك.
Future<TransferChainPosted> vPostTransferChain(
    DiqqahDatabase db, List<CashTransferDraft> drafts) async {
  return db.transaction(() async {
    final chainErrors = validateTransferChainStructure(drafts);
    if (chainErrors.isNotEmpty) {
      throw TransferChainException(chainErrors: chainErrors);
    }
    final head = drafts.first;
    var totalBase = 0;
    for (final d in drafts) {
      totalBase += convertToBaseMinor(d.amountDocMinor, d.fxRate);
    }
    final balance = await v_cashBoxBalanceTx(db, head.fromBoxId);
    if (totalBase > balance) {
      throw TransferChainException(chainErrors: [
        TransferChainBoxInsufficient(
            balanceBaseMinor: balance, totalBaseMinor: totalBase),
      ]);
    }
    final chainUuid = const Uuid().v4();
    final ids = <int>[];
    final numbers = <String>[];
    for (var i = 0; i < drafts.length; i++) {
      final line = drafts[i];
      final errors = await v_collectTransferErrors(db, line,
          forPosting: true);
      if (errors.isNotEmpty) {
        throw TransferChainException(lineErrors: [
          TransferChainLineErrors(line: i, errors: errors),
        ]);
      }
      final id = await _vInsertTransferDraftRowsTx(db, line,
          chainUuid: chainUuid);
      numbers.add(await _vPostTransferCoreTx(db, id, line));
      ids.add(id);
    }
    return TransferChainPosted(transferIds: ids, numbers: numbers);
  });
}

  /// فحوص التحويل المحركية — الصندوقان موجودان نشطا الحساب وبنفس العملة
  /// ورصيد المرسل يكفي (س-16/§10.1).
Future<List<CashTransferValidationError>> v_collectTransferErrors(DiqqahDatabase db, 
  CashTransferDraft draft, {
  required bool forPosting,
}) async {
  final errors = validateCashTransferStructure(draft);
  if (errors.isNotEmpty) return errors;

  if (forPosting) {
    final period = findPeriodForDate(await db.ledgerPeriods(), draft.dateText);
    if (period == null) {
      errors.add(TransferNoPeriod(draft.dateText));
    } else if (!period.isOpen) {
      errors.add(TransferClosedPeriod(draft.dateText));
    }
  }

  final fromBox = await v_cashBoxByIdTx(db, draft.fromBoxId);
  final toBox = await v_cashBoxByIdTx(db, draft.toBoxId);
  if (fromBox == null || toBox == null) {
    errors.add(const TransferBoxMissing());
    return errors;
  }
  if (!await v_accountActiveTx(db, fromBox.accountId)) {
    errors.add(TransferBoxInactive('${fromBox.name} (المرسل)'));
  }
  if (!await v_accountActiveTx(db, toBox.accountId)) {
    errors.add(TransferBoxInactive('${toBox.name} (المستلم)'));
  }
  // س439 (بأمر المالك — «الموافقة الأربعة»/بند الدولرة الأول): التحويل
  // بين عملتين جائز برِجل استقبال تامة — عملتا الصندوقين تقرران شكلها:
  // الخلط يوجب الرجل والعملة الواحدة تنفيها (سطرا القيد المتقابلان
  // حرفاً بلا فرق مفبرك على عملة واحدة).
  final crossCurrency = fromBox.currencyId != toBox.currencyId;
  if (crossCurrency &&
      (draft.toAmountDocMinor == null || draft.toFxRate == null)) {
    errors.add(const TransferCrossCurrencyLegRequired());
  }
  if (!crossCurrency && draft.toAmountDocMinor != null) {
    errors.add(const TransferSameCurrencyLegRedundant());
  }
  final amountBase = convertToBaseMinor(draft.amountDocMinor, draft.fxRate);
  final balance = await v_cashBoxBalanceTx(db, draft.fromBoxId);
  if (balance < amountBase) {
    errors.add(TransferSenderInsufficient(balance, amountBase));
  }
  return errors;
}

  /// س-70: إنشاء مسودة تسوية صندوق (س-17/F-067) — والفرق صفر لا يولّد
  /// تسوية أصلاً فالمبلغ موجب ببنية المسودة، والسبب نصي إلزامي.
Future<int> vCreateCashAdjustmentDraft(DiqqahDatabase db, CashAdjustmentDraft draft) async {
  return db.transaction(() async {
    final errors = await v_collectAdjustmentErrors(db, draft, forPosting: false);
    if (errors.isNotEmpty) {
      throw CashAdjustmentValidationException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      "INSERT INTO cash_adjustments (number, cash_box_id, adjustment_date, "
      "direction, currency_id, fx_rate, amount_doc_minor, "
      "amount_base_minor, reason, state, move_id, uuid, created_at, "
      "updated_at, is_deleted) "
      "VALUES ('', ?, ?, ?, ?, ?, ?, ?, ?, 'draft', NULL, ?, ?, ?, 0)",
      [
        draft.cashBoxId,
        draft.dateText,
        draft.direction.storageValue,
        draft.currencyId,
        draft.fxRate,
        draft.amountDocMinor,
        convertToBaseMinor(draft.amountDocMinor, draft.fxRate),
        draft.reason.trim(),
        const Uuid().v4(),
        now,
        now,
      ],
    );
    final adjustmentId =
        (await db.customSelect('SELECT last_insert_rowid() AS id').getSingle())
            .data['id'] as int;
    await v_recordDocEventTx(db, 
      entityType: 'cash_adjustment',
      table: 'cash_adjustments',
      entityId: adjustmentId,
      action: 'created',
    );
    return adjustmentId;
  });
}

  /// س-70: ترحيل التسوية — العجز: 57 مدين / الصندوق دائن والزيادة:
  /// الصندوق مدين / 57 دائن (الحساب الواحد للعجز والزيادة — س8/F-067)،
  /// وحركة الصندوق بمصدرها والرقم من تسلسل «cash_adjustment».
Future<int> vPostCashAdjustment(DiqqahDatabase db, int adjustmentId) async {
  return db.transaction(() async {
    final a = await v_adjustmentRowTx(db, adjustmentId);
    if (a == null) {
      throw StateError('لا تسوية بالمعرف $adjustmentId');
    }
    if (a['state'] != 'draft') {
      throw CashAdjustmentValidationException(
          [AdjustmentStateNotDraft(a['state'] as String)]);
    }
    final draft = CashAdjustmentDraft(
      dateText: a['adjustment_date'] as String,
      cashBoxId: a['cash_box_id'] as int,
      currencyId: a['currency_id'] as int,
      fxRate: a['fx_rate'] as int,
      direction:
          CashAdjustmentDirection.fromStorage(a['direction'] as String),
      amountDocMinor: a['amount_doc_minor'] as int,
      reason: a['reason'] as String? ?? '',
    );
    final errors = await v_collectAdjustmentErrors(db, draft, forPosting: true);
    if (errors.isNotEmpty) {
      throw CashAdjustmentValidationException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final year = yearOfIsoDate(draft.dateText);
    final number = formatDocumentNumber(year,
        await v_advanceSequenceWithinTx(db, 'cash_adjustment', year),
        counterWidth: await v_counterWidth(db, ));
    final journalId = await v_journalIdByCodeTx(db, 'cash');
    final acc57 = await v_accountIdByCodeTx(db, '57');
    final box = (await v_cashBoxByIdTx(db, draft.cashBoxId))!;
    final totalDoc = draft.amountDocMinor;
    final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);
    final isShortage = draft.direction == CashAdjustmentDirection.shortage;

    final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
      journalId: journalId,
      dateText: draft.dateText,
      narration: 'تسوية صندوق — ${draft.direction.label}: ${draft.reason.trim()}',
      refDocType: 'cash_adjustment',
      refDocId: adjustmentId,
      lines: [
        if (isShortage)
          MoveLineDraft(
            accountId: acc57,
            debitMinor: totalBase,
            currencyId: 1,
            amountMinor: totalBase,
          )
        else
          MoveLineDraft(
            accountId: box.accountId,
            debitMinor: totalBase,
            currencyId: draft.currencyId,
            amountMinor: totalDoc,
            fxRate: draft.fxRate,
          ),
        if (isShortage)
          MoveLineDraft(
            accountId: box.accountId,
            creditMinor: totalBase,
            currencyId: draft.currencyId,
            amountMinor: totalDoc,
            fxRate: draft.fxRate,
          )
        else
          MoveLineDraft(
            accountId: acc57,
            creditMinor: totalBase,
            currencyId: 1,
            amountMinor: totalBase,
          ),
      ],
    ));
    await v_postMoveWithinTx(db, moveId, sequenceKind: 'move_cash');

    await db.customStatement(
      "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
      "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
      "uuid, created_at, updated_at, is_deleted) "
      "VALUES (?, ?, ?, ?, ?, 'cash_adjustment', ?, NULL, ?, ?, ?, 0)",
      [
        box.id,
        isShortage ? 'out' : 'in',
        totalDoc,
        totalBase,
        draft.fxRate,
        adjustmentId,
        const Uuid().v4(),
        now,
        now,
      ],
    );

    await db.customStatement(
      "UPDATE cash_adjustments SET state = 'posted', number = ?, "
      'move_id = ?, updated_at = ? WHERE id = ?',
      [number, moveId, now, adjustmentId],
    );
    await v_recordDocEventTx(db, 
      entityType: 'cash_adjustment',
      table: 'cash_adjustments',
      entityId: adjustmentId,
      action: 'posted',
    );
    return adjustmentId;
  });
}

  /// فحوص التسوية المحركية — الصندوق موجود وحسابه نشط وعملته عملة التسوية.
Future<List<CashAdjustmentValidationError>> v_collectAdjustmentErrors(DiqqahDatabase db, 
  CashAdjustmentDraft draft, {
  required bool forPosting,
}) async {
  final errors = validateCashAdjustmentStructure(draft);
  if (errors.isNotEmpty) return errors;

  if (forPosting) {
    final period = findPeriodForDate(await db.ledgerPeriods(), draft.dateText);
    if (period == null) {
      errors.add(AdjustmentNoPeriod(draft.dateText));
    } else if (!period.isOpen) {
      errors.add(AdjustmentClosedPeriod(draft.dateText));
    }
  }

  final box = await v_cashBoxByIdTx(db, draft.cashBoxId);
  if (box == null) {
    errors.add(const AdjustmentBoxMissing());
  } else {
    if (!await v_accountActiveTx(db, box.accountId)) {
      errors.add(AdjustmentBoxInactive('${box.name} (حساب الصندوق)'));
    }
    if (box.currencyId != draft.currencyId) {
      errors.add(const AdjustmentBoxCurrencyMismatch());
    }
  }
  return errors;
}

Future<Map<String, Object?>?> v_voucherRowTx(DiqqahDatabase db, int id) async {
  final rows = await db.customSelect(
    'SELECT * FROM vouchers WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(id)],
  ).get();
  return rows.isEmpty ? null : rows.first.data;
}

Future<List<Map<String, Object?>>> v_voucherAllocationsTx(DiqqahDatabase db, int voucherId) async {
  final rows = await db.customSelect(
    'SELECT * FROM voucher_allocations WHERE voucher_id = ? '
    'AND is_deleted = 0 ORDER BY id',
    variables: [Variable.withInt(voucherId)],
  ).get();
  return [for (final r in rows) r.data];
}

Future<Map<String, Object?>?> v_transferRowTx(DiqqahDatabase db, int id) async {
  final rows = await db.customSelect(
    'SELECT * FROM box_transfers WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(id)],
  ).get();
  return rows.isEmpty ? null : rows.first.data;
}

Future<Map<String, Object?>?> v_adjustmentRowTx(DiqqahDatabase db, int id) async {
  final rows = await db.customSelect(
    'SELECT * FROM cash_adjustments WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(id)],
  ).get();
  return rows.isEmpty ? null : rows.first.data;
}

  /// إعادة بناء مسودة السند من صفوفها — التحقق على ما خُزّن لا على ما قيل
  /// (نمط الفواتير: لا ثقة بالمدخلات بعد كتابتها).
VoucherDraft v_voucherDraftFromRows(DiqqahDatabase db, 
  Map<String, Object?> v,
  List<Map<String, Object?>> allocs,
) {
  return VoucherDraft(
    kind: VoucherKind.fromStorage(v['kind'] as String),
    dateText: v['voucher_date'] as String,
    partyId: v['party_id'] as int?,
    directAccountId: v['direct_account_id'] as int?,
    cashBoxId: v['cash_box_id'] as int,
    currencyId: v['currency_id'] as int,
    fxRate: v['fx_rate'] as int,
    amountDocMinor: v['amount_doc_minor'] as int,
    narration: v['narration'] as String?,
    allocations: [
      for (final a in allocs)
        VoucherAllocationDraft(
          invoiceId: a['invoice_id'] as int,
          appliedDocMinor: a['applied_doc_minor'] as int,
        ),
    ],
  );
}

  /// تغطية الفواتير بمطابقات السندات المرحّلة والمعلقة معاً (س104) —
  /// (مطبَّق بعملة الفاتورة، مكافؤه الأساسي) لكل فاتورة من المطلوبة.
Future<Map<int, (int, int)>> v_coverageByInvoiceTx(DiqqahDatabase db, 
    List<int> invoiceIds) async {
  if (invoiceIds.isEmpty) return {};
  final rows = await db.customSelect(
    'SELECT va.invoice_id AS iid, '
    'COALESCE(SUM(va.applied_doc_minor), 0) AS doc, '
    'COALESCE(SUM(va.applied_base_minor), 0) AS base '
    'FROM voucher_allocations va JOIN vouchers v ON v.id = va.voucher_id '
    // س104: المعلق يحجز ذمة الفاتورة كمثل المرحّل — التحصيل وقع بيد
    // المندوب فلا تُطالَب به ثانية، والرفض يعيدها (حالته rejected خارج
    // القائمتين فلا يُحتسب) — والاعتماد يمرّه مرحّلاً بلا قفزة.
    "WHERE v.state IN ('posted', 'held') AND v.is_deleted = 0 "
    'AND va.is_deleted = 0 '
    'AND va.invoice_id IN (${invoiceIds.join(',')}) '
    'GROUP BY va.invoice_id',
  ).get();
  return {
    for (final r in rows)
      r.data['iid'] as int: (
        (r.data['doc'] as int?) ?? 0,
        (r.data['base'] as int?) ?? 0,
      )
  };
}

Future<int> v_coveredDocSingleTx(DiqqahDatabase db, int invoiceId) async {
  final rows = await db.customSelect(
    'SELECT COALESCE(SUM(va.applied_doc_minor), 0) AS c '
    'FROM voucher_allocations va JOIN vouchers v ON v.id = va.voucher_id '
    "WHERE va.invoice_id = ?1 AND v.state IN ('posted', 'held') "
    'AND v.is_deleted = 0 AND va.is_deleted = 0',
    variables: [Variable.withInt(invoiceId)],
  ).get();
  return rows.first.data['c'] as int;
}

Future<(String, String, bool, bool)?> v_accountByIdTx(DiqqahDatabase db, int id) async {
  final rows = await db.customSelect(
    'SELECT code, name, is_leaf, is_active FROM accounts WHERE id = ?',
    variables: [Variable.withInt(id)],
  ).get();
  if (rows.isEmpty) return null;
  final d = rows.first.data;
  return (
    d['code'] as String,
    d['name'] as String,
    (d['is_leaf'] as int) == 1,
    (d['is_active'] as int) == 1,
  );
}

Future<bool> v_accountActiveTx(DiqqahDatabase db, int accountId) async {
  final rows = await db.customSelect(
    'SELECT is_active FROM accounts WHERE id = ?',
    variables: [Variable.withInt(accountId)],
  ).get();
  return rows.isNotEmpty && (rows.first.data['is_active'] as int) == 1;
}

Future<bool> v_isBoxAccountTx(DiqqahDatabase db, int accountId) async {
  final rows = await db.customSelect(
    'SELECT id FROM cash_boxes WHERE account_id = ? AND is_deleted = 0',
    variables: [Variable.withInt(accountId)],
  ).get();
  return rows.isNotEmpty;
}

Future<String> v_voucherSnapshotTx(DiqqahDatabase db, int voucherId) async {
  final v = (await v_voucherRowTx(db, voucherId))!;
  final allocs = await v_voucherAllocationsTx(db, voucherId);
  return jsonEncode(<String, Object?>{
    'id': v['id'],
    'kind': v['kind'],
    'number': v['number'],
    'party_id': v['party_id'],
    'direct_account_id': v['direct_account_id'],
    'cash_box_id': v['cash_box_id'],
    'date': v['voucher_date'],
    'currency_id': v['currency_id'],
    'fx_rate': v['fx_rate'],
    'amount_doc_minor': v['amount_doc_minor'],
    'amount_base_minor': v['amount_base_minor'],
    'state': v['state'],
    'move_id': v['move_id'],
    'narration': v['narration'],
    'allocations': [
      for (final a in allocs)
        <String, Object?>{
          'invoice_id': a['invoice_id'],
          'applied_doc_minor': a['applied_doc_minor'],
          'applied_base_minor': a['applied_base_minor'],
        },
    ],
  });
}

Future<void> v_recordVoucherEventTx(DiqqahDatabase db, {
  required int voucherId,
  required String action,
}) async {
  await db.into(db.events).insert(
    EventsCompanion.insert(
      eventAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: await db.deviceId(),
      entityType: 'voucher',
      entityId: Value(voucherId),
      action: action,
      payload: await db.sealLogText(await v_voucherSnapshotTx(db, voucherId)),
      uuid: const Uuid().v4(),
    ),
  );
}

  /// حدث عام لمستندَي التحويل والتسوية — لقطة الصف الكامل (F-173 نمط).
Future<void> v_recordDocEventTx(DiqqahDatabase db, {
  required String entityType,
  required String table,
  required int entityId,
  required String action,
}) async {
  final rows = await db.customSelect(
    'SELECT * FROM $table WHERE id = ?',
    variables: [Variable.withInt(entityId)],
  ).get();
  final payload = jsonEncode(rows.isEmpty ? <String, Object?>{} : rows.first.data);
  await db.into(db.events).insert(
    EventsCompanion.insert(
      eventAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: await db.deviceId(),
      entityType: entityType,
      entityId: Value(entityId),
      action: action,
      payload: await db.sealLogText(payload),
      uuid: const Uuid().v4(),
    ),
  );
}

  /// قراءة سند قائم — التخزين يقرأ ولا يحسب (نمط القلب).
Future<VoucherDocument?> vVoucherById(DiqqahDatabase db, int id) async {
  final v = await v_voucherRowTx(db, id);
  if (v == null) return null;
  return VoucherDocument(
    id: v['id'] as int,
    kind: v['kind'] as String,
    number: v['number'] as String,
    partyId: v['party_id'] as int?,
    directAccountId: v['direct_account_id'] as int?,
    cashBoxId: v['cash_box_id'] as int,
    voucherDate: v['voucher_date'] as String,
    currencyId: v['currency_id'] as int,
    fxRate: v['fx_rate'] as int,
    amountDocMinor: v['amount_doc_minor'] as int,
    amountBaseMinor: v['amount_base_minor'] as int,
    state: v['state'] as String,
    moveId: v['move_id'] as int?,
    narration: v['narration'] as String?,
  );
}

Future<List<VoucherAllocationDocument>> vVoucherAllocationsOf(DiqqahDatabase db, 
    int voucherId) async {
  final rows = await v_voucherAllocationsTx(db, voucherId);
  return [
    for (final a in rows)
      VoucherAllocationDocument(
        id: a['id'] as int,
        voucherId: a['voucher_id'] as int,
        invoiceId: a['invoice_id'] as int,
        appliedDocMinor: a['applied_doc_minor'] as int,
        appliedBaseMinor: a['applied_base_minor'] as int,
      ),
  ];
}

  /// المغطى لفاتورة واحدة بوحدات المستند — بذرة الاشتقاق والقراءة
  /// (F-063/D-084 معروضان) ممتدة بلفظ المالك (س50/4 «في الخاتمة
  /// تكتب الدفعة والباقي» — س-156/D-154): النقدي المرحّل مسدّد بمجرد
  /// ترحيله (س-03/س-06 «مدفوعة فوراً») ولا مطابقة سند عليه فالمغطى
  /// محصلته إجماليه والباقي صفر بلسان التصنيف نفسه، والمسودة النقدية
  /// لم تتحرك بعد فبالمطابقات، والآجل بالمطابقات حصراً، والغائب صفر
  /// بلا استثناء فلا تُكسر قسيمة عرضية.
Future<int> vInvoiceCoveredDocMinor(DiqqahDatabase db, int invoiceId) async {
  final rows = await db.customSelect(
    'SELECT cash_box_id, total_doc_minor, state FROM invoices '
    'WHERE id = ?1 AND is_deleted = 0',
    variables: [Variable.withInt(invoiceId)],
  ).get();
  if (rows.isEmpty) return 0;
  final d = rows.first.data;
  final isCash = (d['cash_box_id'] as int?) != null;
  final isDraft = d['state'] == 'draft';
  if (isCash && !isDraft) {
    return d['total_doc_minor'] as int;
  }
  return v_coveredDocSingleTx(db, invoiceId);
}

  /// س236 + ن-36 (س324): فحوص التسوية البنكية المحركية — الصندوق موجود
  /// **وجارٍ بنكي** (نوعه من v38) وحسابه نشط وعملته عملة التسوية —
  /// وصندوق العملة الأجنبية بلا لقطة سعر صادقة (سعر الأساس المحايد لا
  /// يُسمّى بعملة الصندوق — ن-36 ب).
Future<List<BankReconciliationValidationError>> v_collectBankReconErrors(DiqqahDatabase db, 
  BankReconciliationDraft draft, {
  required bool forPosting,
}) async {
  final errors = validateBankReconciliationStructure(draft);
  if (errors.isNotEmpty) return errors;
  if (forPosting) {
    final period = findPeriodForDate(await db.ledgerPeriods(), draft.dateText);
    if (period == null) {
      return [BankReconNoPeriod(draft.dateText)];
    }
    if (!period.isOpen) {
      return [BankReconClosedPeriod(draft.dateText)];
    }
  }
  final box = await v_cashBoxByIdTx(db, draft.cashBoxId);
  if (box == null) {
    return [const BankReconBoxMissing()];
  }
  final row = (await db.customSelect(
          "SELECT kind, name FROM cash_boxes WHERE id = ? AND is_deleted = 0",
          variables: [Variable.withInt(draft.cashBoxId)])
      .get());
  if (row.isEmpty) {
    return [const BankReconBoxMissing()];
  }
  final kind = (row.first.data['kind'] as String?) ?? 'cash';
  if (kind != 'bank') {
    return [BankReconBoxNotBank(row.first.data['name'] as String)];
  }
  final account = await v_accountByIdTx(db, box.accountId);
  if (account == null || !account.$4) {
    return [BankReconBoxInactive(box.name)];
  }
  final boxCurrencyId = (await db.customSelect(
          'SELECT currency_id FROM cash_boxes WHERE id = ?',
          variables: [Variable.withInt(draft.cashBoxId)])
      .getSingle())
      .data['currency_id'] as int;
  if (boxCurrencyId != draft.currencyId) {
    return [const BankReconBoxCurrencyMismatch()];
  }
  // ن-36 (س324 — ب): صندوق بعملة أجنبية بلقطة السعر المحايدة — الرصيد
  // الأساسي لا يُسمّى بعملة الصندوق (سعر 10^6 هو 1:1 بالأساس حصراً
  // فلا عملة أجنبية به أبداً).
  final currencyRow = (await db.customSelect(
          'SELECT is_base, code FROM currencies WHERE id = ?',
          variables: [Variable.withInt(boxCurrencyId)])
      .getSingle());
  if ((currencyRow.data['is_base'] as int) == 0 &&
      draft.fxRate == baseCurrencyFxRate) {
    return [
      BankReconForeignRateMissing(currencyRow.data['code'] as String),
    ];
  }
  return const [];
}

  /// س236 + ن-36 (س324): إنشاء مسودة تسوية بنكية — الرصيد الدفتري
  /// يُلتقط **بتاريخ الكشف** (لقطة المسودة F-122/D-082 — لا رصيد
  /// اليوم) والفرق محسوب لا مُدخل، والبنود المعلقة تُخزّن بنودها
  /// لسجل التسوية.
Future<int> vCreateBankReconciliationDraft(DiqqahDatabase db, 
    BankReconciliationDraft draft) async {
  return db.transaction(() async {
    final bookBalance =
        await v_cashBoxBalanceDocTx(db, draft.cashBoxId, draft.fxRate,
            asOfText: draft.dateText);
    final effective = BankReconciliationDraft(
      dateText: draft.dateText,
      cashBoxId: draft.cashBoxId,
      currencyId: draft.currencyId,
      fxRate: draft.fxRate,
      statementBalanceDocMinor: draft.statementBalanceDocMinor,
      bookBalanceDocMinor: bookBalance,
      pendingItems: draft.pendingItems,
      reason: draft.reason,
    );
    final errors = await v_collectBankReconErrors(db, effective, forPosting: false);
    if (errors.isNotEmpty) {
      throw BankReconciliationValidationException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      "INSERT INTO bank_reconciliations (number, cash_box_id, "
      "reconciliation_date, currency_id, fx_rate, "
      "statement_balance_doc_minor, book_balance_doc_minor, direction, "
      "amount_doc_minor, amount_base_minor, reason, state, move_id, "
      "uuid, created_at, updated_at, is_deleted) "
      "VALUES ('', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'draft', NULL, ?, ?, ?, 0)",
      [
        effective.cashBoxId,
        effective.dateText,
        effective.currencyId,
        effective.fxRate,
        effective.statementBalanceDocMinor,
        effective.bookBalanceDocMinor,
        effective.direction.storageValue,
        effective.amountDocMinor,
        convertToBaseMinor(effective.amountDocMinor, effective.fxRate),
        effective.reason.trim(),
        const Uuid().v4(),
        now,
        now,
      ],
    );
    final id =
        (await db.customSelect('SELECT last_insert_rowid() AS id').getSingle())
            .data['id'] as int;
    // ن-36 (س324 — ج): بنود التسوية المعلقة تُخزّن بمعاملة المسودة
    // ذاتها فلا مسودة بلا بنودها عند العرض.
    for (final item in effective.pendingItems) {
      await db.customStatement(
        'INSERT INTO bank_recon_pending_items '
        '(bank_recon_id, kind, label, amount_doc_minor, uuid, '
        'created_at, updated_at, is_deleted) '
        "VALUES (?, ?, ?, ?, ?, ?, ?, 0)",
        [
          id,
          item.kind.storageValue,
          item.label.trim(),
          item.amountDocMinor,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }
    await v_recordDocEventTx(db, 
      entityType: 'bank_reconciliation',
      table: 'bank_reconciliations',
      entityId: id,
      action: 'created',
    );
    return id;
  });
}

  /// س236 + ن-36 (س324): ترحيل التسوية البنكية بنمط ترحيل تسوية
  /// الصندوق حرفاً — العجز: 57 مدين / الصندوق دائن والزيادة: الصندوق
  /// مدين / 57 دائن (س8)، وحركة الصندوق بمصدرها والرقم من تسلسل
  /// bank_reconciliation — وما طابقته البنود المعلقة (فرق متبقٍ صفر)
  /// يُرحّل مستنداً بلا قيد ولا حركة صندوق أصلاً: لا يُقيد على 57
  /// إلا ما بقي بعد البنود (ن-36 ج).
Future<int> vPostBankReconciliation(DiqqahDatabase db, int bankReconId) async {
  return db.transaction(() async {
    final a = await v_bankReconRowTx(db, bankReconId);
    if (a == null) {
      throw StateError('لا تسوية بنكية بالمعرف $bankReconId');
    }
    if (a['state'] != 'draft') {
      throw BankReconciliationValidationException(
          [BankReconStateNotDraft(a['state'] as String)]);
    }
    final draft = BankReconciliationDraft(
      dateText: a['reconciliation_date'] as String,
      cashBoxId: a['cash_box_id'] as int,
      currencyId: a['currency_id'] as int,
      fxRate: a['fx_rate'] as int,
      statementBalanceDocMinor: a['statement_balance_doc_minor'] as int,
      bookBalanceDocMinor: a['book_balance_doc_minor'] as int,
      pendingItems: [
        for (final item in (await db.customSelect(
                'SELECT kind, label, amount_doc_minor FROM '
                'bank_recon_pending_items WHERE bank_recon_id = ? '
                'AND is_deleted = 0 ORDER BY id',
                variables: [Variable.withInt(bankReconId)])
            .get()))
          BankReconPendingItem(
            kind: BankReconPendingKind.fromStorage(
                item.data['kind'] as String),
            label: item.data['label'] as String,
            amountDocMinor: item.data['amount_doc_minor'] as int,
          ),
      ],
      reason: a['reason'] as String? ?? '',
    );
    final errors = await v_collectBankReconErrors(db, draft, forPosting: true);
    if (errors.isNotEmpty) {
      throw BankReconciliationValidationException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final year = yearOfIsoDate(draft.dateText);
    final number = formatDocumentNumber(
        year, await v_advanceSequenceWithinTx(db, 'bank_reconciliation', year),
        counterWidth: await v_counterWidth(db, ));
    final box = (await v_cashBoxByIdTx(db, draft.cashBoxId))!;
    final totalDoc = draft.amountDocMinor;
    final totalBase = convertToBaseMinor(totalDoc, draft.fxRate);
    final isShortage = draft.direction == CashAdjustmentDirection.shortage;
    final isExplained = totalDoc == 0;

    // ن-36 (س324 — ج): الفرق الذي طابقته البنود المعلقة لا يُقيد —
    // التسوية مستند اثبات مطابقة فحسب (رقمها وحالتها بلا قيد ولا
    // حركة صندوق بلا مقابل).
    final moveId = isExplained
        ? null
        : await v_insertMoveDraftWithinTx(db, MoveDraft(
            journalId: await v_journalIdByCodeTx(db, 'cash'),
            dateText: draft.dateText,
            narration:
                'تسوية بنكية — ${draft.direction.label}: ${draft.reason.trim()}',
            refDocType: 'bank_reconciliation',
            refDocId: bankReconId,
            lines: [
              if (isShortage)
                MoveLineDraft(
                  accountId: await v_accountIdByCodeTx(db, '57'),
                  debitMinor: totalBase,
                  currencyId: 1,
                  amountMinor: totalBase,
                )
              else
                MoveLineDraft(
                  accountId: box.accountId,
                  debitMinor: totalBase,
                  currencyId: draft.currencyId,
                  amountMinor: totalDoc,
                  fxRate: draft.fxRate,
                ),
              if (isShortage)
                MoveLineDraft(
                  accountId: box.accountId,
                  creditMinor: totalBase,
                  currencyId: draft.currencyId,
                  amountMinor: totalDoc,
                  fxRate: draft.fxRate,
                )
              else
                MoveLineDraft(
                  accountId: await v_accountIdByCodeTx(db, '57'),
                  creditMinor: totalBase,
                  currencyId: 1,
                  amountMinor: totalBase,
                ),
            ],
          ));
    if (moveId != null) {
      await v_postMoveWithinTx(db, moveId, sequenceKind: 'move_cash');
    }

    if (moveId != null) {
      await db.customStatement(
        "INSERT INTO cash_movements (cash_box_id, kind, amount_minor, "
        "amount_base_minor, fx_rate, ref_doc_type, ref_doc_id, user_id, "
        "uuid, created_at, updated_at, is_deleted) "
        "VALUES (?, ?, ?, ?, ?, 'bank_reconciliation', ?, NULL, ?, ?, ?, 0)",
        [
          box.id,
          isShortage ? 'out' : 'in',
          totalDoc,
          totalBase,
          draft.fxRate,
          bankReconId,
          const Uuid().v4(),
          now,
          now,
        ],
      );
    }

    await db.customStatement(
      "UPDATE bank_reconciliations SET state = 'posted', number = ?, "
      'move_id = ?, updated_at = ? WHERE id = ?',
      [number, moveId, now, bankReconId],
    );
    await v_recordDocEventTx(db, 
      entityType: 'bank_reconciliation',
      table: 'bank_reconciliations',
      entityId: bankReconId,
      action: 'posted',
    );
    return bankReconId;
  });
}

  /// س236: صف التسوية البنكية داخل معاملة.
Future<Map<String, Object?>?> v_bankReconRowTx(DiqqahDatabase db, int id) async {
  final rows = await db.customSelect(
    'SELECT * FROM bank_reconciliations WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(id)],
  ).get();
  return rows.isEmpty ? null : rows.first.data;
}

  /// س236 + ن-36 (س324): رصيد الصندوق الدفتري بعملة كشفه — من رصيد
  /// الأساس الموحد (معادلة الصندوق ذاتها: الافتتاحي + الداخل − الخارج)
  /// بقسمة لقطة السعر بدالة التقريب ذاتها (F-122) — وبتاريخ الكشف
  /// فلترةً (لا رصيد اليوم)، فالأساس مصدر الحقيقة الوحيد وعملة الأساس
  /// (fxRate = 10^6) تعيد الرصيد ذاته بالضبط.
Future<int> v_cashBoxBalanceDocTx(DiqqahDatabase db, int boxId, int fxRate,
    {String? asOfText}) async {
  final balanceBase =
      await v_cashBoxBalanceTx(db, boxId, asOfText: asOfText);
  return roundHalfAwayFromZeroRatio(balanceBase * fxRateScale, fxRate);
}

  /// س236 + ن-36 (س324): الرصيد الدفتري بعملة الكشف — علني لواجهة
  /// التسوية البنكية (لقطة السعر بقيمة المستند أو لقطة الأساس لعملته
  /// — حرس D-082) وبتاريخ الكشف (لا رصيد اليوم).
Future<int> vBankBoxBookBalanceDocMinor(DiqqahDatabase db, int boxId,
    {int? fxRate, String? asOfText}) async {
  return v_cashBoxBalanceDocTx(db, boxId, fxRate ?? baseCurrencyFxRate,
      asOfText: asOfText);
}

  /// س236 + ن-36 (س324): قائمة تسويات صندوق بنكي بترتيب أحدثها أولاً
  /// — وعدد البنود المعلقة لكل تسوية (ما فُسّر بالبنود لا يُقيد).
Future<List<BankReconciliationListRow>> vBankReconciliationsOf(DiqqahDatabase db, 
    {int? cashBoxId}) async {
  final where = cashBoxId == null
      ? 'WHERE r.is_deleted = 0'
      : 'WHERE r.is_deleted = 0 AND r.cash_box_id = ?';
  final args = <Variable<Object>>[
    if (cashBoxId != null) Variable.withInt(cashBoxId),
  ];
  final rows = await db.customSelect(
    'SELECT r.id AS id, r.number AS number, r.reconciliation_date AS date, '
    'r.direction AS direction, r.statement_balance_doc_minor AS stmt, '
    'r.book_balance_doc_minor AS book, r.amount_doc_minor AS amount, '
    '(SELECT COUNT(*) FROM bank_recon_pending_items p '
    'WHERE p.bank_recon_id = r.id AND p.is_deleted = 0) AS pending, '
    'r.reason AS reason, r.state AS state, b.name AS box_name, '
    'c.code AS currency_code '
    'FROM bank_reconciliations r '
    'JOIN cash_boxes b ON b.id = r.cash_box_id '
    'JOIN currencies c ON c.id = r.currency_id '
    '$where ORDER BY r.id DESC LIMIT 200',
    variables: args,
  ).get();
  return [
    for (final r in rows)
      BankReconciliationListRow(
        id: r.data['id'] as int,
        number: r.data['number'] as String? ?? '',
        dateText: r.data['date'] as String,
        boxName: r.data['box_name'] as String,
        direction: CashAdjustmentDirection.fromStorage(
            r.data['direction'] as String),
        statementBalanceDocMinor: r.data['stmt'] as int,
        bookBalanceDocMinor: r.data['book'] as int,
        amountDocMinor: r.data['amount'] as int,
        pendingItemsCount: r.data['pending'] as int? ?? 0,
        reason: r.data['reason'] as String? ?? '',
        state: r.data['state'] as String,
        currencyCode: r.data['currency_code'] as String,
      ),
  ];
}

Future<String> vDeviceId(DiqqahDatabase db, ) async {
  final rows = await (db.select(db.appMeta)
        ..where((t) => t.key.equals('device_id')))
      .get();
  if (rows.isNotEmpty) {
    return rows.first.value;
  }
  final id = const Uuid().v4();
  await db.into(db.appMeta)
      .insert(AppMetaCompanion.insert(key: 'device_id', value: id));
  return id;
}

Future<int> vHeldReceiptCustodyCap(DiqqahDatabase db, ) async {
  final row = await (db.select(db.appMeta)
        ..where((t) => t.key.equals(custodyCapMetaKey)))
      .getSingleOrNull();
  final parsed = int.tryParse(row?.value.trim() ?? '');
  return (parsed == null || parsed < 0) ? 0 : parsed;
}

Future<List<PeriodInfo>> vLedgerPeriods(DiqqahDatabase db, ) async {
  final rows = await db.select(db.periods).get();
  return [
    for (final p in rows)
      PeriodInfo(
        id: p.id,
        fiscalYearId: p.fiscalYearId,
        startDateText: p.startDateText,
        endDateText: p.endDateText,
        isOpen: p.state == 'open',
      )
  ];
}

Future<int> v_counterWidth(DiqqahDatabase db, ) async {
  final row = await (db.select(db.appMeta)
        ..where((t) => t.key.equals(counterWidthMetaKey)))
      .getSingleOrNull();
  final parsed = row == null ? null : int.tryParse(row.value.trim());
  return (parsed != null && isValidCounterWidth(parsed))
      ? parsed
      : kDefaultCounterWidth;
}

Future<int> v_accountIdByCodeTx(DiqqahDatabase db, String code) async {
final rows = await db.customSelect(
  'SELECT id FROM accounts WHERE code = ?',
  variables: [Variable.withString(code)],
).get();
if (rows.isEmpty) {
  throw StateError('حساب الدليل بالكود $code غير موجود — الدليل إعداد '
      'وأكواد خريطة العمليات (03 §4) مرجع المحرك');
}
return rows.first.data['id'] as int;
}

Future<int> v_journalIdByCodeTx(DiqqahDatabase db, String code) async {
final rows = await db.customSelect(
  'SELECT id FROM journals WHERE code = ?',
  variables: [Variable.withString(code)],
).get();
if (rows.isEmpty) {
  throw StateError('الدفتر بالكود $code غير موجود من البذر (05 §3.4)');
}
return rows.first.data['id'] as int;
}

Future<InvoiceDocument?> v_invoiceRowTx(DiqqahDatabase db, int id) async {
final rows = await db.customSelect(
  'SELECT id, kind, number, party_id, cash_box_id, warehouse_id, '
  'invoice_date, due_date, currency_id, fx_rate, discount_rate, '
  'discount_fixed_doc_minor, subtotal_doc_minor, discount_doc_minor, '
  'COALESCE(tax_doc_minor, 0) AS tax_doc_minor, '
  'COALESCE(tax_base_minor, 0) AS tax_base_minor, '
  'total_doc_minor, total_base_minor, state, move_id, '
  'original_invoice_id, narration '
  'FROM invoices WHERE id = ? AND is_deleted = 0',
  variables: [Variable.withInt(id)],
).get();
if (rows.isEmpty) return null;
final d = rows.first.data;
return InvoiceDocument(
  id: d['id'] as int,
  kind: d['kind'] as String,
  number: d['number'] as String,
  partyId: d['party_id'] as int?,
  cashBoxId: d['cash_box_id'] as int?,
  warehouseId: d['warehouse_id'] as int?,
  invoiceDate: d['invoice_date'] as String,
  dueDate: d['due_date'] as String?,
  currencyId: d['currency_id'] as int,
  fxRate: d['fx_rate'] as int,
  discountRate: d['discount_rate'] as int,
  // D-298 (س275): المبلغ كما خُزن — NULL للنسبة القائمة.
  discountFixedDocMinor: d['discount_fixed_doc_minor'] as int?,
  subtotalDocMinor: d['subtotal_doc_minor'] as int,
  discountDocMinor: d['discount_doc_minor'] as int,
  // الموجة 6 الدفعة 3/ب (D-314): ضريبة المستند بجملته — COALESCE
  // لأن الترحيلة تضيف العمودين على القائم فالصفر الصادق قبل أول ضريبة.
  taxDocMinor: d['tax_doc_minor'] as int,
  taxBaseMinor: d['tax_base_minor'] as int,
  totalDocMinor: d['total_doc_minor'] as int,
  totalBaseMinor: d['total_base_minor'] as int,
  state: d['state'] as String,
  moveId: d['move_id'] as int?,
  originalInvoiceId: d['original_invoice_id'] as int?,
  narration: d['narration'] as String?,
);
}

Future<int> v_postMoveWithinTx(DiqqahDatabase db, 
  int moveId, {
  required String sequenceKind,
  bool bypassClosedPeriod = false,
}) async {
    final moveRow = await (db.select(db.moves)
          ..where((t) => t.id.equals(moveId)))
        .getSingleOrNull();
    if (moveRow == null) {
      throw StateError('لا قيد بالمعرف $moveId');
    }
    if (moveRow.state == 'posted') {
      throw StateError(
          'القيد مرحّل أصلاً — الآلة مسودة ← مرحّل بلا رجوع (07 §1.2)');
    }
    final lineRows = await (db.select(db.moveLines)
          ..where((t) => t.moveId.equals(moveId)))
        .get();
    final draft = MoveDraft(
      journalId: moveRow.journalId,
      dateText: moveRow.dateText,
      narration: moveRow.narration,
      refDocType: moveRow.refDocType,
      refDocId: moveRow.refDocId,
      lines: [
        for (final l in lineRows)
          MoveLineDraft(
            accountId: l.accountId,
            partyId: l.partyId,
            debitMinor: l.debitMinor,
            creditMinor: l.creditMinor,
          )
      ],
    );
    final index =
        LedgerAccountIndex.build(await db.allLedgerAccounts());
    // كل الفترات لا المفتوحة حصراً — كي يميز المدقق فترةً مقفلة
    // (MoveClosedPeriod) عن تاريخ بلا فترة (MoveNoPeriod): رسالة
    // المالك الصادقة تختلف بين الحالتين (07 §1.5).
    final periodInfos = await db.ledgerPeriods();
    var errors = validateMoveForPosting(
      draft,
      index: index,
      periods: periodInfos,
    );
    if (bypassClosedPeriod) {
      // الاستثناء الموثق (الدفعة 32/س-21): رفض الفترة المقفلة فقط
      // يسقط — وكل الأخطاء الأخرى باقية حرفاً.
      errors = errors.where((e) => e is! MoveClosedPeriod).toList();
    }
    if (errors.isNotEmpty) {
      throw LedgerValidationException(errors);
    }
    final period = findPeriodForDate(periodInfos, moveRow.dateText)!;

    // الترقيم المركزي داخل المعاملة ذاتها (07 §1.9) — الأرقام المُصدَرة
    // لا تُعاد أبداً: العدّاد يزحف عند الترحيل الناجح حصراً.
    final now = DateTime.now().millisecondsSinceEpoch;
    final year = yearOfIsoDate(moveRow.dateText);
    final nextNumber = await v_advanceSequenceWithinTx(db, sequenceKind, year);
    // الصيغة الجديدة D-169 (سنة رقمين + عدّاد مبطن بلا فاصل) — للأرقام
    // الجديدة حصراً؛ الصادرة قبلها «2026/000001» بيانات لا تُمس.
    final numberText = formatDocumentNumber(year, nextNumber,
        counterWidth: await v_counterWidth(db, ));

    // الحاجز الثاني (07 §2.2): المُشغِّلات تفحص التوازن والأسطر عند
    // كتابة الحالة — ورفضها ABORT يتراجع المعاملة كاملة بما فيه العدّاد.
    await (db.update(db.moves)..where((t) => t.id.equals(moveId))).write(
      MovesCompanion(
        state: const Value('posted'),
        number: Value(numberText),
        periodId: Value(period.id),
        updatedAt: Value(now),
      ),
    );
    await v_recordMoveEvent(db, moveId: moveId, action: 'posted');
    return moveId;
}

Future<int> v_insertMoveDraftWithinTx(DiqqahDatabase db, MoveDraft draft) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  final moveId = await db.into(db.moves).insert(
    MovesCompanion.insert(
      journalId: draft.journalId,
      dateText: draft.dateText,
      state: 'draft',
      number: '',
      narration: Value(draft.narration),
      refDocType: Value(draft.refDocType),
      refDocId: Value(draft.refDocId),
      uuid: const Uuid().v4(),
      createdAt: Value(now),
      updatedAt: Value(now),
    ),
  );
  for (final line in draft.lines) {
    await db.into(db.moveLines).insert(
      MoveLinesCompanion.insert(
        moveId: moveId,
        accountId: line.accountId,
        debitMinor: Value(line.debitMinor),
        creditMinor: Value(line.creditMinor),
        partyId: Value(line.partyId),
        currencyId: Value(line.currencyId ?? 1),
        amountMinor: Value(line.amountMinor),
        fxRate: Value(line.fxRate),
        refStockMoveId: Value(line.refStockMoveId),
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }
  await v_recordMoveEvent(db, moveId: moveId, action: 'created');
  return moveId;
}

Future<int> v_advanceSequenceWithinTx(DiqqahDatabase db, String kind, int year) async {
  final now = DateTime.now().millisecondsSinceEpoch;
  final seqRow = await (db.select(db.sequences)
        ..where((t) => t.kind.equals(kind) & t.year.equals(year)))
      .getSingleOrNull();
  final nextNumber =
      seqRow == null ? 1 : nextSequenceNumber(seqRow.lastNumber);
  if (seqRow == null) {
    await db.into(db.sequences).insert(
      SequencesCompanion.insert(
        kind: kind,
        year: year,
        lastNumber: nextNumber,
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  } else {
    await (db.update(db.sequences)
          ..where((t) => t.kind.equals(kind) & t.year.equals(year)))
        .write(SequencesCompanion(
      lastNumber: Value(nextNumber),
      updatedAt: Value(now),
    ));
  }
  return nextNumber;
}

Future<void> v_recordMoveEvent(DiqqahDatabase db, {
  required int moveId,
  required String action,
  String? payload,
}) async {
  await db.into(db.events).insert(
    EventsCompanion.insert(
      eventAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: await db.deviceId(),
      entityType: 'move',
      entityId: Value(moveId),
      action: action,
      payload: await db.sealLogText(payload ?? await v_moveSnapshot(db, moveId)),
      uuid: const Uuid().v4(),
    ),
  );
}

  /// لقطة القيد الكاملة JSON للسجل (07 §2.3/D-067) — تُكتب لحظة الحدث
  /// فتحفظ الحالة كما كانت لا كما صارت.
Future<String> v_moveSnapshot(DiqqahDatabase db, int moveId) async {
  final moveRow =
      await (db.select(db.moves)..where((t) => t.id.equals(moveId))).getSingle();
  final lineRows =
      await (db.select(db.moveLines)..where((t) => t.moveId.equals(moveId))).get();
  return jsonEncode(<String, Object?>{
    'id': moveRow.id,
    'uuid': moveRow.uuid,
    'journal_id': moveRow.journalId,
    'date': moveRow.dateText,
    'state': moveRow.state,
    'number': moveRow.number,
    'narration': moveRow.narration,
    'ref_doc_type': moveRow.refDocType,
    'ref_doc_id': moveRow.refDocId,
    'lines': [
      for (final l in lineRows)
        <String, Object?>{
          'account_id': l.accountId,
          'debit_minor': l.debitMinor,
          'credit_minor': l.creditMinor,
          'party_id': l.partyId,
          'currency_id': l.currencyId,
          'amount_minor': l.amountMinor,
          'fx_rate': l.fxRate,
          'uuid': l.uuid,
        }
    ],
  });
}


// ═══ س405 (ب-4 — قوالب السندات): سند نصف جاهز محفوظ باسمه يتكرر عبر
// الزمن (س392) — إنشاء وتحديث وحذف ناعم وقراءة بفلتر الباب. المحرك
// يتحقق بمدقق المجال المهيكلة قبل أي كتابة (البنية هنا والوجود قراءة
// الشل عند الاستخدام) — والقوالب بيانات جهاز توثق أحداثها للمزامنة
// بعرف المستندات (قالب أُنشئ بجهاز يظهر بجهاز المالك الآخر). ═══

/// إنشاء قالب — التحقق البنيوي أولاً فالرفض الصريح بأخطائه كلها،
/// ثم كتابة الصف بحداثة اللحظة وحدث توثيقي واحد.
Future<int> vCreateVoucherTemplate(
    DiqqahDatabase db, VoucherTemplateDraft draft) async {
  final errors = validateVoucherTemplateStructure(draft);
  if (errors.isNotEmpty) {
    throw VoucherTemplateException(errors);
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  final narration = draft.narration?.trim();
  await db.customStatement(
    'INSERT INTO voucher_templates (door, name, cash_box_id, party_id, '
    'direct_account_id, dest_box_id, narration, amount_doc_minor, uuid, '
    'created_at, updated_at, is_deleted) '
    'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0)',
    [
      draft.door.storageValue,
      draft.name.trim(),
      draft.cashBoxId,
      draft.partyId,
      draft.directAccountId,
      draft.destBoxId,
      narration == null || narration.isEmpty ? null : narration,
      draft.amountDocMinor,
      const Uuid().v4(),
      now,
      now,
    ],
  );
  final id = (await db
          .customSelect('SELECT last_insert_rowid() AS id')
          .getSingle())
      .data['id'] as int;
  await v_recordDocEventTx(db,
      entityType: 'voucher_template',
      table: 'voucher_templates',
      entityId: id,
      action: 'created');
  return id;
}

/// تحديث قالب — التحقق البنيوي ثم فحص الوجود فالكتابة بحداثة اللحظة،
/// والصف الغائب (حُذف بجهاز آخر والشاشة القديمة لا تعلم) رفض صريح
/// لا صمت — بعرف customStatement الموحد بالمحرك (قيم خام والعدّ
/// بالفحص لا بعدّ الصفوف).
Future<void> vUpdateVoucherTemplate(
    DiqqahDatabase db, int id, VoucherTemplateDraft draft) async {
  final errors = validateVoucherTemplateStructure(draft);
  if (errors.isNotEmpty) {
    throw VoucherTemplateException(errors);
  }
  final existing = await db.customSelect(
    'SELECT id FROM voucher_templates WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(id)],
  ).get();
  if (existing.isEmpty) {
    throw VoucherTemplateNotFoundException(id);
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  final narration = draft.narration?.trim();
  await db.customStatement(
    'UPDATE voucher_templates SET door = ?, name = ?, cash_box_id = ?, '
    'party_id = ?, direct_account_id = ?, dest_box_id = ?, narration = ?, '
    'amount_doc_minor = ?, updated_at = ? WHERE id = ? AND is_deleted = 0',
    [
      draft.door.storageValue,
      draft.name.trim(),
      draft.cashBoxId,
      draft.partyId,
      draft.directAccountId,
      draft.destBoxId,
      narration == null || narration.isEmpty ? null : narration,
      draft.amountDocMinor,
      now,
      id,
    ],
  );
  await v_recordDocEventTx(db,
      entityType: 'voucher_template',
      table: 'voucher_templates',
      entityId: id,
      action: 'updated');
}

/// حذف قالب — ناعم بعرف المستودع (لا حذف فيزيائياً والقائم يبقى)،
/// والغائب رفض صريح لا صمت (فحص الوجود ثم العبارة بعرف المحرك).
Future<void> vDeleteVoucherTemplate(DiqqahDatabase db, int id) async {
  final existing = await db.customSelect(
    'SELECT id FROM voucher_templates WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(id)],
  ).get();
  if (existing.isEmpty) {
    throw VoucherTemplateNotFoundException(id);
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  await db.customStatement(
    'UPDATE voucher_templates SET is_deleted = 1, updated_at = ? '
    'WHERE id = ? AND is_deleted = 0',
    [now, id],
  );
  await v_recordDocEventTx(db,
      entityType: 'voucher_template',
      table: 'voucher_templates',
      entityId: id,
      action: 'deleted');
}

/// قراءة القوالب الحية بفلتر الباب — بابه الأربعة أو الكل، بترتيب
/// الاسم فورقة الاستخدام مرتبة تبقى كذلك (نمط القراءة الخالصة).
Future<List<VoucherTemplateRow>> vListVoucherTemplates(DiqqahDatabase db,
    {VoucherTemplateDoor? door}) async {
  final rows = door == null
      ? await db
          .customSelect('SELECT * FROM voucher_templates '
              'WHERE is_deleted = 0 ORDER BY name')
          .get()
      : await db
          .customSelect(
              'SELECT * FROM voucher_templates WHERE is_deleted = 0 '
              'AND door = ? ORDER BY name',
              variables: [Variable.withString(door.storageValue)])
          .get();
  return [
    for (final r in rows)
      VoucherTemplateRow(
        id: r.data['id'] as int,
        door: VoucherTemplateDoor.fromStorage(r.data['door'] as String),
        name: r.data['name'] as String,
        cashBoxId: r.data['cash_box_id'] as int?,
        partyId: r.data['party_id'] as int?,
        directAccountId: r.data['direct_account_id'] as int?,
        destBoxId: r.data['dest_box_id'] as int?,
        narration: r.data['narration'] as String?,
        amountDocMinor: r.data['amount_doc_minor'] as int?,
      )
  ];
}
