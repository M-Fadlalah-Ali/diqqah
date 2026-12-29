part of 'reports_screen.dart';

// جزء من مكتبة التقارير (reports_screen.dart — قُسِّم بس429 بالخطوة 8-ب/3 نقلًا حرفياً):
// دفتر اليومية ومطابقة الدفتر. تاريخ القرارات والتجارب بسجل العمل.

/// دفتر اليومية (س-152/D-150 — دفعة 15): قيود المرحّل بترتيب الزمن
/// بأسطرها — قراءة خالصة نمط كشف الحساب (D-137) بفلاتر المدى والدفتر
/// ومجموعا الجانبين ضابط توازنهما روح F-068.
class _JournalBookView extends StatefulWidget {
  final DiqqahDatabase db;

  const _JournalBookView({required this.db});

  @override
  State<_JournalBookView> createState() => _JournalBookViewState();
}

class _JournalBookViewState extends State<_JournalBookView> {
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();

  /// فلتر الدفتر — null الكل، وإلا أحد الأنواع الخمسة (D-076).
  String? _journalKind;

  Future<JournalBookReport>? _future;

  static final  Map<String, String> _journalKindLabels = {
    'sales': S.salesLabel,
    'purchase': S.purchasesLabel,
    'cash': S.boxLabel,
    'stock': S.stockLabel,
    'general': S.generalEntry,
  };

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = dqLogged(
          widget.db,
          'report.journal',
          () => widget.db.journalBookReport(
                fromText: _from.text.trim(),
                toText: _to.text.trim(),
                journalKind: _journalKind,
              ));
    });
  }

  /// أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 — الدفعة 20).
  static List<String> get _journalColumns => [
    S.dateLabel,
    S.entryLabel,
    S.bookLabel,
    S.accountLabel,
    S.partyLabel,
    S.debitLabel,
    S.creditLabel,
  ];

  List<List<String>> _journalRows(JournalBookReport report) => [
        for (final entry in report.entries)
          for (final line in entry.lines)
            [
              entry.moveDate,
              entry.moveNumber,
              entry.journalName,
              '${line.accountCode} ${line.accountName}',
              line.partyName ?? '—',
              formatMinorAmount(line.debitMinor),
              formatMinorAmount(line.creditMinor),
            ],
      ];

  List<(String, String)> _journalFooter(JournalBookReport report) => [
        (S.totalDebit, formatMinorAmount(report.totalDebitMinor)),
        (S.totalCredit, formatMinorAmount(report.totalCreditMinor)),
        (
          S.statusLabel,
          report.isBalanced
              ? S.bothTotalsBalanced
              : S.notBalanced,
        ),
      ];

  /// مشاركة دفتر اليومية بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب
  /// — D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين: (ج) كل السجلات من البداية — قراءة جديدة بلا مدى ولا
  /// فلتر دفتر (القراءة الخالصة تقبل الوسيطين فارغين فالقيد كله من
  /// أول الزمن) — ف(ب) نتيجة المدى والفلتر الحالية — عين التقرير
  /// المعروض حرفاً — والاسم على قاعدة السطح والفعنوان للمستند
  /// واحدٌ للنطاقين (عنوان الدفتر واحد).
  Future<void> _share(JournalBookReport report) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${S.journalBookTitle}.pdf',
      csvName: '${S.journalBookTitle}.csv',
      excelName: '${S.journalBookTitle}.xlsx',
      logContext: 'report.journal_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) async {
        final scoped = await _scopedReport(scope, report);
        return buildDocumentPdf(
          db: widget.db,
          title: S.journalBookTitle,
          headerPairs: const [],
          columns: _journalColumns,
          rows: _journalRows(scoped),
          footerPairs: _journalFooter(scoped),
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _scopedReport(scope, report);
        // ن-91 (م10): الفاصل من الإعدادات + عمود العملة المستقل.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildCsvSnapshot(
          title: S.journalBookTitle,
          columns: [..._journalColumns, S.currencyColumnLabel],
          // ن-45 (س322): الدفتر (2) والحساب (3) والطرف (4) أسماء.
          textColumns: const [
            false, false, true, true, true, false, false, false,
          ],
          rows: [
            for (final row in _journalRows(scoped)) [...row, baseCode ?? '—'],
          ],
          footer: _journalFooter(scoped),
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _scopedReport(scope, report);
        return buildXlsxSnapshot(
          title: S.journalBookTitle,
          columns: _journalColumns,
          rows: _journalRows(scoped),
          footer: _journalFooter(scoped),
        );
      },
    );
  }

  /// تقرير الدفتر بالنطاق — (ج) قراءة جديدة بلا مدى ولا فلتر دفتر ف(ب)
  /// عين التقرير المعروض القائم حرفاً (عرف F-166: صورة العرض ذاتها).
  Future<JournalBookReport> _scopedReport(
      DiqqahShareScope scope, JournalBookReport current) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return widget.db.journalBookReport();
      case DiqqahShareScope.filtered:
      case DiqqahShareScope.displayed:
        return current;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.journalBookTitle)),
      body: FutureBuilder<JournalBookReport>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // المدى الفاسد يُعرض بلسان المدقق من الـFutureBuilder —
            // لا صمت ولا انهيار (D-077: المدقق حرس أول).
            // س374: ورسالة المدقق برمزها الآن (عرف س107)، وكل خطأ آخر
            // رسالة ودية برمزها — والخام للسجل بالتغليف من قبلُ.
            final e = snapshot.error!;
            return Center(
              child: Text(
                e is ReportValidationException
                    ? '${e.errors.map(describeReportValidationError).join(S.semicolonSpace)}'
                      '${dqTag(e)}'
                    : dqLoadErrorText(e, S.journalBookTitle),
              ),
            );
          }
          if (!snapshot.hasData) return _reportWait();
          final report = snapshot.data!;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  children: [
                    // س235 (توحيد النمط بكلمة المالك): النوع منسدلة
                    // مستقلة — والمدى بشريطه الفوري الموحد أدناه.
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _journalKind,
                            decoration:
                                 InputDecoration(labelText: S.bookLabel),
                            items: [
                               DropdownMenuItem<String>(
                                  value: null, child: Text(S.allLabel)),
                              for (final e in _journalKindLabels.entries)
                                DropdownMenuItem<String>(
                                    value: e.key, child: Text(e.value)),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _journalKind = value;
                                _reload();
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // س235: شريط المدى الفوري الموحد — الخمسة وحقلا
                    // من/إلى بلا زر عرض (التطبيق الفوري بديبونس قصير).
                    DiqqahInstantRangeBar(
                        from: _from, to: _to, onReload: _reload),
                  ],
                ),
              ),
              Card(
                margin: const EdgeInsets.all(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        S.totalsDebitCredit(formatMinorAmount(report.totalDebitMinor), formatMinorAmount(report.totalCreditMinor)),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      // الموجة 6 الدفعة 2/ب (D-257/D-258/D-313): الزران
                      // المستقلان داخل بطاقة المجاميع دخلا مسار المشاركة
                      // — أيقونة واحدة بطرف البطاقة (لا أعمدة دائمة).
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: IconButton(
                          tooltip: S.shareAction,
                          icon: const Icon(Icons.ios_share),
                          onPressed: () => _share(report),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: report.entries.isEmpty
                    ? _reportEmpty(S.noEntriesInRange)
                    : ListView(
                        // م06 (س205): الهامش التكيفي — العريض يتوسّط.
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          for (final entry in report.entries)
                            Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              child: Column(
                                children: [
                                  ListTile(
                                    title: Text(
                                        S.withEntryAndDesc(entry.moveDate, entry.moveNumber, entry.journalName)),
                                    subtitle: entry.narration == null ||
                                            entry.narration!.isEmpty
                                        ? null
                                        : Text(entry.narration!),
                                    dense: true,
                                  ),
                                  for (final line in entry.lines)
                                    ListTile(
                                      dense: true,
                                      title: Text(
                                          '${line.accountCode} ${line.accountName}'),
                                      subtitle: line.partyName == null
                                          ? null
                                          : Text(S.partyOf(line.partyName)),
                                      trailing: Text(
                                          S.debitCreditOf(formatMinorAmount(line.debitMinor), formatMinorAmount(line.creditMinor))),
                                    ),
                                ],
                              ),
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

/// تقرير المخزون (س-74/س-82): الكمية والقيمة من السجل والمتوسط عرضاً
/// حصراً بالرسة المعتمدة.
///
/// س-128 (دفعة 10/D-118): عمود صورة في الشاشة والمطبوع — بمفتاحه
/// المستقل من الإعدادات (D-123، افتراضه معطل) والنائب البصري لمن بلا
/// صورة (س-125/D-122).
/// س-144/س-145 (دفعة 13/D-136): اسم الصنف في أي صف مدخلاً — النقر
/// يفتح ورقة الصنف — والعزل على الصنف الواحد (رصيده) عرضٌ مفلتر لا
/// حساب جديد.
/// درس السرد الموثق (علّة CI 2026-10-29 س23) بوجهه المستقبلي: المستقبل
/// يُنشأ مرة واحدة لعمر الحالة لا في build — إنشاؤه في build يعيد
/// FutureBuilder الانتظار عند كل إطار فيحلّق الجلب والتحديث بلا نهاية
/// ويحرق pumpAndSettle بمهلته الكاملة.
/// مطابقة دفتر المخزون (الدفعة 31 — ثامنة م2): ثابت المطابقة D-067/F-178
/// معروض للمالك كما هو — «متطابقة ✓» ليرى الربط عيناً، و«ميل» بأرقامه
/// إن ظهر مستحيلاً بنياً (نمط شارة الميزان F-068: الصدق لا الطمْر).
/// الصفوف بترتيب الكود والإجماليان أسفلها — والتصدير والطباعة بصفوف
/// العرض ذاتها (F-166: لا تقرير بلا زر CSV).
class LedgerReconView extends StatelessWidget {
  final DiqqahDatabase db;

  const LedgerReconView({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.stockLedgerMatchTitle)),
      body: FutureBuilder<InventoryReconciliationReport>(
        future: db.inventoryLedgerReconciliation(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final report = snapshot.data!;
          if (report.rows.isEmpty) {
            return _reportEmpty(S.noStockMovesYet);
          }
          final  docColumns = [S.itemLabel, S.byLedgerEntries, S.byMovements, S.varianceLabel];
          final docRows = [
            for (final row in report.rows)
              [
                '${row.sku} ${row.name}',
                formatMinorAmount(row.ledgerValueMinor),
                formatMinorAmount(row.stockValueMinor),
                row.driftMinor == 0
                    ? S.matchedLabel
                    : formatMinorAmount(row.driftMinor),
              ],
          ];
          final footer = <(String, String)>[
            (S.totalByEntries, formatMinorAmount(report.ledgerTotalMinor)),
            (S.totalByMovements, formatMinorAmount(report.stockTotalMinor)),
            (S.varianceLabel, report.isMatched
                ? S.zeroLabel
                : formatMinorAmount(report.driftMinor)),
          ];
          return Column(
            children: [
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: db,
                  title: S.stockLedgerMatchTitle,
                  columns: docColumns,
                  rows: docRows,
                  // ن-45 (س322): الصنف (0) نص حر.
                  textColumns: const [true, false, false, false],
                  footer: footer,
                ),
              ),
              Card(
                margin: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                color: report.isMatched
                    // س182 (م05): حالات المطابقة من أدوار الثيم لا من
                    // أخضر/برتقالي خام — فتنصلح بالوضعين معاً.
                    ? diqqahLanesOf(context).positive.bg
                    : null,
                child: ListTile(
                  textColor: report.isMatched
                      ? diqqahLanesOf(context).positive.fg
                      : null,
                  leading: Icon(
                    report.isMatched
                        ? Icons.check_circle_outline
                        : Icons.warning_amber_outlined,
                    color: report.isMatched
                        ? diqqahLanesOf(context).positive.fg
                        : Theme.of(context).colorScheme.error,
                  ),
                  title: Text(report.isMatched
                      ? S.matchCorrect
                      : S.bookVarianceAlert),
                  subtitle: Text(
                      S.entriesVsStock(formatMinorAmount(report.ledgerTotalMinor), formatMinorAmount(report.stockTotalMinor))),
                ),
              ),
              // م07 (س205): صفوف المطابقة أعمدةً — وحالة الصف بلونها
              // الدلالي القائم (عرف م05: أدوار الثيم لا ألوان خام).
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    DiqqahReportTable(
                      columns: docColumns,
                      rows: [
                        for (final row in report.rows)
                          [
                            '${row.sku} ${row.name}',
                            formatMinorAmount(row.ledgerValueMinor),
                            formatMinorAmount(row.stockValueMinor),
                            row.driftMinor == 0
                                ? S.matchedCheck
                                : S.varianceOf(formatMinorAmount(row.driftMinor)),
                          ],
                      ],
                      numericColumns: const {1, 2, 3},
                      rowTextColors: [
                        for (final row in report.rows)
                          row.isMatched
                              ? diqqahLanesOf(context).positive.fg
                              : Theme.of(context).colorScheme.error,
                      ],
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
