// مكتبة أجساد التقارير — الوحدة الحقيقية الخامسة بدفعة ج5
// من الطبقة ب (وثيقة 17 §2-2/§3-ب — تنفيذ 2026-12-09). كانت خلطة
// خاصة _ReportsEngine جزءاً من مكتبة database.dart منذ ب5 — واليوم
// مكتبة حقيقية مستقلة تستورد المجال ودرِفت وdatabase.dart (استيراد
// دائري قانوني — التجربة الحدّية الرابعة س285) ومكتبتي المحركين
// (ج3/ج4) ومكتبة صفوف العرض.
//
// القرار الهندسي الفرعي (عرف §6-4 — معروض بدفعة ج5): 21 جسد
// القارئات صارت دوال علوية بمعامل أول db من نوع DiqqahDatabase
// بسابقة r_ — فالوصول للقاعدة بمعامل واحد حيث لسلوك يُنقل.
// متطلبات الخلطة الخمسة انحلت بلا جسور متطلبات: نداءان على db
// مباشرة (allLedgerAccounts وpostedLedgerLines — جسرا جسد الصنف
// القائمان بأسمائها)، وv_cashBoxBalanceTx نداء مباشر بمكتبة ج3،
// وt_origQtyByItemTx وt_returnedQtyByItemTx نداءان مباشران بمكتبة
// ج4 (عرف ج3/ج4: الخصوصية عبر المكتبات محظورة فالنداء المباشر
// بالاسم العام) — فلا جسم ينتقل للمتطلبات ولا نداء يغيّر المعنى.
// جسد الصنف يبقي جسور تفويض بالأسماء والتواقيع الحرفية (وثيقة 17
// §3-ب) فالواجهة العامة لا تتغير حرفاً (بوابة السطح بخط أساس v47).

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart';

import '../database.dart';
import '../engines/vouchers.dart';
import '../engines/trade.dart';
import 'rows.dart';
import 'statement_rows.dart';

/// بانِي صف طرف بالأعمار — يجمع فواتير الطرف الواحد قبل تصفيته
/// (أداة داخلية للقارئة لا واجهة عامة).
class _AgingPartyBuilder {
  final int partyId;
  final String partyName;
  final bool theyOweUs;
  final List<int> _buckets;
  final List<AgingInvoiceRow> _invoices = [];

  _AgingPartyBuilder({
    required this.partyId,
    required this.partyName,
    required this.theyOweUs,
  }) : _buckets = <int>[];

  /// طول الفوهج لا يُعرف لحظة البناء فتُمدد القائمة عند كل إضافة.
  void add(int bucketIndex, int amountMinor, AgingInvoiceRow invoice) {
    while (_buckets.length <= bucketIndex) {
      _buckets.add(0);
    }
    _buckets[bucketIndex] += amountMinor;
    _invoices.add(invoice);
  }

  /// التصفية بطول الفوهج الكلي (n+2) — فقصر قائمة طرف ما (بلا مبالغ
  /// في الفوهج الأخيرة) لا يكسر مجاميع التقرير.
  AgingPartyRow build(int bucketCount) {
    final padded = [..._buckets];
    while (padded.length < bucketCount) {
      padded.add(0);
    }
    return AgingPartyRow(
      partyId: partyId,
      partyName: partyName,
      theyOweUs: theyOweUs,
      bucketMinor: List<int>.unmodifiable(padded),
      invoices: List<AgingInvoiceRow>.unmodifiable(_invoices),
    );
  }
}

/// ميزان المراجعة من المرحّل حصراً (س-71) — البناء بدالة المجال النقية
/// ذاتها المستعملة بالاختبارات (نمط س-50: التخزين يقرأ ولا يحسب).
Future<TrialBalanceReport> r_trialBalanceReport(DiqqahDatabase db) async {
  final lines = [
    for (final line in await db.postedLedgerLines())
      TrialBalanceRawLine(
        accountId: line.accountId,
        debitMinor: line.debitMinor,
        creditMinor: line.creditMinor,
      ),
  ];
  return buildTrialBalance(lines, await db.allLedgerAccounts());
}

/// قائمة الدخل بمدى تاريخ (الدفعة 33 — عاشرة م2: F-096 من أنواع
/// الحسابات و07 §1.6) — من المرحّل حصراً بمدقق المدى حرساً أولاً
/// (نمط تقارير المدى D-077)، والصياغة بالمجال النقي لا هنا.
Future<IncomeStatement> r_incomeStatementReport(DiqqahDatabase db, {
  required String fromText,
  required String toText,
}) async {
  final errors = validateReportRange(fromText, toText);
  if (errors.isNotEmpty) {
    throw ReportValidationException(errors);
  }
  final rows = await db.customSelect(
    'SELECT l.account_id AS account_id, '
    'SUM(l.debit_minor) AS debit_minor, '
    'SUM(l.credit_minor) AS credit_minor '
    'FROM move_lines l JOIN moves m ON m.id = l.move_id '
    "WHERE m.state = 'posted' "
    'AND m.date_text >= ?1 AND m.date_text <= ?2 '
    'GROUP BY l.account_id',
    variables: [
      Variable.withString(fromText),
      Variable.withString(toText),
    ],
  ).get();
  return buildIncomeStatement([
    for (final r in rows)
      LedgerLine(
        moveId: 0,
        accountId: r.data['account_id'] as int,
        debitMinor: r.data['debit_minor'] as int,
        creditMinor: r.data['credit_minor'] as int,
      ),
  ], await db.allLedgerAccounts());
}

/// الميزانية العمومية إلى تاريخ (الدفعة 33 — عاشرة م2: F-096) — من
/// المرحّل حصراً بتاريخٍ مدقق حرساً أولاً، والصياغة بالمجال النقي،
/// والنتيجة الجارية من حسابات النتيجة ذاتها حتى ذاك التاريخ.
///
/// التأسيس بعد الإقفال: إن وُجد قيدٌ افتتاحي (مرجع fiscal_year) بتاريخ
/// ≤ التاريخ فالأرصدة تُبنى منه ثم بحركات ما بعده حصراً — فلا ازدواج
/// بين سنةٍ افتتاحيتها قدمت أرصدتَها وسلفها (الافتتاحية تعيد إثبات
/// ما قبلها فالتراكم الخام يضاعف)، وقبل أي إقفال فالتراكم الخام هو
/// الأصح أصلاً.
Future<BalanceSheet> r_balanceSheetReport(DiqqahDatabase db, {required String asOfText}) async {
  if (!isValidIsoDate(asOfText)) {
    throw ReportValidationException([ReportRangeInvalidDate(asOfText)]);
  }
  final openingRows = await db.customSelect(
    "SELECT id, date_text FROM moves WHERE ref_doc_type = "
    "'fiscal_year_opening' "
    "AND state = 'posted' AND date_text <= ?1 "
    'ORDER BY date_text DESC, id DESC LIMIT 1',
    variables: [Variable.withString(asOfText)],
  ).get();
  final balances = <int, (int, int)>{};
  void addRow(dynamic row) {
    final id = row.data['account_id'] as int;
    final (d, c) = balances[id] ?? (0, 0);
    balances[id] = (
      d + (row.data['debit_minor'] as int),
      c + (row.data['credit_minor'] as int),
    );
  }

  if (openingRows.isEmpty) {
    final rows = await db.customSelect(
      'SELECT l.account_id AS account_id, '
      'SUM(l.debit_minor) AS debit_minor, '
      'SUM(l.credit_minor) AS credit_minor '
      'FROM move_lines l JOIN moves m ON m.id = l.move_id '
      "WHERE m.state = 'posted' AND m.date_text <= ?1 "
      'GROUP BY l.account_id',
      variables: [Variable.withString(asOfText)],
    ).get();
    for (final row in rows) {
      addRow(row);
    }
  } else {
    final opening = openingRows.single;
    final openingId = opening.data['id'] as int;
    final openingDate = opening.data['date_text'] as String;
    final baseRows = await db.customSelect(
      'SELECT account_id, SUM(debit_minor) AS debit_minor, '
      'SUM(credit_minor) AS credit_minor '
      'FROM move_lines WHERE move_id = ?1 GROUP BY account_id',
      variables: [Variable.withInt(openingId)],
    ).get();
    for (final row in baseRows) {
      addRow(row);
    }
    final deltaRows = await db.customSelect(
      'SELECT l.account_id AS account_id, '
      'SUM(l.debit_minor) AS debit_minor, '
      'SUM(l.credit_minor) AS credit_minor '
      'FROM move_lines l JOIN moves m ON m.id = l.move_id '
      // ن-06 (س322): دلتا ما بعد الافتتاحية تشمل يوم الافتتاح نفسه
      // — فأي قيد مرحّل آخر بتاريخ 1/1 (فاتورة أول يوم من السنة، وهو
      // تاريخ شائع) ليس في الافتتاحية ولا في الدلتا فيختفي من
      // الميزانية مع بقاؤه في الدخل وميزان المراجعة (تناقض تقارير
      // صامت). الاستثناء بالمعرّف لا بالتاريخ: الافتتاحية وحدها
      // قاعدةُ الأسطر فلا تُجمع مرتين (الأصل: `>` يُسقط اليوم كله).
      "WHERE m.state = 'posted' AND m.date_text >= ?1 "
      'AND m.id <> ?3 '
      'AND m.date_text <= ?2 GROUP BY l.account_id',
      variables: [
        Variable.withString(openingDate),
        Variable.withString(asOfText),
        Variable.withInt(openingId),
      ],
    ).get();
    for (final row in deltaRows) {
      addRow(row);
    }
  }
  return buildBalanceSheet([
    for (final entry in balances.entries)
      LedgerLine(
        moveId: 0,
        accountId: entry.key,
        debitMinor: entry.value.$1,
        creditMinor: entry.value.$2,
      ),
  ], await db.allLedgerAccounts());
}

// ═══ دفعة (13) الروابط التفرعية (س-143..س-147/D-135..D-137) ═══
// قراءات خالصة من جداول القيود القائمة بلا جداول جديدة (D-089 روحاً) —
// وكشف الحساب أول قراءة جديدة من نوعها منذ دفعة التقارير، وضابطه
// التوازن: مجموع الكشف ورصيده النهائي يطابقان صف الحساب في ميزان
// المراجعة حصراً (روح F-068).

/// س-146/D-137: قارئة كشف الحساب من سطور القيود المرحّلة — بترتيب
/// الزمن (تاريخ القيد ثم معرفه)، والرصيد التراكمي باتجاه الحساب
/// الطبيعي بدالة صيغة الميزان ذاتها كي يطابق صف الميزان حرفاً،
/// والحساب الغائب برسالته.
Future<AccountStatementReport> r_accountStatementReport(DiqqahDatabase db, int accountId) async {
  final accountRows = await (db.select(db.accounts)
        ..where((t) => t.id.equals(accountId)))
      .get();
  if (accountRows.isEmpty) {
    throw StateError('لا حساب بالمعرف $accountId');
  }
  final r0 = accountRows.single;
  final account = AccountInfo(
    id: r0.id,
    code: r0.code,
    name: r0.name,
    type: AccountType.values.byName(r0.type),
    normalSide: NormalSide.values.byName(r0.normalSide),
    parentId: r0.parentId,
    isLeaf: r0.isLeaf,
    isActive: r0.isActive,
  );
  final rows = await db.customSelect(
    'SELECT m.id AS move_id, m.date_text AS move_date, '
    'm.number AS move_number, m.narration AS narration, '
    'l.debit_minor AS debit_minor, l.credit_minor AS credit_minor '
    'FROM move_lines l JOIN moves m ON m.id = l.move_id '
    "WHERE m.state = 'posted' AND l.account_id = ?1 "
    'ORDER BY m.date_text ASC, m.id ASC',
    variables: [Variable.withInt(accountId)],
  ).get();
  final entries = <AccountStatementEntry>[];
  var debitTotal = 0;
  var creditTotal = 0;
  for (final r in rows) {
    final debit = r.data['debit_minor'] as int;
    final credit = r.data['credit_minor'] as int;
    debitTotal += debit;
    creditTotal += credit;
    final balance = account.normalSide == NormalSide.debit
        ? debitTotal - creditTotal
        : creditTotal - debitTotal;
    entries.add(AccountStatementEntry(
      moveId: r.data['move_id'] as int,
      moveDate: r.data['move_date'] as String,
      moveNumber: r.data['move_number'] as String,
      narration: r.data['narration'] as String?,
      debitMinor: debit,
      creditMinor: credit,
      runningBalanceMinor: balance,
    ));
  }
  final closing = account.normalSide == NormalSide.debit
      ? debitTotal - creditTotal
      : creditTotal - debitTotal;
  return AccountStatementReport(
    account: account,
    entries: entries,
    totalDebitMinor: debitTotal,
    totalCreditMinor: creditTotal,
    closingBalanceMinor: closing,
  );
}

/// س-147: قارئة كشف حساب الطرف من أرجل طرفه على كل الحسابات (الذمم
/// 112/211 وغيرهما إن ظهر طرف على حساب) — بترتيب الزمن، والحساب
/// الغائب برسالته.
Future<PartyStatementReport> r_partyStatementReport(DiqqahDatabase db, int partyId) async {
  final partyRows = await (db.select(db.parties)
        ..where((t) => t.id.equals(partyId)))
      .get();
  if (partyRows.isEmpty) {
    throw StateError('لا طرف بالمعرف $partyId');
  }
  final partyName = partyRows.single.name;
  final rows = await db.customSelect(
    'SELECT m.id AS move_id, m.date_text AS move_date, '
    'm.number AS move_number, m.narration AS narration, '
    'a.code AS account_code, '
    'l.debit_minor AS debit_minor, l.credit_minor AS credit_minor '
    'FROM move_lines l '
    'JOIN moves m ON m.id = l.move_id '
    'JOIN accounts a ON a.id = l.account_id '
    "WHERE m.state = 'posted' AND l.party_id = ?1 "
    'ORDER BY m.date_text ASC, m.id ASC',
    variables: [Variable.withInt(partyId)],
  ).get();
  final entries = <PartyStatementEntry>[];
  var debitTotal = 0;
  var creditTotal = 0;
  for (final r in rows) {
    final debit = r.data['debit_minor'] as int;
    final credit = r.data['credit_minor'] as int;
    debitTotal += debit;
    creditTotal += credit;
    entries.add(PartyStatementEntry(
      moveId: r.data['move_id'] as int,
      moveDate: r.data['move_date'] as String,
      moveNumber: r.data['move_number'] as String,
      narration: r.data['narration'] as String?,
      accountCode: r.data['account_code'] as String,
      debitMinor: debit,
      creditMinor: credit,
      runningNetDebitMinor: debitTotal - creditTotal,
    ));
  }
  return PartyStatementReport(
    partyId: partyId,
    partyName: partyName,
    entries: entries,
    totalDebitMinor: debitTotal,
    totalCreditMinor: creditTotal,
    closingNetDebitMinor: debitTotal - creditTotal,
  );
}

/// س-145/D-136: قارئة حركة الصنف الواحد — من stock_moves مع فاتورتها
/// (مرجعها) ومستودعها، بترتيب الورود، والصنف الغائب برسالته.
Future<List<ItemStockMoveRow>> r_itemStockMovesReport(DiqqahDatabase db, int itemId) async {
  final itemRows = await (db.select(db.items)
        ..where((t) => t.id.equals(itemId)))
      .get();
  if (itemRows.isEmpty) {
    throw StateError('لا صنف بالمعرف $itemId');
  }
  final rows = await db.customSelect(
    'SELECT sm.id AS move_id, sm.qty_base AS qty_base, '
    'sm.from_warehouse_id AS from_warehouse_id, '
    'sm.to_warehouse_id AS to_warehouse_id, '
    'sm.value_base_minor AS value_base_minor, '
    'sm.ref_doc_type AS ref_doc_type, sm.ref_doc_id AS ref_doc_id, '
    'sm.created_at AS created_at, '
    'wf.name AS from_warehouse, wt.name AS to_warehouse, '
    'inv.number AS invoice_number, inv.kind AS invoice_kind, '
    'inv.invoice_date AS invoice_date, '
    // س366: طرف الفاتورة واسمه — لعمود الطرف بتقرير الحركة.
    'inv.party_id AS party_id, p.name AS party_name '
    'FROM stock_moves sm '
    'LEFT JOIN warehouses wf ON wf.id = sm.from_warehouse_id '
    'LEFT JOIN warehouses wt ON wt.id = sm.to_warehouse_id '
    "LEFT JOIN invoices inv ON sm.ref_doc_type = 'invoice' "
    'AND inv.id = sm.ref_doc_id '
    'LEFT JOIN parties p ON p.id = inv.party_id '
    'WHERE sm.item_id = ?1 '
    'ORDER BY sm.id ASC',
    variables: [Variable.withInt(itemId)],
  ).get();
  return [
    for (final r in rows)
      ItemStockMoveRow(
        moveId: r.data['move_id'] as int,
        isIn: (r.data['qty_base'] as int) > 0,
        qtyBase: (r.data['qty_base'] as int).abs(),
        warehouseName:
            (r.data['to_warehouse'] ?? r.data['from_warehouse']) as String?,
        valueBaseMinor: r.data['value_base_minor'] as int,
        dateText: (r.data['invoice_date'] as String?) ??
            DateTime.fromMillisecondsSinceEpoch(
              r.data['created_at'] as int,
            )
                .toIso8601String()
                .substring(0, 10),
        // س369 (نقطة اللغة 3): الصف مهيكل لا مركّب — نوع المستند
        // ورقمه حقلاه (docKind/docNumber) واللسان الثنائي يركّبه
        // الشل (statement_views) من مفاتيحه.
        docKind: r.data['invoice_kind'] as String?,
        docNumber: r.data['invoice_number'] as String?,
        partyId: r.data['party_id'] as int?,
        partyName: r.data['party_name'] as String?,
      ),
  ];
}

/// تقرير الصناديق (س-72) — الرصيد بمعادلة الصندوق ذاتها (الافتتاحي +
/// الداخل − الخارج، والتحويل دخلاً للمستلم وخروجاً للمرسل) ونشاط
/// الصندوق نشاط حسابه الورقي (تعطيل الحساب تعطيل للصندوق — 03 §6-3).


Future<List<CashBoxReportRow>> r_cashBoxesReport(DiqqahDatabase db) async {
  final rows = await db.customSelect(
    'SELECT b.id AS box_id, b.name AS name, b.kind AS kind, '
    'b.bank_name AS bank_name, b.account_number AS account_number, '
    'b.currency_id AS currency_id, '
    'c.code AS currency_code, '
    'a.code AS account_code, a.is_active AS account_active '
    'FROM cash_boxes b '
    'JOIN currencies c ON c.id = b.currency_id '
    'JOIN accounts a ON a.id = b.account_id '
    'WHERE b.is_deleted = 0 ORDER BY b.id',
  ).get();
  final report = <CashBoxReportRow>[];
  for (final r in rows) {
    report.add(CashBoxReportRow(
      boxId: r.data['box_id'] as int,
      name: r.data['name'] as String,
      // س236: النوع واسم البنك للصناديق الجارية البنكية.
      kind: (r.data['kind'] as String?) ?? 'cash',
      bankName: r.data['bank_name'] as String?,
      accountNumber: r.data['account_number'] as String?,
      currencyId: r.data['currency_id'] as int,
      currencyCode: r.data['currency_code'] as String,
      accountCode: r.data['account_code'] as String,
      balanceBaseMinor: await v_cashBoxBalanceTx(db, r.data['box_id'] as int),
      isActive: (r.data['account_active'] as int) == 1,
    ));
  }
  return report;
}

/// تقرير الذمم (س-73) — صافي كل طرف على حسابَي السيطرة (112/211) من
/// المرحّل حصراً، والاتجاهان (هم يدينون/نحن مدينون) بالمجال (05 §5).
Future<List<ReceivablesPayablesRow>> r_receivablesPayablesReport(DiqqahDatabase db) async {
  final rows = await db.customSelect(
    'SELECT ml.party_id AS party_id, p.name AS party_name, '
    'SUM(ml.debit_minor) - SUM(ml.credit_minor) AS net_debit '
    'FROM move_lines ml '
    'JOIN moves m ON m.id = ml.move_id '
    'JOIN parties p ON p.id = ml.party_id '
    'JOIN accounts a ON a.id = ml.account_id '
    "WHERE m.state = 'posted' AND ml.party_id IS NOT NULL "
    "AND a.code IN ('112', '211') "
    'GROUP BY ml.party_id ORDER BY p.name',
  ).get();
  return buildReceivablesPayables([
    for (final r in rows)
      PartyControlRaw(
        partyId: r.data['party_id'] as int,
        partyName: r.data['party_name'] as String,
        netDebitMinor: r.data['net_debit'] as int,
      ),
  ]);
}

/// م04 منتقي المردود (س205 — الدفعة الثالثة من فحص الواجهات وفق M3
/// بأمر المالك «تابع في م06 التكيفي ثم بقية الرابعة»): مرشحو الأصل —
/// المرحّل بنوعه المطلوب حصراً (بيع لمردود البيع وشراء لمردود
/// الشراء) وغير المحذوف، بأحدث تاريخٍ ثم أحدث رقم، وبحد خمسين
/// آخرَ قراءة للورقة (الباحث في سجلٍ طويل يرقم أصله). قراءة خالصة
/// لا قرار — وحرس المحرك بعد التعبئة هو الحارس الحقيقي.
Future<List<InvoiceReturnCandidate>> r_invoiceReturnCandidatesOf(DiqqahDatabase db, 
    String originalKindStorageValue) async {
  final rows = await db.customSelect(
    'SELECT i.id AS id, i.invoice_date AS invoice_date, '
    'i.party_id AS party_id, p.name AS party_name, '
    'i.currency_id AS currency_id, i.total_doc_minor AS total_doc_minor, '
    // D-253 (س244): أسماء مواد الأصل للبحث بالاسم/المادة — تجميع
    // أسماء أصناف أسطره بفاصل «·» (مجموعة صغيرة والسقف 50 مرشحاً)
    // — والفاصل نص SQL بعلامة مفردة لأن المزدوجة معرّف لا نص.
    "(SELECT GROUP_CONCAT(it.name, ' · ') FROM (SELECT DISTINCT it2.name "
    'FROM invoice_lines il2 JOIN items it2 ON it2.id = il2.item_id '
    'WHERE il2.invoice_id = i.id) it) AS item_names '
    'FROM invoices i LEFT JOIN parties p ON p.id = i.party_id '
    "WHERE i.kind = ?1 AND i.state <> 'draft' AND i.is_deleted = 0 "
    'ORDER BY i.invoice_date DESC, i.id DESC LIMIT 50',
    variables: [Variable.withString(originalKindStorageValue)],
  ).get();
  return [
    for (final r in rows)
      InvoiceReturnCandidate(
        id: r.data['id'] as int,
        invoiceDate: r.data['invoice_date'] as String,
        partyId: r.data['party_id'] as int?,
        partyName: r.data['party_name'] as String?,
        currencyId: r.data['currency_id'] as int,
        totalDocMinor: r.data['total_doc_minor'] as int,
        itemNames: (r.data['item_names'] as String?) ?? '',
      ),
  ];
}

/// م04 (س205): بذرة المردود من أصل منتقى — رأسه المعبأ (المعرف
/// والطرف والمستودع والعملة) وأسطره **بحساب المحرك ذاته**: كميات
/// الأصل مجمعةً بالصنف (عرف _origQtyByItemTx) ناقص مردودات المرحّل
/// بنوع المردود (عرف _returnedQtyByItemTx — والمسودات خارج الحساب)
/// فما يُبذر لا يُرفض بفحص InvoiceReturnQtyExceedsRemaining. والسعر
/// أول سعر سطر الصنف بترتيب أسطر الأصل — قابل للتعديل قبل الحفظ
/// (عرف س123). والأصل الغائب أو المسودة أو المخالف لنوع المردود
/// null — فالعلة انحرافٌ يُعاد فحصه لا حالة عرض.
Future<InvoiceReturnSeed?> r_invoiceReturnSeedOf(DiqqahDatabase db, {
  required int originalInvoiceId,
  required InvoiceKind returnKind,
}) async {
  final expected = returnKind.expectedOriginalKind;
  if (expected == null) return null;
  final origRows = await db.customSelect(
    'SELECT i.id AS id, i.kind AS kind, i.state AS state, '
    'i.number AS number, '
    'i.party_id AS party_id, p.name AS party_name, '
    'i.warehouse_id AS warehouse_id, i.currency_id AS currency_id '
    'FROM invoices i LEFT JOIN parties p ON p.id = i.party_id '
    'WHERE i.id = ?1 AND i.is_deleted = 0',
    variables: [Variable.withInt(originalInvoiceId)],
  ).get();
  if (origRows.isEmpty) return null;
  final orig = origRows.first.data;
  if (orig['state'] as String == 'draft') return null;
  final origKind = InvoiceKind.fromStorage(orig['kind'] as String);
  if (origKind != expected) return null;
  final origQty = await t_origQtyByItemTx(db, originalInvoiceId);
  final returnedQty =
      await t_returnedQtyByItemTx(db, originalInvoiceId, returnKind.storageValue);
  // أول سعر سطر لكل صنف بترتيب أسطر الأصل — والصنف بسطرين يأخذ
  // سعر أوله (الجمع كميةً بكمية الأصل أعلاه).
  // س483 (IS-1): السعر يُعاد بلسان الوحدة الأساسية — كان سعر السطر
  // (بلسان مستواه: الكرتونة) يُبذر مع كمية بالأساسية فيتضاعف المردود
  // بعامل المستوى (كرتونة 12 بسعرها مع 12 وحدة أساس = 12 ضعفاً).
  // الأسعار المشتقة بالمستويات تولد من الأساس بعاملها فالقسمة تعيده
  // أساساً — ويدوي الشاذ يُقرَّب أنصافاً (أقل من وحدة صغرى واحدة).
  final priceRows = await db.customSelect(
    'SELECT l.item_id AS item_id, l.unit_price_minor AS unit_price_minor, '
    'l.tax_rate AS tax_rate, '
    'CASE WHEN l.unit_level_id IS NULL THEN 1 '
    'ELSE COALESCE(ugl.factor, 1) END AS factor '
    'FROM invoice_lines l '
    'LEFT JOIN unit_group_levels ugl ON ugl.id = l.unit_level_id '
    'WHERE l.invoice_id = ?1 ORDER BY l.id',
    variables: [Variable.withInt(originalInvoiceId)],
  ).get();
  final priceByItem = <int, int>{};
  // الموجة 6 الدفعة 3/ب (D-307): لقطة نسبة سطر الأصل الأولى كذلك
  // — المردود يرد ضريبته فبذرته لقطة الأصل (عرف السعر ذاته).
  final taxByItem = <int, int>{};
  for (final r in priceRows) {
    final itemId = r.data['item_id'] as int;
    if (!priceByItem.containsKey(itemId)) {
      final price = r.data['unit_price_minor'] as int;
      final factor = r.data['factor'] as int;
      priceByItem[itemId] =
          factor > 1 ? (price + factor ~/ 2) ~/ factor : price;
      taxByItem[itemId] = r.data['tax_rate'] as int;
    }
  }
  final itemById = {
    for (final it in await db.select(db.items).get()) it.id: it,
  };
  final seedLines = <InvoiceReturnSeedLine>[];
  final itemIds = origQty.keys.toList()..sort();
  for (final itemId in itemIds) {
    final returned = returnedQty[itemId] ?? 0;
    final remaining = (origQty[itemId] ?? 0) - returned;
    if (remaining <= 0) continue; // الموفى كاملاً لا يُبذر (عرف س123)
    final item = itemById[itemId];
    seedLines.add(InvoiceReturnSeedLine(
      itemId: itemId,
      itemSku: item?.sku ?? '',
      itemName: item?.name ?? '',
      origQtyBase: origQty[itemId] ?? 0,
      returnedQtyBase: returned,
      remainingQtyBase: remaining,
      unitPriceMinor: priceByItem[itemId] ?? 0,
      // الموجة 6 الدفعة 3/ب (D-307): لقطة ضريبة الأصل مع سعره.
      taxRate: taxByItem[itemId] ?? 0,
    ));
  }
  return InvoiceReturnSeed(
    originalId: originalInvoiceId,
    originalNumber: (orig['number'] as String?) ?? '',
    originalKind: origKind,
    partyId: orig['party_id'] as int?,
    partyName: orig['party_name'] as String?,
    warehouseId: orig['warehouse_id'] as int?,
    currencyId: orig['currency_id'] as int,
    lines: seedLines,
  );
}

// ═══ دفعة (15) «ما قبل إغلاق م1» (س-151..س-153/D-149..D-151) ═══
// أمر المالك الحرفي (س47): «كل شيء يمكن تنفيذه قبل إغلاق م1 قم بتنفيذه»
// — فأُقدّم من خريطة دراسة محضر الخبراء (س46) ما تنفيذه قراءة فوق
// أعمدة القائمة بلا ترحيلة: أعمار الذمم بفوهجها القابلة للتهيئة
// (D-140 روحاً — أقرب ربح في المحضر كله لما منجز سلفاً من مصالحة
// وذمم واستحقاق) ودفتر اليومية المرشّح، ومعهما خانة «ملاحظة
// التسليم» المعروضة منذ بوابة دفعة (12) §3 والمحجوبة بلا كلمة حتى
// جاء هذا الأمر الشامل — بترحيلة v14 لعمودها النصي حصراً.

/// س-151/D-149: تقرير أعمار الذمم — قراءة خالصة بلا ترحيلة ولا
/// جداول تجميع (D-089 روحاً): الفواتير المفتوحة (المرحّلة غير
/// المغطاة كلياً بمطابقات السندات المرحّلة — محرك المصالحة ذاته:
/// حالتا posted/partially_paid والمفتوح = الإجمالي − المغطى doc-side
/// كما في التوزيع الآلي س-63) تُعمَّر بتاريخ الاستحقاق وإلا تاريخ
/// الفاتورة، والمفتوح بوحدات المستند يُرفع إلى الأساسية بتحويل
/// المحرك ذاته (convertToBaseMinor — F-122/D-082) فتُقرأ الأعمار
/// بالأساسية نمط تقرير الذمم. الفوهج قابلة للتهيئة افتراضها
/// 30/60/90/120 بقرار الدراسة، والفوهة الأولى «غير مستحق» لمن
/// استحقاقه اليوم أو بعده، والترتيب مدينة ثم دائنة بلفظ D-130،
/// وكل طرف بفواتيره المفتوحة فتصير الأسماء مداخِل (D-135).
/// فواتير البيع آجلة بلا طرف لا توجد أصلاً (س-04: بلا طرف مرفوضة)
// فصف بلا طرف يُسقط آمناً.
Future<AgingReport> r_agingReport(DiqqahDatabase db, {
  required List<int> thresholds,
  String? kindStorageValue,
}) async {
  final clean = [
    for (final t in thresholds)
      if (t > 0) t,
  ]..sort();
  if (clean.isEmpty) {
    throw ArgumentError('فوهج الأعمار قائمة أيام موجبة لا تكون فارغة');
  }
  final kind = kindStorageValue?.trim() ?? '';
  assert(
    kind == '' || kind == 'sale' || kind == 'purchase',
    'فلتر النوع: بيع أو شراء أو الكل',
  );
  final rows = await db.customSelect(
    'SELECT inv.id AS id, inv.kind AS kind, inv.number AS number, '
    'inv.invoice_date AS invoice_date, inv.due_date AS due_date, '
    'inv.total_doc_minor AS total_doc, inv.fx_rate AS fx_rate, '
    'c.code AS currency_code, p.id AS party_id, p.name AS party_name, '
    'COALESCE(cov.covered, 0) AS covered_doc '
    'FROM invoices inv '
    'LEFT JOIN parties p ON p.id = inv.party_id '
    'JOIN currencies c ON c.id = inv.currency_id '
    'LEFT JOIN (SELECT va.invoice_id AS iid, '
    'SUM(va.applied_doc_minor) AS covered '
    'FROM voucher_allocations va '
    'JOIN vouchers v ON v.id = va.voucher_id '
    // ن-02 (س321): المعلق يحجز ذمة الفاتورة كمثل المرحّل — محرك
    // المصالحة ذاته (س104) والتوزيع الآلي س-63: posted+held حصراً
    // (الأصل: posted وحدها فتبالغ الأعمار بمبالغ محصّلة بعهدة المندوب).
    "WHERE v.state IN ('posted', 'held') AND v.is_deleted = 0 "
    'AND va.is_deleted = 0 GROUP BY va.invoice_id) cov '
    'ON cov.iid = inv.id '
    'WHERE inv.is_deleted = 0 '
    "AND inv.state IN ('posted', 'partially_paid') "
    "AND inv.kind IN ('sale', 'purchase') "
    "AND (?1 = '' OR inv.kind = ?1) "
    'ORDER BY inv.invoice_date ASC, inv.id ASC',
    variables: [Variable.withString(kind)],
  ).get();
  final now = DateTime.now();
  // ن-63 (م9): عدّ أيام التقويم الموحد — الفرق المحلي بين منتصفي
  // ليلين عبر حدود التوقيت الصيفي يزيح inDays يوماً صامتاً فتصير
  // الفوهج تصنيف يومٍ كامل زحزحت.
  final todayIso = todayIsoDate(now: now);
  int dayOf(String dateText) {
    // أيام التجاوز = اليوم − موعد الاستحقاق: الماضي موجب (متأخر)
    // والمستقبل سالب (غير مستحق) — علة جولة CI 149 كانت الإشارة
    // معكوسة (فرق الاستحقاق عن اليوم) فولت الفوهج بلا أعمار.
    return calendarDaysBetween(dateText, todayIso);
  }

  // الفوهة صفراً لغير المستحق، و1..n للفوهج بالترتيب، وn+1 لما فاق
  // آخر فوهة — بطول n+2 دائماً.
  final n = clean.length;
  int bucketIndex(int daysOver) {
    // ن-07 (س322): قرار D-149 (portal-b15 §24): «ومن استحقاقه اليوم أو
    // بعده فوهة «غير مستحق»» — فالمستحق اليوم (daysOver==0) غير متأخر
    // بعد (الأصل: `< 0` يضعه في أول فوهة متأخرة — إزاحة تصنيف يوم).
    if (daysOver <= 0) return 0;
    for (var i = 0; i < n; i++) {
      if (daysOver <= clean[i]) return i + 1;
    }
    return n + 1;
  }

  final labels = <String>['غير مستحق'];
  for (var i = 0; i < n; i++) {
    labels.add(i == 0
        ? 'حتى ${clean[i]} يوماً'
        : '${clean[i - 1] + 1} حتى ${clean[i]} يوماً');
  }
  labels.add('أكثر من ${clean[n - 1]} يوماً');

  // تجميع على الطرف — مفتاحه معرفه واتجاهه من نوع الفاتورة (البيع
  // ذمة له علينا يطالبنا، والشراء ذمة لنا عليه).
  final partyOrder = <int>[];
  final partyByKey = <int, _AgingPartyBuilder>{};
  for (final r in rows) {
    final partyId = r.data['party_id'] as int?;
    if (partyId == null) continue;
    final remainingDoc =
        (r.data['total_doc'] as int) - (r.data['covered_doc'] as int);
    if (remainingDoc <= 0) continue;
    final builder = partyByKey.putIfAbsent(partyId, () {
      partyOrder.add(partyId);
      return _AgingPartyBuilder(
        partyId: partyId,
        partyName: (r.data['party_name'] as String?) ?? 'بلا طرف',
        theyOweUs: (r.data['kind'] as String) == 'sale',
      );
    });
    final invoiceDate = r.data['invoice_date'] as String;
    final dueDate = r.data['due_date'] as String?;
    final anchor = dueDate ?? invoiceDate;
    final daysOver = dayOf(anchor);
    final idx = bucketIndex(daysOver);
    final remainingBase = convertToBaseMinor(
      remainingDoc,
      r.data['fx_rate'] as int,
    );
    builder.add(
      idx,
      remainingBase,
      AgingInvoiceRow(
        invoiceId: r.data['id'] as int,
        number: r.data['number'] as String,
        invoiceDate: invoiceDate,
        dueDate: dueDate,
        remainingDocMinor: remainingDoc,
        remainingBaseMinor: remainingBase,
        daysOver: daysOver,
        currencyCode: r.data['currency_code'] as String,
      ),
    );
  }
  final parties = <AgingPartyRow>[
    // الترتيب بلفظ D-130: المدينة (هم يدينون لنا) ثم الدائنة، وكل
    // مجموعة بأسمائها.
    for (final id in partyOrder)
      if (partyByKey[id]!.theyOweUs) partyByKey[id]!.build(n + 2),
    for (final id in partyOrder)
      if (!partyByKey[id]!.theyOweUs) partyByKey[id]!.build(n + 2),
  ];
  final totals = List<int>.filled(n + 2, 0);
  for (final p in parties) {
    for (var i = 0; i < totals.length; i++) {
      totals[i] += p.bucketMinor[i];
    }
  }
  return AgingReport(
    thresholds: List<int>.unmodifiable(clean),
    bucketLabels: List<String>.unmodifiable(labels),
    parties: parties,
    bucketTotalsMinor: totals,
  );
}

/// س-152/D-150: دفتر اليومية — قراءة خالصة ثالثة من نوعها منذ دفعة
/// التقارير (نمط كشف الحساب D-137): قيود المرحّل بترتيب الزمن
/// (تاريخ القيد ثم معرفه ثم أسطره) بأسطرها كاملة (الحساب الورقي
/// والطرف والجانبتان)، بفلتر مدى تاريخ يُدقق قبل لمس القاعدة
/// (D-077) وفلتر دفتر من الأنواع الخمسة (D-076)، ومجموعا الجانبين
/// ضابط توازنهما روح F-068 — وقراءة واحدة تجمع القيود وأسطرها
/// فيصير الترتيب بلسان SQL لا محاكاة.
Future<JournalBookReport> r_journalBookReport(DiqqahDatabase db, {
  String? fromText,
  String? toText,
  String? journalKind,
}) async {
  final from = fromText?.trim() ?? '';
  final to = toText?.trim() ?? '';
  if (from.isNotEmpty || to.isNotEmpty) {
    final errors = validateReportRange(from, to);
    if (errors.isNotEmpty) {
      throw ReportValidationException(errors);
    }
  }
  final jk = journalKind?.trim() ?? '';
  assert(
    jk == '' ||
        jk == 'sales' ||
        jk == 'purchase' ||
        jk == 'cash' ||
        jk == 'stock' ||
        jk == 'general',
    'فلتر الدفتر: أحد الأنواع الخمسة أو الكل',
  );
  final rows = await db.customSelect(
    'SELECT m.id AS move_id, m.date_text AS move_date, '
    'm.number AS move_number, m.narration AS narration, '
    'j.name AS journal_name, '
    'a.code AS account_code, a.name AS account_name, '
    'p.name AS party_name, '
    'l.debit_minor AS debit_minor, l.credit_minor AS credit_minor '
    'FROM move_lines l '
    'JOIN moves m ON m.id = l.move_id '
    'JOIN journals j ON j.id = m.journal_id '
    'JOIN accounts a ON a.id = l.account_id '
    'LEFT JOIN parties p ON p.id = l.party_id '
    "WHERE m.state = 'posted' AND m.is_deleted = 0 "
    'AND l.is_deleted = 0 '
    "AND (?1 = '' OR m.date_text >= ?1) "
    "AND (?2 = '' OR m.date_text <= ?2) "
    "AND (?3 = '' OR j.kind = ?3) "
    'ORDER BY m.date_text ASC, m.id ASC, l.id ASC',
    variables: [
      Variable.withString(from),
      Variable.withString(to),
      Variable.withString(jk),
    ],
  ).get();
  final builders = <JournalBookBuilder>[];
  JournalBookBuilder? current;
  var totalDebit = 0;
  var totalCredit = 0;
  for (final r in rows) {
    final moveId = r.data['move_id'] as int;
    if (current == null || current.moveId != moveId) {
      final moveDate = r.data['move_date'] as String;
      final moveNumber = r.data['move_number'] as String;
      final journalName = r.data['journal_name'] as String;
      final narration = r.data['narration'] as String?;
      current = JournalBookBuilder(
        moveId: moveId,
        moveDate: moveDate,
        moveNumber: moveNumber,
        journalName: journalName,
        narration: narration,
      );
      builders.add(current);
    }
    final debit = r.data['debit_minor'] as int;
    final credit = r.data['credit_minor'] as int;
    totalDebit += debit;
    totalCredit += credit;
    current.addLine(
      JournalBookLine(
        accountCode: r.data['account_code'] as String,
        accountName: r.data['account_name'] as String,
        partyName: r.data['party_name'] as String?,
        debitMinor: debit,
        creditMinor: credit,
      ),
    );
  }
  // القيد يُبنى بعد اكتمال أسطره حصراً — مجاميعه من أسطره المخزونة
  // لا من لقطة مبكرة (علّة مُصلَحة قبل CI: لقطة late final كانت
  // تلتقط الأصفار لحظة أول قراءة قبل الملء).
  final entries = [for (final b in builders) b.build()];
  return JournalBookReport(
    entries: entries,
    totalDebitMinor: totalDebit,
    totalCreditMinor: totalCredit,
  );
}

/// تقرير المخزون (س-74) — من stock_balances مباشرة (السجل مصدراً
/// D-067) والمتوسط عرضاً حصراً بالمجال (رسة النصف بعيداً عن الصفر).
Future<List<InventoryReportRow>> r_inventoryReport(DiqqahDatabase db) async {
  final rows = await db.customSelect(
    'SELECT sb.item_id AS item_id, i.sku AS sku, i.name AS name, '
    'w.name AS warehouse_name, sb.qty_base AS qty_base, '
    'sb.total_value_minor AS total_value '
    'FROM stock_balances sb '
    'JOIN items i ON i.id = sb.item_id '
    'LEFT JOIN warehouses w ON w.id = sb.warehouse_id '
    'WHERE sb.qty_base <> 0 OR sb.total_value_minor <> 0 '
    'ORDER BY i.sku',
  ).get();
  return buildInventoryReport([
    for (final r in rows)
      InventoryRawRow(
        itemId: r.data['item_id'] as int,
        sku: r.data['sku'] as String,
        name: r.data['name'] as String,
        warehouseName: r.data['warehouse_name'] as String?,
        qtyBase: r.data['qty_base'] as int,
        totalValueMinor: r.data['total_value'] as int,
      ),
  ]);
}

/// مطابقة دفتر المخزون (الدفعة 31 — ثامنة م2: ربط المخزون بالدفتر) —
/// قراءتان خامتان والصياغة بالمجال النقي: (أ) أسطر القيود المرحّلة
/// الحاملة مرجع حركة مخزون مجمّعةً بالصنف (07 §3.1: الربط من الإصدار
/// الأول — م-27 مؤكد)، (ب) قيمة المخزون من stock_balances مجمّعةً
/// بالصنف — فثابت المطابقة D-067/F-178 يُعرض بالأرقام لا كلاماً.
/// التخزين يقرأ ويجمع ولا يقرر — الاختلاف والاتجاهات بالمجال حصراً.
Future<InventoryReconciliationReport> r_inventoryLedgerReconciliation(DiqqahDatabase db) async {
  final ledgerRows = await db.customSelect(
    'SELECT sm.item_id AS item_id, i.sku AS sku, i.name AS name, '
    'SUM(ml.debit_minor) AS debit_minor, SUM(ml.credit_minor) AS credit_minor '
    'FROM move_lines ml '
    'JOIN moves m ON m.id = ml.move_id '
    'JOIN stock_moves sm ON sm.id = ml.ref_stock_move_id '
    'JOIN items i ON i.id = sm.item_id '
    "WHERE m.state = 'posted' AND ml.ref_stock_move_id IS NOT NULL "
    'AND sm.is_deleted = 0 '
    'GROUP BY sm.item_id',
  ).get();
  final stockRows = await db.customSelect(
    'SELECT sb.item_id AS item_id, i.sku AS sku, i.name AS name, '
    'SUM(sb.total_value_minor) AS value_minor '
    'FROM stock_balances sb '
    'JOIN items i ON i.id = sb.item_id '
    'WHERE sb.is_deleted = 0 '
    'GROUP BY sb.item_id',
  ).get();
  return buildInventoryLedgerReconciliation([
    for (final r in ledgerRows)
      InventoryLedgerRawRow(
        itemId: r.data['item_id'] as int,
        sku: r.data['sku'] as String,
        name: r.data['name'] as String,
        debitMinor: r.data['debit_minor'] as int,
        creditMinor: r.data['credit_minor'] as int,
      ),
  ], [
    for (final r in stockRows)
      InventoryStockRawRow(
        itemId: r.data['item_id'] as int,
        sku: r.data['sku'] as String,
        name: r.data['name'] as String,
        valueMinor: r.data['value_minor'] as int,
      ),
  ]);
}

/// تقرير مبيعات وحركة الأصناف (س-75) — بيع ومردود بيع مرحّلان بمدى
/// تاريخ، والقيم بالأساسية من سطور الفواتير المخزنة (D-089 معروض:
/// حركة الشراء ظاهرة في المخزون والميزان، وتقرير المشتريات المستقل
/// مع واجهات التقارير).
Future<List<SalesMovementRow>> r_salesMovementReport(DiqqahDatabase db, {
  required String fromText,
  required String toText,
}) async {
  final errors = validateReportRange(fromText, toText);
  if (errors.isNotEmpty) {
    throw ReportValidationException(errors);
  }
  final rows = await db.customSelect(
    // س237 (المرحلة ج — D-235): أسطر الحرة تجمع تحت «أصناف حرة»
    // كي تتطابق المجاميع (LEFT JOIN فلا يسقط سطر حر بالربط).
    'SELECT il.item_id AS item_id, '
    "COALESCE(i.sku, 'حر') AS sku, "
    "COALESCE(i.name, 'أصناف حرة') AS name, "
    "SUM(CASE WHEN inv.kind = 'sale' "
    'THEN il.qty_base ELSE 0 END) AS qty_sold, '
    "SUM(CASE WHEN inv.kind = 'sale' "
    'THEN il.line_total_base_minor ELSE 0 END) AS sales_value, '
    "SUM(CASE WHEN inv.kind = 'sale_return' "
    'THEN il.qty_base ELSE 0 END) AS qty_returned, '
    "SUM(CASE WHEN inv.kind = 'sale_return' "
    'THEN il.line_total_base_minor ELSE 0 END) AS returns_value '
    'FROM invoice_lines il '
    'JOIN invoices inv ON inv.id = il.invoice_id '
    // س237: ربط أيسر فأسطر الحرة (بلا صنف) تجمع ولا تسقط.
    'LEFT JOIN items i ON i.id = il.item_id '
    "WHERE inv.state <> 'draft' AND inv.is_deleted = 0 "
    'AND il.is_deleted = 0 '
    'AND inv.invoice_date >= ?1 AND inv.invoice_date <= ?2 '
    'GROUP BY il.item_id ORDER BY i.sku',
    variables: [
      Variable.withString(fromText),
      Variable.withString(toText),
    ],
  ).get();
  return buildSalesMovementReport([
    for (final r in rows)
      SalesMovementRawRow(
        itemId: r.data['item_id'] as int,
        sku: r.data['sku'] as String,
        name: r.data['name'] as String,
        qtySoldBase: r.data['qty_sold'] as int,
        salesValueBaseMinor: r.data['sales_value'] as int,
        qtyReturnedBase: r.data['qty_returned'] as int,
        returnsValueBaseMinor: r.data['returns_value'] as int,
      ),
  ]);
}

/// تقرير المشتريات المستقل (س-84، دفعة 6-ب) — شراء ومردود شراء مرحّلان
/// بمدى تاريخ تنفيذاً لوعد D-089 «تقرير المشتريات المستقل مع واجهات
/// التقارير» — بمرآة salesMovementReport ذاتها وبفلتر قيم **التخزين**
/// `purchase`/`purchase_return` لا قيم التسلسل (درس «قيمتان لنوع واحد»
/// س34)، ومدقق المدى حرسها الأول.
Future<List<PurchasesMovementRow>> r_purchasesMovementReport(DiqqahDatabase db, {
  required String fromText,
  required String toText,
}) async {
  final errors = validateReportRange(fromText, toText);
  if (errors.isNotEmpty) {
    throw ReportValidationException(errors);
  }
  final rows = await db.customSelect(
    'SELECT il.item_id AS item_id, i.sku AS sku, i.name AS name, '
    "SUM(CASE WHEN inv.kind = 'purchase' "
    'THEN il.qty_base ELSE 0 END) AS qty_purchased, '
    "SUM(CASE WHEN inv.kind = 'purchase' "
    'THEN il.line_total_base_minor ELSE 0 END) AS purchases_value, '
    "SUM(CASE WHEN inv.kind = 'purchase_return' "
    'THEN il.qty_base ELSE 0 END) AS qty_returned, '
    "SUM(CASE WHEN inv.kind = 'purchase_return' "
    'THEN il.line_total_base_minor ELSE 0 END) AS returns_value '
    'FROM invoice_lines il '
    'JOIN invoices inv ON inv.id = il.invoice_id '
    'JOIN items i ON i.id = il.item_id '
    "WHERE inv.state <> 'draft' AND inv.is_deleted = 0 "
    'AND il.is_deleted = 0 '
    'AND inv.invoice_date >= ?1 AND inv.invoice_date <= ?2 '
    'GROUP BY il.item_id ORDER BY i.sku',
    variables: [
      Variable.withString(fromText),
      Variable.withString(toText),
    ],
  ).get();
  return buildPurchasesMovementReport([
    for (final r in rows)
      PurchasesMovementRawRow(
        itemId: r.data['item_id'] as int,
        sku: r.data['sku'] as String,
        name: r.data['name'] as String,
        qtyPurchasedBase: r.data['qty_purchased'] as int,
        purchasesValueBaseMinor: r.data['purchases_value'] as int,
        qtyReturnedBase: r.data['qty_returned'] as int,
        returnsValueBaseMinor: r.data['returns_value'] as int,
      ),
  ]);
}

// ═══ قراءات قوائم المستندات — دفعة (6-ج) واجهات الإدخال (س-86..س-94،
// D-094..D-097 معروضة): قراءات عرض خالصة من المرحّل حصراً على نمط
// قراءات دفعة (6) الموثقة (D-088/D-089) — لا جداول تجميع ولا أعمدة
// جديدة، والمدى الاختياري يُدقق بمدقق التقارير ذاته قبل لمس القاعدة
// (D-077)، والفراغ يعطي القائمة كاملة لا صمتاً (F-162 روحاً). الصياغة
// العرضية (تسميات الأنواع والحالات) بدوال المجال الجاهزة — التخزين
// يقرأ ولا يحسب (نمط س-50).

/// المستودعات القائمة للنماذج (05 §3.3) — المستودع الواحد في م1
/// والبنية تعددية من م0. قراءة عرض خالصة.
Future<List<WarehouseRow>> r_warehousesOf(DiqqahDatabase db) async {
  // س410 (ج-3 — §11-7 بقراره س2): نطاق مستودعات الجلسة يرشّح القائمة —
  // أمين «حلب» لا يرى «المعرض» (المحصور وحده — والنجمة فوق النطاق).
  final scope = await db.sessionWarehouseScope();
  final scopeSql = scope == null
      ? ''
      : 'AND id IN (${scope.join(',')}) ';
  final rows = await db.customSelect(
    'SELECT id, name, is_active FROM warehouses '
    'WHERE is_deleted = 0 $scopeSql'
    'ORDER BY id',
  ).get();
  return [
    for (final r in rows)
      WarehouseRow(
        id: r.data['id'] as int,
        name: r.data['name'] as String,
        isActive: (r.data['is_active'] as int) == 1,
      ),
  ];
}

/// صف قائمة فواتير للعرض (05 §4.1) — للتصفح لا للقرار.
///
/// الدفعة 21 (F-168 بكلمة المالك «سجل الفواتير موافق» س71): فلتر
/// الاستلام — الكل (null) أو 'undelivered' (غير مستلم: كل أسطر
/// الفاتورة غير مستلمة أو لا أسطر لها) أو 'partial' (جزئي: بعض
/// الأسطر مستلمة) أو 'received' (مكتمل الاستلام: كل الأسطر مستلمة
/// ولا سطر غير مستلم) — محسوباً من عمود العلم القائم v13 بلا
/// ترحيلة جديدة، وعدّادا الأسطر يُرجَعان بالصف ليكون ما يُعرض
/// في القائمة هو ذاته المطبوع والمصدَّر (نمط F-166: ما يُرى
/// يُطبع ويُصدَّر).
Future<List<InvoiceListRow>> r_invoicesListReport(DiqqahDatabase db, {
  String? fromText,
  String? toText,
  String? kindStorageValue,

  /// س-147 (دفعة 13): فلتر الطرف الاختياري — روابط الطرف من الذمم
  /// تفتح «فواتيره» بهذا الفلتر، وعرضٌ فوق القراءة لا حساب جديد.
  int? partyId,

  /// الدفعة 21 (F-168): فلتر الاستلام — null الكل، وإلا 'undelivered'
  /// أو 'partial' أو 'received' كما في التوثيق أعلاه.
  String? receiptFilter,

  /// س101: فلتر الحالة — null الكل، وإلا 'draft' (المسودات المعلقة
  /// بانتظار الاعتماد) أو 'posted' (المرحّلة) — لسان المعتمد الذي يبحث
  /// عن معلّقات المندوبين، وأي قيمة أخرى تُسقط صامتاً كأنها null.
  String? stateFilter,

  /// س202 (بأمر المالك «قم بتنفيذ المطلوب 1-5»): فلتر الجهة — null الكل،
  /// وإلا 'sales' (البيع ومردوده) أو 'purchases' (الشراء ومردوده) —
  /// بلاطتا «المبيعات»/«المشتريات» بالرئيسية تفتحان الأرشيف بجهته
  /// فتُرى الفاتورة ومردودها معاً بلا تبديل فلتر يدوي، وأي قيمة أخرى
  /// تُسقط صامتاً كأنها null (عرف stateFilter ذاته).
  String? sideFilter,
}) async {
  final from = fromText?.trim() ?? '';
  final to = toText?.trim() ?? '';
  if (from.isNotEmpty || to.isNotEmpty) {
    final errors = validateReportRange(from, to);
    if (errors.isNotEmpty) {
      throw ReportValidationException(errors);
    }
  }
  final kind = kindStorageValue?.trim() ?? '';
  final receipt = receiptFilter?.trim() ?? '';
  // س101: قيمتا فلتر الحالة المقبولتان حصراً draft وposted — وأي قيمة
  // أخرى تُسقط كأنها لا فلتر (لا تخمين خفي).
  final state =
      (stateFilter == 'draft' || stateFilter == 'posted') ? stateFilter! : '';
  // س202: فلتر الجهة — القيمتان المقبولتان حصراً sales وpurchases —
  // وأي قيمة أخرى تُسقط كأنها لا فلتر (لا تخمين خفي).
  final side = (sideFilter == 'sales' || sideFilter == 'purchases')
      ? sideFilter!
      : '';
  final rows = await db.customSelect(
    'SELECT inv.id AS id, inv.kind AS kind, inv.number AS number, '
    'inv.invoice_date AS invoice_date, inv.state AS state, '
    'inv.total_doc_minor AS total_doc_minor, '
    'inv.total_base_minor AS total_base_minor, '
    'c.code AS currency_code, p.name AS party_name, b.name AS box_name, '
    'COALESCE(ls.line_total, 0) AS lines_total, '
    'COALESCE(ls.line_undelivered, 0) AS lines_undelivered, '
    // D-303 (الموجة 6 — مفتاح البحث أ): بيان الفاتورة وملاحظات أسطرها
    // مجموعة نصاً واحداً — قراءة لحاجة البحث بالأرشيف حصراً، والمطبوع
    // والمصدَّر صورة العرض القائمة فلا عمود جديد فيهما (F-166). خطّة
    // التجميع ذات نمط عدّادات الأسطر القائمة: استعلام مرتبط على الفهرس
    // ذاته (invoice_id) فلا كلفة جديدة فوق القائمة.
    'inv.narration AS narration, '
    "COALESCE((SELECT GROUP_CONCAT(iln.note, ' ') FROM invoice_lines iln "
    'WHERE iln.invoice_id = inv.id AND iln.is_deleted = 0), \'\') '
    'AS line_notes '
    'FROM invoices inv '
    'JOIN currencies c ON c.id = inv.currency_id '
    'LEFT JOIN parties p ON p.id = inv.party_id '
    'LEFT JOIN cash_boxes b ON b.id = inv.cash_box_id '
    // الدفعة 21: عدّاد الأسطر لكل فاتورة من الأعمدة القائمة — والمحذوف
    // من الأسطر يستثنى كما قراءة متابعة التسليم (il.is_deleted = 0).
    'LEFT JOIN (SELECT invoice_id, COUNT(*) AS line_total, '
    'SUM(CASE WHEN delivered = 0 THEN 1 ELSE 0 END) '
    'AS line_undelivered FROM invoice_lines WHERE is_deleted = 0 '
    'GROUP BY invoice_id) ls ON ls.invoice_id = inv.id '
    "WHERE inv.is_deleted = 0 "
    "AND (?1 = '' OR inv.kind = ?1) "
    "AND (?2 = '' OR inv.invoice_date >= ?2) "
    "AND (?3 = '' OR inv.invoice_date <= ?3) "
    'AND (?4 IS NULL OR inv.party_id = ?4) '
    // الدفعة 21: فلتر الاستلام الثلاثي — لا فارغ يمر والجزئي حالة
    // مستقلة فلا تخفي الثنائية فاتورة سُلِّم نصفها (قرار المالك س71).
    "AND (?5 = '' OR "
    "(?5 = 'undelivered' AND COALESCE(ls.line_undelivered, 0) = "
    'COALESCE(ls.line_total, 0)) OR '
    "(?5 = 'partial' AND COALESCE(ls.line_undelivered, 0) > 0 "
    'AND COALESCE(ls.line_undelivered, 0) < '
    'COALESCE(ls.line_total, 1)) OR '
    "(?5 = 'received' AND COALESCE(ls.line_total, 0) > 0 "
    'AND COALESCE(ls.line_undelivered, 0) = 0)) '
    "AND (?6 = '' OR inv.state = ?6) "
    // س202: فلتر الجهة — المبيعات ببيعها ومردودها والمشتريات بشرائها
    // ومردودها بIN على القيم المخزنة حرفاً (بلا أي منطق خارج SQL).
    "AND (?7 = '' OR "
    "(?7 = 'sales' AND inv.kind IN ('sale', 'sale_return')) OR "
    "(?7 = 'purchases' AND inv.kind IN ('purchase', 'purchase_return'))) "
    'ORDER BY inv.invoice_date DESC, inv.id DESC',
    variables: [
      Variable.withString(kind),
      Variable.withString(from),
      Variable.withString(to),
      Variable(partyId),
      Variable.withString(receipt),
      Variable.withString(state),
      Variable.withString(side),
    ],
  ).get();
  return [
    for (final r in rows)
      InvoiceListRow(
        id: r.data['id'] as int,
        kind: r.data['kind'] as String,
        number: r.data['number'] as String,
        invoiceDate: r.data['invoice_date'] as String,
        state: r.data['state'] as String,
        totalDocMinor: r.data['total_doc_minor'] as int,
        totalBaseMinor: r.data['total_base_minor'] as int,
        currencyCode: r.data['currency_code'] as String,
        partyName: r.data['party_name'] as String?,
        boxName: r.data['box_name'] as String?,
        linesTotal: r.data['lines_total'] as int,
        linesUndelivered: r.data['lines_undelivered'] as int,
        narration: r.data['narration'] as String?,
        lineNotes: r.data['line_notes'] as String,
      ),
  ];
}

/// صف قائمة سندات القبض والدفع للعرض (05 §4.2/D-105) — الطرفي وغير الطرفي
/// معاً والمميزان بحقليهما (طرف أو حساب مباشر).
///
/// س-147 (D-135 روحاً، دفعة 13): فلتر الطرف الاختياري — روابط الطرف
/// من الذمم تفتح «سنداته» بهذا الفلتر، وعرضٌ فوق القراءة لا حساب جديد.
/// وس104: فلتر الحالة (كل الحالات / المعلقة «في الطريق» / المرحّلة)
/// بلسان المعتمد الذي يبحث عن تحصيلات المندوبين — عرضٌ فوق القراءة
/// بعرف س101 ذاته فلا تغييراً في الترقيم ولا بأرشيف ما قبله.
Future<List<VoucherListRow>> r_vouchersListReport(DiqqahDatabase db, {
  String? fromText,
  String? toText,
  int? partyId,
  String? stateFilter,
}) async {
  final from = fromText?.trim() ?? '';
  final to = toText?.trim() ?? '';
  if (from.isNotEmpty || to.isNotEmpty) {
    final errors = validateReportRange(from, to);
    if (errors.isNotEmpty) {
      throw ReportValidationException(errors);
    }
  }
  final rows = await db.customSelect(
    'SELECT v.id AS id, v.kind AS kind, v.number AS number, '
    'v.voucher_date AS voucher_date, v.state AS state, '
    'v.amount_doc_minor AS amount_doc_minor, '
    'v.amount_base_minor AS amount_base_minor, v.narration AS narration, '
    'c.code AS currency_code, p.name AS party_name, '
    'a.code AS direct_account_code, b.name AS box_name, '
    // س404 (ب-3): وسم سلسلة السندات (ترحيلة v51) — وسم تعقب حصراً.
    'v.chain_uuid AS chain_uuid, '
    // س386 (VC-1): مُقدّم التقديم الأخير من أحداثه — استعلام مرتبط
    // بكل سند (أحدث تقديم أولاً) فيرى المُعتمِد قُدّمه وجهياً.
    '(SELECT e.user_id FROM events e WHERE e.entity_type = \'voucher\' '
    'AND e.entity_id = v.id AND e.action = \'submitted_for_approval\' '
    'ORDER BY e.event_at DESC, e.id DESC LIMIT 1) AS submitter_user_id '
    'FROM vouchers v '
    'JOIN currencies c ON c.id = v.currency_id '
    'LEFT JOIN parties p ON p.id = v.party_id '
    'LEFT JOIN accounts a ON a.id = v.direct_account_id '
    'JOIN cash_boxes b ON b.id = v.cash_box_id '
    "WHERE v.is_deleted = 0 "
    "AND (?1 = '' OR v.voucher_date >= ?1) "
    "AND (?2 = '' OR v.voucher_date <= ?2) "
    'AND (?3 IS NULL OR v.party_id = ?3) '
    "AND (?4 = '' OR v.state = ?4) "
    'ORDER BY v.voucher_date DESC, v.id DESC',
    variables: [
      Variable.withString(from),
      Variable.withString(to),
      Variable(partyId),
      Variable.withString(stateFilter?.trim() ?? ''),
    ],
  ).get();
  return [
    for (final r in rows)
      VoucherListRow(
        id: r.data['id'] as int,
        kind: r.data['kind'] as String,
        number: r.data['number'] as String,
        voucherDate: r.data['voucher_date'] as String,
        state: r.data['state'] as String,
        amountDocMinor: r.data['amount_doc_minor'] as int,
        narration: r.data['narration'] as String?,
        currencyCode: r.data['currency_code'] as String,
        partyName: r.data['party_name'] as String?,
        directAccountCode: r.data['direct_account_code'] as String?,
        boxName: r.data['box_name'] as String,
        chainUuid: r.data['chain_uuid'] as String?,
        submitterUserId: r.data['submitter_user_id'] as int?,
      ),
  ];
}

/// س404 (ب-3): كشف السلسلة للطباعة — صفوف سلسلة سند ما بترتيب
/// أسطرها (بوسمها المشترك حقل chain_uuid — ترحيلة v51) ولا شيء للسند
/// المفرد بلا وسم (كشفه قسيمته هو — سابقه) — وسقوط آمن إن غاب
/// السند ذاته (صف فارغ — لا استثناء).
Future<List<VoucherListRow>> r_voucherChainListReport(
    DiqqahDatabase db, int voucherId) async {
  final rows = await db.customSelect(
    'SELECT v.id AS id, v.kind AS kind, v.number AS number, '
    'v.voucher_date AS voucher_date, v.state AS state, '
    'v.amount_doc_minor AS amount_doc_minor, '
    'v.amount_base_minor AS amount_base_minor, v.narration AS narration, '
    'v.chain_uuid AS chain_uuid, '
    'c.code AS currency_code, p.name AS party_name, '
    'a.code AS direct_account_code, b.name AS box_name '
    'FROM vouchers v '
    'JOIN currencies c ON c.id = v.currency_id '
    'LEFT JOIN parties p ON p.id = v.party_id '
    'LEFT JOIN accounts a ON a.id = v.direct_account_id '
    'JOIN cash_boxes b ON b.id = v.cash_box_id '
    'WHERE v.is_deleted = 0 '
    'AND v.chain_uuid = (SELECT chain_uuid FROM vouchers WHERE id = ?1) '
    'AND v.chain_uuid IS NOT NULL '
    'ORDER BY v.id ASC',
    variables: [Variable.withInt(voucherId)],
  ).get();
  return [
    for (final r in rows)
      VoucherListRow(
        id: r.data['id'] as int,
        kind: r.data['kind'] as String,
        number: r.data['number'] as String,
        voucherDate: r.data['voucher_date'] as String,
        state: r.data['state'] as String,
        amountDocMinor: r.data['amount_doc_minor'] as int,
        narration: r.data['narration'] as String?,
        currencyCode: r.data['currency_code'] as String,
        partyName: r.data['party_name'] as String?,
        directAccountCode: r.data['direct_account_code'] as String?,
        boxName: r.data['box_name'] as String,
        chainUuid: r.data['chain_uuid'] as String?,
      ),
  ];
}

/// صف قائمة تحويلات الصناديق للعرض (س-16/05 §6) — المستند موحد بطرفه
/// (من/إلى) والمبلغ بعملة الصندوقين (الواحدة — D-087 معتمد).
Future<List<BoxTransferListRow>> r_boxTransfersListReport(DiqqahDatabase db, {
  String? fromText,
  String? toText,
}) async {
  final from = fromText?.trim() ?? '';
  final to = toText?.trim() ?? '';
  if (from.isNotEmpty || to.isNotEmpty) {
    final errors = validateReportRange(from, to);
    if (errors.isNotEmpty) {
      throw ReportValidationException(errors);
    }
  }
  final rows = await db.customSelect(
    'SELECT t.id AS id, t.number AS number, '
    't.transfer_date AS transfer_date, t.state AS state, '
    't.amount_doc_minor AS amount_doc_minor, t.narration AS narration, '
    // س404 (ب-3): وسم سلسلة التحويلات (ترحيلة v51).
    't.chain_uuid AS chain_uuid, '
    'c.code AS currency_code, '
    'f.name AS from_box_name, u.name AS to_box_name '
    'FROM box_transfers t '
    'JOIN currencies c ON c.id = t.currency_id '
    'JOIN cash_boxes f ON f.id = t.from_box_id '
    'JOIN cash_boxes u ON u.id = t.to_box_id '
    "WHERE t.is_deleted = 0 "
    "AND (?1 = '' OR t.transfer_date >= ?1) "
    "AND (?2 = '' OR t.transfer_date <= ?2) "
    'ORDER BY t.transfer_date DESC, t.id DESC',
    variables: [
      Variable.withString(from),
      Variable.withString(to),
    ],
  ).get();
  return [
    for (final r in rows)
      BoxTransferListRow(
        id: r.data['id'] as int,
        number: r.data['number'] as String,
        transferDate: r.data['transfer_date'] as String,
        state: r.data['state'] as String,
        amountDocMinor: r.data['amount_doc_minor'] as int,
        narration: r.data['narration'] as String?,
        currencyCode: r.data['currency_code'] as String,
        fromBoxName: r.data['from_box_name'] as String,
        toBoxName: r.data['to_box_name'] as String,
        chainUuid: r.data['chain_uuid'] as String?,
      ),
  ];
}

/// س404 (ب-3): كشف سلسلة التحويلات — صفوفها بترتيب أسطرها (بوسمها
/// المشترك حقل chain_uuid — ترحيلة v51) ولا شيء للتحويل المفرد بلا
/// وسم — وسقوط آمن إن غاب التحويل ذاته (صف فارغ — لا استثناء).
Future<List<BoxTransferListRow>> r_transferChainListReport(
    DiqqahDatabase db, int transferId) async {
  final rows = await db.customSelect(
    'SELECT t.id AS id, t.number AS number, '
    't.transfer_date AS transfer_date, t.state AS state, '
    't.amount_doc_minor AS amount_doc_minor, t.narration AS narration, '
    't.chain_uuid AS chain_uuid, '
    'c.code AS currency_code, '
    'f.name AS from_box_name, u.name AS to_box_name '
    'FROM box_transfers t '
    'JOIN currencies c ON c.id = t.currency_id '
    'JOIN cash_boxes f ON f.id = t.from_box_id '
    'JOIN cash_boxes u ON u.id = t.to_box_id '
    'WHERE t.is_deleted = 0 '
    'AND t.chain_uuid = (SELECT chain_uuid FROM box_transfers WHERE id = ?1) '
    'AND t.chain_uuid IS NOT NULL '
    'ORDER BY t.id ASC',
    variables: [Variable.withInt(transferId)],
  ).get();
  return [
    for (final r in rows)
      BoxTransferListRow(
        id: r.data['id'] as int,
        number: r.data['number'] as String,
        transferDate: r.data['transfer_date'] as String,
        state: r.data['state'] as String,
        amountDocMinor: r.data['amount_doc_minor'] as int,
        narration: r.data['narration'] as String?,
        currencyCode: r.data['currency_code'] as String,
        fromBoxName: r.data['from_box_name'] as String,
        toBoxName: r.data['to_box_name'] as String,
        chainUuid: r.data['chain_uuid'] as String?,
      ),
  ];
}

/// صف قائمة تسويات الصناديق للعرض (س-17) — الاتجاه والسبب النصي
/// الإلزامي ظاهران بالصفحة فتُرى مسوغة كل فرق.
Future<List<CashAdjustmentListRow>> r_cashAdjustmentsListReport(DiqqahDatabase db, {
  String? fromText,
  String? toText,
}) async {
  final from = fromText?.trim() ?? '';
  final to = toText?.trim() ?? '';
  if (from.isNotEmpty || to.isNotEmpty) {
    final errors = validateReportRange(from, to);
    if (errors.isNotEmpty) {
      throw ReportValidationException(errors);
    }
  }
  final rows = await db.customSelect(
    'SELECT s.id AS id, s.number AS number, '
    's.adjustment_date AS adjustment_date, s.direction AS direction, '
    's.state AS state, s.reason AS reason, '
    's.amount_doc_minor AS amount_doc_minor, '
    'c.code AS currency_code, b.name AS box_name '
    'FROM cash_adjustments s '
    'JOIN currencies c ON c.id = s.currency_id '
    'JOIN cash_boxes b ON b.id = s.cash_box_id '
    "WHERE s.is_deleted = 0 "
    "AND (?1 = '' OR s.adjustment_date >= ?1) "
    "AND (?2 = '' OR s.adjustment_date <= ?2) "
    'ORDER BY s.adjustment_date DESC, s.id DESC',
    variables: [
      Variable.withString(from),
      Variable.withString(to),
    ],
  ).get();
  return [
    for (final r in rows)
      CashAdjustmentListRow(
        id: r.data['id'] as int,
        number: r.data['number'] as String,
        adjustmentDate: r.data['adjustment_date'] as String,
        direction: r.data['direction'] as String,
        state: r.data['state'] as String,
        reason: r.data['reason'] as String,
        amountDocMinor: r.data['amount_doc_minor'] as int,
        currencyCode: r.data['currency_code'] as String,
        boxName: r.data['box_name'] as String,
      ),
  ];
}

/// كشف الضريبة (الموجة 6 الدفعة 3/ب — D-314 بكلمة المالك «وحساب
/// الضريبة رئيسي واحد... وتفصيلها بالكشوف»): أسطر الفواتير المرحّلة
/// المجسِّدة ضريبةً (النسبة فوق الصفر — عرف D-306: بلا ضريبة لا
/// طبقة فالصفر ليس نسبةً والكشف تفصيل النسب) مجمّعةً (النوع،
/// النسبة) بأساسها الخاضع وضريبته باللقطات المخزنة — والرصيد الدفتري للحساب الرئيسي الواحد 215 بجانبه الدائن يعرض
/// فيطابقه المركز الصافي بنيوياً (كاتباه واحد: الفواتير وحدها تكتبه
/// فالتطابق ضمان البنية لا حساب جديد).
/// س457 (جهوزية القيمة المضافة): المدى الاختياري [fromText..toText] —
/// إقرار القيمة المضافة شهري أو ربع سنوي فالكشف بمدى فترة الإقرار —
/// والرصيد الدفتري ل215 يُحسب داخل المدى ذاته من قيوده المرحّلة
/// (فتطابقه مع المركز الصافي للفترة بنيوي — كاتباه واحد) — وبلا مدى
/// يبقى سلوك الحالة الراهنة الكاملة حرفاً (لا مساس بالقائم).
Future<TaxStatementReport> r_taxStatementReport(DiqqahDatabase db,
    {String? fromText, String? toText}) async {
  final from = fromText?.trim() ?? '';
  final to = toText?.trim() ?? '';
  final dateFilter =
      (from.isEmpty ? '' : " AND i.invoice_date >= '$from'") +
          (to.isEmpty ? '' : " AND i.invoice_date <= '$to'");
  final rows = await db.customSelect(
    "SELECT i.kind AS kind, il.tax_rate AS rate100, "
    'COUNT(DISTINCT i.id) AS invoice_count, '
    'SUM(il.line_total_base_minor) AS base_minor, '
    'SUM(COALESCE(il.tax_base_minor, 0)) AS tax_minor '
    'FROM invoice_lines il JOIN invoices i ON i.id = il.invoice_id '
    "WHERE i.is_deleted = 0 AND i.state IN ('posted', 'paid', 'partially_paid') "
    'AND il.is_deleted = 0 AND il.tax_rate > 0' +
        dateFilter +
        ' '
    'GROUP BY i.kind, il.tax_rate ORDER BY i.kind, il.tax_rate',
  ).get();
  // 215 «الضريبة المستحقة» من بذر الدليل — الكود هو العقد فيُقرأ
  // حياً (والبذر فاحص الفراغ آمن التكرار على كل مسار ترقية/إنشاء).
  final acc215 = await v_accountIdByCodeTx(db, taxPayableAccountCode);
  // بلا مدى: الرصيد الكلي القائم حرفاً — وبمدى: رصيد 215 داخل
  // الفترة من قيوده المرحّلة بعرف الفلترة ذاته (تاريخ القيد =
  // تاريخ مستنده) — **بدائن موجب** بعرف الحساب الالتزامي (جهة
  // computeAccountBalance ذاتها: الرصيد بجهة طبيعته).
  final ledger = (from.isEmpty && to.isEmpty)
      ? await db.accountBalanceOf(acc215)
      : -(await db.customSelect(
              'SELECT COALESCE(SUM(l.debit_minor - l.credit_minor), 0) '
              'AS bal FROM move_lines l JOIN moves m ON m.id = l.move_id '
              "WHERE m.state = 'posted' AND l.account_id = ?"
              ' AND m.date_text >= ? AND m.date_text <= ?',
              variables: [
                Variable.withInt(acc215),
                Variable.withString(from),
                Variable.withString(to),
              ],
            ).getSingle()).data['bal'] as int;
  return TaxStatementReport(
    rows: [
      for (final r in rows)
        TaxStatementRow(
          kindStorage: r.data['kind'] as String,
          rate100: r.data['rate100'] as int,
          baseMinor: r.data['base_minor'] as int,
          taxMinor: r.data['tax_minor'] as int,
          invoiceCount: r.data['invoice_count'] as int,
        ),
    ],
    ledgerBalanceMinor: ledger,
  );
}

// ═══ س331 — قارئتا كشفي الصندوق والمستودع (قرار المالك بس330
// «يمكن إفراده بدفعة لاحقة»): قراءة خالصة فوق ما رُحّل حصراً —
// تاريخ كل حركة تاريخُ مستندها المرحّل بنمط فلتر رصيد ن-36 ذاته
// (لقطة تاريخ الكشف لا تاريخ اليوم)، والحركة اليتيمة بلا مستند
// مرحّل تُدرج بتاريخ ولادتها فلا يُسقط ما لا تاريخ له (رصيد
// متحفظ كما بمعادلة الرصيد القائمة) — وكل كشف خاتمته رصيد سجله
// بعينه لا حساباً موازياً. ═══

/// تاريخ الحركة النقدية — مستندها المرحّل حصراً (أقدم قيد مطابق
/// للمرجع) — وNULL لليتيمة (نفس بنية _cashMovementDateFilter ن-36).
String? _cashMovementDocDate(dynamic r) {
  final raw = r.data['move_date'] as String?;
  if (raw != null && raw.isNotEmpty) return raw;
  return null;
}

/// تاريخ الولادة بالتقويم الميلادي (YYYY-MM-DD) لليتيمة بلا مستند.
String _birthDate(dynamic r) =>
    DateTime.fromMillisecondsSinceEpoch(r.data['created_at'] as int)
        .toIso8601String()
        .substring(0, 10);

/// كشف الصندوق الواحد — كل حركاته النقدية بترتيب الزمن بالرصيد
/// الجاري بعد كل حركة (س7)، وخاتمته رصيد الصندوق بمعادلته حرفاً.
/// الصندوق الغائب برسالته.
Future<BoxStatementReport> r_boxStatementReport(
    DiqqahDatabase db, int boxId) async {
  final boxRow = await db.customSelect(
    'SELECT id, name, opening_balance_base_minor AS opening '
    'FROM cash_boxes WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(boxId)],
  ).get();
  if (boxRow.isEmpty) {
    throw StateError('لا صندوق بالمعرف $boxId');
  }
  final box = boxRow.single;
  final rows = await db.customSelect(
    'SELECT cm.id AS cm_id, cm.kind AS kind, '
    'cm.amount_base_minor AS amount, cm.created_at AS created_at, '
    'cm.ref_doc_type AS ref_doc_type, cm.ref_doc_id AS ref_doc_id, '
    '(SELECT MIN(m.date_text) FROM moves m WHERE '
    "(cm.ref_doc_type = 'import_opening' AND m.id = cm.ref_doc_id) "
    "OR (cm.ref_doc_type <> 'import_opening' "
    'AND m.ref_doc_type = cm.ref_doc_type '
    'AND m.ref_doc_id = cm.ref_doc_id)) AS move_date, '
    "(SELECT number FROM moves WHERE id = cm.ref_doc_id) AS opening_number, "
    'v.number AS voucher_number, v.kind AS voucher_kind, '
    'bt.number AS transfer_number, '
    'ca.number AS adjustment_number, '
    'br.number AS recon_number, '
    'inv.number AS invoice_number, inv.kind AS invoice_kind '
    'FROM cash_movements cm '
    "LEFT JOIN vouchers v ON cm.ref_doc_type = 'voucher' AND v.id = cm.ref_doc_id "
    "LEFT JOIN box_transfers bt ON cm.ref_doc_type = 'box_transfer' AND bt.id = cm.ref_doc_id "
    "LEFT JOIN cash_adjustments ca ON cm.ref_doc_type = 'cash_adjustment' AND ca.id = cm.ref_doc_id "
    "LEFT JOIN bank_reconciliations br ON cm.ref_doc_type = 'bank_reconciliation' AND br.id = cm.ref_doc_id "
    "LEFT JOIN invoices inv ON cm.ref_doc_type = 'invoice' AND inv.id = cm.ref_doc_id "
    'WHERE cm.cash_box_id = ?1 AND cm.is_deleted = 0',
    variables: [Variable.withInt(boxId)],
  ).get();
  final entries = <BoxStatementEntry>[];
  var totalIn = 0;
  var totalOut = 0;
  var running = box.data['opening'] as int;
  final dated = <(String, int, BoxStatementEntry)>[];
  for (final r in rows) {
    final cmId = r.data['cm_id'] as int;
    final isIn = const ['in', 'transfer_in', 'reval_in'].contains(r.data['kind'] as String);
    final amount = r.data['amount'] as int;
    if (isIn) {
      totalIn += amount;
      running += amount;
    } else {
      totalOut += amount;
      running -= amount;
    }
    final docDate = _cashMovementDocDate(r);
    final dateText = docDate ?? _birthDate(r);
    final refType = r.data['ref_doc_type'] as String;
    String docType;
    String? docKind;
    String? docNumber;
    switch (refType) {
      case 'voucher':
        docType = 'voucher';
        docKind = r.data['voucher_kind'] as String?;
        docNumber = r.data['voucher_number'] as String?;
        break;
      case 'box_transfer':
        docType = 'box_transfer';
        docNumber = r.data['transfer_number'] as String?;
        break;
      case 'cash_adjustment':
        docType = 'cash_adjustment';
        docNumber = r.data['adjustment_number'] as String?;
        break;
      case 'bank_reconciliation':
        docType = 'bank_reconciliation';
        docNumber = r.data['recon_number'] as String?;
        break;
      case 'invoice':
        docType = 'invoice';
        docKind = r.data['invoice_kind'] as String?;
        docNumber = r.data['invoice_number'] as String?;
        break;
      case 'import_opening':
        docType = 'opening';
        docNumber = (r.data['opening_number'] as String?) ?? '';
        break;
      default:
        docType = docDate == null ? 'orphan' : refType;
        break;
    }
    dated.add((
      dateText,
      cmId,
      BoxStatementEntry(
        dateText: dateText,
        docType: docType,
        docKind: docKind,
        docNumber: docNumber,
        isIn: isIn,
        amountBaseMinor: amount,
        runningBalanceMinor: running,
      )
    ));
  }
  // ترتيب الزمن: بتاريخ المستند فبترتيب الورود (معرف الحركة مفتاح
  // التسلسل الثاني — فرز Dart غير مستقر فلا يُترك للتقدير).
  dated.sort((a, b) {
    final byDate = a.$1.compareTo(b.$1);
    if (byDate != 0) return byDate;
    return a.$2.compareTo(b.$2);
  });
  entries.addAll(dated.map((e) => e.$3));
  return BoxStatementReport(
    boxId: boxId,
    boxName: box.data['name'] as String,
    openingBalanceBaseMinor: box.data['opening'] as int,
    entries: entries,
    totalInMinor: totalIn,
    totalOutMinor: totalOut,
    closingBalanceMinor: running,
  );
}

/// كشف المستودع الواحد — كل حركات مخزونه بترتيب مستندها بالصنف
/// والكمية والقيمة المخزنة وقت الترحيل، والقيمة الجارية بعدها —
/// وخاتمته قيمة مخزونه من stock_balances بعينها (ثابت المطابقة
/// D-067: رصيد 113 = قيمة المخزون). المستودع الغائب برسالته.
Future<WarehouseStatementReport> r_warehouseStatementReport(
    DiqqahDatabase db, int warehouseId) async {
  final whRow = await db.customSelect(
    'SELECT id, name FROM warehouses WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(warehouseId)],
  ).get();
  if (whRow.isEmpty) {
    throw StateError('لا مستودع بالمعرف $warehouseId');
  }
  final rows = await db.customSelect(
    'SELECT sm.id AS sm_id, sm.qty_base AS qty_base, '
    'sm.from_warehouse_id AS from_wh, sm.to_warehouse_id AS to_wh, '
    'sm.value_base_minor AS value_minor, sm.created_at AS created_at, '
    'sm.ref_doc_type AS ref_doc_type, sm.ref_doc_id AS ref_doc_id, '
    'i.name AS item_name, i.sku AS item_sku, '
    'sr.number AS receipt_number, sr.receipt_date AS receipt_date, '
    'si.number AS issue_number, si.issue_date AS issue_date, '
    'st.number AS transfer_number, st.transfer_date AS transfer_date, '
    'sc.number AS count_number, sc.count_date AS count_date, '
    'asm.number AS assembly_number, asm.assembly_date AS assembly_date, '
    'inv.number AS invoice_number, inv.kind AS invoice_kind, '
    'inv.invoice_date AS invoice_date '
    'FROM stock_moves sm '
    'JOIN items i ON i.id = sm.item_id '
    "LEFT JOIN stock_receipts sr ON sm.ref_doc_type = 'stock_receipt' AND sr.id = sm.ref_doc_id "
    "LEFT JOIN stock_issues si ON sm.ref_doc_type = 'stock_issue' AND si.id = sm.ref_doc_id "
    "LEFT JOIN stock_transfers st ON sm.ref_doc_type = 'stock_transfer' AND st.id = sm.ref_doc_id "
    "LEFT JOIN stock_counts sc ON sm.ref_doc_type = 'stock_count' AND sc.id = sm.ref_doc_id "
    "LEFT JOIN assemblies asm ON sm.ref_doc_type = 'assembly' AND asm.id = sm.ref_doc_id "
    "LEFT JOIN invoices inv ON sm.ref_doc_type = 'invoice' AND inv.id = sm.ref_doc_id "
    'WHERE sm.is_deleted = 0 '
    'AND (sm.from_warehouse_id = ?1 OR sm.to_warehouse_id = ?1)',
    variables: [Variable.withInt(warehouseId)],
  ).get();
  final dated = <(String, int, WarehouseStatementEntry)>[];
  var totalIn = 0;
  var totalOut = 0;
  var running = 0;
  for (final r in rows) {
    final qty = (r.data['qty_base'] as int).abs();
    final value = r.data['value_minor'] as int;
    final toWh = r.data['to_wh'] as int?;
    final isIn = toWh == warehouseId;
    if (isIn) {
      totalIn += value;
      running += value;
    } else {
      totalOut += value;
      running -= value;
    }
    final refType = r.data['ref_doc_type'] as String;
    String dateText;
    String docType;
    String? docKind;
    String? docNumber;
    switch (refType) {
      case 'stock_receipt':
        dateText = r.data['receipt_date'] as String;
        docType = 'stock_receipt';
        docNumber = r.data['receipt_number'] as String?;
        break;
      case 'stock_issue':
        dateText = r.data['issue_date'] as String;
        docType = 'stock_issue';
        docNumber = r.data['issue_number'] as String?;
        break;
      case 'stock_transfer':
        dateText = r.data['transfer_date'] as String;
        docType = 'stock_transfer';
        docNumber = r.data['transfer_number'] as String?;
        break;
      case 'stock_count':
        dateText = r.data['count_date'] as String;
        docType = 'stock_count';
        docNumber = r.data['count_number'] as String?;
        break;
      case 'assembly':
        dateText = r.data['assembly_date'] as String;
        docType = 'assembly';
        docNumber = r.data['assembly_number'] as String?;
        break;
      case 'invoice':
        dateText = r.data['invoice_date'] as String;
        docType = 'invoice';
        docKind = r.data['invoice_kind'] as String?;
        docNumber = r.data['invoice_number'] as String?;
        break;
      default:
        dateText = _birthDate(r);
        docType = 'orphan';
        break;
    }
    dated.add((
      dateText,
      r.data['sm_id'] as int,
      WarehouseStatementEntry(
        dateText: dateText,
        docType: docType,
        docKind: docKind,
        docNumber: docNumber,
        itemLabel: itemDisplayLabel(
            r.data['item_name'] as String, r.data['item_sku'] as String),
        isIn: isIn,
        qtyBase: qty,
        valueBaseMinor: value,
        runningValueMinor: running,
      )
    ));
  }
  // ترتيب الزمن بتاريخ المستند فبترتيب الورود (معرف الحركة مفتاح
  // التسلسل الثاني — فرز Dart غير مستقر فلا يُترك للتقدير).
  dated.sort((a, b) {
    final byDate = a.$1.compareTo(b.$1);
    if (byDate != 0) return byDate;
    return a.$2.compareTo(b.$2);
  });
  final entries = [for (final e in dated) e.$3];
  final balances = await db.customSelect(
    'SELECT COALESCE(SUM(total_value_minor), 0) AS v, '
    'COALESCE(SUM(CASE WHEN qty_base <> 0 OR total_value_minor <> 0 '
    'THEN 1 ELSE 0 END), 0) AS items '
    'FROM stock_balances WHERE warehouse_id = ? AND is_deleted = 0',
    variables: [Variable.withInt(warehouseId)],
  ).getSingle();
  return WarehouseStatementReport(
    warehouseId: warehouseId,
    warehouseName: whRow.single.data['name'] as String,
    entries: entries,
    totalInValueMinor: totalIn,
    totalOutValueMinor: totalOut,
    closingValueMinor: balances.data['v'] as int,
    itemsWithStock: balances.data['items'] as int,
  );
}
