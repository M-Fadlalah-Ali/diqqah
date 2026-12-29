part of 'reports_screen.dart';

// جزء من مكتبة التقارير (reports_screen.dart — قُسِّم بس429 بالخطوة 8-ب/3 نقلًا حرفياً):
// المخزون وحركة المستند. تاريخ القرارات والتجارب بسجل العمل.

class InventoryView extends StatefulWidget {
  final DiqqahDatabase db;

  /// س-145/D-136: العزل على الصنف الواحد — null يعني التقرير كاملاً.
  final int? isolatedItemId;
  final String? isolatedItemName;

  const InventoryView({
    super.key,
    required this.db,
    this.isolatedItemId,
    this.isolatedItemName,
  });

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  /// س375 (دفعة الصقل 8): القراءة قابلة للتجديد — كانت مرة واحدة
  /// لعمر الحالة فلا تسمع العودة من التفرّع (مثال المراجعة: عدّل
  /// بطاقة الصنف من التقرير وارجع تجد الأرقام القديمة حتى تعيد فتحه)
  /// — فالآن عودة التفرّع تجددها (إظهار الواقع F-016).
  late Future<List<dynamic>> _data;

  @override
  void initState() {
    super.initState();
    _data = _read();
  }

  /// صفوف التقرير مع الأصناف لمسارات صورها.
  Future<List<dynamic>> _read() => Future.wait([
    widget.db.inventoryReport(),
    widget.db.select(widget.db.items).get(),
    // س367 (استدراك F6 من مراجعة QA): صلاحية الجلسة مع القراءة —
    // المخزون بيانات صنف وتقرير معاً فحارساه بدائل (الأصناف أو
    // التقارير) والجلسة الخالية تمر (عرف س332).
    widget.db.sessionPermissions(),
  ]);

  Future<void> _reload() async =>
      // جسم الكتلة يعيد فراغاً — سهم يعيد المستقبل يرمي تأكيد
      // setState (درس س375) فيبتلعه التقاط الورقة بصمتاً.
      setState(() {
        _data = _read();
      });

  @override
  Widget build(BuildContext context) {
    final isolated = widget.isolatedItemId;
    return Scaffold(
      appBar: AppBar(
          title: Text(isolated == null
              ? S.stockReportTitle
              : S.balanceInStock(widget.isolatedItemName ?? ''))),
      body: FutureBuilder<List<dynamic>>(
        future: _data,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final rows = snapshot.data![0] as List<InventoryReportRow>;
          final items = snapshot.data![1] as List<Item>;
          // س367: حارس الجسم — من لا يملك الأصناف ولا التقارير يرى
          // رسالة لا صمت (الشاشة مدخلها الوحيد الورقة والقائمة).
          final perms = snapshot.data![2] as RolePermissions?;
          if (perms != null &&
              !perms.allows('items') &&
              !perms.allows('reports')) {
            return _reportEmpty(S.drillTileDenied(isolated == null
                ? S.stockReportTitle
                : S.balanceInStock(widget.isolatedItemName ?? '')));
          }
          final itemById = {for (final it in items) it.id: it};
          final withImages = printImageInventory.value;
          // س-145/D-136: العزل عرضٌ مفلتر فوق القراءة ذاتها — لا حساب جديد.
          final visibleRows = isolated == null
              ? rows
              : [
                  for (final row in rows)
                    if (row.itemId == isolated) row,
                ];
          if (visibleRows.isEmpty) {
            return _reportEmpty(S.noStockYet);
          }
          // أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 — الدفعة 20).
          final  docColumns = [
            S.itemLabel, S.warehouseLabel, S.quantityLabel, S.valueLabel, S.averageLabel
          ];
          final docRows = [
            for (final row in visibleRows)
              [
                '${row.sku} ${row.name}',
                row.warehouseName ?? S.unspecifiedLabel,
                '${row.qtyBase}',
                formatMinorAmount(row.totalValueMinor),
                row.avgCostBaseMinor == null
                    ? '—'
                    : formatMinorAmount(row.avgCostBaseMinor!),
              ],
          ];
          return Column(
            children: [
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: widget.db,
                  title: isolated == null
                      ? S.stockReportTitle
                      : S.balanceInStock(widget.isolatedItemName ?? ''),
                  columns: docColumns,
                  rows: docRows,
                  // ن-91 (م10): عمود العملة المستقل بتصدير CSV —
                  // القيم بالتكلفة أساسية والمطبوع كما كان.
                  withCurrencyColumn: true,
                  // ن-45 (س322): الصنف (0) والمستودع (1) نصان حران.
                  textColumns: const [true, true, false, false, false],
                  // س-128/D-123: الصور تُقرأ حصراً حين يُختار PDF
                  // وبمفتاح مفعّل — والافتراضي معطل فلا قراءة ملفات
                  // بلا سبب (عين كسل الطباعة القائم حرفاً).
                  pdfRowMedia: withImages
                      ? () async {
                          final rowImages = [
                            for (final row in visibleRows)
                              await loadReportImageBytes(
                                  itemById[row.itemId]?.imageFile),
                          ];
                          final rowLetters = [
                            for (final row in visibleRows)
                              itemById[row.itemId]?.name ?? S.itemSingular,
                          ];
                          return (rowImages, rowLetters);
                        }
                      : null,
                ),
              ),
              Expanded(
                child: ListView(
                  // م06 (س205): الهامش التكيفي — العريض يتوسّط، وصور
                  // الصفوف القائمة باقية بعرفها (D-123) فلا جدولاً هنا.
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    for (final row in visibleRows)
                      ListTile(
                        leading: withImages
                            ? ItemImageBox(
                                imagePath: itemById[row.itemId]?.imageThumb,
                                itemName: row.name,
                                size: 44,
                              )
                            : null,
                        title: Text('${row.sku} ${row.name}'),
                        subtitle: Text(
                            S.warehouseAndAverage(row.warehouseName ?? S.unspecifiedLabel, row.avgCostBaseMinor == null ? '—' : formatMinorAmount(row.avgCostBaseMinor!))),
                        trailing: Text(
                            '${row.qtyBase} × ${formatMinorAmount(row.totalValueMinor)}'),
                        // س-144/D-136: اسم الصنف مدخلاً — النقر يفتح ورقته.
                        // س375: العودة من الورقة تجدد القراءة.
                        onTap: () => showItemSheet(context, widget.db,
                            row.itemId, '${row.sku} ${row.name}',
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

/// صورة عرض موحدة لحركة صنف — تُبنى من صفوف البيع أو الشراء فتُقرأ
/// الدفعتان بلسان واحد. س-128: الصورة ترويسة تأكيد أعلى الكشف —
/// تنظر إلى وجه الصنف قبل أرقامه، بمفتاحها المستقل (D-123).
class _MovementDisplay {
  final String title;
  final String subtitle;
  final String trailing;
  final int itemId;
  final String name;

  const _MovementDisplay(
    this.title,
    this.subtitle,
    this.trailing, {
    required this.itemId,
    required this.name,
  });
}

/// شاشة الحركة بمدى تاريخ (س-75/س-83 للمبيعات وس-84 للمشتريات): المدى
/// يُدقق قبل لمس القاعدة أصلاً، والمدى الغائب يعطي رسالة لا صمت.
///
/// س-144/س-145 (دفعة 13/D-136): اسم الصنف في أي صف مدخلاً — النقر
/// يفتح ورقة الصنف — والعزل على الصنف الواحد (مبيعاته/مشترياته)
/// بمدى D-113 الافتراضي القابل للتعديل — عرضٌ مفلتر لا حساب جديد.
class MovementView extends StatefulWidget {
  final DiqqahDatabase db;

  /// صحيح: مبيعات وحركة الأصناف — كاذب: تقرير المشتريات المستقل.
  final bool sales;

  /// س-145/D-136: العزل على الصنف الواحد — null يعني التقرير كاملاً.
  final int? isolatedItemId;
  final String? isolatedItemName;

  const MovementView({
    super.key,
    required this.db,
    required this.sales,
    this.isolatedItemId,
    this.isolatedItemName,
  });

  @override
  State<MovementView> createState() => _MovementViewState();
}

class _MovementViewState extends State<MovementView> {
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();
  String? _error;
  List<_MovementDisplay>? _rows;

  /// س367 (استدراك F6 من مراجعة QA): صلاحية الجلسة لوجه الحركة —
  /// null أثناء التحميل فلا حكم، وبعد الإجابة يحكم العرض، والجلسة
  /// الخالية تمر (عرف س332).
  RolePermissions? _perms;
  bool _permsLoaded = false;

  /// ن-20 (س322): أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 —
  /// الدفعة 20) — getter حي لا حقل مأسور: يتبدل مع تبديل اللغة زمن
  /// التشغيل (س238) بدل البقاء بلغة الإقلاع.
  static List<String> get _movementColumns =>
      [S.itemLabel, S.detailLabel, S.netLabel];

  /// صفوف العرض ذاتها للمشاركة — تجميع واحد فلا انحراف (عرف F-166).
  List<List<String>> _movementDocRows(List<_MovementDisplay> rows) => [
        for (final row in rows) [row.title, row.subtitle, row.trailing],
      ];

  /// خريطة الأصناف لمسارات صورها (س-128) — تُحمّل مع كل عرض.
  Map<int, Item> _itemById = {};

  String? _thumbPathOf(int itemId) => _itemById[itemId]?.imageThumb;

  String? _filePathOf(int itemId) => _itemById[itemId]?.imageFile;

  @override
  void initState() {
    super.initState();
    _fillDefaultRange();
    _loadPerms();
  }

  Future<void> _loadPerms() async {
    final perms = await widget.db.sessionPermissions();
    if (!mounted) return;
    setState(() {
      _perms = perms;
      _permsLoaded = true;
    });
  }

  /// س-118 (D-113): افتراضيات المدى بلفظ المالك «اجعل "من" تاريخ أول
  /// العام الحالي أو تاريخ أول المدة المحدد إن لم يكن هو بداية العام،
  /// واجعل "إلى" تاريخ اليوم الحالي» — «من» أول السنة أو أول مستند
  /// مرحّل أيهما أحدث (earliestDocumentDate قراءة خالصة نمط D-088)،
  /// و«إلى» اليوم — وكلاهما قابل للتعديل اليدوي.
  Future<void> _fillDefaultRange() async {
    final earliest = await widget.db.earliestDocumentDate();
    if (!mounted) return;
    final jan1 = '${DateTime.now().year}-01-01';
    final from =
        (earliest != null && earliest.compareTo(jan1) > 0) ? earliest : jan1;
    setState(() {
      _from.text = from;
      _to.text = todayIsoDate();
    });
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    setState(() {
      _error = null;
      _rows = null;
    });
    try {
      final out = await _readMovement(_from.text.trim(), _to.text.trim());
      if (!mounted) return;
      // س-145/D-136: العزل داخل القراءة ذاتها (لا حساب جديد).
      setState(() => _rows = out);
    } on ReportValidationException catch (e) {
      await dqLog(widget.db, e, context: 'report.run');
      if (!mounted) return;
      setState(() => _error =
          '${e.errors.map(describeReportValidationError).join(S.semicolonSpace)}'
          '${dqTag(e)}');
    }
  }

  /// قراءة الحركة بمدى وبناء صورة عرضها الموحدة — عين مسار _run
  /// القائم حرفاً (بذر خريطة الأصناف لصورها وعرضها المشترك) يخدم
  /// الجاري والنطاق الأوسع ج معاً — والعزل على الصنف هوية الشاشة
  /// (عنوانها للمستند المعزول) فيطبق في القراءتين جميعاً (س-145/D-136:
  /// عرضٌ مفلتر لا حساب جديد).
  Future<List<_MovementDisplay>> _readMovement(
      String fromText, String toText) async {
    final items = await widget.db.select(widget.db.items).get();
    final itemById = {for (final it in items) it.id: it};
    _itemById = itemById;
    final List<_MovementDisplay> out;
    if (widget.sales) {
      final rows = await widget.db.salesMovementReport(
        fromText: fromText,
        toText: toText,
      );
      out = [
        for (final r in rows)
          _MovementDisplay(
            '${r.sku} ${r.name}',
            S.salesReturnsDetail(r.qtySoldBase, formatMinorAmount(r.salesValueBaseMinor), r.qtyReturnedBase, formatMinorAmount(r.returnsValueBaseMinor)),
            S.netOf(r.netQtyBase, formatMinorAmount(r.netValueBaseMinor)),
            itemId: r.itemId,
            name: itemById[r.itemId]?.name ?? r.name,
          ),
      ];
    } else {
      final rows = await widget.db.purchasesMovementReport(
        fromText: fromText,
        toText: toText,
      );
      out = [
        for (final r in rows)
          _MovementDisplay(
            '${r.sku} ${r.name}',
            S.purchasesReturnsDetail(r.qtyPurchasedBase, formatMinorAmount(r.purchasesValueBaseMinor), r.qtyReturnedBase, formatMinorAmount(r.returnsValueBaseMinor)),
            S.netOf(r.netQtyBase, formatMinorAmount(r.netValueBaseMinor)),
            itemId: r.itemId,
            name: itemById[r.itemId]?.name ?? r.name,
          ),
      ];
    }
    final isolated = widget.isolatedItemId;
    return isolated == null
        ? out
        : [
            for (final row in out)
              if (row.itemId == isolated) row,
          ];
  }

  /// مشاركة الحركة بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب —
  /// D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين: (ج) كل السجلات من البداية — بحدّين حارسين صيغةً صالحين
  /// لا قيمتين معروضتين (0000-01-01 و9999-12-31) فالحركة كلها من
  /// أول الزمن — ف(ب) نتيجة المدى الحالي — عين الصفوف المعروضة
  /// حرفاً — والعزل هوية الشاشة لا فلترها فيبقى بالنطاقين — وصور
  /// الحركة بمفتاحها المستقل تُقرأ حصراً حين يُختار PDF (س-128/D-123).
  Future<void> _share(String title) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '$title.pdf',
      csvName: '$title.csv',
      excelName: '$title.xlsx',
      logContext: 'report.movement_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) async {
        final scoped = await _scopedRows(scope);
        List<Uint8List?>? rowImages;
        List<String>? rowLetters;
        if (printImageMovement.value) {
          rowImages = [
            for (final row in scoped)
              await loadReportImageBytes(_filePathOf(row.itemId)),
          ];
          rowLetters = [
            for (final row in scoped) row.name,
          ];
        }
        return buildDocumentPdf(
          db: widget.db,
          title: title,
          headerPairs: const [],
          columns: _movementColumns,
          rows: _movementDocRows(scoped),
          footerPairs: const [],
          rowLeadingImages: rowImages,
          rowPlaceholderLetters: rowLetters,
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _scopedRows(scope);
        // ن-91 (م10): الفاصل من الإعدادات — الكميات لا عملة لها فلا
        // عمود عملة بحركة الصنف.
        return buildCsvSnapshot(
          title: title,
          columns: _movementColumns,
          // ن-45 (س322): عنوان الصف (الصنف) وتفصيله نصان حران.
          textColumns: const [true, true, false],
          rows: _movementDocRows(scoped),
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _scopedRows(scope);
        return buildXlsxSnapshot(
          title: title,
          columns: _movementColumns,
          rows: _movementDocRows(scoped),
        );
      },
    );
  }

  /// صفوف الحركة بالنطاق — (ج) قراءة بلا حدود الزمن ف(ب) عين الصفوف
  /// المعروضة القائمة حرفاً (عرف F-166: صورة العرض ذاتها).
  Future<List<_MovementDisplay>> _scopedRows(DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return _readMovement('0000-01-01', '9999-12-31');
      case DiqqahShareScope.filtered:
      case DiqqahShareScope.displayed:
        return _rows ?? const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isolatedItemId == null
        ? (widget.sales ? S.itemSalesMovementTitle : S.purchasesReportTitle)
        : (widget.sales
            ? S.salesOf(widget.isolatedItemName ?? '')
            : S.purchasesOf(widget.isolatedItemName ?? ''));
    // س367: حارس الجسم — وجه الحركة محتواه تقارير (مستندات وأطراف
    // ومبالغ) فمن لا يملك وحدة التقارير يرى رسالة لا صمت، والمدخلان
    // (البلاطة والقائمة) يحرسانه من قبلُ ف هذا حرس النفس الثالث.
    if (_permsLoaded && _perms != null && !_perms!.allows('reports')) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: _reportEmpty(S.drillTileDenied(title)),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                // س235: شريط المدى الفوري الموحد — الخمسة وحقلا
                // من/إلى بلا زر عرض (التطبيق الفوري بديبونس قصير).
                DiqqahInstantRangeBar(
                    from: _from, to: _to, onReload: _run),
                if (_rows != null)
                  _ReportShareButton(
                    onShare: () => _share(title),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _rows == null
                ?  Center(child: Text(S.enterRangeThenView))
                : _rows!.isEmpty
                    ? _reportEmpty(S.noMovementInRange)
                    : ListView(
                        // م06 (س205): الهامش التكيفي — العريض يتوسّط،
                        // وصور الصفوف القائمة باقية بعرفها (D-123).
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          for (final row in _rows!)
                            ListTile(
                              leading: printImageMovement.value
                                  ? ItemImageBox(
                                      imagePath: _thumbPathOf(row.itemId),
                                      itemName: row.name,
                                      size: 44,
                                    )
                                  : null,
                              title: Text(row.title),
                              subtitle: Text(row.subtitle),
                              trailing: Text(row.trailing),
                              // س-144/D-136: اسم الصنف مدخلاً — النقر
                              // يفتح ورقة الصنف من مواضعها الخمسة.
                              // س375: العودة من الورقة تجدد القراءة.
                              onTap: () => showItemSheet(
                                  context, widget.db, row.itemId, row.name,
                                  onEdited: _run),
                            ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
