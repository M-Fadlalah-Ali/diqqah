part of 'reports_screen.dart';

// جزء من مكتبة التقارير (reports_screen.dart — قُسِّم بس429 بالخطوة 8-ب/3 نقلًا حرفياً):
// الذمم المدينة والدائنة وأعمارها. تاريخ القرارات والتجارب بسجل العمل.

/// تقرير الذمم (س-73/س-81): الاتجاهان كما يفهمهما صاحب المنشأة — والصفر
/// لا ذمة فلا صف.
///
/// س-136 (D-130، دفعة 11): خيار «حسب النوع» أعلى التقرير بلفظ المالك
/// «في التقارير التي فيها أكثر من نوع يجب أن يوجد خيار: حسب النوع،
/// مثال على ذلك تقرير الذمم المدينة والدائنة، فأنا أريد المدينة ثم
/// الدائنة» — الكل بترتيب المدينة ثم الدائنة، والفلتر عرضٌ فوق القراءة
/// القائمة ذاتها فلا تغيير في القراءة ولا أرقامها. والقاعدة العامة
/// الموثقة: **كل تقرير فيه أكثر من نوع له خيار «حسب النوع»**.
class _ReceivablesPayablesView extends StatefulWidget {
  final DiqqahDatabase db;

  const _ReceivablesPayablesView({required this.db});

  @override
  State<_ReceivablesPayablesView> createState() =>
      _ReceivablesPayablesViewState();
}

class _ReceivablesPayablesViewState extends State<_ReceivablesPayablesView> {
  /// س375 (دفعة الصقل 8): القراءة قابلة للتجديد — عودة التفرّع من
  /// صفوفها (تعديل بطاقة الطرف) تجددها فلا تبقى الأسماء القديمة
  /// ثابتة (إظهار الواقع F-016).
  late Future<List<ReceivablesPayablesRow>> _data;

  @override
  void initState() {
    super.initState();
    _data = _read();
  }

  Future<List<ReceivablesPayablesRow>> _read() => dqLogged(
      widget.db, 'report.receivables',
      () => widget.db.receivablesPayablesReport());

  Future<void> _reload() async =>
      // جسم الكتلة يعيد فراغاً — سهم يعيد المستقبل يرمي تأكيد
      // setState (درس س375) فيبتلعه التقاط الورقة بصمتاً.
      setState(() {
        _data = _read();
      });

  /// قيمة الفلتر: null = الكل، true = مدينة (هم يدينون لنا)،
  /// false = دائنة (نحن مدينون لهم).
  bool? _kind;

  /// مشاركة الذمم بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب —
  /// D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين لهذا السطح ذي الفلتر: (ج) كل السجلات من البداية —
  /// الكل بلا فلتر النوع بترتيب المدينة ثم الدائنة (عين ترتيب «الكل»
  /// القائم) — ف(ب) نتيجة الفلاتر الحالية — عين الصفوف المعروضة
  /// (فلتر النوع الجاري) — والاسم على قاعدة السطح والفعنوان داخل
  /// المستند بلسان نطاقه (الملف يُسمّى قبل اختيار النطاق بطبيعة
  /// المسار فاسم السطح أصدق ثابت).
  Future<void> _share(List<ReceivablesPayablesRow> all) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${S.receivablesPayablesTitle}.pdf',
      csvName: '${S.receivablesPayablesTitle}.csv',
      excelName: '${S.receivablesPayablesTitle}.xlsx',
      logContext: 'report.receivables_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) => buildDocumentPdf(
        db: widget.db,
        title: _scopedTitle(scope),
        headerPairs: const [],
        columns: _docColumns,
        rows: _scopedDocRows(scope, all),
        footerPairs: const [],
        format: resolvePageFormat(docKind: 'report'),
      ),
      buildCsv: (scope, csvSeparator) => Future(() async {
        // ن-91 (م10): الفاصل من الإعدادات + عمود العملة المستقل
        // (كود الأساسية) — والأرقام أرقام الشاشة حرفاً (F-166).
        final baseCode = await widget.db.baseCurrencyCode();
        return buildCsvSnapshot(
          title: _scopedTitle(scope),
          columns: [..._docColumns, S.currencyColumnLabel],
          // ن-45 (س322): الطرف (0) عمود اسم حر — والعملة (3) نص.
          textColumns: const [true, false, false, false],
          rows: [
            for (final row in _scopedDocRows(scope, all))
              [...row, baseCode ?? '—'],
          ],
          separator: csvSeparator,
        );
      }),
      buildExcel: (scope) => Future(() async {
        // ن-91 (م10): أكسل بصورة الملف ذاتها — عمود العملة معه.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildXlsxSnapshot(
          title: _scopedTitle(scope),
          columns: [..._docColumns, S.currencyColumnLabel],
          rows: [
            for (final row in _scopedDocRows(scope, all))
              [...row, baseCode ?? '—'],
          ],
        );
      }),
    );
  }

  /// أعمدة المستند الموحدة للنطاقين — عين أعمدة العرض القائمة.
  static List<String> get _docColumns => [
    S.partyLabel,
    S.directionLabel,
    S.amountLabel,
  ];

  /// عنوان المستند بلسان نطاقه — (ج) عنوان التقرير الكامل ف(ب) لسان
  /// الفلتر الجاري (عين لسان الطباعة القائم حرفاً).
  String _scopedTitle(DiqqahShareScope scope) =>
      scope == DiqqahShareScope.allRecords
          ? S.receivablesPayablesTitle
          : (_kind == null
              ? S.receivablesPayablesTitle
              : (_kind! ? S.receivablesSide : S.payablesSide));

  /// صفوف المستند بالنطاق — (ج) الكل بترتيب المدينة ثم الدائنة ف(ب)
  /// الصفوف المعروضة القائمة حرفاً (عرف F-166: صورة العرض ذاتها —
  /// والفلتر الغائب («الكل») يعرض الكل المرتّب عين الترتيب القائم).
  List<List<String>> _scopedDocRows(
      DiqqahShareScope scope, List<ReceivablesPayablesRow> all) {
    final scoped = scope == DiqqahShareScope.allRecords || _kind == null
        ? [
            ...all.where((r) =>
                r.direction == PartyBalanceDirection.theyOweUs),
            ...all.where((r) =>
                r.direction != PartyBalanceDirection.theyOweUs),
          ]
        : [
            for (final r in all)
              if ((r.direction == PartyBalanceDirection.theyOweUs) ==
                  _kind)
                r,
          ];
    return [
      for (final row in scoped)
        [
          row.partyName,
          row.direction == PartyBalanceDirection.theyOweUs
              ? S.theyOweUs
              : S.weOweThem,
          formatMinorAmount(row.amountMinor),
        ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.receivablesPayablesTitle)),
      body: FutureBuilder<List<ReceivablesPayablesRow>>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
            return Center(
                child: Text(dqLoadErrorText(
                    snapshot.error!, S.receivablesPayablesTitle)));
          }
          if (!snapshot.hasData) return _reportWait();
          final all = snapshot.data!;
          if (all.isEmpty) {
            return _reportEmpty(S.noReceivables);
          }
          // الترتيب الافتراضي بلفظ المالك: المدينة ثم الدائنة — وكل
          // مجموعة بأسمائها.
          List<ReceivablesPayablesRow> rows;
          if (_kind == null) {
            rows = [
              ...all.where((r) =>
                  r.direction == PartyBalanceDirection.theyOweUs),
              ...all.where((r) =>
                  r.direction != PartyBalanceDirection.theyOweUs),
            ];
          } else {
            rows = [
              for (final r in all)
                if ((r.direction == PartyBalanceDirection.theyOweUs) ==
                    _kind)
                  r,
            ];
          }
          // أجزاء المستند مشتركة بين العرض والمشاركة (F-166 — الدفعة
          // 20): صفوف الفلتر المعروضة ذاتها لا إعادة قراءة ولا حساب —
          // ولسان الفلتر بنطاقه لمستند المشاركة من _scopedTitle.
          final  docColumns = [S.partyLabel, S.directionLabel, S.amountLabel];
          final docRows = [
            for (final row in rows)
              [
                row.partyName,
                row.direction == PartyBalanceDirection.theyOweUs
                    ? S.theyOweUs
                    : S.weOweThem,
                formatMinorAmount(row.amountMinor),
              ],
          ];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<bool>(
                        initialValue: _kind,
                        decoration:
                             InputDecoration(labelText: S.byTypeLabel),
                        items:  [
                          DropdownMenuItem<bool>(
                              value: null, child: Text(S.allLabel)),
                          DropdownMenuItem<bool>(
                              value: true,
                              child: Text(S.receivableTypeSide)),
                          DropdownMenuItem<bool>(
                              value: false,
                              child: Text(S.payableTypeSide)),
                        ],
                        onChanged: (value) =>
                            setState(() => _kind = value),
                      ),
                    ),
                  ],
                ),
              ),
              // الموجة 6 الدفعة 2/ب: شريط الزر الواحد سطرٌ مستقل
              // أسفل الفلاتر — أيقونة المشاركة لا تضيق القائمة المنسدلة
              // تحت حدّها الأدنى (بقاء درس جولة 182 بقانونه).
              _ReportShareButton(
                onShare: () => _share(all),
              ),
              Expanded(
                child: rows.isEmpty
                    ? _reportEmpty(S.noReceivablesOfType)
                    // م07 (س205): صفوف الذمم أعمدةً — الطرف والاتجاه
                    // والمبلغ بعمودها، ونقر الصف بعرفه القائم (س-147).
                    : ListView(
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          DiqqahReportTable(
                            columns: docColumns,
                            rows: docRows,
                            numericColumns: const {2},
                            onRowTap: (index) => showPartySheet(
                                context,
                                widget.db,
                                rows[index].partyId,
                                rows[index].partyName,
                                // س375: العودة من الورقة تجدد القراءة.
                                onEdited: _reload),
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

/// تقرير أعمار الذمم (س-151/D-149 — دفعة 15): كل طرف بمبلغه المفتوح
/// موزعاً على فهرات التأخر — قراءة خالصة فوق محرك المصالحة المنجز
/// (D-140 روحاً من س46) بلا ترحيلة ولا حساب جديد.
///
/// الفوهج إعدادات لا كود (قرار الدراسة): قوائم جاهزة بقائمة منسدلة
/// محفوظة بمخزن الخيارات (نمط D-123)، والافتراض 30/60/90/120.
/// والفلتر «حسب النوع» بقاعدة D-130 الموثقة: الكل بترتيب المدينة ثم
/// الدائنة — وكل اسم يصير مدخلاً (D-135): النقر على الطرف يعرض
/// فواتيره المفتوحة بأيام تأخرها.
class _AgingView extends StatefulWidget {
  final DiqqahDatabase db;

  const _AgingView({required this.db});

  @override
  State<_AgingView> createState() => _AgingViewState();
}

class _AgingViewState extends State<_AgingView> {
  /// فلتر النوع بقاعدة D-130 — null الكل، sale مدينة، purchase دائنة.
  String? _kind;

  Future<AgingReport>? _future;

  static final  Map<String, String> _kindLabels = {
    'sale': S.receivableFromSales,
    'purchase': S.payableFromPurchases,
  };

  @override
  void initState() {
    super.initState();
    agingPresetIndex.addListener(_onPrefs);
    _reload();
  }

  @override
  void dispose() {
    agingPresetIndex.removeListener(_onPrefs);
    super.dispose();
  }

  /// تغيّر مخزن الفوهج يعيد القراءة بالقائمة الجديدة (درس السرد
  /// الكسول: المستقبل يُنشأ بأمر صريح هنا لا في build).
  void _onPrefs() {
    if (!mounted) return;
    _reload();
  }

  void _reload() {
    setState(() {
      _future = dqLogged(
          widget.db,
          'report.aging',
          () => widget.db.agingReport(
                thresholds: agingThresholds,
                kindStorageValue: _kind,
              ));
    });
  }

  String get _kindLabel => _kind == null
      ? S.agingTitle
      : S.agingOf(_kindLabels[_kind]!);

  /// لسان صف الطرف — الفوهج غير الصفرية حصراً فلا صمت ولا ضجيج.
  /// (س205: حُذف بتحويل صفوف الأعمار للجدول الموحد م07 — خلايا الجدول
  /// سلاسل صفوف المستند ذاتها فلا لساناً ملموماً بالعرض.)

  /// أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 — الدفعة 20):
  /// تجميع واحد لصفوف العرض فما يُصدَّر هو المعروض حرفاً لا إعادة حساب.
  List<String> _agingColumns(AgingReport report) => [
        S.partyLabel,
        S.directionLabel,
        ...report.bucketLabels,
        S.totalLabel,
      ];

  List<List<String>> _agingRows(AgingReport report) => [
        for (final party in report.parties)
          [
            party.partyName,
            party.theyOweUs ? S.theyOweUs : S.weOweThem,
            for (final amount in party.bucketMinor)
              amount == 0 ? '—' : formatMinorAmount(amount),
            formatMinorAmount(party.totalMinor),
          ],
      ];

  List<(String, String)> _agingFooter(AgingReport report) => [
        for (var i = 0; i < report.bucketLabels.length; i++)
          if (report.bucketTotalsMinor[i] > 0)
            (
              report.bucketLabels[i],
              formatMinorAmount(report.bucketTotalsMinor[i]),
            ),
        (S.totalLabel, formatMinorAmount(report.totalMinor)),
      ];

  /// مشاركة الأعمار بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب —
  /// D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين: (ج) كل السجلات من البداية — قراءة جديدة بلا فلتر
  /// النوع (أعمار البيع والشراء معاً) — ف(ب) نتيجة الفلتر الحالي —
  /// عين التقرير المعروض حرفاً — وفوهج الأعمار إعداداتٌ بنيوية التقرير
  /// لا فلترٌ فتبقى بالنطاقين (قرار الدراسة الموثق: الفوهج إعدادات
  /// لا كود) — وفترات الأعمار تُلحق تذييل CSV وأكسل كي لا يضيع سياق
  /// القياس عن المستورد (بقاء عرف F-166 القائم).
  Future<void> _share(AgingReport report) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${S.agingTitle}.pdf',
      csvName: '${S.agingTitle}.csv',
      excelName: '${S.agingTitle}.xlsx',
      logContext: 'report.aging_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) async {
        final scoped = await _scopedReport(scope, report);
        return buildDocumentPdf(
          db: widget.db,
          title: _scopedTitle(scope),
          headerPairs: [
            (S.agingPeriods, agingPresetLabel(scoped.thresholds)),
          ],
          columns: _agingColumns(scoped),
          rows: _agingRows(scoped),
          footerPairs: _agingFooter(scoped),
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _scopedReport(scope, report);
        // ن-91 (م10): الفاصل من الإعدادات + عمود العملة المستقل.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildCsvSnapshot(
          title: _scopedTitle(scope),
          columns: [..._agingColumns(scoped), S.currencyColumnLabel],
          // ن-45 (س322): الطرف (0) حر والبقية اتجاه وفوهج ومجاميع.
          textColumns: [
            true,
            false,
            ...List<bool>.filled(scoped.thresholds.length + 2, false),
          ],
          rows: [
            for (final row in _agingRows(scoped)) [...row, baseCode ?? '—'],
          ],
          footer: [
            (S.agingPeriods, agingPresetLabel(scoped.thresholds)),
            ..._agingFooter(scoped),
          ],
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _scopedReport(scope, report);
        return buildXlsxSnapshot(
          title: _scopedTitle(scope),
          columns: _agingColumns(scoped),
          rows: _agingRows(scoped),
          footer: [
            (S.agingPeriods, agingPresetLabel(scoped.thresholds)),
            ..._agingFooter(scoped),
          ],
        );
      },
    );
  }

  /// تقرير الأعمار بالنطاق — (ج) قراءة جديدة بلا فلتر النوع ف(ب) عين
  /// التقرير المعروض القائم حرفاً (عرف F-166: صورة العرض ذاتها).
  Future<AgingReport> _scopedReport(
      DiqqahShareScope scope, AgingReport current) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return widget.db.agingReport(
          thresholds: agingThresholds,
          kindStorageValue: null,
        );
      case DiqqahShareScope.filtered:
      case DiqqahShareScope.displayed:
        return current;
    }
  }

  /// عنوان المستند بلسان نطاقه — (ج) عنوان التقرير الكامل ف(ب) لسان
  /// الفلتر الجاري (عين لسان الطباعة القائم حرفاً).
  String _scopedTitle(DiqqahShareScope scope) =>
      scope == DiqqahShareScope.allRecords ? S.agingTitle : _kindLabel;

  /// س-135/D-135: اسم الطرف مدخل — الورقة تعرض فواتيره المفتوحة
  /// بأيام تأخرها فتُعرف الذمة تفصيلاً لا إجمالاً فقط.
  void _showPartyInvoices(AgingPartyRow party) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(party.partyName),
              subtitle: Text(party.theyOweUs
                  ? S.theyOweUsOpen
                  : S.weOweThemOpen),
            ),
            for (final inv in party.invoices)
              ListTile(
                title: Text(S.invoiceNumber(inv.number)),
                subtitle: Text(
                    S.dueDateWith(inv.dueDate ?? inv.invoiceDate, inv.daysOver < 0
                        ? S.notDue
                        : inv.daysOver == 0
                            ? S.dueToday
                            : S.overdueDays(inv.daysOver))),
                trailing: Text(formatMinorAmount(inv.remainingBaseMinor)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.agingTitle)),
      body: FutureBuilder<AgingReport>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
            return Center(
                child: Text(dqLoadErrorText(snapshot.error!, S.agingTitle)));
          }
          if (!snapshot.hasData) return _reportWait();
          final report = snapshot.data!;
          if (report.parties.isEmpty) {
            return _reportEmpty(S.noOpenReceivables);
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _kind,
                        decoration:
                             InputDecoration(labelText: S.byTypeLabel),
                        items:  [
                          DropdownMenuItem<String>(
                              value: null, child: Text(S.allLabel)),
                          DropdownMenuItem<String>(
                              value: 'sale', child: Text(S.receivableLabel)),
                          DropdownMenuItem<String>(
                              value: 'purchase', child: Text(S.payableLabel)),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _kind = value;
                            _reload();
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: agingPresetIndex.value,
                        decoration:  InputDecoration(
                            labelText: S.agingPeriods),
                        items: [
                          for (var i = 0;
                              i < kAgingBucketPresets.length;
                              i++)
                            DropdownMenuItem<int>(
                                value: i,
                                child: Text(
                                    agingPresetLabel(kAgingBucketPresets[i]))),
                        ],
                        // الفوهج إعدادات لا كود (قرار الدراسة) —
                        // الاختيار يُحفظ فيبقى لعجله، والمستمع
                        // يعيد القراءة بالقائمة الجديدة.
                        onChanged: (value) {
                          if (value == null) return;
                          saveAgingPreset(value);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              // F-166 (الدفعة 20) ثم الموجة 6 الدفعة 2/ب: زر المشاركة
              // الواحد سطرٌ مستقل أسفل الفلاتر — لا يضيق قائمتي الفلتر
              // تحت حدّهما الأدنى (بقاء درس جولة 182 بقانونه).
              _ReportShareButton(
                onShare: () => _share(report),
              ),
              Card(
                margin: const EdgeInsets.all(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    S.totalOf(formatMinorAmount(report.totalMinor)),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              // م07 (س205): صفوف الأعمار جدولاً بفوهجه كاملةً كما
              // تُطبع وتُصدَّر (عرف F-166) والصفر بشرطته «—»، ونقر
              // الصف بعرفه القائم (D-135).
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    DiqqahReportTable(
                      columns: _agingColumns(report),
                      rows: _agingRows(report),
                      numericColumns: {
                        for (var i = 2;
                            i < _agingColumns(report).length;
                            i++)
                          i,
                      },
                      onRowTap: (index) =>
                          _showPartyInvoices(report.parties[index]),
                      // س225 (الإجماليات بخط مزدوج المحاسبي داخل الجدول):
                      // فوهد الأعمار المجمعة أسفل الجدول — البيانات نفسها
                      // المطبوعة بالفقرة الزائفة (F-166) لا حساب جديد،
                      // والصفر بشرطته «—» بعرف الصفوف، والبطاقة العلوية
                      // بمجموعها البسيط باقية كما هي فلا موضع مختبر يزحزح.
                      footerRows: [
                        [
                          S.invoicesGroupTotal,
                          '',
                          for (var i = 0;
                              i < report.bucketLabels.length;
                              i++)
                            report.bucketTotalsMinor[i] == 0
                                ? '—'
                                : formatMinorAmount(
                                    report.bucketTotalsMinor[i]),
                          formatMinorAmount(report.totalMinor),
                        ],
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
