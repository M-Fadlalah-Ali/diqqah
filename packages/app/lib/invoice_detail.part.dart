part of 'invoices_screen.dart';

// جزء من هذه المكتبة (invoices_screen.dart — قُسِّم نقلًا حرفياً بالخطوة 8-ب):
// شاشة تفاصيل الفاتورة.
// تاريخ القرارات والتجارب بسجل العمل.


/// تفاصيل فاتورة — دفعة (11) ودفعة (12) معاً:
///
/// س-133 (D-127، دفعة 11): زرا «طباعة / PDF» و«مشاركة PDF» ظاهران بنصهما
/// أعلى التفاصيل — كانت أيقونتين صغيرتين بلا نص فلم يجدهما المالك بلفظه
/// «طباعة الفاتورة غير متاحة»، والقسيمة واحدة للجميع من نقطة واحدة
/// (buildInvoicePrintoutBytes).
///
/// س-137 (D-131، دفعة 12): عمود «مستلم» بسطور الفاتورة — مربع واحد
/// بلفظ المالك «أفضل عمود بعنوان "مستلم" تحته في كل سطر مربع يحدد عند
/// التسليم، وما ليس محدد يكون غير مستلم، أظن هذا يكفي» — التحديد يحفظ
/// بقاعدة البيانات فوراً ويتحدث على المرحّلة بلا فك إقفال (علم عمل لا
/// محاسبة). الدفعة 21 (F-168 بكلمة المالك): عمّم المربع لكل الأنواع
/// — بيعاً وشراءً ومردودات — ليكون فلتر الاستلام بالأرشيف ذا معنى
/// لكل النوع، وخانة المورد المسؤول باقت للبيع حصراً (D-132).
///
/// س-138 (D-132، دفعة 12): المورد المسؤول بكل سطر — اختيار يدوي من
/// الموردين مع اقتراح من آخر فاتورة شراء مرحّلة للصنف، والاختيار يُخزَّن
/// على السطر لا يُخمَّن لحظة العرض.
///
/// زر «تسليم الكل» (قرار المالك «يوجد زر تسليم الكل — لا بأس»، س43):
/// تعليم كل سطور الفاتورة مستلمة بضغطة — تسهيل البيع الذي يُسلَّم
/// دفعة واحدة. وبأمره ذاته بقت خانة «ملاحظة التسليم» خارج الدفعة.
class InvoiceDetailScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final int invoiceId;

  /// س326 (مسار التجربة الموحد): هل الشاشة مضمّنة بلوحة شل سطح المكتب
  /// المزدوج؟ — اللوحة المضمّنة بلا زر رجوع (الشل يملك التنقل: القائمة
  /// بجوار اللوحة أبداً لا تختفي)، والشاشة الكاملة على الضيّق برجوعها
  /// القائم حرفاً (الجوال لا يُمس).
  final bool embedded;

  const InvoiceDetailScreen({
    super.key,
    required this.db,
    required this.invoiceId,
    this.embedded = false,
  });

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  InvoiceDocument? _invoice;
  List<InvoiceLineDocument> _lines = [];
  Map<int, Item> _itemById = {};

  /// س-148/D-138 (دفعة 14): أساس عدّاد التسليم — الافتراضي الكميات
  /// بالواحدة بقائمة منسدلة في نفس السطر بقرار المالك، وأسماء الوحدات
  /// لتجميعها.
  DeliveryBasis _deliveryBasis = DeliveryBasis.quantities;
  Map<int, String> _unitNames = {};

  /// س-10 (الدفعة 30): أسماء مستويات التعبئة — الخلاصة «بالواحدة»
  /// بوحدة اللقطة لكل سطر.
  Map<int, String> _levelNameById = {};

  /// الموردون النشطون لخانة «المورد المسؤول» (س-138/D-132).
  List<Party> _suppliers = [];

  /// س-156/D-154 (دفعة 17): المدفوع من محرك المطابقة، ورمزا العملتين
  /// (المستند والأساس) من جدولهما — لسان نقدية/ذمة والمدفوع والباقي.
  int _covered = 0;
  String _docSuffix = '';
  String _baseSymbol = kBaseCurrencySymbol;

  /// اقتراح المورد لكل صنف — من آخر شراء مرحّل (قراءة عند التحميل
  /// حصراً؛ من يختار يُخزَّن فلا يعاد الاقتراح فوق اختيار).
  Map<int, int> _supplierSuggestion = {};

  bool _loaded = false;
  String? _error;
  bool _busy = false;

  /// س164: جلسة الصاحب وصورة آخر تقديم (هوية المنشئ) — فصل الأيدي:
  /// صاحب المسودة يرى زر الترحيل على مسودته، وصاحب البوابة على
  /// مسودات كل الأيدي (إفصاح لا حجب F-016).
  SessionInfo? _session;
  InvoiceSubmissionInfo? _submission;

  bool get _canPostOthers => _session?.canPostOthersInvoices ?? false;
  bool get _isCreator =>
      _session != null &&
      _submission != null &&
      _submission!.userId == _session!.user.id;
  bool get _canPostDraft => _canPostOthers || _isCreator;

  @override
  void initState() {
    super.initState();
    _load();
    _loadPerms();
  }

  /// س368 (الموجة المجمّعة دفعة الأمان 4): صلاحية الجلسة لشاشة تفاصيل
  /// الفاتورة — مدخلها القائمة وقائمة طرفه يحرسانها من قبلُ، وهذا حرس
  /// النفس لكل مدخل قادم (مثال المراجعة: من يبلغ التفاصيل من درب غير
  /// محرس لا ينشئ منها مرتجعاً). الجلسة الخالية تمر (عرف س332).
  RolePermissions? _perms;

  Future<void> _loadPerms() async {
    final perms = await widget.db.sessionPermissions();
    if (!mounted) return;
    setState(() => _perms = perms);
  }

  /// س326 (مسار التجربة الموحد — عيب اللوحة الجامدة): لوحة الشل تضمّن
  /// الشاشة ذاتها ويتبدّل معرفها بتبدّل الاختيار — فبدون هذه البوابة
  /// كانت القراءة عند الإنشاء حصراً فتتجمد اللوحة على أول فاتورة مهما
  /// تبدّل الاختيار بعدها. تغيّر المعرف يعيد القراءة، والمحتوى القائم
  /// يبقى ظاهراً حتى يصل الجديد (لا وميض انتظار بين اختيارين).
  @override
  void didUpdateWidget(covariant InvoiceDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.invoiceId != widget.invoiceId) _load();
  }

  /// التحميل الأول — كل بيانات الشاشة دفعة واحدة (درس السرد الكسول:
  /// لا Future يُنشأ داخل build).
  Future<void> _load() async {
    try {
      final invoice = await widget.db.invoiceById(widget.invoiceId);
      final lines = invoice == null
          ? const <InvoiceLineDocument>[]
          : await widget.db.invoiceLines(widget.invoiceId);
      final items = await widget.db.select(widget.db.items).get();
      final parties = await widget.db.select(widget.db.parties).get();
      // س-156/D-154: المغطى بالمحرك ورمز العملتين من جدولهما.
      final covered = invoice == null
          ? 0
          : await widget.db.invoiceCoveredDocMinor(widget.invoiceId);
      final currencies = await widget.db.currenciesOf();
      String baseCode = 'SYP';
      String docCode = '';
      for (final c in currencies) {
        if (c.id == 1) baseCode = c.code;
        if (invoice != null && c.id == invoice.currencyId) docCode = c.code;
      }
      final docSymbol = currencySymbol(docCode);
      // س-148/D-138: أسماء الوحدات لتجميع عدّاد التسليم «بالواحدة».
      final units = await widget.db.select(widget.db.units).get();
      // س-10 (الدفعة 30): أسماء المستويات لتجميع أسطر التعبئة بوحدتها.
      final groupLevels =
          await widget.db.select(widget.db.unitGroupLevels).get();
      final suggestions = <int, int>{};
      for (final line in lines) {
        final s = await widget.db
            .latestSupplierPartyIdForItem(line.itemId);
        if (s != null) suggestions[line.itemId] = s;
      }
      // س101: الجلسة وآخر تقديم معلق — زر الاعتماد بلسان دوره، والمانح
      // بلسانه على المسودة.
      final session = await loadSession(widget.db);
      final submission = invoice == null
          ? null
          : await widget.db.invoiceSubmissionOf(widget.invoiceId);
      if (!mounted) return;
      setState(() {
        _invoice = invoice;
        _lines = lines;
        _itemById = {for (final it in items) it.id: it};
        _suppliers = parties
            .where((p) => p.kind == 'supplier' && p.isActive)
            .toList();
        _supplierSuggestion = suggestions;
        _unitNames = {for (final u in units) u.id: u.name};
        _levelNameById = {for (final l in groupLevels) l.id: l.name};
        _covered = covered;
        _docSuffix = docSymbol.isEmpty ? S.inDocumentCurrency : docSymbol;
        _baseSymbol = currencySymbol(baseCode);
        _session = session;
        _submission = submission;
        _loaded = true;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.detail_load');
      if (!mounted) return;
      setState(() {
        _error = '$e${dqTag(e)}';
        _loaded = true;
      });
    }
  }

  /// إعادة قراءة السطور بعد تحديث علم التسليم أو المورد — الشاشة تعرض
  /// ما خُزّن حصراً.
  Future<void> _reloadLines() async {
    final lines = await widget.db.invoiceLines(widget.invoiceId);
    if (!mounted) return;
    setState(() => _lines = lines);
  }

  bool get _isSale =>
      _invoice != null &&
      InvoiceKind.fromStorage(_invoice!.kind) == InvoiceKind.sale;

  bool get _hasUndelivered => _lines.any((l) => !l.delivered);

  /// س-137/D-131: تحديد المربع يحفظ فوراً — لا علم مؤقت يضيع بإغلاق
  /// الشاشة، والرسالة عند الفشل لا صمت.
  Future<void> _toggleDelivered(InvoiceLineDocument line, bool value) async {
    setState(() => _busy = true);
    try {
      await widget.db.setInvoiceLineDelivered(line.id, delivered: value);
      await _reloadLines();
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.deliver');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.deliveryFlagFailed(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// زر «تسليم الكل» (س43 «لا بأس»): تعليم كل السطور غير المستلمة
  /// بضغطة واحدة.
  Future<void> _deliverAll() async {
    setState(() => _busy = true);
    try {
      for (final line in _lines.where((l) => !l.delivered)) {
        await widget.db.setInvoiceLineDelivered(line.id, delivered: true);
      }
      await _reloadLines();
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.deliver_all');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.deliveryFlagFailed(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// س-138/D-132: اختيار المورد يُخزَّن على السطر فوراً.
  Future<void> _setSupplier(InvoiceLineDocument line, int? partyId) async {
    setState(() => _busy = true);
    try {
      await widget.db.setInvoiceLineSupplier(line.id, supplierPartyId: partyId);
      await _reloadLines();
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.supplier');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.responsibleSupplierFailed(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _print() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes =
          await buildInvoicePrintoutBytes(widget.db, widget.invoiceId);
      if (!mounted) return;
      await printPdfBytes(context, bytes);
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.print');
      messenger.showSnackBar(
        SnackBar(content: Text(S.printFailed(e, dqTag(e)))),
      );
    }
  }

  /// D-258 (س244): مشاركة المستند بمسار المشاركة — الخطوة الأولى
  /// الصيغة (PDF للمطبوع القائم أو CSV أو أكسل لجدول أسطره — D-313)
  /// والوجهة (تنزيل أو حفظ على الجهاز) — القسيمة واحدة للجميع (س-133)
  /// والمسار موحد بكل السجلات (D-257: توحيد المكان والسلوك) — ولا
  /// خطوة نطاق للمستند الواحد (نطاقه ذاته — لا خيارات كاذبة).
  Future<void> _share() async {
    final invoice = await widget.db.invoiceById(widget.invoiceId);
    if (invoice == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(S.noInvoiceWithId)),
      );
      return;
    }
    if (!mounted) return;
    await showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${invoiceDisplayLabelOf(invoice)}.pdf',
      csvName: '${invoiceDisplayLabelOf(invoice)}.csv',
      excelName: '${invoiceDisplayLabelOf(invoice)}.xlsx',
      logContext: 'invoice.share',
    clientDocument: true,
      buildPdf: (scope) =>
          buildInvoicePrintoutBytes(widget.db, widget.invoiceId),
      buildCsv: (scope, csvSeparator) =>
          _invoiceLinesCsv(invoice, csvSeparator),
      buildExcel: (scope) async => buildXlsxSnapshot(
        title: invoiceDisplayLabelOf(invoice),
        columns: [
          S.itemLabel,
          S.unitLabel,
          S.quantityLabel,
          S.unitPriceLabel,
          S.discountLabel,
          S.netLabel,
        ],
        rows: await _invoiceLineGrid(invoice),
        footer: [
          // س304 (D-314): ضريبة المستند بجملته فوق الإجمالي — وبلا
          // ضريبة يخفى فالتصدير كالقائم حرفاً.
          if (invoice.taxDocMinor != 0)
            (S.taxLabel, formatMinorAmount(invoice.taxDocMinor)),
          (S.totalLabel, formatMinorAmount(invoice.totalDocMinor)),
        ],
      ),
    );
  }

  /// CSV أسطر المستند (D-258 — س244): جدول الأسطر بباني المجال النقي
  /// ذاته (UTF-8 مع BOM) — الصنف (أو وصف السطر الحر) ووحدته وكميته
  /// وسعره وخصمه وصافيه — والوحدة اسم مستوى التعبئة عند الدخول بها.
  /// وD-313: أكسل أسطر المستند بالبنية ذاتها (شبكة الأسطر نفسها
  /// بباني المجال النقي XLSX) — فالثلاثة صورٌ واحدة لعرضٍ واحد (F-166).
  Future<String> _invoiceLinesCsv(InvoiceDocument invoice,
      String csvSeparator) async {
    // ن-91 (م10): الفاصل من الإعدادات — المستند الواحد بعملته.
    return buildCsvSnapshot(
      title: invoiceDisplayLabelOf(invoice),
      separator: csvSeparator,
      columns: [
        S.itemLabel,
        S.unitLabel,
        S.quantityLabel,
        S.unitPriceLabel,
        S.discountLabel,
        S.netLabel,
      ],
      // ن-45 (س322): الصنف/الوصف الحر (0) والوحدة (1) نصان حران.
      textColumns: const [true, true, false, false, false, false],
      rows: await _invoiceLineGrid(invoice),
      footer: [
        // س304 (D-314): ضريبة المستند بجملته فوق الإجمالي — وبلا
        // ضريبة يخفى فالتصدير كالقائم حرفاً.
        if (invoice.taxDocMinor != 0)
          (S.taxLabel, formatMinorAmount(invoice.taxDocMinor)),
        (S.totalLabel, formatMinorAmount(invoice.totalDocMinor)),
      ],
    );
  }

  /// شبكة أسطر المستند (D-313) — الصفوف ذاتها التي يكتبها CSV بذاتها
  /// حرفاً: الصنف (أو وصف السطر الحر) ووحدته وكميته وسعره وخصمه
  /// وصافيه — مصدر واحد للصيغتين فلا انحراف بينهما (عرف F-166).
  Future<List<List<String>>> _invoiceLineGrid(
      InvoiceDocument invoice) async {
    final lines = await widget.db.invoiceLines(widget.invoiceId);
    final items = await widget.db.select(widget.db.items).get();
    final itemById = {for (final it in items) it.id: it};
    final units = await widget.db.select(widget.db.units).get();
    final unitNameById = {for (final u in units) u.id: u.name};
    final levels =
        await widget.db.select(widget.db.unitGroupLevels).get();
    final levelNameById = {for (final l in levels) l.id: l.name};
    return [
      for (final l in lines)
        [
          l.isFree
              ? (l.description ?? '')
              : (itemById[l.itemId]?.name ?? ''),
          l.unitLevelId != null
              ? (levelNameById[l.unitLevelId] ?? '')
              : (unitNameById[l.unitId] ?? ''),
          groupDigits(l.qty),
          formatMinorAmount(l.unitPriceMinor),
          l.discountMinor > 0 ? formatMinorAmount(l.discountMinor) : '',
          formatMinorAmount(l.lineTotalDocMinor),
        ],
    ];
  }

  /// س164: الترحيل من التفاصيل — المحرك ذاته، والنجاح يعيد
  /// قراءة الشاشة فيظهر الرقم والحالة المرحّلة.
  Future<void> _approve() async {
    final invoice = _invoice;
    if (invoice == null) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await widget.db.postInvoice(widget.invoiceId);
      messenger.showSnackBar(SnackBar(
        content: Text(S.postedWithNumber((await widget.db.invoiceById(widget.invoiceId))?.number ?? '')),
      ));
      await _load();
      // س119: الترحيل من التفاصيل يفتح أمر الطباعة بنسختَيه أيضاً.
      if (!mounted) return;
      await showInvoicePrintCopiesDialog(
          context, widget.db, widget.invoiceId);
    } on InvoiceValidationException catch (e) {
      await dqLog(widget.db, e, context: 'invoice.post');
      if (!mounted) return;
      setState(() => _busy = false);
      // ن-78 (م10): مبالغ الرسائل بلسان عملتي المستند والأساس.
      final currencies = await widget.db.currenciesOf();
      final invoice = _invoice;
      final doc = invoice == null
          ? null
          : _messageCurrencyById(currencies, invoice.currencyId);
      final base = _baseOf(currencies);
      messenger.showSnackBar(SnackBar(
        content: Text(
          S.postRejectedWithReason(
            [
              for (final err in e.errors)
                describeInvoiceValidationError(err, doc: doc, base: base)
            ].join(' · ')
          , dqTag(e)),
        ),
        duration: const Duration(seconds: 5),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.post');
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(
        SnackBar(content: Text(S.postFailed(e, dqTag(e)))));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        // س326: اللوحة المضمّنة بلا رجوع بحالاتها الثلاث كذلك —
        // انتظاراً كانت أم خطأً أم غياباً.
        appBar: AppBar(
            title:  Text(S.invoiceDetailsTitle),
            automaticallyImplyLeading: !widget.embedded),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    // س368: حارس الجسم — التفاصيل بيد وحدة الفواتير فلا محتوى ولا
    // أزرار إنشاء لمن لا يملكها (رسالة لا صمت).
    if (_perms != null && !_perms!.allows('invoices')) {
      return Scaffold(
        appBar: AppBar(
            title:  Text(S.invoiceDetailsTitle),
            automaticallyImplyLeading: !widget.embedded),
        body: Center(child: Text(S.drillTileDenied(S.invoiceDetailsTitle))),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
            title:  Text(S.invoiceDetailsTitle),
            automaticallyImplyLeading: !widget.embedded),
        body: Center(child: Text(_error!)),
      );
    }
    final invoice = _invoice;
    if (invoice == null) {
      return Scaffold(
        appBar: AppBar(
            title:  Text(S.invoiceDetailsTitle),
            automaticallyImplyLeading: !widget.embedded),
        body:  Center(child: Text(S.noInvoiceWithId)),
      );
    }
    return Scaffold(
      // د3 (توحيد الشريط العلوي لشاشات التحرير والتفصيل): التسمية
      // بالنوع والرقم — والطباعة والمشاركة انتقلا من جسم التفاصيل
      // (س-133/D-127 كانا أعلى التفاصيل بنصيهما) إلى أيقونتَي الشريط
      // بعرف الأرشيف القائم (D-257: الأيقونة لا النص).
      appBar: diqqahDocTopBar(
        label: invoiceDisplayLabelOf(invoice),
        onPrint: _print,
        onShare: _share,
        busy: _busy,
        embedded: widget.embedded,
      ),
      // م06 التكيفي لويندوز (س205): العريض يتوسّط بعرضه الأقصى.
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: diqqahAdaptiveHorizontalMargin(context),
            vertical: 12),
        children: [
          // س203: «مردود من هذه الفاتورة» — لكل أصل مُرحَّل حصراً
          // (المرحّلة وأولادها مدفوعة وجزئية فالأصل المرجع في المحرك
          // مرحَّل — س-05/س-11) ولبيعٍ وشراء أصليين فلا مردوداً على
          // مردود — يفتح النموذج بجهة الأصل ومعرّفه معبّأً حرفاً.
          if (invoice.state != 'draft' &&
              (invoice.kind == 'sale' ||
                  invoice.kind == 'purchase'))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                onPressed: () {
                  final returnKind = invoice.kind == 'sale'
                      ? InvoiceKind.saleReturn
                      : InvoiceKind.purchaseReturn;
                  Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => InvoiceEditScreen(
                      db: widget.db,
                      initialKind: returnKind,
                      initialOriginalInvoiceId: invoice.id,
                    ),
                  ));
                },
                icon: const Icon(Icons.assignment_return_outlined),
                label:  Text(S.returnFromThisInvoice),
              ),
            ),
          // س164: شريط المسودة فوق التفاصيل — لسان حالة المسودة
          // بهوية منشئها، وزر الترحيل للبوابة أو لصاحب اليد
          // بنفس المحرك.
          if (invoice.state == 'draft')
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _submission == null
                          ? S.draftBanner
                          : S.draftSavedBy(_submission!.userName, _submission!.roleName),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (_canPostDraft) ...[
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _busy ? null : _approve,
                        icon: const Icon(Icons.task_alt_outlined),
                        label:  Text(S.postAction),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ListTile(
            title: Text(invoiceDisplayLabelOf(invoice)),
            subtitle: Text(
                S.dateAndPayment(invoice.invoiceDate, invoice.cashBoxId != null ? S.cashLabel : S.onAccountLabel, invoice.state == 'draft' ? S.draftSuffix : '')),
          ),
          ListTile(
            title: Text(S.totalWithAmount(formatMinorAmount(invoice.totalDocMinor), _docSuffix)),
            subtitle: Text(
                S.paidAndRemaining(invoice.currencyId != 1 ? S.equivalentTrailing(_baseSymbol, formatMinorAmount(invoice.totalBaseMinor)) : '', formatMinorAmount(_covered), formatMinorAmount(invoice.totalDocMinor - _covered))),
          ),
          // س304 (الموجة 6 الدفعة 3/ب — D-314): ضريبة المستند بجملته
          // لسان ثانٍ فوق الإجمالي — وبلا ضريبة يخفى فالتفصيل كالقائم.
          if (invoice.taxDocMinor != 0)
            ListTile(
              title: Text(S.taxLabel),
              subtitle: Text(
                  '${formatMinorAmount(invoice.taxDocMinor)} $_docSuffix'),
              dense: true,
            ),
          // س-148/D-138 (دفعة 14): عدّاد التسليم «مستلم X من Y»
          // بأساسه الافتراضي (الكميات بالواحدة) وقائمة التبديل
          // بخيارَيها في نفس السطر — بقرار المالك الحرفي.
          // الدفعة 21 (F-168): بكل الأنواع بعد تعميم العلم.
          if (_lines.isNotEmpty) _deliveryCounterRow(),
          // زر «تسليم الكل» (س43 «لا بأس») — يظهر ما دام سطر غير مستلم
          // ويُسحب كلياً من الشاشة عند اكتمال التسليم (لا زر ميت معطل).
          // الدفعة 21 (F-168): بكل الأنواع بعد تعميم العلم.
          if (_lines.isNotEmpty && _hasUndelivered)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: FilledButton.tonalIcon(
                  onPressed: _busy ? null : _deliverAll,
                  icon: const Icon(Icons.done_all_outlined),
                  label:  Text(S.deliverAll),
                ),
              ),
            ),
          const Divider(),
          for (final line in _lines) _lineTile(line),
          if (_lines.isEmpty)  ListTile(title: Text(S.noLines)),
        ],
      ),
    );
  }

  /// س-10 (الدفعة 30): وحدة سطر الفاتورة بلقطته — مستوى التعبئة عند
  /// الإدخال بها والأساسية وإلا، فتتجمع الكميات بوحدة كل سطر لا
  /// بالأساسية كلها (نمط D-138 «بالواحدة» على لقطة السطر).
  String _lineUnitLabel(InvoiceLineDocument l) => l.unitLevelId == null
      ? (_unitNames[l.unitId] ?? '')
      : (_levelNameById[l.unitLevelId] ?? '');

  /// س-148/D-138: عدّاد التسليم وقائمة التبديل في نفس السطر —
  /// النص بأساس العد المختار والقائمة بخيارَيها (الكميات/الأسطر).
  Widget _deliveryCounterRow() {
    final deliveredQty = quantitiesByUnit([
      for (final l in _lines)
        if (l.delivered) (l.qty, _lineUnitLabel(l)),
    ]);
    final totalQty = quantitiesByUnit(
        [for (final l in _lines) (l.qty, _lineUnitLabel(l))]);
    final text = invoiceDeliverySummary(
      deliveredLines: _lines.where((l) => l.delivered).length,
      totalLines: _lines.length,
      deliveredQtyByUnit: deliveredQty,
      totalQtyByUnit: totalQty,
      basis: _deliveryBasis,
    );
    return Row(
      children: [
        Expanded(child: Text(text)),
        // س198 (م15 من تقرير فحص الواجهات وفق M3): كان المنسدل عارياً
        // بلا عنوان ولا تسمية وصولية فيقرأه قارئ الشاشة قيمةً بلا اسم
        // — فصار DropdownButtonFormField بعنوان «أساس العد» الدائم
        // بعرض محدود لا يزيح نص العدّاد (نمط حقول النموذج ذاتها).
        // والعرض 232 وعلامة isExpanded درس الجولة #376: بـ190 فيض
        // أفقي 14 بكسلاً بقيمة «حسب الكميات» وأيقونتها (نمط درس
        // س-108 RenderFlex)، وisExpanded يقص القيمة الطويلة لا فيض.
        SizedBox(
          width: 232,
          child: DropdownButtonFormField<DeliveryBasis>(
            initialValue: _deliveryBasis,
            isDense: true,
            isExpanded: true,
            decoration:  InputDecoration(labelText: S.countingBasis),
            items: [
              for (final b in deliveryBasisChoices)
                DropdownMenuItem(
                    value: b, child: Text(S.byBasis(deliveryBasisLabel(b)))),
            ],
            onChanged: (b) {
              if (b != null) setState(() => _deliveryBasis = b);
            },
          ),
        ),
      ],
    );
  }

  /// سطر الفاتورة — بعمود «مستلم» في كل الأنواع (الدفعة 21/F-168)
  /// وخانة المورد في البيع حصراً (س-137/س-138) وباسم الصنف لا رقمه
  /// (المبدأ المؤسسي س-143: كل اسم مدخلاً — والنقر يفتح ورقة الصنف
  /// بدفعة 13).
  Widget _lineTile(InvoiceLineDocument line) {
    final item = _itemById[line.itemId];
    final itemName = item?.name ?? S.itemWithNumber(line.itemId);
    final title =
        '$itemName — ${line.qty} × ${formatMinorAmount(line.unitPriceMinor)}';
    final isSale = _isSale;
    final kind = _invoice == null
        ? InvoiceKind.sale
        : InvoiceKind.fromStorage(_invoice!.kind);
    final suggestion = isSale ? _supplierSuggestion[line.itemId] : null;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            ListTile(
              title: Text(title),
              subtitle: Text(
                  S.amountWith(formatMinorAmount(line.lineTotalDocMinor))),
              // س-137/D-131: مربع «مستلم» الواحد — غير محدد افتراضاً
              // لكل سطر، والتحديد يحفظ فوراً. الدفعة 21 (F-168): بكل
              // الأنواع بعد تعميم العلم بكلمة المالك.
              trailing: Checkbox(
                value: line.delivered,
                onChanged: _busy
                    ? null
                    : (value) => _toggleDelivered(line, value ?? false),
              ),
              // س-144/D-136: سطر الفاتورة من مواضع ورقة الصنف الخمسة.
              // س375: العودة من الورقة تجدد القراءة — اسم الصنف بالسطر
              // قد تغيّر بيد الورقة (إظهار الواقع F-016).
              onTap: () => showItemSheet(context, widget.db, line.itemId,
                  itemName, onEdited: _load),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  // الدفعة 21 (F-168): لسان الحالة من المنبع الموحد —
                  // البيع بلفظه المعتمد والأنواع الأخرى بلسان الاستلام.
                  receiptLineStatusFor(kind, line.delivered),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            // س-138/D-132: خانة المورد المسؤول بفواتير البيع حصراً —
            // عهدها D-132 ولم يمسه تعميم الدفعة 21.
            if (isSale)
              DropdownButtonFormField<int>(
                initialValue: line.supplierPartyId,
                isExpanded: true,
                decoration:  InputDecoration(
                  labelText: S.responsibleSupplier,
                  border: InputBorder.none,
                ),
                items: [
                   DropdownMenuItem<int>(
                      value: null, child: Text(S.noSupplier)),
                  for (final p in _suppliers)
                    DropdownMenuItem<int>(value: p.id, child: Text(p.name)),
                ],
                onChanged:
                    _busy ? null : (value) => _setSupplier(line, value),
              ),
            // س-138/D-132: الاقتراح من آخر شراء مرحّل — عرضاً لا كتابة،
            // ومن اختار فاختياره هو المخزّن.
            if (isSale &&
                line.supplierPartyId == null &&
                suggestion != null) ...[
              for (final p in _suppliers)
                if (p.id == suggestion)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: Text(
                        S.suggestedLastPurchase(p.name),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}
