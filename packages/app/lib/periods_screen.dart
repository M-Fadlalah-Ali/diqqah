import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'auto_backup_prefs.dart';
import 'backup_center.dart';
import 'dq_log.dart';
import 'app_theme.dart';
import 'l10n/app_strings.dart';
import 'reports_screen.dart' show formatMinorAmount;

/// شاشة الفترات والإقفال — س-85 من دفعة (6-ب): الإقفال يعرض قائمة مسودات
/// الفترة لطلب الحسم بتأكيد صريح (س-20: «ترحيلها أو تركها معلقة لا تُرحَّل
/// حتى الفك»)، والفك طارئ بسبب نصي إلزامي يوثق في السجل (س2).
///
/// الإقفال صلاحية مدير حصراً (07 §1.5) — وتنفيذ الصلاحية بطبقة الواجهة
/// إفصاحاً معروضاً (D-090/D-092): شاشة الأدوار الكاملة تليها، والمحرك
/// نفسه يوثق من قفل وفكَّ ولماذا بلقطة السجل بغض النظر عن الشاشة.
class PeriodsScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const PeriodsScreen({super.key, required this.db});

  @override
  State<PeriodsScreen> createState() => _PeriodsScreenState();
}

class _PeriodsScreenState extends State<PeriodsScreen> {

  late Future<List<PeriodInfo>> _future;

  /// نشرة أعلى القائمة بعد كل نجاح — رسالة ثابتة لا مؤقتات خفية (درس
  /// مؤقتات Snackbar معلقة بتاريخ س22..س25).
  String? _notice;

  @override
  void initState() {
    super.initState();
    _future = widget.db.ledgerPeriods();
  }

  void _reload() {
    // بأقواس لا سهم: السهم يرجع Future من setState فيرمي استثناء (فشل CI
    // الجولة الأولى لدفعة 6-ب — 2026-10-31)
    setState(() {
      _future = widget.db.ledgerPeriods();
    });
  }

  Future<void> _closePeriod(PeriodInfo period) async {
    final drafts = await widget.db.periodOpenDrafts(period.id);
    if (!mounted) return;
    var confirmed = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
              S.periodsCloseConfirm(period.startDateText, period.endDateText)),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                if (drafts.isEmpty)
                        Text(
                      S.periodsNoOpenDrafts)
                else ...[
                  Text(S.periodsUndecidedDraft(drafts.length)),
                  for (final draft in drafts)
                    ListTile(
                      dense: true,
                      title: Text(draft.label),
                      subtitle: Text('${draft.docType} · ${draft.dateText}'),
                    ),
                  CheckboxListTile(
                    value: confirmed,
                    onChanged: (value) =>
                        setDialogState(() => confirmed = value ?? false),
                    title:       Text(S.periodsLeavePendingHint),
                  ),
                ],
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error!,
                      style: TextStyle(
                          color: Theme.of(dialogContext).colorScheme.error),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child:       Text(S.stockCountCancelShort),
            ),
            FilledButton(
              onPressed: (drafts.isEmpty || confirmed)
                  ? () async {
                      try {
                        await widget.db.closePeriod(
                          period.id,
                          draftsConfirmed:
                              drafts.isEmpty ? true : confirmed,
                        );
                        if (!dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        if (!mounted) return;
                        setState(() {
                          _notice =
                              S.periodsClosedDone(period.startDateText, period.endDateText);
                        });
                        _reload();
                      } on PeriodClosingException catch (e) {
                        await dqLog(widget.db, e, context: 'period.close');
                        setDialogState(() => error =
                            '${e.errors.map(describePeriodClosingValidationError).join(S.periodsJoinSemicolon)}'
                            '${dqTag(e)}');
                      }
                    }
                  : null,
              child:       Text(S.periodsCloseTitle),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPeriod(PeriodInfo period) async {
    final reasonController = TextEditingController();
    // س486 (PE-2): الإفصاح قبل المحاولة — فترة بسنة مقفلة يُقال حالها
    // بالحوار نفسه (والمحرك يرفضها برسالته الصادقة رفضاً نهائياً).
    final yearState = await widget.db.customSelect(
      'SELECT name, state FROM fiscal_years WHERE id = ?',
      variables: [Variable.withInt(period.fiscalYearId)],
    ).getSingleOrNull();
    final yearClosed = (yearState?.data['state'] as String?) == 'closed';
    String? error;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
              S.periodsReopenConfirm(period.startDateText, period.endDateText)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (yearClosed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    S.periodsReopenYearClosedNote,
                    style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error),
                  ),
                ),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration:       InputDecoration(
                  labelText: S.periodsReopenReason,
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    error!,
                    style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child:       Text(S.stockCountCancelShort),
            ),
            FilledButton(
              onPressed: () async {
                final reason = reasonController.text.trim();
                if (reason.isEmpty) {
                  setDialogState(() => error =
                      S.periodsReopenNote);
                  return;
                }
                try {
                  await widget.db.openPeriod(period.id, reason: reason);
                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  if (!mounted) return;
                  setState(() {
                    _notice = S.periodsReopenedDone(period.startDateText, period.endDateText);
                  });
                  _reload();
                } on PeriodClosingException catch (e) {
                  await dqLog(widget.db, e, context: 'period.open');
                  setDialogState(() => error =
                      '${e.errors.map(describePeriodClosingValidationError).join(S.periodsJoinSemicolon)}'
                      '${dqTag(e)}');
                }
              },
              child:       Text(S.periodsReopenTitle),
            ),
          ],
        ),
      ),
    );
  }

  /// س442 (بند الدولرة الثاني): معاينة إعادة تقييم العملات ثم ترحيلها
  /// بيد صريحة — قرار الجلسة التاسعة/السؤال 3 «زر مع معاينة»: لكل عملة
  /// أجنبية بآخر سعر مسجل أسطر معاينتها (السعر وتاريخه والصافي باتجاهه
  /// على 44/55) — وبلا فروق لا زر ترحيل.
  Future<void> _openFxReval() async {
    var posted = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialog) => AlertDialog(
          title: Text(S.fxRevalTitle),
          content: SizedBox(
            width: 420,
            child: FutureBuilder<List<FxRevalCurrencyReport>>(
              future: widget.db.fxRevaluationPreview(),
              builder: (dialogContext, snapshot) {
                if (!snapshot.hasData) {
                  return const SizedBox(
                      height: 96,
                      child: Center(child: CircularProgressIndicator()));
                }
                final reports = snapshot.data!;
                final children = <Widget>[
                  for (final r in reports)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.hasRate
                                ? S.fxRevalRateLine(
                                    r.code,
                                    displayRateToBase(r.rateToBase!),
                                    r.rateDate)
                                : S.fxRevalNoRate(r.code),
                            style:
                                Theme.of(dialogContext).textTheme.bodyMedium,
                          ),
                          if (r.hasRate)
                            Text(
                              r.netDebitMinor > 0
                                  ? S.fxRevalGainLine(formatMinorAmount(
                                      r.netDebitMinor))
                                  : (r.netDebitMinor < 0
                                      ? S.fxRevalLossLine(formatMinorAmount(
                                          -r.netDebitMinor))
                                      : S.fxRevalEmpty),
                              style: Theme.of(dialogContext)
                                  .textTheme
                                  .bodySmall,
                            ),
                        ],
                      ),
                    ),
                ];
                if (children.isEmpty) {
                  children.add(Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(S.fxRevalEmpty,
                        style: Theme.of(dialogContext).textTheme.bodySmall),
                  ));
                }
                return SingleChildScrollView(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: children));
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(S.cancelAction),
            ),
            if (!posted)
              FilledButton(
                onPressed: () async {
                  final ids = await widget.db.postFxRevaluation();
                  if (!dialogContext.mounted) return;
                  setDialog(() => posted = true);
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text(S.fxRevalPostedDone(ids.length))));
                },
                child: Text(S.fxRevalPost),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:       Text(S.periodsTitle), actions: [
        // س442: زر إعادة تقييم العملات — معاينة بيد صريحة قبل الترحيل.
        TextButton.icon(
          onPressed: _openFxReval,
          icon: const Icon(Icons.currency_exchange_outlined),
          label: Text(S.fxRevalTitle),
        ),
        // الدفعة 32 (تاسعة م2): الإقفال السنوي — س-21/F-077/D-068:
        // شاشة نهاية السنة بالمعاينة والتأكيد الصريح.
        TextButton.icon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => YearCloseScreen(db: widget.db),
            ),
          ),
          icon: const Icon(Icons.event_available_outlined),
          label:       Text(S.periodsYearlyClose),
        ),
      ]),
      body: DiqqahAdaptiveCenter(child: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                S.periodsPermissionsNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
          if (_notice != null)
            Card(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_notice!),
              ),
            ),
          Expanded(
            child: FutureBuilder<List<PeriodInfo>>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final periods = [...snapshot.data!]
                  ..sort((a, b) =>
                      a.startDateText.compareTo(b.startDateText));
                return ListView(
                  children: [
                    for (final period in periods)
                      ListTile(
                        title: Text(
                            S.periodsRange(period.startDateText, period.endDateText)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(period.isOpen ? S.periodsOpenBadge : S.periodsClosedBadge),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () => period.isOpen
                                  ? _closePeriod(period)
                                  : _openPeriod(period),
                              child: Text(period.isOpen
                                  ? S.periodsCloseAction
                                  : S.periodsReopenAction),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      )),
    );
  }
}

/// شاشة الإقفال السنوي — الدفعة 32 (تاسعة م2) على نص س-21/F-077 حرفاً:
/// «مراجعة ميزان المراجعة والنتيجة قبلية؛ تأكيد الإقفال بعد إقفال كل
/// فترات السنة» — المعاينة كلها قراءة (D-183: ما يُرى هو ما سينفذ)
/// وبأخطاء الرفض ظاهرة، والتنفيذ بتأكيد صريح فتُرحَّل قيود الإغلاق
/// الثلاثة وافتتاحية السنة الجديدة عبر المحرك الموحد، والسنة «مقفلة»
/// ولا ترحيل فيها أبداً — والإقفال صلاحية مدير حصراً (07 §1.5) بتنفيذ
/// الصلاحية بطبقة الواجهة إفصاحاً (D-090).
class YearCloseScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const YearCloseScreen({super.key, required this.db});

  @override
  State<YearCloseScreen> createState() => _YearCloseScreenState();
}

class _YearCloseScreenState extends State<YearCloseScreen> {
  /// س482 (PE-3): حارس انشغال الإقفال السنوي — نقرتان كانتا تطلقان نسختين
  /// حدثيتين ومحاولتي إقفال معاً.
  bool _busy = false;
  late Future<YearClosePreview> _future;
  bool _confirmed = false;
  String? _notice;
  String? _resultSummary;

  @override
  void initState() {
    super.initState();
    // معرّف السنة المفتوحة الأخيرة — الإقفال يبدأ منها دائماً (البذر
    // سنة واحدة والافتتاحية تضيف التالية فالآخرة هي مرشحة الإقفال).
    _future = _latestOpenYearId().then((id) => widget.db.fiscalYearClosePreview(id));
  }

  /// معرّف السنة الأخيرة المفتوحة.
  Future<int> _latestOpenYearId() async {
    final rows = await widget.db.customSelect(
      "SELECT id FROM fiscal_years WHERE state = 'open' "
      'ORDER BY id DESC LIMIT 1',
    ).get();
    return rows.first.data['id'] as int;
  }

  void _reload() {
    if (_resultSummary != null) {
      // بعد الإقفال: الصفحة تعرض النتيجة وحدها حتى الخروج — لا معاينة
      // بعد الإقفال (الإقفال مرة واحدة ولا سنة مفتوحة قابلة للمعاينة).
      return;
    }
    setState(() {
      _future = _latestOpenYearId()
          .then((id) => widget.db.fiscalYearClosePreview(id));
    });
  }

  Future<void> _executeClose() async {
    // س482 (PE-3): حارس الانشغال — نقرتان كانتا تطلقان نسختين حدثيتين
    // ومحاولتي إقفال معاً.
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _doExecuteClose();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _doExecuteClose() async {
    // تكليف 2026-11-13 §2: نسخة حدثية (بيانات+مرفقات، آخر 5) قبل
    // الإقفال — شبكة الأمان ضد عطل إقفال يظهر لاحقاً؛ ثم سنوية دائمة
    // (بيانات+مرفقات) بعد نجاحه — أرشيف السنة المقفلة، مع رسالة تنبيه
    // بنقلها خارج الجهاز (قرارك: تنبيه بلا متابعة). المركز غائب في
    // الاختبارات المحقونة فتجري الإقفالات بلا نسخ — سلوك محقون صريح.
    final center = BackupCenter.instance;
    center?.pause();
    try {
      if (center != null) {
        final event = await center.createYearCloseEventBackup();
        if (event == null && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                content: Text(
                    S.periodsSnapshotFailedNote)),
          );
        }
      }
      final yearId = await _latestOpenYearId();
      final result = await widget.db.fiscalYearClose(yearId);
      if (!mounted) return;
      setState(() {
        _notice = null;
        _confirmed = false;
        _resultSummary =
            S.periodsYearClosedDone(result.yearName, result.netResultMinor >= 0 ? S.periodsProfitWord : S.periodsLossWord, result.netResultMinor.abs(), result.closingMoveIds.length, result.openingMoveId == null ? S.periodsNoOpening : S.periodsHasOpening, result.nextYearName);
      });
      _reload();
      // السنوية بعد نجاح الإقفال حصراً — أرشيف السنة بمقعدها الأخير.
      // س233 (D-232 — المرحلة أ/3): الخانة السنوية المتقدمة ببطاقة
      // النسخ الآلي تحكمها وحدها (والحدثية قبل الإقفال شبكة أمان فوقها
      // لا تُمس بهذه الخانة أبداً).
      if (center != null && autoBackupAnnualAtClose.value) {
        final annual = await center.createAnnualBackup();
        if (annual != null && mounted) {
          await showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              title:       Text(S.periodsYearlySnapshot),
              content: Text(
                  S.periodsYearlySnapshotDone(result.yearName)),
              actions: [
                FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child:       Text(S.periodsDoneAction)),
              ],
            ),
          );
        }
      }
    } on YearCloseException catch (e) {
      await dqLog(widget.db, e, context: 'year.close');
      if (!mounted) return;
      setState(() {
        _notice =
            '${e.errors.map(describeYearCloseValidationError).join(S.periodsJoinSemicolon)}'
            '${dqTag(e)}';
      });
      _reload();
    } finally {
      // §8-5: إيقاف المجدول كان للحدثية — يعود بعد الإقفال.
      center?.resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:       Text(S.periodsYearlyClose)),
      body: _resultSummary != null
          ? ListView(
              padding: EdgeInsets.fromLTRB(
                  diqqahAdaptiveHorizontalMargin(context),
                  12,
                  diqqahAdaptiveHorizontalMargin(context),
                  12),
              children: [
              Card(
                color: diqqahLanesOf(context).positive.bg,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_resultSummary!),
                ),
              ),
            ])
          : FutureBuilder<YearClosePreview>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final preview = snapshot.data!;
                final (debitTotal, creditTotal) = preview.trialTotals;
                final balanced = debitTotal == creditTotal;
                final plan = preview.plan;
                return ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(S.periodsYearRange(preview.yearName, preview.startDateText, preview.endDateText),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium),
                            const SizedBox(height: 4),
                            Text(preview.yearClosed
                                ? S.periodsStateClosedOnce
                                : S.periodsStateOpen(preview.periodsCount, preview.openPeriodsCount)),
                          ],
                        ),
                      ),
                    ),
                    Card(
                      child: ListTile(
                        leading: Icon(
                          balanced
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_outlined,
                          color: balanced
                              ? diqqahLanesOf(context).positive.fg
                              : diqqahLanesOf(context).negative.fg,
                        ),
                        title: Text(balanced
                            ? S.periodsBalancedOk
                            : S.periodsUnbalanced),
                        subtitle: Text(S.periodsDebitCreditLine(debitTotal, creditTotal)),
                      ),
                    ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(S.periodsResultIsPreliminary,
                                style:
                                    Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 4),
                            Text(plan.netResultMinor >= 0
                                ? S.periodsProfitPosting(plan.netResultMinor)
                                : S.periodsLossPosting(plan.netResultMinor.abs())),
                            const SizedBox(height: 4),
                            Text(S.periodsYearSummary(plan.incomeTotalMinor, plan.expenseTotalMinor, plan.incomeLines.length + plan.expenseLines.length, plan.openingLines.length)),
                          ],
                        ),
                      ),
                    ),
                    if (_notice != null)
                      Card(
                        color: Theme.of(context).colorScheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_notice!),
                        ),
                      ),
                    if (preview.openPeriodsCount > 0)
                      Card(
                        color: Theme.of(context).colorScheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(describeYearCloseValidationError(
                              YearHasOpenPeriods(
                                  preview.yearName,
                                  preview.openPeriodsCount))),
                        ),
                      ),
                    if (preview.yearClosed)
                      Card(
                        color: Theme.of(context).colorScheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(describeYearCloseValidationError(
                              FiscalYearAlreadyClosed(preview.yearName))),
                        ),
                      ),
                    CheckboxListTile(
                      value: _confirmed,
                      onChanged: preview.isReady
                          ? (value) =>
                              setState(() => _confirmed = value ?? false)
                          : null,
                      title:       Text(
                          S.periodsYearlyCloseConfirm),
                    ),
                    FilledButton.icon(
                      onPressed:
                          preview.isReady && _confirmed ? _executeClose : null,
                      icon: const Icon(Icons.event_available),
                      label:       Text(S.periodsYearlyCloseAction),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
