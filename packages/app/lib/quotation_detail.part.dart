part of 'quotations_screen.dart';

// جزء من هذه المكتبة (quotations_screen.dart — قُسِّم نقلًا حرفياً بالخطوة 8-ب):
// شاشة تفاصيل عرض السعر.
// تاريخ القرارات والتجارب بسجل العمل.


/// تفصيل العرض: معرفاته وأسطره وأفعاله محروسة آلة الحالات — المسودة
/// إرسال وتعديل وحذف، والمُرسَل قبول أو رفض، والمقبول تحويل أو إغلاق
/// التحويل بكلمة صريحة، والنهايات عرضٌ حصراً — وللمقبول خلاصة التحويل
/// (المعروض والمحوَّل والمتبقي بالصنف) وبنوده المحوَّلة مخطوطة
/// والأبناء الأوامر بروابطهم.
class QuotationDetailScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final int quotationId;

  /// س326 (مسار التجربة الموحد): هل الشاشة مضمّنة بلوحة شل سطح المكتب
  /// المزدوج؟ — اللوحة المضمّنة بلا زر رجوع (الشل يملك التنقل)، والشاشة
  /// الكاملة على الضيّق برجوعها القائم حرفاً (الجوال لا يُمس).
  final bool embedded;

  const QuotationDetailScreen({
    super.key,
    required this.db,
    required this.quotationId,
    this.embedded = false,
  });

  @override
  State<QuotationDetailScreen> createState() =>
      _QuotationDetailScreenState();
}

class _QuotationDetailScreenState extends State<QuotationDetailScreen> {
  QuotationListRow? _head;
  List<QuotationLineRow> _lines = [];
  QuotationConversionPreview? _preview;
  List<QuotationChildOrder> _childOrders = [];
  Map<int, String> _unitNames = {};
  Map<int, String> _levelNames = {};

  /// س246 (D-262): كود عملة العرض بجوار أسعاره فلا رقم يتيم.
  String _currencyCode = '';

  /// م-0-1 (CR-2): خانات عملة العرض بتفاصيله — بها تُعرض أسعاره
  /// ومجموعه فلا رقم بلا خانات عملته. الغائب بخانتين (عقد الليرة D-017).
  int _currencyMinorUnits = 2;
  bool _busy = false;
  bool _loading = true;
  String? _error;

  /// س486 (OQ-5): إرسال العرض وقبوله ورفضه فعل «الترحيل» داخل الوحدة
  /// — من لا يملكه لا تنفتح أزراره (المحرك يرفضه وحده).
  late final Future<bool> _canPost = loadSession(widget.db)
      .then((s) => s?.allowsAction('quotations', kQuotationsPostKey) ?? true);

  @override
  void initState() {
    super.initState();
    _reload();
  }

  /// س326 (مسار التجربة الموحد): تبديل الاختيار في لوحة الشل يبدّل
  /// معرف الشاشة المضمّنة — فبدون هذه البوابة تتجمد اللوحة على أول
  /// عرض. تغيّر المعرف يعيد القراءة بلا وميص انتظار (المحتوى القائم
  /// يبقى حتى يصل الجديد — نمط لوحتي الفواتير والطلبات ذاته).
  @override
  void didUpdateWidget(covariant QuotationDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quotationId != widget.quotationId) {
      _reload(showLoading: false);
    }
  }

  /// [showLoading] — الافتراضي (الإقلاع) يظهر شاشة الانتظار؛ وتبديل
  /// الاختيار بلوحة الشل (س326) يعيد القراءة هادئة بلا وميص.
  Future<void> _reload({bool showLoading = true}) async {
    setState(() {
      if (showLoading) _loading = true;
      _error = null;
    });
    try {
      final detail =
          await widget.db.getQuotationWithLines(widget.quotationId);
      if (detail == null) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = S.quotationsNotFound;
        });
        return;
      }
      final (head, lines) = detail;
      final units = await widget.db.select(widget.db.units).get();
      final levels =
          await widget.db.select(widget.db.unitGroupLevels).get();
      var curCode = '';
      var curMinorUnits = 2;
      for (final c in await widget.db.currenciesOf()) {
        if (c.id == head.currencyId) {
          curCode = c.code;
          curMinorUnits = c.minorUnits;
        }
      }
      QuotationConversionPreview? preview;
      if (head.state == QuotationState.accepted.storageValue) {
        preview =
            await widget.db.prepareQuotationConversion(widget.quotationId);
      }
      final children =
          await widget.db.quotationChildOrders(widget.quotationId);
      if (!mounted) return;
      setState(() {
        _head = head;
        _lines = lines;
        _preview = preview;
        _childOrders = children;
        _unitNames = {for (final u in units) u.id: u.name};
        _levelNames = {for (final l in levels) l.id: l.name};
        _currencyCode = curCode;
        _currencyMinorUnits = curMinorUnits;
        _loading = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'quotation.detail');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e${dqTag(e)}';
      });
    }
  }

  QuotationState? get _state {
    final h = _head;
    if (h == null) return null;
    try {
      return QuotationState.fromStorage(h.state);
    } catch (_) {
      return null;
    }
  }

  /// وحدة سطر العرض بلسان لقطته (نمط سطر الأمر الموثق).
  String _lineUnitLabel(QuotationLineRow l) => l.unitLevelId == null
      ? (_unitNames[l.unitId] ?? '')
      : (_levelNames[l.unitLevelId] ?? '');

  /// اسم الصنف بأسطر العرض — الصنف بسطرين اسمان متجاوران.
  String _itemNameOf(int itemId) {
    for (final l in _lines) {
      if (l.itemId == itemId) {
        return '${l.itemSku ?? ''} ${l.itemName ?? ''}'.trim();
      }
    }
    return S.ordersItemEntry(itemId);
  }

  /// هل حُوِّل صنف السطر كله؟ — للخط على بنوده المحوَّلة (docs/21 §3/1).
  bool _lineItemFullyConverted(QuotationLineRow l) {
    final preview = _preview;
    if (preview == null) return false;
    return preview.remainingQtyBaseOf(l.itemId) <= 0;
  }

  /// ═══ الأفعال — كلها بنوافذ تأكيد واعية ═══

  Future<void> _send() async {
    final h = _head;
    if (h == null || _busy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.quotationsSendTitle),
        content: Text(
          S.quotationsSendBody(quotationDisplayLabel(h),
              h.partyName ?? '—', _lines.length),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.priceUpdateBack),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(S.quotationsSendAndNumber),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final number = await widget.db.sendQuotation(widget.quotationId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(S.quotationsSentWithNumber(number)),
      ));
    } on QuotationValidationException catch (e) {
      await dqLog(widget.db, e, context: 'quotation.send');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(quotationValidationErrorsText(e)
                .join(S.periodsJoinSemicolon) +
            dqTag(e)),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'quotation.send');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _reload();
  }

  Future<void> _accept() async {
    final h = _head;
    if (h == null || _busy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.quotationsAcceptTitle),
        content: Text(
          S.quotationsAcceptBody(
              quotationDisplayLabel(h), h.partyName ?? '—'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.priceUpdateBack),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(S.quotationsAcceptAction),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.db.acceptQuotation(widget.quotationId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(S.quotationsAcceptedDone),
      ));
    } on QuotationValidationException catch (e) {
      await dqLog(widget.db, e, context: 'quotation.accept');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(quotationValidationErrorsText(e)
                .join(S.periodsJoinSemicolon) +
            dqTag(e)),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'quotation.accept');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _reload();
  }

  Future<void> _reject() async {
    final h = _head;
    if (h == null || _busy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.quotationsRejectTitle),
        content: Text(
          S.quotationsRejectBody(quotationDisplayLabel(h)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.priceUpdateBack),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(S.quotationsRejectAction),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.db.rejectQuotation(widget.quotationId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.quotationsRejectedDone)));
    } on QuotationValidationException catch (e) {
      await dqLog(widget.db, e, context: 'quotation.reject');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(quotationValidationErrorsText(e)
                .join(S.periodsJoinSemicolon) +
            dqTag(e)),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'quotation.reject');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _reload();
  }

  /// إغلاق التحويل بكلمة صريحة (docs/21 §3/1: «أو أُغلق بكلمة صريحة») —
  /// من «مقبول» إلى «محوَّل» ولو بقي متبقٍ.
  Future<void> _closeConversion() async {
    final h = _head;
    if (h == null || _busy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.quotationsCloseConversionTitle),
        content: Text(
          S.quotationsCloseConversionBody(quotationDisplayLabel(h)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.priceUpdateBack),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(S.quotationsCloseConversionAction),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.db.markQuotationConverted(widget.quotationId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.quotationsClosedConversionDone)));
    } on QuotationValidationException catch (e) {
      await dqLog(widget.db, e, context: 'quotation.closeConversion');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(quotationValidationErrorsText(e)
                .join(S.periodsJoinSemicolon) +
            dqTag(e)),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'quotation.closeConversion');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _reload();
  }

  Future<void> _deleteDraft() async {
    final h = _head;
    if (h == null || _busy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.quotationsDeleteDraftTitle),
        content: Text(S.quotationsDeleteDraftBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.priceUpdateBack),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(S.backupsDeleteAction),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.db.deleteQuotationDraft(widget.quotationId);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on QuotationValidationException catch (e) {
      await dqLog(widget.db, e, context: 'quotation.delete');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(quotationValidationErrorsText(e)
                .join(S.periodsJoinSemicolon) +
            dqTag(e)),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'quotation.delete');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<void> _editDraft() async {
    final h = _head;
    if (h == null || _busy) return;
    final dir = QuotationDirection.fromStorage(h.direction);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
          builder: (_) => QuotationEditScreen(
                db: widget.db,
                direction: dir,
                quotationId: widget.quotationId,
              )),
    );
    if (saved == true) _reload();
  }

  /// ═══ التحويل النافذ (D-265 — الخياران والافتراضي كل العرض) ═══
  ///
  /// نافذة البنود وبنود العرض كلها محددة سلفاً — فتُرفع علامة بعضها
  /// لتحويل بعضه — والجزئي لا يغلق العرض (يبقى «مقبولاً» حتى اكتمال
  /// آخر بنده أو إغلاقه بكلمة صريحة)، ثم نموذج الأمر المبذر يفتح بنوع
  /// الجهة وطرفها وعملتها وببنوده المحددة بأسعارها — فيخرج الأمر
  /// مرجعاً لعرضه (`orders.quotation_id`).
  Future<void> _convert() async {
    final h = _head;
    if (h == null || _busy) return;
    if (_state != QuotationState.accepted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(S.quotationsConvertGate),
      ));
      return;
    }
    setState(() => _busy = true);
    try {
      final preview =
          await widget.db.prepareQuotationConversion(widget.quotationId);
      if (!mounted) return;
      setState(() => _busy = false);
      // D-265: كل البنود محددة سلفاً — الافتراض كل العرض.
      final selected = <int>{for (final l in preview.lines) l.id};
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: Text(S.quotationsConvertTitle),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: [
                  Text(
                    S.quotationsConvertBody(quotationDisplayLabel(h)),
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  for (final l in preview.lines)
                    CheckboxListTile(
                      key: ValueKey('quotation_convert_line_${l.id}'),
                      dense: true,
                      value: selected.contains(l.id),
                      title: Text(
                        '${l.itemSku ?? ''} ${l.itemName ?? ''}'.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        S.ordersQtyPhrase(
                            groupDigits(l.qty),
                            l.unitLevelId == null
                                ? (_unitNames[l.unitId] ?? '')
                                : (_levelNames[l.unitLevelId] ?? ''),
                            '',
                            ''),
                      ),
                      onChanged: (v) => setDialogState(() {
                        if (v == true) {
                          selected.add(l.id);
                        } else {
                          selected.remove(l.id);
                        }
                      }),
                    ),
                  const SizedBox(height: 4),
                  // خلاصة المتبقي بالصنف — المعلومة الحارسة للتحويل
                  // الجزئي (المحوَّل محسوب من الأوامر الحية).
                  for (final c in preview.conversion)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1),
                      child: Text(
                        S.quotationsConversionLine(
                            _itemNameOf(c.itemId),
                            groupDigits(c.offeredQtyBase),
                            groupDigits(c.convertedQtyBase),
                            groupDigits(c.remainingQtyBase)),
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    S.quotationsConvertNote,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(S.priceUpdateBack),
              ),
              FilledButton(
                onPressed: selected.isEmpty
                    ? null
                    : () => Navigator.of(ctx).pop(true),
                child: Text(S.quotationsOpenOrderForm),
              ),
            ],
          ),
        ),
      );
      if (proceed != true || !mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
            builder: (_) => OrderEditScreen(
                  db: widget.db,
                  // الجهة باتجاه العرض من رأسه — بيع من بيع وشراء من
                  // شراء (لا انعكاس اتجاه في التحويل — D-263).
                  direction:
                      h.direction == QuotationDirection.purchase.storageValue
                          ? QuotationDirection.purchase
                          : QuotationDirection.sale,
                  // D-265: البذرة والأسطر المحددة — الافتراضي كلها
                  // محددة سلفاً فُضّت علامة بعضها للتحويل الجزئي.
                  quotationSeed: preview,
                  quotationSeedLineIds: selected,
                )),
      );
      // العودة من النموذج تُحدّث التحويل المحسوب — أوامر جديدة مرجعة
      // للعرض غيّرت المتبقي فتُرى خلاصته واقعها (وقد اكتمل فصار
      // «محوَّلاً» بيد المحرك عند الحفظ).
      _reload();
    } on QuotationValidationException catch (e) {
      await dqLog(widget.db, e, context: 'quotation.convert');
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(quotationValidationErrorsText(e)
                .join(S.periodsJoinSemicolon) +
            dqTag(e)),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'quotation.convert');
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
  }

  /// ═══ الطباعة والمشاركة (D-266 من أول دفعة بمسار D-258) ═══

  Future<void> _print() async {
    final h = _head;
    if (h == null || _busy) return;
    try {
      final bytes = await buildQuotationPdf(
        db: widget.db,
        head: h,
        lines: _lines,
        unitNames: _unitNames,
        levelNames: _levelNames,
        currencyMinorUnits: _currencyMinorUnits,
        currencyCode: _currencyCode,
      );
      if (!mounted) return;
      await printPdfBytes(context, bytes);
    } catch (e) {
      await dqLog(widget.db, e, context: 'quotation.print');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.ordersPrintFailed(e, dqTag(e)))));
    }
  }

  /// D-313 (الموجة 6): مشاركة العرض بمسار المشاركة — الصيغة (PDF أو
  /// CSV أو أكسل) فالوجهة — ولا خطوة نطاق للمستند الواحد (نطاقه ذاته).
  Future<void> _share() async {
    final h = _head;
    if (h == null || _busy) return;
    final dir = quotationDirectionLabelOf(h.direction);
    final label = h.number.isEmpty
        ? S.quotationsDraft(dir)
        : S.quotationsDocAndNumber(dir, h.number);
    if (!mounted) return;
    await showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: S.quotationsPdfName(label),
      csvName: S.quotationsCsvName(label),
      excelName: S.quotationsXlsxName(label),
      logContext: 'quotation.share',
      clientDocument: true,
      buildPdf: (scope) => buildQuotationPdf(
        db: widget.db,
        head: h,
        lines: _lines,
        unitNames: _unitNames,
        levelNames: _levelNames,
        currencyMinorUnits: _currencyMinorUnits,
        currencyCode: _currencyCode,
      ),
      buildCsv: (scope, csvSeparator) =>
          _quotationLinesCsv(h, csvSeparator),
      buildExcel: (scope) async => buildXlsxSnapshot(
        title: quotationDisplayLabel(h),
        columns: [
          S.ordersUnitAbbr,
          S.printItemCol,
          S.stockDocsUnitCol,
          S.printQtyCol,
          S.ordersRefPriceLabel,
          S.ordersLineValue,
        ],
        rows: quotationPdfRows(
          lines: _lines,
          unitNames: _unitNames,
          levelNames: _levelNames,
          currencyMinorUnits: _currencyMinorUnits,
        ),
        footer: _quotationLinesCsvFooter(h),
      ),
    );
  }

  /// تذييل شبكة أسطر العرض (D-313) — الخلاصة ذاتها التي يحملها CSV —
  /// مصدر واحد للصيغتين فلا انحراف (عرف F-166).
  List<(String, String)> _quotationLinesCsvFooter(QuotationListRow h) {
    return [
      (S.ordersLinesCount, '${_lines.length}'),
      // D-262: المجموع بعملته فلا رقم يتيم.
      (
        S.totalLabel,
        '${formatMoneyMinor(h.totalDocMinor, _currencyMinorUnits)}'
            '${_currencyCode.isEmpty ? '' : ' $_currencyCode'}'
      ),
    ];
  }

  /// CSV أسطر العرض (D-258 عرف F-166: بصورة المطبوع القائم حرفاً).
  Future<String> _quotationLinesCsv(QuotationListRow h,
      String csvSeparator) async {
    // ن-91 (م10): الفاصل من الإعدادات — العرض الواحد بعملته.
    return buildCsvSnapshot(
      title: quotationDisplayLabel(h),
      separator: csvSeparator,
      columns: [
        S.ordersUnitAbbr,
        S.printItemCol,
        S.stockDocsUnitCol,
        S.printQtyCol,
        S.ordersRefPriceLabel,
        S.ordersLineValue,
      ],
      // ن-45 (س322): الصنف (1) والوحدة (2) نصان حران.
      textColumns: const [false, true, true, false, false, false],
      rows: quotationPdfRows(
        lines: _lines,
        unitNames: _unitNames,
        levelNames: _levelNames,
        currencyMinorUnits: _currencyMinorUnits,
      ),
      footer: _quotationLinesCsvFooter(h),
    );
  }

  /// ═══ البناء ═══

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: Theme.of(context).textTheme.bodySmall),
            ),
            Expanded(child: Text(value)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        // س326: اللوحة المضمّنة بلا رجوع بحالاتها كذلك.
        appBar: AppBar(
            title: Text(S.quotationsWord),
            automaticallyImplyLeading: !widget.embedded),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final head = _head;
    if (head == null) {
      return Scaffold(
        appBar: AppBar(
            title: Text(S.quotationsWord),
            automaticallyImplyLeading: !widget.embedded),
        body: Center(child: Text(_error ?? S.quotationsGone)),
      );
    }
    final state = _state;
    final isDraft = state == QuotationState.draft;
    final isSent = state == QuotationState.sent;
    final isAccepted = state == QuotationState.accepted;
    final isTerminal = state?.isTerminal ?? false;
    final preview = _preview;
    final familyColor =
        diqqahFamilyColor(context, quotationFamilyOf(head.direction));
    return Scaffold(
      // التسمية القائمة بالنوع والرقم — والطباعة والمشاركة أيقونتا الشريط
      // (لا زرّين بجسم التفاصيل — عقد أرشيف الفواتير القائم).
      // (د3/توحيد الشريط العلوي لشاشات التحرير والتفصيل.)
      appBar: diqqahDocTopBar(
        label: quotationDisplayLabel(head),
        onPrint: _print,
        onShare: _share,
        busy: _busy,
        embedded: widget.embedded,
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(
                  diqqahAdaptiveHorizontalMargin(context), 12,
                  diqqahAdaptiveHorizontalMargin(context), 12),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(quotationDirectionIconOf(head.direction),
                              color: familyColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              quotationDirectionLabelOf(head.direction),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium,
                            ),
                          ),
                          Chip(
                            label:
                                Text(quotationStateLabelOf(head.state)),
                            backgroundColor: quotationStateLaneOf(
                                    context, head.state)
                                .bg,
                            labelStyle: TextStyle(
                                color: quotationStateLaneOf(
                                        context, head.state)
                                    .fg,
                                fontWeight: FontWeight.bold),
                            visualDensity: VisualDensity.compact,
                          ),
                        ]),
                        const SizedBox(height: 8),
                        _infoRow(S.partyLabel, head.partyName ?? '—'),
                        _infoRow(S.dateLabel, head.quoteDate),
                        _infoRow(S.quotationsValidUntilLabel,
                            head.validUntil),
                        _infoRow(
                            S.ordersLinesCount, '${_lines.length}'),
                        // D-262: المجموع بعملته فلا رقم يتيم.
                        _infoRow(
                            S.totalLabel,
                            '${formatMoneyMinor(head.totalDocMinor, _currencyMinorUnits)}'
                            '${_currencyCode.isEmpty ? '' : ' $_currencyCode'}'),
                        if (head.narration != null &&
                            head.narration!.isNotEmpty)
                          _infoRow(S.deliveryNoteCol, head.narration!),
                        if (isTerminal)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              S.quotationsTerminalNote(
                                  quotationStateLabelOf(head.state)),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (isAccepted && preview != null) ...[
                  const SizedBox(height: 8),
                  Card(
                    color: Theme.of(context)
                        .colorScheme
                        .secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.quotationsConversionSection,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall),
                          const SizedBox(height: 6),
                          for (final c in preview.conversion)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                S.quotationsConversionLine(
                                    _itemNameOf(c.itemId),
                                    groupDigits(c.offeredQtyBase),
                                    groupDigits(c.convertedQtyBase),
                                    groupDigits(c.remainingQtyBase)),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_childOrders.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.quotationsChildOrdersSection,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall),
                          const SizedBox(height: 6),
                          for (final child in _childOrders)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                S.quotationsChildOrderLine(
                                    child.number.isEmpty
                                        ? S.ordersDraft(
                                            orderDirectionLabelOf(
                                                head.direction))
                                        : child.number,
                                    orderStateLabelOf(child.state),
                                    child.orderDate),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(S.deliverySummaryLines,
                    style: Theme.of(context).textTheme.titleSmall),
                for (final l in _lines)
                  Card(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: ListTile(
                      title: Text(
                        '${l.itemSku ?? ''} ${l.itemName ?? ''}'.trim(),
                        // docs/21 §3/1: بنوده المحوَّلة تُعلَّم بخطها.
                        style: _lineItemFullyConverted(l)
                            ? const TextStyle(
                                decoration: TextDecoration.lineThrough)
                            : null,
                      ),
                      subtitle: Text(
                        S.ordersQtyPhrase(
                            groupDigits(l.qty),
                            _lineUnitLabel(l),
                            l.unitLevelId != null
                                ? S.ordersInlineBaseEquivalent(
                                    groupDigits(l.qtyBase))
                                : '',
                            l.unitPriceMinor > 0
                                ? S.ordersInlineRefPrice(
                                    '${formatMoneyMinor(l.unitPriceMinor, _currencyMinorUnits)}'
                                    '${_currencyCode.isEmpty ? '' : ' $_currencyCode'}')
                                : ''),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                if (isDraft)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // س486 (OQ-5): الإرسال فعل الترحيل.
                      FutureBuilder<bool>(
                        future: _canPost,
                        builder: (context, canPost) => FilledButton.icon(
                          onPressed: (canPost.data ?? true)
                              ? _send
                              : null,
                          icon: const Icon(Icons.send_outlined),
                          label: Text(S.quotationsSendAndNumber),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _editDraft,
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(S.ordersEditAction),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            foregroundColor:
                                Theme.of(context).colorScheme.error),
                        onPressed: _deleteDraft,
                        icon: const Icon(Icons.delete_outline),
                        label: Text(S.ordersDeleteDraftAction),
                      ),
                    ],
                  ),
                if (isSent)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // س486 (OQ-5): القبول فعل الترحيل.
                      FutureBuilder<bool>(
                        future: _canPost,
                        builder: (context, canPost) => FilledButton.icon(
                          onPressed: (canPost.data ?? true)
                              ? _accept
                              : null,
                          icon: const Icon(Icons.task_alt_outlined),
                          label: Text(S.quotationsAcceptAction),
                        ),
                      ),
                      FutureBuilder<bool>(
                        future: _canPost,
                        builder: (context, canPost) => OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                              foregroundColor:
                                  Theme.of(context).colorScheme.error),
                          // س486 (OQ-5): الرفض فعل الترحيل.
                          onPressed: (canPost.data ?? true)
                              ? _reject
                              : null,
                          icon: const Icon(Icons.block_outlined),
                          label: Text(S.quotationsRejectAction),
                        ),
                      ),
                    ],
                  ),
                if (isAccepted)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _convert,
                        icon: const Icon(Icons.assignment_outlined),
                        label: Text(S.quotationsConvertShortAction),
                      ),
                      OutlinedButton.icon(
                        onPressed: _closeConversion,
                        icon: const Icon(Icons.check_circle_outline),
                        label: Text(S.quotationsCloseConversionAction),
                      ),
                    ],
                  ),
              ],
            ),
    );
  }
}
