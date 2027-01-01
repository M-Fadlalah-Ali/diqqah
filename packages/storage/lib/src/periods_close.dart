/// عناقيد الفترات والإقفال السنوي (س447 — 8-ج/ج3 بأمر المالك ببدء
/// 8-ج): أجسادها انتقلت من جسد database.dart إلى هنا بنمط ج3/ج4/ج5
/// القائم (عرف §6-4): دوال علوية بمعامل أول `db` من نوع
/// DiqqahDatabase (العامة بسابقة pc_ والخاصة بأسمائها القائمة) —
/// وجسد الصنف يبقي جسور تفويض بالأسماء والتواقيع الحرفية فالسطح
/// والتطبيق لا يتغيران. المخطط مجمّد خلال التقسيم.
library;

import 'dart:convert' show jsonEncode;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart' show Variable, Value, OrderingTerm;
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'engines/vouchers.dart'
    show v_postMoveWithinTx, v_insertMoveDraftWithinTx;

/// صف الفترة (المدى والحالة) — حرس قراءة المستندات والإقفال.
Future<(String, String, String)?> _periodRowTx(DiqqahDatabase db, int periodId) async {
  final rows = await db.customSelect(
    'SELECT start_date_text, end_date_text, state FROM periods '
    'WHERE id = ? AND is_deleted = 0',
    variables: [Variable.withInt(periodId)],
  ).get();
  if (rows.isEmpty) return null;
  final data = rows.first.data;
  return (
    data['start_date_text'] as String,
    data['end_date_text'] as String,
    data['state'] as String,
  );
}

/// مسودات فترة قائمة بكل المستندات القيدية الخمسة (س-20: «تظهر قائمة
/// المستندات المفتوحة (المسودات) في الفترة لطلب حسمها أولاً») — والمسودة
/// بلا رقم فتلقب «مسودة #المعرف» (الترقيم لحظة الترحيل حصراً — 07 §1.9).
Future<List<PeriodDraftInfo>> pc_periodOpenDrafts(DiqqahDatabase db, int periodId) async {
  final row = await _periodRowTx(db, periodId);
  if (row == null) return const <PeriodDraftInfo>[];
  final (startDateText, endDateText, _) = row;
  final rows = await db.customSelect(
    "SELECT 'move' AS doc_type, id, '' AS number, date_text AS doc_date "
    'FROM moves WHERE is_deleted = 0 AND state = '
    "'draft' AND date_text BETWEEN ?1 AND ?2 "
    'UNION ALL '
    "SELECT 'invoice', id, number, invoice_date FROM invoices "
    "WHERE is_deleted = 0 AND state = 'draft' "
    'AND invoice_date BETWEEN ?1 AND ?2 '
    'UNION ALL '
    "SELECT 'voucher', id, number, voucher_date FROM vouchers "
    "WHERE is_deleted = 0 AND state = 'draft' "
    'AND voucher_date BETWEEN ?1 AND ?2 '
    'UNION ALL '
    "SELECT 'box_transfer', id, number, transfer_date FROM box_transfers "
    "WHERE is_deleted = 0 AND state = 'draft' "
    'AND transfer_date BETWEEN ?1 AND ?2 '
    'UNION ALL '
    "SELECT 'cash_adjustment', id, number, adjustment_date "
    'FROM cash_adjustments '
    "WHERE is_deleted = 0 AND state = 'draft' "
    'AND adjustment_date BETWEEN ?1 AND ?2',
    variables: [
      Variable.withString(startDateText),
      Variable.withString(endDateText),
    ],
  ).get();
  return [
    for (final r in rows)
      PeriodDraftInfo(
        docType: r.data['doc_type'] as String,
        docId: r.data['id'] as int,
        label: (r.data['number'] as String).isEmpty
            ? 'مسودة #${r.data['id']}'
            : r.data['number'] as String,
        dateText: r.data['doc_date'] as String,
      ),
  ];
}

/// إقفال فترة (س-20): مسوداتها تُعرض وتُطلب حسمها بتأكيد صريح — رحّلها
/// أو أكّد تركها معلقة لا تُرحَّل حتى الفك — ثم الحالة «مقفلة» وحدث
/// سجل موثق بلقطة المسودات عند القفل (لا مستندات تُمسّ هنا إطلاقاً:
/// المرحّل مجمد أصلاً — 07 §1.3).
Future<void> pc_closePeriod(DiqqahDatabase db, int periodId, {required bool draftsConfirmed}) {
  return db.transaction(() async {
    final row = await _periodRowTx(db, periodId);
    if (row == null) {
      throw StateError('الفترة $periodId غير موجودة');
    }
    final (startDateText, endDateText, state) = row;
    final drafts = await pc_periodOpenDrafts(db, periodId);
    final errors = validatePeriodClose(
      periodId: periodId,
      startDateText: startDateText,
      endDateText: endDateText,
      isOpen: state == 'open',
      openDraftsCount: drafts.length,
      draftsConfirmed: draftsConfirmed,
    );
    if (errors.isNotEmpty) {
      throw PeriodClosingException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await (db.update(db.periods)..where((t) => t.id.equals(periodId))).write(
      PeriodsCompanion(
        state: const Value('closed'),
        updatedAt: Value(now),
      ),
    );
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: now,
        deviceId: await db.deviceId(),
        entityType: 'period',
        entityId: Value(periodId),
        action: 'period_closed',
        payload: await db.sealLogText(jsonEncode(<String, Object?>{
          'period_id': periodId,
          'start_date_text': startDateText,
          'end_date_text': endDateText,
          'open_drafts': [
            for (final d in drafts)
              <String, Object?>{
                'doc_type': d.docType,
                'doc_id': d.docId,
                'label': d.label,
                'date_text': d.dateText,
              },
          ],
        })),
        uuid: const Uuid().v4(),
      ),
    );
  });
}

/// فكُّ الإقفال (س-20/س2): طارئ بسبب نصي إلزامي يوثق في السجل بلقطة
/// «لماذا فُتح» — والتقارير التاريخية لا تتأثر إطلاقاً فمصدرها المرحّل
/// المجمد (D-090 معروض: لقطة «كما قُفل» الختامية مع الإقفال السنوي م2).
Future<void> pc_openPeriod(DiqqahDatabase db, int periodId, {required String reason}) {
  return db.transaction(() async {
    final row = await _periodRowTx(db, periodId);
    if (row == null) {
      throw StateError('الفترة $periodId غير موجودة');
    }
    final (startDateText, endDateText, state) = row;
    // س486 (PE-2): سنة الفترة — المقفلة تمنع الفك برسالة تسمّي العهدة.
    final yearRow = await db.customSelect(
      'SELECT fy.name AS name, fy.state AS ystate FROM fiscal_years fy '
      'JOIN periods p ON p.fiscal_year_id = fy.id WHERE p.id = ?',
      variables: [Variable.withInt(periodId)],
    ).getSingleOrNull();
    final yearName = (yearRow?.data['name'] as String?) ?? '';
    final yearClosed = (yearRow?.data['ystate'] as String?) == 'closed';
    final errors = validatePeriodOpen(
      periodId: periodId,
      isClosed: state == 'closed',
      reason: reason,
      yearClosed: yearClosed,
      yearName: yearName,
    );
    if (errors.isNotEmpty) {
      throw PeriodClosingException(errors);
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await (db.update(db.periods)..where((t) => t.id.equals(periodId))).write(
      PeriodsCompanion(state: const Value('open'), updatedAt: Value(now)),
    );
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: now,
        deviceId: await db.deviceId(),
        entityType: 'period',
        entityId: Value(periodId),
        action: 'period_opened',
        payload: await db.sealLogText(jsonEncode(<String, Object?>{
          'period_id': periodId,
          'start_date_text': startDateText,
          'end_date_text': endDateText,
          'reopen_reason': reason,
        })),
        uuid: const Uuid().v4(),
      ),
    );
  });
}

/// قراءة أرصدة الحسابات الورقية حتى تاريخ ما (مجمّعةً من المرحّل) —
/// مصدر الخطة النقية، والصياغة بالمجال لا هنا (نمط س-50).
Future<List<YearCloseAccountBalance>> _yearCloseBalancesUntil(DiqqahDatabase db, 
    String endDateText) async {
  // ن-01 (س321): الرصيد من المرحّل الصافي حصراً — الشرطان داخل
  // تجميع فرعي يرشّح قبل الجمع (posted + غير محذوف + داخل النطاق)
  // لا داخل ON لـ LEFT JOIN فلا يُرشِّحان شيئاً (علة الأصل).
  final rows = await db.customSelect(
    'SELECT a.id AS id, a.code AS code, a.name AS name, a.type AS type, '
    'a.normal_side AS normal_side, a.is_leaf AS is_leaf, '
    'COALESCE(b.debit_minor, 0) AS debit_minor, '
    'COALESCE(b.credit_minor, 0) AS credit_minor '
    'FROM accounts a '
    'LEFT JOIN ('
    'SELECT l.account_id AS account_id, '
    'SUM(l.debit_minor) AS debit_minor, '
    'SUM(l.credit_minor) AS credit_minor '
    'FROM move_lines l '
    'JOIN moves m ON m.id = l.move_id '
    'WHERE m.state = \'posted\' AND m.is_deleted = 0 '
    'AND l.is_deleted = 0 AND m.date_text <= ?1 '
    'GROUP BY l.account_id'
    ') b ON b.account_id = a.id '
    'ORDER BY a.code',
    variables: [Variable.withString(endDateText)],
  ).get();
  return [
    for (final r in rows)
      YearCloseAccountBalance(
        accountId: r.data['id'] as int,
        code: r.data['code'] as String,
        name: r.data['name'] as String,
        type: AccountType.values.byName(r.data['type'] as String),
        normalSide: NormalSide.values.byName(r.data['normal_side'] as String),
        isLeaf: (r.data['is_leaf'] as int) != 0,
        debitMinor: r.data['debit_minor'] as int,
        creditMinor: r.data['credit_minor'] as int,
      ),
  ];
}

/// ن-30 (س323): أرصدة الأطراف على حسابات السيطرة حتى تاريخ الإقفال —
/// مجمّعةً من المرحّل الصافي حصراً (عرف ن-01 نفسه) بالتجميع المركّب
/// (حساب، طرف، عملة): الأساسي بجانبيه وصافي عملة السطر الموقَّع
/// (موجب مدين وسالب دائن). المجموعة بلا طرف (party_id IS NULL) تحمل
/// البقايا فلا يضيع متبقٍ على حساب السيطرة، وتُفتح سطراً مجملًا.
Future<List<YearClosePartyBalance>> _yearClosePartyBalancesUntil(DiqqahDatabase db, 
    String endDateText) async {
  final rows = await db.customSelect(
    'SELECT l.account_id AS account_id, l.party_id AS party_id, '
    'l.currency_id AS currency_id, '
    'SUM(l.debit_minor) AS debit_minor, '
    'SUM(l.credit_minor) AS credit_minor, '
    'SUM(CASE WHEN l.debit_minor > 0 THEN 1 ELSE -1 END * '
    'COALESCE(l.amount_minor, l.debit_minor + l.credit_minor)) '
    'AS doc_net_minor '
    'FROM move_lines l '
    'JOIN moves m ON m.id = l.move_id '
    "WHERE m.state = 'posted' AND m.is_deleted = 0 "
    'AND l.is_deleted = 0 AND m.date_text <= ?1 '
    'AND l.party_id IS NOT NULL '
    'AND l.account_id IN (SELECT id FROM accounts WHERE code IN '
    "('112', '211')) "
    'GROUP BY l.account_id, l.party_id, l.currency_id '
    'UNION ALL '
    'SELECT l.account_id AS account_id, NULL AS party_id, '
    'l.currency_id AS currency_id, '
    'SUM(l.debit_minor) AS debit_minor, '
    'SUM(l.credit_minor) AS credit_minor, '
    'SUM(CASE WHEN l.debit_minor > 0 THEN 1 ELSE -1 END * '
    'COALESCE(l.amount_minor, l.debit_minor + l.credit_minor)) '
    'AS doc_net_minor '
    'FROM move_lines l '
    'JOIN moves m ON m.id = l.move_id '
    "WHERE m.state = 'posted' AND m.is_deleted = 0 "
    'AND l.is_deleted = 0 AND m.date_text <= ?1 '
    'AND l.party_id IS NULL '
    'AND l.account_id IN (SELECT id FROM accounts WHERE code IN '
    "('112', '211')) "
    'GROUP BY l.account_id, l.currency_id',
    variables: [Variable.withString(endDateText)],
  ).get();
  return [
    for (final r in rows)
      YearClosePartyBalance(
        accountId: r.data['account_id'] as int,
        partyId: r.data['party_id'] as int?,
        currencyId: r.data['currency_id'] as int,
        baseDebitMinor: r.data['debit_minor'] as int,
        baseCreditMinor: r.data['credit_minor'] as int,
        docNetMinor: r.data['doc_net_minor'] as int,
      ),
  ];
}

/// جمع أخطاء الإقفال السنوي — مشترك بين المعاينة والتنفيذ فلا يُرى
/// ما لا يُنفذ ولا يُنفذ ما لم يُرَ (نمط المعاينة D-183).
Future<(List<YearCloseValidationError>, FiscalYear, List<Period>)>
    _collectYearCloseErrors(DiqqahDatabase db, int fiscalYearId) async {
  final yearRows = await (db.select(db.fiscalYears)
        ..where((t) => t.id.equals(fiscalYearId)))
      .get();
  if (yearRows.isEmpty) {
    throw StateError('لا سنة مالية بالمعرف $fiscalYearId');
  }
  final year = yearRows.single;
  final yearPeriods = await (db.select(db.periods)
        ..where((t) => t.fiscalYearId.equals(fiscalYearId))
        ..orderBy([(t) => OrderingTerm.asc(t.startDateText)]))
      .get();
  final errors = <YearCloseValidationError>[];
  if (year.state == 'closed') {
    errors.add(FiscalYearAlreadyClosed(year.name));
  }
  final openCount = yearPeriods.where((p) => p.state == 'open').length;
  if (openCount > 0) {
    errors.add(YearHasOpenPeriods(year.name, openCount));
  }
  final nextName =
      (int.parse(year.name) + 1).toString();
  final nextRows = await (db.select(db.fiscalYears)
        ..where((t) => t.name.equals(nextName)))
      .get();
  if (nextRows.isNotEmpty) {
    errors.add(NextFiscalYearExists(nextName));
  }
  final index = LedgerAccountIndex.build(await db.allLedgerAccounts());
  if (index.byCode('332') == null) {
    errors.add(const YearCloseAccountMissing('332'));
  }
  if (index.byCode('331') == null) {
    errors.add(const YearCloseAccountMissing('331'));
  }
  return (errors, year, yearPeriods);
}

/// معاينة الإقفال السنوي — قراءة خالصة: الحالة والفترات والميزان
/// والخطة الكاملة (س-21: «مراجعة ميزان المراجعة والنتيجة قبلية») —
/// والخطة تُحسب دائماً ولو كانت الفترات مفتوحة فالمراجعة قبلية أول
/// خطوة، أما الجاهزية فأخطاء الرفض هي التي تحكمها ([YearClosePreview.isReady]).
Future<YearClosePreview> pc_fiscalYearClosePreview(DiqqahDatabase db, int fiscalYearId) async {
  final (errors, year, yearPeriods) =
      await _collectYearCloseErrors(db, fiscalYearId);
  final balances = await _yearCloseBalancesUntil(db, year.endDateText);
  final index = LedgerAccountIndex.build(await db.allLedgerAccounts());
  final plan = buildYearClosePlan(
    balances: balances,
    resultAccountId: index.byCode('332')!.id,
    retainedAccountId: index.byCode('331')!.id,
    // ن-48 (س-أ2): المسحوبات تُقفل سنوياً إلى 331 (لا رصيداً دائراً).
    drawingsAccountId: index.byCode('321')?.id,
    // ن-30: أسطر الأطراف بعملاتها بدل السطر المجمل على 112/211.
    partyBalances:
        await _yearClosePartyBalancesUntil(db, year.endDateText),
  );
  return YearClosePreview(
    yearName: year.name,
    startDateText: year.startDateText,
    endDateText: year.endDateText,
    yearClosed: year.state == 'closed',
    periodsCount: yearPeriods.length,
    openPeriodsCount: yearPeriods.where((p) => p.state == 'open').length,
    trialTotals: await db.trialBalanceTotalsOf(),
    plan: plan,
  );
}

/// تنفيذ الإقفال السنوي (س-21/F-077) — معاملة ذرية واحدة:
/// (1) قيد إغلاق الإيرادات: كل إيرادٍ يُصفَّر بالجانب المعاكس لرصيده /
/// 332 يقابله. (2) قيد إغلاق المصروفات: 332 مدين / كل مصروفٍ يُصفَّر.
/// (3) قيد الصافي: ربح 332 مدين / 331 دائن (خسارة بالعكس، صفر بلا
/// قيد). (4) بذر السنة التالية بفتراتها الشهرية المفتوحة. (5) قيد
/// الافتتاحية عليها بأرصدة الحسابات الميزانية — والنتيجة قدمت إلى
/// 331 فدخلت ضمنها. (6) السنة «مقفلة» وحدث سجل موثق باللقطة الكاملة.
Future<YearCloseResult> pc_fiscalYearClose(DiqqahDatabase db, int fiscalYearId) {
  return db.transaction(() async {
    final (errors, year, yearPeriods) =
        await _collectYearCloseErrors(db, fiscalYearId);
    if (errors.isNotEmpty) {
      throw YearCloseException(errors);
    }
    final index = LedgerAccountIndex.build(await db.allLedgerAccounts());
    final resultAccount = index.byCode('332')!;
    final retainedAccount = index.byCode('331')!;
    final plan = buildYearClosePlan(
      balances: await _yearCloseBalancesUntil(db, year.endDateText),
      resultAccountId: resultAccount.id,
      retainedAccountId: retainedAccount.id,
      // ن-48 (س-أ2): المسحوبات تُقفل سنوياً إلى 331 (لا رصيداً دائراً).
      drawingsAccountId: index.byCode('321')?.id,
      // ن-30: أسطر الأطراف بعملاتها بدل السطر المجمل على 112/211.
      partyBalances:
          await _yearClosePartyBalancesUntil(db, year.endDateText),
    );
    final generalRows = await (db.select(db.journals)
          ..where((t) => t.code.equals('general')))
        .get();
    if (generalRows.isEmpty) {
      throw StateError('دفتر القيد العام غائب عن البذر');
    }
    final generalJournalId = generalRows.single.id;
    final now = DateTime.now().millisecondsSinceEpoch;

    Future<int> postEngineMove({
      required String dateText,
      required String narration,
      required List<YearCloseLine> accountLines,
      required YearCloseLine? resultLine,
      bool bypass = false,
      String refType = 'fiscal_year',
    }) async {
      // ن-30 (س323): أسطر التفصيل تحمل طرفها وعملتها ومبلغها بلقطة
      // سعرها الفعّالة — فتنتقل ذمم الأطراف إلى السنة الجديدة قائمة.
      final lines = <MoveLineDraft>[
        for (final l in accountLines)
          MoveLineDraft(
            accountId: l.accountId,
            debitMinor: l.debitMinor,
            creditMinor: l.creditMinor,
            partyId: l.partyId,
            currencyId: l.currencyId,
            amountMinor: l.amountMinor,
            fxRate: l.fxRate,
          ),
        if (resultLine != null)
          MoveLineDraft(
            accountId: resultLine.accountId,
            debitMinor: resultLine.debitMinor,
            creditMinor: resultLine.creditMinor,
          ),
      ];
      final moveId = await v_insertMoveDraftWithinTx(db, MoveDraft(
        journalId: generalJournalId,
        dateText: dateText,
        narration: narration,
        refDocType: refType,
        refDocId: fiscalYearId,
        lines: lines,
      ));
      return v_postMoveWithinTx(db, 
        moveId,
        sequenceKind: ledgerMoveSequenceKind,
        bypassClosedPeriod: bypass,
      );
    }

    // (1) إغلاق الإيرادات — 332 يستقبل صافيها دائناً (وبالنادر مديناً
    // إن غلبته العكسية 42)، وصفرُ الصافي مع وجود أسطرٍ يعني تعادلها
    // داخلياً فلا سطر لـ332 أصلاً — والقيد متوازن بالبناء في الحالين.
    YearCloseLine? incomeCounterpart;
    if (plan.incomeTotalMinor > 0) {
      incomeCounterpart = YearCloseLine(
          accountId: resultAccount.id, creditMinor: plan.incomeTotalMinor);
    } else if (plan.incomeTotalMinor < 0) {
      incomeCounterpart = YearCloseLine(
          accountId: resultAccount.id,
          debitMinor: -plan.incomeTotalMinor);
    }
    final incomeMoveId = plan.incomeLines.isEmpty
        ? null
        : await postEngineMove(
            dateText: year.endDateText,
            narration: 'إغلاق إيرادات سنة ${year.name}',
            accountLines: plan.incomeLines,
            resultLine: incomeCounterpart,
            bypass: true,
          );

    // (2) إغلاق المصروفات — 332 مدين بصافيها (ودائناً إن غلبت العكسية
    // 53) — والقيد متوازن بالبناء.
    YearCloseLine? expenseCounterpart;
    if (plan.expenseTotalMinor > 0) {
      expenseCounterpart = YearCloseLine(
          accountId: resultAccount.id, debitMinor: plan.expenseTotalMinor);
    } else if (plan.expenseTotalMinor < 0) {
      expenseCounterpart = YearCloseLine(
          accountId: resultAccount.id,
          creditMinor: -plan.expenseTotalMinor);
    }
    final expenseMoveId = plan.expenseLines.isEmpty
        ? null
        : await postEngineMove(
            dateText: year.endDateText,
            narration: 'إغلاق مصروفات سنة ${year.name}',
            accountLines: plan.expenseLines,
            resultLine: expenseCounterpart,
            bypass: true,
          );

    // (3) الصافي إلى 331 — ربح 332 مدين/331 دائن والخسارة بالعكس.
    int? netMoveId;
    if (plan.netResultMinor != 0) {
      final isProfit = plan.netResultMinor > 0;
      final amount = plan.netResultMinor.abs();
      netMoveId = await postEngineMove(
        dateText: year.endDateText,
        narration:
            'نقل نتيجة سنة ${year.name} (${isProfit ? 'ربح' : 'خسارة'}) '
            'إلى الأرباح المحتجزة',
        accountLines: [
          isProfit
              ? YearCloseLine(
                  accountId: retainedAccount.id, creditMinor: amount)
              : YearCloseLine(
                  accountId: retainedAccount.id, debitMinor: amount),
        ],
        resultLine: isProfit
            ? YearCloseLine(
                accountId: resultAccount.id, debitMinor: amount)
            : YearCloseLine(
                accountId: resultAccount.id, creditMinor: amount),
        bypass: true,
      );
    }

    // (3-ب) ن-48 (س-أ2 — قرار المالك): إقفال المسحوبات إلى الأرباح
    // المحتجزة — رصيد المسحوبات يُصفَّر دائناً و331 مدينٌ مقابله، فلا
    // تدخل الافتتاحية رصيداً دائراً ولا يُقفل شططاً في رأس المال
    // (ترجيحه المحاسبي المعروض عليه: الإقفال السنوي العرف في 331).
    int? drawingsMoveId;
    if (plan.drawingsLines.isNotEmpty) {
      final drawingsLine = plan.drawingsLines.single;
      final amount = plan.drawingsTotalMinor.abs();
      drawingsMoveId = await postEngineMove(
        dateText: year.endDateText,
        narration: 'إقفال مسحوبات سنة ${year.name} إلى الأرباح المحتجزة',
        accountLines: [drawingsLine],
        resultLine: plan.drawingsTotalMinor > 0
            ? YearCloseLine(
                accountId: retainedAccount.id, debitMinor: amount)
            : YearCloseLine(
                accountId: retainedAccount.id, creditMinor: amount),
        bypass: true,
      );
    }

    // (4) بذر السنة التالية بفتراتها الشهرية المفتوحة (D-068).
    final nextYear = int.parse(year.name) + 1;
    final nextYearId = await db.into(db.fiscalYears).insert(
      FiscalYearsCompanion.insert(
        name: nextYear.toString(),
        startDateText: '$nextYear-01-01',
        endDateText: '$nextYear-12-31',
        state: 'open',
        uuid: const Uuid().v4(),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    for (var month = 1; month <= 12; month++) {
      final mm = month.toString().padLeft(2, '0');
      final lastDay = DateTime(nextYear, month + 1, 0).day;
      await db.into(db.periods).insert(
        PeriodsCompanion.insert(
          fiscalYearId: nextYearId,
          startDateText: '$nextYear-$mm-01',
          endDateText: '$nextYear-$mm-${lastDay.toString().padLeft(2, '0')}',
          state: 'open',
          uuid: const Uuid().v4(),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    }

    // (5) افتتاحية السنة الجديدة — بسنة مفتوحة فترحَّل بالمسار العادي
    // بلا أي استثناء، و332 مستبعدة (صفر بعد الصافي) — ومرجعها المميز
    // fiscal_year_opening كي تعرفه قراءة الميزانية وتتأسس منه بعد
    // الإقفال (قيود الإغلاق الثلاثة بمرجع fiscal_year وحدها لا تُعتبر
    // افتتاحاً).
    int? openingMoveId;
    if (plan.openingLines.isNotEmpty) {
      openingMoveId = await postEngineMove(
        dateText: '$nextYear-01-01',
        narration: 'قيد افتتاح سنة $nextYear',
        accountLines: plan.openingLines,
        resultLine: null,
        refType: 'fiscal_year_opening',
      );
    }

    // (6) السنة «مقفلة» وحدث سجل موثق باللقطة الكاملة (07 §2.3).
    await (db.update(db.fiscalYears)..where((t) => t.id.equals(fiscalYearId)))
        .write(FiscalYearsCompanion(
      state: const Value('closed'),
      updatedAt: Value(now),
    ));
    await db.into(db.events).insert(
      EventsCompanion.insert(
        eventAt: now,
        deviceId: await db.deviceId(),
        entityType: 'fiscal_year',
        entityId: Value(fiscalYearId),
        action: 'fiscal_year_closed',
        payload: await db.sealLogText(jsonEncode(<String, Object?>{
          'year_name': year.name,
          'start_date_text': year.startDateText,
          'end_date_text': year.endDateText,
          'income_total_minor': plan.incomeTotalMinor,
          'expense_total_minor': plan.expenseTotalMinor,
          'net_result_minor': plan.netResultMinor,
          'income_move_id': incomeMoveId,
          'expense_move_id': expenseMoveId,
          'net_move_id': netMoveId,
          'drawings_move_id': drawingsMoveId,
          'opening_move_id': openingMoveId,
          'next_year_id': nextYearId,
          'periods_closed': yearPeriods.length,
        })),
        uuid: const Uuid().v4(),
      ),
    );
    return YearCloseResult(
      yearName: year.name,
      nextYearName: nextYear.toString(),
      closingMoveIds: [
        if (incomeMoveId != null) incomeMoveId,
        if (expenseMoveId != null) expenseMoveId,
        if (netMoveId != null) netMoveId,
        // ن-48 (س-أ2): قيد إقفال المسحوبات رابع قيود الإغلاق.
        if (drawingsMoveId != null) drawingsMoveId,
      ],
      openingMoveId: openingMoveId,
      netResultMinor: plan.netResultMinor,
      nextYearId: nextYearId,
    );
  });
}
