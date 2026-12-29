/// قلب الدفتر (س448 — 8-ج/ج4 بأمر المالك ببدء 8-ج): إنشاء قيد
/// المسودة وترحيله ومقلوبه وحذفه، وقراءات الدليل والدفتر الرحّل
/// ورصيد الحساب وتوازن الميزان، وفحص سلامة الدفتر — أجسادها انتقلت
/// من جسد database.dart إلى هنا بنمط ج3/ج4/ج5 القائم (عرف §6-4):
/// دوال علوية بمعامل أول `db` من نوع DiqqahDatabase بسابقة lc_ —
/// وجسد الصنف يبقي جسور تفويض بالأسماء والتواقيع الحرفية فالسطح
/// والتطبيق لا يتغيران. المخطط مجمّد خلال التقسيم.
library;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart' show Variable, Value, OrderingTerm;
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'engines/vouchers.dart'
    show v_cashBoxBalanceTx, v_insertMoveDraftWithinTx, v_postMoveWithinTx,
    v_recordMoveEvent, v_moveSnapshot;

/// س-43: إنشاء قيد مسودة متوازن — المدقق حرس التخزين الثاني بعد مدقق
/// الواجهة: لا مسار يكتب قيداً غير مدقق (07 §1.1). القيد وأسطره وحدثه
/// («created» بلقطته) معاملة واحدة (07 §2.4).
Future<int> lc_createMoveDraft(DiqqahDatabase db, {
  required int journalId,
  required String dateText,
  String? narration,
  String? refDocType,
  int? refDocId,
  required List<MoveLineDraft> lines,
}) async {
  // ن-28 (م7/س332): حرس محركي — القيد اليدوي بوحدة الدفتر حصراً
  // (مسار المستندات الداخلي بالشطر الخاص داخل معاملاتها لا يمر
  // من هنا فلا يتأثر).
  await db.requireSessionModule('ledger', 'القيد اليدوي');
  // س409 (ج-2 — تدرج الإجراء س1): فعل الإنشاء داخل وحدة الدفتر.
  await db.requireSessionAction('ledger', kLedgerCreateKey);
  final draft = MoveDraft(
    journalId: journalId,
    dateText: dateText,
    narration: narration,
    refDocType: refDocType,
    refDocId: refDocId,
    lines: lines,
  );
  final errors =
      validateMoveDraft(draft, index: LedgerAccountIndex.build(
          await lc_allLedgerAccounts(db, )));
  if (errors.isNotEmpty) {
    throw LedgerValidationException(errors);
  }
  return db.transaction(() => v_insertMoveDraftWithinTx(db, draft));
}

/// س-46/س-47: ترحيل المسودة — المحرك الحاكم (07 §1.1): المدقق الحاكم
/// (قواعد المسودة + الفترة المفتوحة — 07 §1.5)، والترقيم المركزي داخل
/// المعاملة ذاتها فلا رقم يُصدر بلا قيد مكتوب (07 §1.9/§2.4)، والحاجز
/// الثاني مُشغِّلات القاعدة تتحقق عند كتابة الحالة، وأي رفض يتراجع كل
/// شيء. والحدث «posted» بلقطة القيد المرحّل في المعاملة نفسها.
Future<int> lc_postMove(DiqqahDatabase db, int moveId) async {
  // س409 (ج-2 — تدرج الإجراء س1): فعل الترحيل داخل وحدة الدفتر —
  // والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
  await db.requireSessionAction('ledger', kLedgerPostKey);
  return db.transaction(() => v_postMoveWithinTx(db, moveId,
      sequenceKind: ledgerMoveSequenceKind));
}

/// س-48: مسودة العكس لقيد مرحّل (07 §1.3) — الأسطر نفسها بجانبين
/// متقابلين، والوصف الافتراضي «عكس قيد …» بالرقم المخزن كما هو (قديم
/// «2026/000001» أو جديد «26000001» — D-169) والمرجع محفوظ
/// (ref_doc_type='move'). تُنشأ مسودةً بكل حواجز الإنشاء ثم يرحّلها
/// المحرك نفسه (postMove) فلا مسار عكس بلا فحص. وأي محاولة عكس قيد
/// غير مرحّل رفض صريح — العكس للمرحّل وحده.
Future<int> lc_createReversalDraft(DiqqahDatabase db, 
  int postedMoveId, {
  required String reversalDateText,
  String? narration,
}) async {
  // س409 (ج-2 — تدرج الإجراء س1): مسودة العكس إنشاء قيد (باب الدفتر).
  await db.requireSessionAction('ledger', kLedgerCreateKey);
  final original = await (db.select(db.moves)
        ..where((t) => t.id.equals(postedMoveId)))
      .getSingleOrNull();
  if (original == null) {
    throw StateError('لا قيد بالمعرف $postedMoveId');
  }
  if (original.state != 'posted') {
    throw StateError('العكس يقتصر على قيد مرحّل (07 §1.3)');
  }
  final lineRows = await (db.select(db.moveLines)
        ..where((t) => t.moveId.equals(postedMoveId)))
      .get();
  final reversal = buildReversalMoveDraft(
    journalId: original.journalId,
    originalLines: [
      // ن-29 (س323): الصف الأصلي يُمرَّر كاملاً — الطرف والعملة
      // والمبلغ ولقطة السعر — فلا يسقطها العكس بعد اليوم.
      for (final l in lineRows)
        LedgerLine(
          moveId: l.moveId,
          accountId: l.accountId,
          debitMinor: l.debitMinor,
          creditMinor: l.creditMinor,
          partyId: l.partyId,
          currencyId: l.currencyId,
          amountMinor: l.amountMinor,
          fxRate: l.fxRate,
        )
    ],
    originalLabel: original.number,
    reversalDateText: reversalDateText,
    originalMoveId: postedMoveId,
    narration: narration,
  );
  final moveId = await lc_createMoveDraft(db, 
    journalId: reversal.journalId,
    dateText: reversal.dateText,
    narration: reversal.narration,
    refDocType: reversal.refDocType,
    refDocId: reversal.refDocId,
    lines: reversal.lines,
  );
  await v_recordMoveEvent(db, moveId: moveId, action: 'reversal_created');
  return moveId;
}

/// حذف مسودة (07 §1.3: «حذف المسودات مسموح») — باللقطة كاملة في سجل
/// الأحداث (السجل يوثق حتى إلغاء المسودات) والمرحّل مستحيل الحذف
/// حرساً هنا ومشغلاً في القاعدة (05 §7-4).
Future<void> lc_deleteMoveDraft(DiqqahDatabase db, int moveId) async {
  // س409 (ج-2 — تدرج الإجراء س1): فعل الحذف داخل وحدة الدفتر —
  // والقراءة فقط ترفضه (امتداد حرس س408 لمساره).
  await db.requireSessionAction('ledger', kLedgerDeleteKey);
  return db.transaction(() async {
    final moveRow = await (db.select(db.moves)
          ..where((t) => t.id.equals(moveId)))
        .getSingleOrNull();
    if (moveRow == null) return;
    if (moveRow.state == 'posted') {
      throw StateError(
          'حذف القيد المرحّل مستحيل — التصحيح بقيد عكس (07 §1.3)');
    }
    final snapshot = await v_moveSnapshot(db, moveId);
    await (db.delete(db.moveLines)..where((t) => t.moveId.equals(moveId))).go();
    await (db.delete(db.moves)..where((t) => t.id.equals(moveId))).go();
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: DateTime.now().millisecondsSinceEpoch,
        deviceId: await db.deviceId(),
        entityType: 'move',
        entityId: Value(moveId),
        action: 'draft_deleted',
        payload: await db.sealLogText(snapshot),
        uuid: const Uuid().v4(),
      ),
    );
  });
}

/// قراءة الحسابات بترتيب أكوادها (1، 11، 111، 1111 — فرز الدليل
/// المعجمي الصحيح) بصورتها النقية — التخزين يقرأ ولا يحسب.
Future<List<AccountInfo>> lc_allLedgerAccounts(DiqqahDatabase db) async {
  final rows = await (db.select(db.accounts)
        ..orderBy([(t) => OrderingTerm(expression: t.code)]))
      .get();
  return [
    for (final r in rows)
      AccountInfo(
        id: r.id,
        code: r.code,
        name: r.name,
        type: AccountType.values.byName(r.type),
        normalSide: NormalSide.values.byName(r.normalSide),
        parentId: r.parentId,
        isLeaf: r.isLeaf,
        isActive: r.isActive,
      )
  ];
}

/// أسطر القيود المرحّلة (واختيارياً حساب واحد) — المواد الخام للرصيد
/// والميزان، والحساب للمجال (computeAccountBalance/trialBalanceTotals).
Future<List<LedgerLine>> lc_postedLedgerLines(DiqqahDatabase db, {int? accountId}) async {
  final rows = await db.customSelect(
    "SELECT l.move_id AS move_id, l.account_id AS account_id, "
    "l.debit_minor AS debit_minor, l.credit_minor AS credit_minor "
    "FROM move_lines l JOIN moves m ON m.id = l.move_id "
    "WHERE m.state = 'posted'" +
        (accountId == null ? '' : ' AND l.account_id = ?'),
    variables: accountId == null
        ? const <Variable>[]
        : <Variable>[Variable.withInt(accountId)],
  ).get();
  return [
    for (final r in rows)
      LedgerLine(
        moveId: r.data['move_id'] as int,
        accountId: r.data['account_id'] as int,
        debitMinor: r.data['debit_minor'] as int,
        creditMinor: r.data['credit_minor'] as int,
      )
  ];
}

/// رصيد حساب ورقي بالاتجاه الطبيعي من المرحّل حصراً (س-50) — القراءة
/// هنا والحساب بدالة المجال النقية ذاتها المستعملة بالاختبارات.
Future<int> lc_accountBalanceOf(DiqqahDatabase db, int accountId) async {
  final accountRow = await (db.select(db.accounts)
        ..where((t) => t.id.equals(accountId)))
      .getSingle();
  final accountInfo = AccountInfo(
    id: accountRow.id,
    code: accountRow.code,
    name: accountRow.name,
    type: AccountType.values.byName(accountRow.type),
    normalSide: NormalSide.values.byName(accountRow.normalSide),
    parentId: accountRow.parentId,
    isLeaf: accountRow.isLeaf,
    isActive: accountRow.isActive,
  );
  return computeAccountBalance(
    await lc_postedLedgerLines(db, accountId: accountId),
    accountInfo,
  );
}

/// مجاميع ميزان المراجعة الافتراضي من المرحّل حصراً (س-50) — والحساب
/// بدالة المجال النقية ذاتها.
Future<(int, int)> lc_trialBalanceTotalsOf(DiqqahDatabase db) async {
  return trialBalanceTotals(await lc_postedLedgerLines(db, ));
}

/// فحص الثوابت الآلي الكامل (F-006، 07 §1.10، D-067) — دفعة إغلاق
/// النواة (س37). سبعة فحوص قراءةً خالصة لا تكتب شيئاً ولا ترمي
/// استثناءً: الخرق يُجمع في التقرير ولا يُعالج هنا (الخرق يعالجه
/// المالك بيد المحاسب، والفحص صاحب الإيقاف هو مدققات المحرك
/// ومُشغِّلات الحواجز أثناء الكتابة). يُستدعى من بطاقة الإعدادات
/// بيد المالك ومن الرئيسية افتتاحياً صامتاً (D-099 معروض).
Future<IntegrityReport> lc_integrityCheckReport(DiqqahDatabase db) async {
  final violations = <IntegrityViolation>[];

  // T1 — توازن القيود المرحّلة: مجموع المدين يساوي الدائن في كل
  // قيد مرحّل (المُشغِّل يحرس الانتقال والفحص يكشف أي طعن خارجي).
  final unbalanced = await db.customSelect(
    'SELECT m.number AS number, '
    'SUM(l.debit_minor) AS d, SUM(l.credit_minor) AS c '
    'FROM moves m JOIN move_lines l ON l.move_id = m.id '
    "WHERE m.state = 'posted' AND m.is_deleted = 0 "
    'GROUP BY m.id HAVING d <> c',
  ).get();
  for (final r in unbalanced) {
    violations.add(IntegrityViolation(
      checkCode: 'T1',
      detail: 'القيد ${r.data['number']} — مدين ${r.data['d']} '
          'لا يساوي دائن ${r.data['c']}',
    ));
  }

  // T2 — عدم سالبية المخزون: كمية أو قيمة سالبة في أرصدة المخزون.
  final negativeStock = await db.customSelect(
    'SELECT item_id, warehouse_id, qty_base, total_value_minor '
    'FROM stock_balances WHERE qty_base < 0 OR total_value_minor < 0',
  ).get();
  for (final r in negativeStock) {
    violations.add(IntegrityViolation(
      checkCode: 'T2',
      detail: 'صنف #${r.data['item_id']} بمستودع '
          '#${r.data['warehouse_id']} — كمية ${r.data['qty_base']} '
          'وقيمة ${r.data['total_value_minor']}',
    ));
  }

  // T3 — لا حركة صندوق يتيمة: كل حركة صندوق بمستند مرحّل (فاتورة أو
  // سند أو تحويل أو تسوية) — الحركة اليتيمة بلا مستند مرحّل خرق N-009.
  final orphanMoves = await db.customSelect(
    'SELECT COUNT(*) AS n FROM cash_movements cm '
    'WHERE cm.is_deleted = 0 AND NOT ('
    "  (cm.ref_doc_type = 'invoice' AND EXISTS ("
    '    SELECT 1 FROM invoices i WHERE i.id = cm.ref_doc_id '
    "    AND i.state IN ('posted', 'paid', 'partially_paid'))) OR "
    "  (cm.ref_doc_type = 'voucher' AND EXISTS ("
    '    SELECT 1 FROM vouchers v WHERE v.id = cm.ref_doc_id '
    "    AND v.state = 'posted')) OR "
    "  (cm.ref_doc_type = 'box_transfer' AND EXISTS ("
    '    SELECT 1 FROM box_transfers b WHERE b.id = cm.ref_doc_id '
    "    AND b.state = 'posted')) OR "
    "  (cm.ref_doc_type = 'cash_adjustment' AND EXISTS ("
    '    SELECT 1 FROM cash_adjustments a WHERE a.id = cm.ref_doc_id '
    "    AND a.state = 'posted')))",
  ).get();
  final orphanCount = orphanMoves.first.data['n'] as int;
  if (orphanCount > 0) {
    violations.add(IntegrityViolation(
      checkCode: 'T3',
      detail: '$orphanCount حركة صندوق بلا مستند مرحّل',
    ));
  }

  // T4 — كل فاتورة مرحّلة لها قيد مرتبط (ref_doc_type/ref_doc_id).
  final unlinkedInvoices = await db.customSelect(
    'SELECT i.number AS number FROM invoices i '
    "WHERE i.state IN ('posted', 'paid', 'partially_paid') "
    'AND NOT EXISTS ('
    '  SELECT 1 FROM moves m WHERE m.ref_doc_type = \'invoice\' '
    '  AND m.ref_doc_id = i.id AND m.state = \'posted\')',
  ).get();
  for (final r in unlinkedInvoices) {
    violations.add(IntegrityViolation(
      checkCode: 'T4',
      detail: 'الفاتورة ${r.data['number']} مرحّلة بلا قيد مرتبط',
    ));
  }

  // M1 — مطابقة D-067 الأولى: رصيد كل حساب صندوق (111x) في الدفتر =
  // رصيد الصندوق المحسوب (الافتتاحي + الداخل − الخارج).
  final boxes = await db.customSelect(
    'SELECT b.id AS box_id, b.name AS name, b.account_id AS account_id '
    'FROM cash_boxes b WHERE b.is_deleted = 0 ORDER BY b.id',
  ).get();
  for (final r in boxes) {
    final boxId = r.data['box_id'] as int;
    final ledger = await lc_accountBalanceOf(db, r.data['account_id'] as int);
    final box = await v_cashBoxBalanceTx(db, boxId);
    if (ledger != box) {
      violations.add(IntegrityViolation(
        checkCode: 'M1',
        detail: 'الصندوق «${r.data['name']}» — الدفتر $ledger '
            'لا يساوي الصندوق $box',
      ));
    }
  }

  // M2 — مطابقة D-067 الثانية: رصيد حساب المخزون 113 = قيمة المخزون
  // المحسوبة من stock_balances (total_value_minor).
  final stock113 = await db.customSelect(
    "SELECT id FROM accounts WHERE code = '113'",
  ).get();
  if (stock113.isNotEmpty) {
    final ledger = await lc_accountBalanceOf(db, stock113.first.data['id'] as int);
    final inventoryRow = await db.customSelect(
      'SELECT COALESCE(SUM(total_value_minor), 0) AS v FROM stock_balances',
    ).get();
    final inventory = inventoryRow.first.data['v'] as int;
    if (ledger != inventory) {
      violations.add(IntegrityViolation(
        checkCode: 'M2',
        detail: 'حساب 113 في الدفتر $ledger لا يساوي قيمة المخزون $inventory',
      ));
    }
  }

  // M3 — مطابقة D-067 الثالثة: رصيدا حسابَي السيطرة 112/211 في
  // الدفتر = مجموع أرصدة الأطراف عليهما — وبحث الحوامل اليتيمة:
  // سطر ذمة بلا طرف أو بطرف غائب ينكسر به التجميع فخرق قائم.
  final orphanPartyLines = await db.customSelect(
    'SELECT COUNT(*) AS n FROM move_lines ml '
    'JOIN moves m ON m.id = ml.move_id '
    'JOIN accounts a ON a.id = ml.account_id '
    "WHERE m.state = 'posted' AND a.code IN ('112', '211') "
    'AND (ml.party_id IS NULL OR NOT EXISTS ('
    '  SELECT 1 FROM parties p WHERE p.id = ml.party_id))',
  ).get();
  final orphanPartyCount = orphanPartyLines.first.data['n'] as int;
  if (orphanPartyCount > 0) {
    violations.add(IntegrityViolation(
      checkCode: 'M3',
      detail: '$orphanPartyCount سطر ذمة بلا طرف صحيح على 112/211',
    ));
  }
  final controlCodes = <String>['112', '211'];
  for (final code in controlCodes) {
    // المجموع الخام (مدين − دائن) على الجهتين — موحّد الصيغة حتى لا
    // يرفع حساب 211 (دائن الطبيعة) خرقاً كاذباً بالاتجاه الطبيعي.
    final ledgerRow = await db.customSelect(
      'SELECT COALESCE(SUM(l.debit_minor) - SUM(l.credit_minor), 0) AS s '
      'FROM move_lines l '
      'JOIN moves m ON m.id = l.move_id '
      'JOIN accounts a ON a.id = l.account_id '
      "WHERE m.state = 'posted' AND a.code = ?",
      variables: [Variable.withString(code)],
    ).get();
    final ledger = ledgerRow.first.data['s'] as int;
    final partySum = await db.customSelect(
      'SELECT COALESCE(SUM(net), 0) AS s FROM ('
      'SELECT SUM(ml.debit_minor) - SUM(ml.credit_minor) AS net '
      'FROM move_lines ml '
      'JOIN moves m ON m.id = ml.move_id '
      'JOIN accounts a ON a.id = ml.account_id '
      "WHERE m.state = 'posted' AND a.code = ? "
      'AND ml.party_id IS NOT NULL '
      'GROUP BY ml.party_id)',
      variables: [Variable.withString(code)],
    ).get();
    final parties = partySum.first.data['s'] as int;
    if (ledger != parties) {
      violations.add(IntegrityViolation(
        checkCode: 'M3',
        detail: 'حساب $code في الدفتر $ledger لا يساوي مجموع الأطراف '
            '$parties',
      ));
    }
  }

  return IntegrityReport(violations);
}
