/// س236 (د10 البنوك — D-224 بأمر المالك «نفذ د10»): شاشة التسوية
/// البنكية لصندوق جارٍ بنكي — رصيد كشف البنك المدخل يقارن بالرصيد
/// الدفتري المعلن فالفرق عجزاً أو زيادة يُرحَّل **بنمط تسوية الصندوق**
/// (س-17/F-067: على 57 — س8) بلا مسار موازٍ، مع قائمة سابقاتها
/// — والشاشة جديدة كلياً فنصوصها بمفاتيح حصراً (عرف د12/س232).
///
/// ن-36 (س324 — كلود 31/BR-1/BR-2): ثلاثة تصويبات بالعقد ذاته —
/// (أ) الرصيد الدفتري المعروض والمقارَن هو رصيد **بتاريخ الكشف** لا
/// رصيد اليوم (تغيير التاريخ يعيد التقاط الرصيد بلقطته). (ب) صندوق
/// بعملة أجنبية: لقطة آخر سعر مسجل لعملته هي مقياس الرصيد المعروض
/// والفرق المُرحَّل — وبلا سعر مسجل تُقفل التسوية بلافتة صريحة (لا
/// يُسمّى الرصيد الأساسي بعملة الصندوق). (ج) بنود معلقة تفسّر الفرق
/// الزمني (إيداع في الطريق/شيك لم يُصرف بعد) — ما فسّرته البنود من
/// الفرق لا يُقيد على 57 أصلاً.
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'app_theme.dart';
import 'doc_labels.dart';
import 'dq_log.dart';
import 'date_picker.dart';
import 'empty_state.dart';
import 'hijri_display.dart';
import 'money_field.dart' show AmountField;
import 'list_display.dart';
import 'print_service.dart';
import 'share_flow.dart';
import 'l10n/app_strings.dart';
import 'reports_screen.dart' show formatMinorAmount;

/// س472: خانات عملة الصندوق للمطابقة (الحقل الموحد يقرأ بها بلسان
/// الإنسان) — الغائب اثنتان عرف الليرة.
int bankReconMinorUnits = 2;

/// بند معلق قيد التحرير — متحكمات نصه تُدار وتُتلف مع الشاشة.
class _PendingItemInput {
  final TextEditingController label = TextEditingController();
  final TextEditingController amount = TextEditingController();
  BankReconPendingKind kind = BankReconPendingKind.depositInTransit;

  void dispose() {
    label.dispose();
    amount.dispose();
  }

/// البند بنموذج المجال — وصفه ومقداره الموجب (الفراغ صفر يرفضه
  /// مدقق البنية عند الحفظ لا الصمت هنا).
  BankReconPendingItem? toDomainItem() {
    final amountMinor =
        parseMoneyMinor(amount.text.trim(), bankReconMinorUnits, fallback: -1);
    if (amountMinor <= 0) return null;
    return BankReconPendingItem(
      kind: kind,
      label: label.text,
      amountDocMinor: amountMinor,
    );
  }
}

/// شاشة التسوية البنكية — تفتح من صندوق بنكي بقائمة الصناديق حصراً.
class BankReconScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final CashBoxReportRow box;

  const BankReconScreen({super.key, required this.db, required this.box});

  @override
  State<BankReconScreen> createState() => _BankReconScreenState();
}

class _BankReconScreenState extends State<BankReconScreen> {
  final TextEditingController _date = TextEditingController();
  final TextEditingController _statement = TextEditingController();
  final TextEditingController _reason = TextEditingController();

  /// الرصيد الدفتري بتاريخ الكشف بعملة كشف الصندوق — محمّل معلناً
  /// للنموذل ويعاد التقاطه كلما غيّر المستخدم تاريخ الكشف (ن-36 أ).
  int? _bookBalanceDocMinor;

  /// لقطة سعر عملة الصندوق — الأساس لعملته المحايدة، وآخر سعر مسجل
  /// لعملته الأجنبية (ن-36 ب)؛ وnull مع _rateMissing يعني أجنبياً بلا
  /// سعر مسجل فالتسوية مقفلة بلافتة لا بصمت.
  int? _fxRate;
  bool _rateMissing = false;

  /// البنود المعلقة قيد التحرير (ن-36 ج).
  final List<_PendingItemInput> _pendingRows = [];

  List<BankReconciliationListRow>? _rows;
  List<String>? _errors;
  bool _busy = false;
  bool _loaded = false;

  /// د6 (س315 — التقسيم المتدرج للشاشات الناقصة): الحد المتدرج
  /// لقائمة السوابق بنمط list_display.dart (س221/س223) — شحنة
  /// [kListDisplayPageSize] صفّاً ثم توسيع بضغطة ويصفر مع كل قراءة
  /// جديدة — والقراءة كاملة والحد بناء واجهة حصراً.
  int _displayLimit = kListDisplayPageSize;

  @override
  void initState() {
    super.initState();
    // س-111 (D-108): التاريخ الافتراضي — نموذج التسوية عينه.
    _date.text = todayIsoDate();
    // س236: الفرق الحي — كتابة الكشف تعيد البناء (لا معاينة بلا جسد).
    _statement.addListener(() {
      if (mounted) setState(() {});
    });
    // ن-36 (س324 — أ): تغيير تاريخ الكشف يعيد التقاط الرصيد الدفتري
    // بلقطته — فالرصيد المقارَن رصيد لحظة الكشف لا رصيد اليوم.
    _date.addListener(_onDateChanged);
    _load();
  }

  Future<void> _load() async {
    // ن-36 (س324 — ب): لقطة مقياس الصندوق — الأساس لعملته وآخر سعر
    // مسجل لعملته الأجنبية (لا يُسمّى الرصيد الأساسي بعملة الصندوق).
    // س472: خانات عملة الصندوق تُضبط هنا للحقل الموحد.
    final currency = (await widget.db.currenciesOf())
        .where((c) => c.id == widget.box.currencyId)
        .firstOrNull;
    if (currency != null) {
      bankReconMinorUnits = currency.minorUnits;
    }
    int? fxRate;
    var rateMissing = false;
    if (currency != null && !currency.isBase) {
      final latest = await widget.db.latestExchangeRate(currency.id);
      if (latest == null) {
        rateMissing = true;
      } else {
        fxRate = latest.rateToBase;
      }
    } else {
      fxRate = baseCurrencyFxRate;
    }
    final book = rateMissing
        ? null
        : await widget.db.bankBoxBookBalanceDocMinor(widget.box.boxId,
            fxRate: fxRate, asOfText: _date.text.trim());
    final rows = await widget.db.bankReconciliationsOf(
        cashBoxId: widget.box.boxId);
    if (!mounted) return;
    setState(() {
      _fxRate = fxRate;
      _rateMissing = rateMissing;
      _bookBalanceDocMinor = book;
      _rows = rows;
      _loaded = true;
      // د6 (س315): قراءة جديدة فالحد المتدرج يصفر — البدء من أعلى
      // القائمة (عقد س223).
      _displayLimit = kListDisplayPageSize;
    });
  }

  /// ن-36 (س324 — أ): تاريخ الكشف تغيّر — الرصيد الدفتري يعاد التقاطه
  /// بلقطة تاريخه الجديد (تاريخ صالح فحسب — الفاسد ينتظر التصحيح).
  Future<void> _onDateChanged() async {
    if (_busy || _rateMissing) return;
    final dateText = _date.text.trim();
    if (!isValidIsoDate(dateText) || _fxRate == null) return;
    final book = await widget.db.bankBoxBookBalanceDocMinor(widget.box.boxId,
        fxRate: _fxRate, asOfText: dateText);
    if (!mounted) return;
    setState(() => _bookBalanceDocMinor = book);
  }

  @override
  void dispose() {
    for (final row in _pendingRows) {
      row.dispose();
    }
    _date.dispose();
    _statement.dispose();
    _reason.dispose();
    super.dispose();
  }

  /// رصيد الكشف المدخل بوحدة صغرى (المجمّع بفواصل الآلاف).
  int get _statementMinor =>
      parseMoneyMinor(_statement.text.trim(), bankReconMinorUnits);

  /// الفرق الخام لحظياً — الكشف ناقص الدفتري قبل البنود (للعرض).
  int? get _rawDifferenceDocMinor =>
      _bookBalanceDocMinor == null ? null : _statementMinor - _bookBalanceDocMinor!;

  /// الكشف المعدّل — الكشف + إيداعات الطريق − المعلق لمصلحة البنك.
  int? get _adjustedStatementDocMinor {
    final raw = _rawDifferenceDocMinor;
    if (raw == null) return null;
    var delta = 0;
    for (final row in _pendingRows) {
      final amountMinor = parseMoneyMinor(
          row.amount.text.trim(), bankReconMinorUnits, fallback: 0);
      delta += row.kind == BankReconPendingKind.depositInTransit
          ? amountMinor
          : -amountMinor;
    }
    return _statementMinor + delta;
  }

  /// الفرق المتبقي بعد البنود — ما يُقيد على 57 حصراً (ن-36 ج).
  int? get _differenceDocMinor {
    final adjusted = _adjustedStatementDocMinor;
    return adjusted == null || _bookBalanceDocMinor == null
        ? null
        : adjusted - _bookBalanceDocMinor!;
  }

  void _addPendingRow() {
    setState(() => _pendingRows.add(_PendingItemInput()));
  }

  void _removePendingRow(int index) {
    setState(() {
      final row = _pendingRows.removeAt(index);
      row.dispose();
    });
  }

  /// د6 (س315 — تعميم المشاركة الثنائية للتدقيق): مشاركة سجل التسويات
  /// البنكية للصندوق بمسار المشاركة الموحد (D-258/D-313) — الصيغ
  /// الثلاث دائماً (PDF وCSV وأكسل ببني المتابعة القائمة — F-166:
  /// الثلاث صورٌ واحدة لعرضٍ واحد) فالوجهة (تنزيل أو حفظ) — وبلا
  /// خطوة نطاق: سجل الصندوق مستندٌ واحد نطاقه ذاته (لا خيارات كاذبة
  /// — عرف المستند الواحد بس301/س302) — والرصيد الدفتري الجاري للصندوق
  /// زوج رأس ثابت بالعنوان.
  Future<void> _share() async {
    final rows = _rows;
    if (rows == null || rows.isEmpty) return;
    if (!mounted) return;
    final logTitle = '${S.reconLog} — ${widget.box.name}';
    await showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '$logTitle.pdf',
      csvName: '$logTitle.csv',
      excelName: '$logTitle.xlsx',
      logContext: 'bank.recon.share',
      buildPdf: (scope) async => buildDocumentPdf(
        db: widget.db,
        title: logTitle,
        headerPairs: [
          (S.bookBalanceLabel,
              '${formatMinorAmount(_bookBalanceDocMinor ?? 0)}'
                  ' ${widget.box.currencyCode}'),
        ],
        columns: _reconLogColumns,
        rows: _reconLogRows(rows),
        footerPairs: [(S.reconCount, '${rows.length}')],
        format: resolvePageFormat(docKind: 'report'),
      ),
      buildCsv: (scope, csvSeparator) async => buildCsvSnapshot(
        title: logTitle,
        columns: _reconLogColumns,
        rows: _reconLogRows(rows),
        footer: [(S.reconCount, '${rows.length}')],
        // ن-91 (م10): الفاصل من الإعدادات.
        separator: csvSeparator,
      ),
      buildExcel: (scope) async => buildXlsxSnapshot(
        title: logTitle,
        columns: _reconLogColumns,
        rows: _reconLogRows(rows),
        footer: [(S.reconCount, '${rows.length}')],
      ),
    );
  }

  /// د6 (س315): أعمدة سجل التسويات وصفوفه — صورة عرض بطاقة السابقة
  /// ذاتها (عرف F-166) — والتاريخ بالعرض الميلادي المعروض وعدد البنود
  /// المعلقة (ن-36: ما فسّرته البنود لا يُقيد على 57).
  static List<String> get _reconLogColumns => [
    S.numberLabel,
    S.dateLabel,
    S.directionLabel,
    S.statementBalanceLabel,
    S.amountLabel,
    S.reconPendingTitle,
    S.statusLabel,
  ];

  static List<List<String>> _reconLogRows(
          List<BankReconciliationListRow> rows) =>
      [
        for (final row in rows)
          [
            row.number.isEmpty ? '—' : row.number,
            displayDate(row.dateText),
            cashAdjustmentDirectionLabelOf(row.direction.storageValue),
            formatMinorAmount(row.statementBalanceDocMinor),
            formatMinorAmount(row.amountDocMinor),
            '${row.pendingItemsCount}',
            bankReconRowStateLabel(row),
          ],
      ];

  BankReconciliationDraft _buildDraft() {
    return BankReconciliationDraft(
      dateText: _date.text.trim(),
      cashBoxId: widget.box.boxId,
      currencyId: widget.box.currencyId,
      fxRate: _fxRate ?? baseCurrencyFxRate,
      statementBalanceDocMinor: _statementMinor,
      bookBalanceDocMinor: _bookBalanceDocMinor ?? 0,
      pendingItems: [
        for (final row in _pendingRows)
          if (row.toDomainItem() case final item?) item,
      ],
      reason: _reason.text,
    );
  }

  Future<void> _save() async {
    if (_busy) return;
    // ن-36 (س324 — ب): أجنبي بلا سعر مسجل — لافتة صريحة لا محاولة حفظ
    // (المحرك يرفض بدوره حرساً ثانياً).
    if (_rateMissing) {
      setState(() => _errors = [S.reconForeignNoRate]);
      return;
    }
    final draft = _buildDraft();
    final structure = validateBankReconciliationStructure(draft);
    if (structure.isNotEmpty) {
      setState(() => _errors = [
            for (final e in structure) describeBankReconValidationError(e)
          ]);
      return;
    }
    setState(() {
      _busy = true;
      _errors = null;
    });
    try {
      // س488 (VC-2 — عين IS-3): «حفظ وترحيل» معاملة واحدة بالمحرك —
      // رفض الترحيل يمحو المسودة فلا يتيمة ولا ازدواج.
      await widget.db.createBankReconciliationDraftAndPost(draft);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on BankReconciliationValidationException catch (e) {
      await dqLog(widget.db, e, context: 'bank.recon');
      if (!mounted) return;
      setState(() {
        _errors = [
          for (final err in e.errors) describeBankReconValidationError(err)
        ];
        _busy = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'bank.recon');
      if (!mounted) return;
      setState(() {
        _errors = ['$e${dqTag(e)}'];
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title:  Text(S.bankReconTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final diff = _differenceDocMinor;
    final lanes = diqqahLanesOf(context);
    final historyRows = _rows ?? const <BankReconciliationListRow>[];
    final historyShown = listDisplayPage(historyRows,
        limit: _displayLimit);
    final historyRemaining = historyRows.length - historyShown.length;
    return Scaffold(
      appBar: AppBar(
        title:       Text(S.bankReconTitle),
        actions: [
          // د6 (س315 — تعميم المشاركة الثنائية للتدقيق): مشاركة سجل
          // التسويات البنكية للصندوق بمسار المشاركة الموحد (D-258/D-313)
          // — أيقونة واحدة بالشريط العلوي (D-257) بلا خطوة نطاق (سجل
          // الصندوق مستندٌ واحد) — وتعطيلها بلا سوابق فلا زر ميت.
          IconButton(
            tooltip: S.shareAction,
            icon: const Icon(Icons.ios_share),
            onPressed: historyRows.isEmpty ? null : _share,
          ),
        ],
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 12),
              children: [
                if (_errors != null)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final e in _errors!)
                            Text(e,
                                style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onErrorContainer)),
                        ],
                      ),
                    ),
                  ),
                // بطاقة الصندوق البنكي — هويته ورصيده الدفتري معلنين
                // بتاريخ الكشف وبمقياس عملته (ن-36 أ/ب).
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(Icons.account_balance_outlined),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${widget.box.name}'
                              '${widget.box.bankName == null ? '' : ' — ${widget.box.bankName}'}'
                              ' (${widget.box.currencyCode})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          '${S.bookBalanceLabel}: '
                              '${formatMinorAmount(_bookBalanceDocMinor ?? 0)}'
                              ' ${widget.box.currencyCode}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                // ن-36 (س324 — ب): أجنبي بلا سعر مسجل — لافتة تقفل التسوية
                // بلا صمت (المقارنة بمقياس مخالف تلف لا تسوية).
                if (_rateMissing)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        S.reconForeignNoRate,
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer),
                      ),
                    ),
                  ),
                TextField(
                  controller: _date,
                  keyboardType: TextInputType.datetime,
                  decoration: InputDecoration(
                      labelText: S.dateWithFormatHint,
                      suffixIcon: calendarPickerSuffix(context, _date)),
                ),
                const SizedBox(height: 8),
                AmountField(
                  controller: _statement,
                  minorUnits: bankReconMinorUnits,
                  decoration:  InputDecoration(
                      labelText: S.statementBalanceLabel),
                ),
                // الفرق الخام لحظياً — بلون مساره (زيادة إيجابية /
                // عجز سالبة) وبلا ضغطة حتى الآن (معاينة نقية).
                if (_rawDifferenceDocMinor != null &&
                    _statement.text.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${S.directionLabel}: '
                      '${formatMinorAmount(_rawDifferenceDocMinor!.abs())}'
                      ' ${widget.box.currencyCode}',
                      style: TextStyle(
                        color:
                            Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                // ── ن-36 (س324 — ج): البنود المعلقة — ما دفترناه ولم
                // يظهر بالكشف بعد يفسّر الفرق الزمني فلا يُقيد على 57.
                const SizedBox(height: 8),
                Text(S.reconPendingTitle,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                for (var i = 0; i < _pendingRows.length; i++)
                  _buildPendingRow(i),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _addPendingRow,
                    icon: const Icon(Icons.add),
                    label:  Text(S.reconPendingAdd),
                  ),
                ),
                // الفرق المتبقي بعد البنود — ما يُقيد على 57 حصراً
                // (زيادة إيجابية / عجز سالبة) بلا ضغطة حتى الآن — وعنوانه
                // الصادق يسمّي ما يُقيد وما لا يُقعد (ن-36 ج).
                if (diff != null && _statement.text.trim().isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      S.reconPendingExplained,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Text(
                      diff == 0
                          ? S.reconNoDifference
                          : '${diff > 0 ? CashAdjustmentDirection.overage.label : CashAdjustmentDirection.shortage.label}'
                                ': ${formatMinorAmount(diff.abs())}'
                                ' ${widget.box.currencyCode} — 57',
                      style: TextStyle(
                        color: diff == 0
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : (diff > 0 ? lanes.positive.fg : lanes.negative.fg),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
                TextField(
                  controller: _reason,
                  decoration:
                       InputDecoration(labelText: S.reconReasonLabel),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _rateMissing ? null : _save,
                  child:  Text(S.postReconButton),
                ),
                const SizedBox(height: 16),
                // تسويات سابقة — أحدثها أولاً بلغة القوائم الموحدة.
                Text(S.reconHistoryTitle,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                if (_rows == null || _rows!.isEmpty)
                  Center(
                    // د6 (س315 — حالة الفراغ للشاشات الناقصة): القرص
                    // الهويّي بدل النص العائم (س225) — واللسان القائم
                    // حرفاً فلا لسان يُبتدع.
                    child: DiqqahEmptyState(
                      icon: Icons.fact_check_outlined,
                      message: S.emptyReconList,
                    ),
                  )
                else ...[
                  for (final row in historyShown)
                    Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: const Icon(Icons.fact_check_outlined),
                        title: Text(bankReconRowDisplayLabel(row)),
                        subtitle: Text(
                          '${displayDate(row.dateText)}'
                          ' · ${cashAdjustmentDirectionLabelOf(row.direction.storageValue)}'
                          ' · ${S.statementBalanceLabel}: '
                          '${formatMinorAmount(row.statementBalanceDocMinor)}'
                          ' ${row.currencyCode}'
                          ' · ${S.reconPendingCount(row.pendingItemsCount)}'
                          ' · ${bankReconRowStateLabel(row)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(
                            '${formatMinorAmount(row.amountDocMinor)}'
                            ' ${row.currencyCode}'),
                      ),
                    ),
                  // د6 (س315 — التقسيم المتدرج): زر التوسيع بعدّاد الباقي
                  // (س221/س223) — القراءة كاملة والحد بناء واجهة حصراً.
                  if (historyRemaining > 0)
                    listDisplayExpandButton(
                      context: context,
                      remaining: historyRemaining,
                      onExpand: () => setState(() =>
                          _displayLimit += kListDisplayPageSize),
                    ),
                ],
              ],
            ),
    );
  }

  /// ن-36 (س324 — ج): صف بند معلق واحد — نوعه (إيداع في الطريق /
  /// شيك معلق) ووصفه الإلزامي ومبلغه، بحذفه عند الحاجة.
  Widget _buildPendingRow(int index) {
    final row = _pendingRows[index];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<BankReconPendingKind>(
                    initialValue: row.kind,
                    decoration:  InputDecoration(
                        labelText: S.reconPendingKindLabel),
                    items: [
                      DropdownMenuItem(
                        value: BankReconPendingKind.depositInTransit,
                        child: Text(S.reconPendingDeposit),
                      ),
                      DropdownMenuItem(
                        value: BankReconPendingKind.outstanding,
                        child: Text(S.reconPendingOutstanding),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => row.kind = value);
                      }
                    },
                  ),
                ),
                IconButton(
                  tooltip: S.reconPendingRemove,
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => _removePendingRow(index),
                ),
              ],
            ),
            const SizedBox(height: 4),
            TextField(
              controller: row.label,
              decoration:  InputDecoration(
                  labelText: S.reconPendingLabelHint),
            ),
            const SizedBox(height: 4),
            AmountField(
              controller: row.amount,
              minorUnits: bankReconMinorUnits,
              decoration:  InputDecoration(
                  labelText: S.reconPendingAmountLabel),
              onChanged: (_) {
                if (mounted) setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }
}
