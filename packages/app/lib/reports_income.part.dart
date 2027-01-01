part of 'reports_screen.dart';

// جزء من مكتبة التقارير (reports_screen.dart — قُسِّم بس429 بالخطوة 8-ب/3 نقلًا حرفياً):
// قائمة الدخل ومراكز العملات والميزانية العمومية. تاريخ القرارات والتجارب بسجل العمل.

/// قائمة الدخل: إيرادات ومصروفات وصافٍ بمدى تاريخ مدقَّق قبل القاعدة —
/// المدى الافتراضي سنة البذور كاملة، والأرقام بوحداتها الصغرى كما
/// تُخزن، والتصدير والطباعة بصفوف العرض ذاتها.
/// (F-096/D-077/D-092/F-166.)
class IncomeStatementView extends StatefulWidget {
  final DiqqahDatabase db;

  const IncomeStatementView({super.key, required this.db});

  @override
  State<IncomeStatementView> createState() => _IncomeStatementViewState();
}

class _IncomeStatementViewState extends State<IncomeStatementView> {
  late Future<IncomeStatement> _future;
  late final TextEditingController _from;
  late final TextEditingController _to;
  String? _rangeError;

  /// س488 (RS-5): السنوات المقفلة التي يمسها المدى — إفصاح لا صمت.
  Future<List<String>>? _closedYears;

  @override
  void initState() {
    super.initState();
    // س488 (RS-7): بذرة المدى الموحدة — أقدم وثيقة بسنة اليوم لا أولها
    // الأعمى (كانت منسوخة هنا وفي الحركة والدفتر).
    _from = TextEditingController();
    _to = TextEditingController(text: todayIsoDate());
    _future = widget.db.incomeStatementReport(
        fromText: '0000-01-01', toText: todayIsoDate());
    _seedRange();
  }

  Future<void> _seedRange() async {
    final (from, to) = await defaultReportRange(widget.db);
    if (!mounted) return;
    setState(() {
      _from.text = from;
      _to.text = to;
    });
    _reload();
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _reload() {
    final errors = validateReportRange(_from.text.trim(), _to.text.trim());
    setState(() {
      _rangeError = errors.isEmpty
          ? null
          : errors.map(describeReportValidationError).join(S.semicolonSpace);
      if (errors.isEmpty) {
        _future = widget.db.incomeStatementReport(
            fromText: _from.text.trim(), toText: _to.text.trim());
        // س488 (RS-5): السنات المقفلة بالمدى — مع التقرير ذاته.
        _closedYears = widget.db.closedYearsIntersectingRange(
            _from.text.trim(), _to.text.trim());
      }
    });
  }

  /// مشاركة قائمة الدخل بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب
  /// — D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين: (ج) كل السجلات من البداية — بحدّين حارسين صيغةً صالحين
  /// لا قيمتين معروضتين (0000-01-01 و9999-12-31 يمرّان مدقق المدى
  /// فيصيران عدم حدٍّ حقيقياً — التاريخ كله من أول الزمن) — ف(ب)
  /// نتيجة المدى الحالي — عين التقرير المعروض حرفاً — والاسم على قاعدة
  /// السطح للنطاقين (عنوان القائمة واحد).
  Future<void> _share(IncomeStatement statement) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${S.incomeStatementTitle}.pdf',
      csvName: '${S.incomeStatementTitle}.csv',
      excelName: '${S.incomeStatementTitle}.xlsx',
      logContext: 'report.income_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) async {
        final scoped = await _scopedReport(scope, statement);
        return buildDocumentPdf(
          db: widget.db,
          title: S.incomeStatementTitle,
          headerPairs: const [],
          columns: _docColumns,
          rows: _scopedDocRows(scoped),
          footerPairs: _scopedFooter(scoped),
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _scopedReport(scope, statement);
        // ن-91 (م10): الفاصل من الإعدادات + عمود العملة المستقل.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildCsvSnapshot(
          title: S.incomeStatementTitle,
          columns: [..._docColumns, S.currencyColumnLabel],
          // ن-45 (س322): اسم الحساب (1) نص.
          textColumns: const [false, true, false, false],
          rows: [
            for (final row in _scopedDocRows(scoped))
              [...row, baseCode ?? '—'],
          ],
          footer: _scopedFooter(scoped),
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _scopedReport(scope, statement);
        // ن-91 (م10): أكسل بصورة الملف ذاتها — عمود العملة معه.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildXlsxSnapshot(
          title: S.incomeStatementTitle,
          columns: [..._docColumns, S.currencyColumnLabel],
          rows: [
            for (final row in _scopedDocRows(scoped))
              [...row, baseCode ?? '—'],
          ],
          footer: _scopedFooter(scoped),
        );
      },
    );
  }

  /// قائمة الدخل بالنطاق — (ج) قراءة بلا حدود الزمن ف(ب) عين التقرير
  /// المعروض القائم حرفاً (عرف F-166: صورة العرض ذاتها).
  Future<IncomeStatement> _scopedReport(
      DiqqahShareScope scope, IncomeStatement current) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return widget.db.incomeStatementReport(
            fromText: '0000-01-01', toText: '9999-12-31');
      case DiqqahShareScope.filtered:
      case DiqqahShareScope.displayed:
        return current;
    }
  }

  /// أعمدة المستند — عين أعمدة العرض القائمة.
  static List<String> get _docColumns => [
    S.accountLabel,
    S.descriptionLabel,
    S.amountLabel,
  ];

  /// صفوف المستند للتقرير بالنطاق — عين صياغة العرض القائمة حرفاً.
  List<List<String>> _scopedDocRows(IncomeStatement statement) => [
        for (final r in statement.revenueRows)
          [r.code, r.name, formatMinorAmount(r.amountMinor)],
        for (final r in statement.expenseRows)
          [
            r.code,
            r.name,
            formatMinorAmount(-r.amountMinor),
          ],
      ];

  /// تذييل المستند للتقرير بالنطاق — عين صياغة العرض القائمة حرفاً.
  List<(String, String)> _scopedFooter(IncomeStatement statement) => [
        (S.totalRevenues, formatMinorAmount(statement.totalRevenueMinor)),
        (S.totalExpenses, formatMinorAmount(statement.totalExpenseMinor)),
        (
          S.netResult,
          statement.netResultMinor >= 0
              ? S.profitOf(formatMinorAmount(statement.netResultMinor))
              : S.lossOf(formatMinorAmount(-statement.netResultMinor))
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.incomeStatementTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Column(
              children: [
                // س235: شريط المدى الفوري الموحد — الخمسة وحقلا
                // من/إلى بلا زر عرض (التطبيق الفوري بديبونس قصير).
                DiqqahInstantRangeBar(
                    from: _from, to: _to, onReload: _reload),
              ],
            ),
          ),
          if (_rangeError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(_rangeError!,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error)),
            ),
          // س488 (RS-5): إفصاح السنة المقفلة — لا أصفار صامتة.
          FutureBuilder<List<String>>(
            future: _closedYears,
            builder: (context, snap) => snap.hasData && snap.data!.isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                    child: Text(
                        S.reportsClosedYearsNotice(
                            snap.data!.join(S.reportsYearsJoinComma)),
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12)),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: FutureBuilder<IncomeStatement>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return _reportWait();
                final statement = snapshot.data!;
                // أجزاء المستند بمسار المشاركة من بناتيه (النطاق بج/ب)
                // — والعرض بقائمته القائمة كما كان (لا مساس بالعرض).
                return Column(
                  children: [
                    _ReportShareButton(
                      onShare: () => _share(statement),
                    ),
                    Expanded(
                      child: ListView(
                        // م06 (س205): الهامش التكيفي — العريض يتوسّط.
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          for (final r in statement.revenueRows)
                            ListTile(
                              title: Text('${r.code} ${r.name}'),
                              trailing: Text(
                                  formatMinorAmount(r.amountMinor)),
                            ),
                          for (final r in statement.expenseRows)
                            ListTile(
                              title: Text('${r.code} ${r.name}'),
                              trailing: Text(
                                  '(${formatMinorAmount(r.amountMinor)})'),
                            ),
                          const Divider(),
                          for (final (label, value) in _scopedFooter(statement))
                            ListTile(
                              title: Text(label,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              trailing: Text(value,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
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
      ),
    );
  }
}

/// مراكز العملات: كل عملة حية بصناديقها وفواتيرها المفتوحة المرحّلة
/// مفكّكة باتجاه الذمة — ثلاثة أرقام صادقة (النقد والمستحق لك
/// والمستحق عليك) لا «مكافئاً إجمالياً» واحداً يجمع النقد مع المدين
/// والدائن — القيم المخزنة حصراً لا حساب صرف جديد، وآخر سعر مسجل
/// بتاريخه، والتصدير والطباعة بصفوف العرض ذاتها.
/// (F-124/D-194/ن-37/F-166.)
class _CurrencyPositionsView extends StatelessWidget {
  final DiqqahDatabase db;

  const _CurrencyPositionsView({required this.db});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.currencyCentersTitle)),
      body: FutureBuilder<List<CurrencyPositionInput>>(
        future: db.currencyPositions(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final rows = currencyPositionsCompute(snapshot.data!);
          final  docColumns = [
            S.currencyLabel,
            S.boxesTitle,
            S.boxesBalanceBase,
            S.openInvoices,
            S.receivableDueCurrency,
            S.receivableDueBase,
            S.payableDueCurrency,
            S.payableDueBase,
            // س443: العمود التقديري — النقد + المستحق لك − المستحق عليك
            // بالأساس (تقدير مسمًّى — الجواب 7).
            S.currencyEstimatedNetBase,
            S.lastRateRecorded,
            S.itsDate,
          ];
          final docRows = [
            for (final r in rows)
              [
                '${r.code}${r.isBase ? S.baseSuffix : ''}',
                '${r.boxesCount}',
                formatMinorAmount(r.boxesBaseMinor),
                '${r.openInvoicesCount}',
                formatMinorAmount(r.openReceivableDocMinor),
                formatMinorAmount(r.openReceivableBaseMinor),
                formatMinorAmount(r.openPayableDocMinor),
                formatMinorAmount(r.openPayableBaseMinor),
                formatMinorAmount(r.estimatedNetBaseMinor),
                r.latestRateToBase == null
                    ? '—'
                    : displayRateToBase(r.latestRateToBase),
                r.latestRateDate ?? '—',
              ],
          ];
          return Column(
            children: [
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: db,
                  title: S.currencyCentersTitle,
                  columns: docColumns,
                  rows: docRows,
                ),
              ),
              // مراكز العملات أعمدةً بعشرة أعمدتها الصادقة — النقد والمستحق
              // لك والمستحق عليك كلٌّ بوجهيه (عملة الفاتورة والأساس) كما تُطبع
              // وتُصدَّر — والعملة بلسانها الكامل بعمودها الأول.
              // (م07/س205/ن-37/س324/عرف F-166.)
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    DiqqahReportTable(
                      columns: docColumns,
                      rows: [
                        for (final r in rows)
                          [
                            '${r.code} — ${r.name}'
                                '${r.isBase ? S.baseSuffix : ''}',
                            '${r.boxesCount}',
                            formatMinorAmount(r.boxesBaseMinor),
                            '${r.openInvoicesCount}',
                            formatMinorAmount(r.openReceivableDocMinor),
                            formatMinorAmount(r.openReceivableBaseMinor),
                            formatMinorAmount(r.openPayableDocMinor),
                            formatMinorAmount(r.openPayableBaseMinor),
                            formatMinorAmount(r.estimatedNetBaseMinor),
                            r.latestRateToBase == null
                                ? '—'
                                : displayRateToBase(r.latestRateToBase),
                            r.latestRateDate ?? '—',
                          ],
                      ],
                      numericColumns: const {1, 2, 3, 4, 5, 6, 7, 8},
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// الميزانية العمومية إلى تاريخ: أصول وخصوم وحقوق ملكية بنتيجتها
/// الجارية — والمعادلة بشارتها الظاهرة (الصدق أولاً)، والتصدير
/// والطباعة بصفوف العرض ذاتها. (F-096/D-092/F-166.)
class BalanceSheetView extends StatefulWidget {
  final DiqqahDatabase db;

  const BalanceSheetView({super.key, required this.db});

  @override
  State<BalanceSheetView> createState() => _BalanceSheetViewState();
}

class _BalanceSheetViewState extends State<BalanceSheetView> {
  late Future<BalanceSheet> _future;
  late final TextEditingController _asOf;
  String? _rangeError;

  /// س488 (RS-5): سنة مقفلة يمسها «كما في» — إفصاح لا صمت.
  Future<List<String>>? _closedYears;

  /// س235: ديبونس التطبيق الفوري للتاريخ الأحادي.
  Timer? _reloadDebounce;

  @override
  void initState() {
    super.initState();
    _asOf = TextEditingController(text: todayIsoDate());
    _future =
        widget.db.balanceSheetReport(asOfText: _asOf.text);
    _asOf.addListener(_onAsOfTyped);
  }

  @override
  void dispose() {
    _reloadDebounce?.cancel();
    _asOf.dispose();
    super.dispose();
  }

  /// س235: الكتابة تُطبَّق بتأخير قصير — والناقص أو الفاسد انتظار
  /// كتابة لا تطبيق ولا وميض أخطاء بكل حرف (عرف D-077 بثوب الفوري).
  void _onAsOfTyped() {
    _reloadDebounce?.cancel();
    _reloadDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final text = _asOf.text.trim();
      if (text.isEmpty || !isValidIsoDate(text)) return;
      _reload();
    });
  }

  void _reload() {
    final text = _asOf.text.trim();
    final valid = isValidIsoDate(text);
    setState(() {
      _rangeError = valid
          ? null
          : describeReportValidationError(ReportRangeInvalidDate(text));
      if (valid) {
        _future = widget.db.balanceSheetReport(asOfText: text);
        // س488 (RS-5): سنة الـ«كما في» المقفلة — رصيدها محسوم.
        _closedYears = widget.db.closedYearsIntersectingRange(text, text);
      }
    });
  }

  /// مشاركة الميزانية بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب —
  /// D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين: (ج) كل السجلات من البداية — الميزانية إلى اليوم (أوسع
  /// نقطة زمنية تُحتوي السجلات كلها: لا ما قبلها من زمن ولا ما بعدها
  /// من قيدٍ بعد اليوم) — ف(ب) إلى التاريخ الجاري — عين التقرير
  /// المعروض حرفاً — والاسم على قاعدة السطح للنطاقين (عنوان
  /// الميزانية واحد).
  Future<void> _share(BalanceSheet sheet) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${S.balanceSheetTitle}.pdf',
      csvName: '${S.balanceSheetTitle}.csv',
      excelName: '${S.balanceSheetTitle}.xlsx',
      logContext: 'report.balance_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) async {
        final scoped = await _scopedReport(scope, sheet);
        return buildDocumentPdf(
          db: widget.db,
          title: S.balanceSheetTitle,
          headerPairs: const [],
          columns: _docColumns,
          rows: _scopedDocRows(scoped),
          footerPairs: _scopedFooter(scoped),
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _scopedReport(scope, sheet);
        // ن-91 (م10): الفاصل من الإعدادات + عمود العملة المستقل.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildCsvSnapshot(
          title: S.balanceSheetTitle,
          columns: [..._docColumns, S.currencyColumnLabel],
          // ن-45 (س322): اسم الحساب (1) نص.
          textColumns: const [false, true, false, false, false],
          rows: [
            for (final row in _scopedDocRows(scoped))
              [...row, baseCode ?? '—'],
          ],
          footer: _scopedFooter(scoped),
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _scopedReport(scope, sheet);
        // ن-91 (م10): أكسل بصورة الملف ذاتها — عمود العملة معه.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildXlsxSnapshot(
          title: S.balanceSheetTitle,
          columns: [..._docColumns, S.currencyColumnLabel],
          rows: [
            for (final row in _scopedDocRows(scoped))
              [...row, baseCode ?? '—'],
          ],
          footer: _scopedFooter(scoped),
        );
      },
    );
  }

  /// الميزانية بالنطاق — (ج) إلى اليوم ف(ب) عين التقرير المعروض
  /// القائم حرفاً (عرف F-166: صورة العرض ذاتها).
  Future<BalanceSheet> _scopedReport(
      DiqqahShareScope scope, BalanceSheet current) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return widget.db.balanceSheetReport(asOfText: todayIsoDate());
      case DiqqahShareScope.filtered:
      case DiqqahShareScope.displayed:
        return current;
    }
  }

  /// أعمدة المستند — عين أعمدة العرض القائمة.
  static List<String> get _docColumns => [
    S.accountLabel,
    S.descriptionLabel,
    S.sideLabel,
    S.amountLabel,
  ];

  /// صفوف المستند للتقرير بالنطاق — عين صياغة العرض القائمة حرفاً.
  List<List<String>> _scopedDocRows(BalanceSheet sheet) => [
        for (final r in sheet.assetRows)
          [
            r.code,
            r.name,
            r.isDebitSide ? S.debitLabel : S.creditLabel,
            formatMinorAmount(r.magnitudeMinor),
          ],
        for (final r in sheet.liabilityRows)
          [
            r.code,
            r.name,
            r.isDebitSide ? S.debitLabel : S.creditLabel,
            formatMinorAmount(r.magnitudeMinor),
          ],
        for (final r in sheet.equityRows)
          [
            r.code,
            r.name,
            r.isDebitSide ? S.debitLabel : S.creditLabel,
            formatMinorAmount(r.magnitudeMinor),
          ],
      ];

  /// تذييل المستند للتقرير بالنطاق — عين صياغة العرض القائمة حرفاً.
  List<(String, String)> _scopedFooter(BalanceSheet sheet) => [
        (S.totalAssets, formatMinorAmount(sheet.totalAssetsMinor)),
        (S.totalLiabilities, formatMinorAmount(sheet.totalLiabilitiesMinor)),
        (
          S.totalEquity,
          formatMinorAmount(sheet.totalEquityMinor),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.balanceSheetTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              // التاريخ الأحادي بتطبيق فوري (ديبونس قصير) بلا زر عرض — وليس
              // مدى فلا أزرار الخمسة (التفسير المحدود الموثق: التوحيد للفورية
              // لا لفرض المدى على حقل واحد). (س235.)
              Expanded(
                child: TextField(
                  controller: _asOf,
                  decoration: InputDecoration(
                      labelText: S.toDateWithFormat,
                      suffixIcon: calendarPickerSuffix(context, _asOf)),
                ),
              ),
            ]),
          ),
          if (_rangeError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(_rangeError!,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error)),
            ),
          // س488 (RS-5): إفصاح سنة الـ«كما في» المقفلة.
          FutureBuilder<List<String>>(
            future: _closedYears,
            builder: (context, snap) => snap.hasData && snap.data!.isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                    child: Text(
                        S.reportsClosedYearsNotice(
                            snap.data!.join(S.reportsYearsJoinComma)),
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12)),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: FutureBuilder<BalanceSheet>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return _reportWait();
                final sheet = snapshot.data!;
                // أجزاء المستند بمسار المشاركة من بناتيه (النطاق بج/ب)
                // — والعرض بقائمته القائمة كما كان (لا مساس بالعرض).
                return Column(
                  children: [
                    _ReportShareButton(
                      onShare: () => _share(sheet),
                    ),
                    Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      // س182 (م05): حالة توازن المعادلة من أدوار الثيم
                      // لا من أخضر/أحمر خام — فتنصلح بالوضعين معاً.
                      color: sheet.isBalanced
                          ? diqqahLanesOf(context).positive.bg
                          : Theme.of(context).colorScheme.errorContainer,
                      child: ListTile(
                        textColor: sheet.isBalanced
                            ? diqqahLanesOf(context).positive.fg
                            : null,
                        leading: Icon(
                          sheet.isBalanced
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_outlined,
                          color: sheet.isBalanced
                              ? diqqahLanesOf(context).positive.fg
                              : Theme.of(context).colorScheme.error,
                        ),
                        title: Text(sheet.isBalanced
                            ? S.equationBalanced
                            : S.equationNotBalanced),
                        subtitle: Text(
                            S.assetsLiabilitiesEquity(formatMinorAmount(sheet.totalAssetsMinor), formatMinorAmount(sheet.totalLiabilitiesMinor), formatMinorAmount(sheet.totalEquityMinor))),
                      ),
                    ),
                    // س452 (توسيع العرض الاسترشادي): أرصمة الأصول
                    // والخصوم بعملات أجنبية بلقطتها — التنويه المشترك.
                    _FxIndicativeNote(db: widget.db),
                    Expanded(
                      child: ListView(
                        // م06 (س205): الهامش التكيفي — العريض يتوسّط.
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          for (final r in sheet.assetRows)
                            ListTile(
                              title: Text('${r.code} ${r.name}'),
                              subtitle:  Text(S.assetsLabel),
                              trailing: Text(
                                  formatMinorAmount(r.magnitudeMinor)),
                            ),
                          for (final r in sheet.liabilityRows)
                            ListTile(
                              title: Text('${r.code} ${r.name}'),
                              subtitle:  Text(S.liabilitiesLabel),
                              trailing: Text(
                                  formatMinorAmount(r.magnitudeMinor)),
                            ),
                          for (final r in sheet.equityRows)
                            ListTile(
                              title: Text('${r.code} ${r.name}'),
                              subtitle:  Text(S.equityLabel),
                              trailing: Text(
                                  formatMinorAmount(r.magnitudeMinor)),
                            ),
                          if (sheet.currentResultMinor != 0)
                            ListTile(
                              title:  Text(S.currentPeriodResult),
                              subtitle:
                                   Text(S.fromResultAccountsToDate),
                              trailing: Text(
                                  formatMinorAmount(
                                      sheet.currentResultMinor)),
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
      ),
    );
  }
}
