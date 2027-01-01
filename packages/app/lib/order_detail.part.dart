part of 'orders_screen.dart';

// جزء من هذه المكتبة (orders_screen.dart — قُسِّم نقلًا حرفياً بالخطوة 8-ب):
// شاشة تفاصيل الأمر.
// تاريخ القرارات والتجارب بسجل العمل.


/// تفصيل الأمر: معرفاته وأسطره وأفعاله محروسة آلة الحالات — المسودة
/// تعديل وتأكيد وإلغاء وحذف، والمؤكدة تحويل وإغلاق وإلغاء، والنهائي
/// (مغلقة وملغاة) عرضٌ حصراً — وللمؤكدة خلاصة الوفاء (المطلوب
/// والمنفَّذ والمتبقي بالصنف) وزر التحويل النافذ.
class OrderDetailScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final int orderId;

  /// س326 (مسار التجربة الموحد): هل الشاشة مضمّنة بلوحة شل سطح المكتب
  /// المزدوج؟ — اللوحة المضمّنة بلا زر رجوع (الشل يملك التنقل)، والشاشة
  /// الكاملة على الضيّق برجوعها القائم حرفاً (الجوال لا يُمس).
  final bool embedded;

  const OrderDetailScreen({
    super.key,
    required this.db,
    required this.orderId,
    this.embedded = false,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  OrderListRow? _head;
  List<OrderLineRow> _lines = [];
  OrderConversionPreview? _preview;
  Map<int, String> _unitNames = {};
  Map<int, String> _levelNames = {};
  String? _warehouseName;

  /// س245 (D-262 — عملة الحركة بكل مكان): كود عملة الأمر من
  /// head.currencyId — بجوار أسعاره بأسطر التفصيل فلا رقم يتيم.
  String _currencyCode = '';

  /// م-0-1: خانات عملة الأمر بتفاصيله — بها تُعرض أسعاره فلا سعر
  /// بلا خانات عملته (مبدأ CR-2 نفسه بمسار التفاصيل).
  int _currencyMinorUnits = 2;

  /// س246 (docs/21 §3/2): رقم عرض السعر الأصل عند التحويل — المرجع
  /// المزدوج: الطلب يحمل عرضه فيعرضه تفصيله.
  String? _originQuotationNumber;
  bool _busy = false;
  bool _loading = true;
  String? _error;

  /// س486 (OQ-5): تأكيد الأمر وإلغاؤه وإقفاله وتحويله فعل «الترحيل»
  /// داخل الوحدة — من لا يملكه لا تنفتح أزراره (المحرك يرفضه وحده —
  /// الآلية المزدوجة).
  late final Future<bool> _canPost = loadSession(widget.db)
      .then((s) => s?.allowsAction('orders', kOrdersPostKey) ?? true);

  @override
  void initState() {
    super.initState();
    _reload();
  }

  /// س326 (مسار التجربة الموحد — عيب اللوحة الجامدة): تبديل الاختيار
  /// في لوحة الشل يبدّل معرف الشاشة المضمّنة — فبدون هذه البوابة كانت
  /// القراءة عند الإنشاء حصراً فتتجمد اللوحة على أول أمر. تغيّر المعرف
  /// يعيد القراءة بلا وميض انتظار: المحتوى القائم يبقى حتى يصل الجديد
  /// (نمط لوحة الفواتير ذاته).
  @override
  void didUpdateWidget(covariant OrderDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderId != widget.orderId) {
      _reload(showLoading: false);
    }
  }

  /// [showLoading] — الافتراضي (الإقلاع) يظهر شاشة الانتظار؛ وتبديل
  /// الاختيار بلوحة الشل (س326) يعيد القراءة هادئة بلا وميض.
  Future<void> _reload({bool showLoading = true}) async {
    setState(() {
      if (showLoading) _loading = true;
      _error = null;
    });
    try {
      final detail = await widget.db.getOrderWithLines(widget.orderId);
      if (detail == null) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = S.ordersNotFound;
        });
        return;
      }
      final (head, lines) = detail;
      final units = await widget.db.select(widget.db.units).get();
      final levels =
          await widget.db.select(widget.db.unitGroupLevels).get();
      // س245 (D-262): كود عملة الأمر — قراءة واحدة مع الشحنة.
      var curCode = '';
      var curMinorUnits = 2;
      for (final c in await widget.db.currenciesOf()) {
        if (c.id == head.currencyId) {
          curCode = c.code;
          curMinorUnits = c.minorUnits;
        }
      }
      String? whName;
      if (head.warehouseId != null) {
        final whs = await widget.db.warehousesOf();
        for (final w in whs) {
          if (w.id == head.warehouseId) whName = w.name;
        }
      }
      // س246: رقم عرض الأصل — المرجع المزدوج بلسان العرض.
      String? originQuotation;
      if (head.quotationId != null) {
        originQuotation =
            await widget.db.quotationNumberOf(head.quotationId!);
      }
      OrderConversionPreview? preview;
      if (head.state == OrderState.confirmed.storageValue) {
        // الوفاء محسوب لا مخزن — يُقرأ لحظة العرض من فواتير الأمر
        // الحية، والمؤكدة حصراً فلا استثناء للأطراف النهائية.
        preview = await widget.db.prepareOrderConversion(widget.orderId);
      }
      if (!mounted) return;
      setState(() {
        _head = head;
        _lines = lines;
        _preview = preview;
        _unitNames = {for (final u in units) u.id: u.name};
        _levelNames = {for (final l in levels) l.id: l.name};
        _warehouseName = whName;
        _currencyCode = curCode;
        _currencyMinorUnits = curMinorUnits;
        _originQuotationNumber = originQuotation;
        _loading = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'order.detail');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e${dqTag(e)}';
      });
    }
  }

  OrderState? get _state {
    final h = _head;
    if (h == null) return null;
    try {
      return OrderState.fromStorage(h.state);
    } catch (_) {
      return null;
    }
  }

  /// وحدة سطر الأمر بلسان لقطته — المستوى عند الإدخال به والأساسية
  /// وإلا (نمط وحدة سطر الفاتورة الموثق).
  String _lineUnitLabel(OrderLineRow l) => l.unitLevelId == null
      ? (_unitNames[l.unitId] ?? '')
      : (_levelNames[l.unitLevelId] ?? '');

  /// اسم الصنف بأسطر الأمر — الصنف بسطرين اسمان متجاوران.
  String _itemNameOf(int itemId) {
    for (final l in _lines) {
      if (l.itemId == itemId) {
        return '${l.itemSku ?? ''} ${l.itemName ?? ''}'.trim();
      }
    }
    return S.ordersItemEntry(itemId);
  }

  /// ═══ الأفعال — كلها بنوافذ تأكيد واعية (لا انتقال بصمت زر) ═══

  Future<void> _confirm() async {
    final h = _head;
    if (h == null || _busy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:       Text(S.ordersConfirmTitle),
        content: Text(
          S.ordersConfirmBody(orderDisplayLabel(h), h.partyName ?? '—', _lines.length),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:       Text(S.priceUpdateBack),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:       Text(S.ordersConfirmAndNumber),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final number = await widget.db.confirmOrder(widget.orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(S.ordersConfirmedWithNumber(number)),
      ));
    } on OrderValidationException catch (e) {
      await dqLog(widget.db, e, context: 'order.confirm');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(orderValidationErrorsText(e).join(S.periodsJoinSemicolon) +
            dqTag(e)),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'order.confirm');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _reload();
  }

  Future<void> _cancel() async {
    final h = _head;
    if (h == null || _busy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:       Text(S.ordersCancelTitle),
        content: Text(
          S.ordersCancelBody(orderDisplayLabel(h)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:       Text(S.priceUpdateBack),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor:
                    Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child:       Text(S.ordersCancelAction),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.db.cancelOrder(widget.orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(S.ordersCancelledDone)));
    } on OrderValidationException catch (e) {
      await dqLog(widget.db, e, context: 'order.cancel');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(orderValidationErrorsText(e).join(S.periodsJoinSemicolon) + dqTag(e))));
    } catch (e) {
      await dqLog(widget.db, e, context: 'order.cancel');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _reload();
  }

  Future<void> _close() async {
    final h = _head;
    if (h == null || _busy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:       Text(S.ordersCloseTitle),
        content: Text(
          S.ordersCloseBody(orderDisplayLabel(h)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:       Text(S.priceUpdateBack),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:       Text(S.ordersCloseAction),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.db.closeOrder(widget.orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(S.ordersClosedDone)));
    } on OrderValidationException catch (e) {
      await dqLog(widget.db, e, context: 'order.close');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(orderValidationErrorsText(e).join(S.periodsJoinSemicolon) + dqTag(e))));
    } catch (e) {
      await dqLog(widget.db, e, context: 'order.close');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _reload();
  }

  /// ن-75 (س358): الإغلاق الجزئي — عفى المتبقي صراحةً بعد تأكيد
  /// يُسمّي ما يُعفى (عين نمط تأكيد الإغلاق الكامل القائم).
  Future<void> _closePartially() async {
    final h = _head;
    if (h == null || _busy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:       Text(S.ordersPartialCloseTitle),
        content: Text(
          S.ordersPartialCloseBody(orderDisplayLabel(h)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:       Text(S.priceUpdateBack),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:       Text(S.ordersPartialCloseAction),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.db.closeOrderPartially(widget.orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(S.ordersPartialCloseDone)));
    } on OrderValidationException catch (e) {
      await dqLog(widget.db, e, context: 'order.close_partial');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(orderValidationErrorsText(e).join(S.periodsJoinSemicolon) + dqTag(e))));
    } catch (e) {
      await dqLog(widget.db, e, context: 'order.close_partial');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _reload();
  }

  Future<void> _delete() async {
    final h = _head;
    if (h == null || _busy) return;
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:       Text(S.ordersDeleteDraftTitle),
        content:       Text(
          S.ordersDeleteDraftBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:       Text(S.priceUpdateBack),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child:       Text(S.backupsDeleteAction),
          ),
        ],
      ),
    );
    if (proceed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.db.deleteOrderDraft(widget.orderId);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on OrderValidationException catch (e) {
      await dqLog(widget.db, e, context: 'order.delete');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(orderValidationErrorsText(e).join(S.periodsJoinSemicolon) + dqTag(e))));
    } catch (e) {
      await dqLog(widget.db, e, context: 'order.delete');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
    if (!mounted) return;
    setState(() => _busy = false);
  }

  /// ═══ التحويل النافذ (س123) ═══
  ///
  /// نافذة المتبقي ثم نموذج الفاتورة المبذر — النافذة تُرى المتبقي
  /// الحقيقي محسوباً من فواتير الأمر الحية (الوفاء محسوب لا مخزن)،
  /// والفتح يبذر نموذج الفاتورة بنوع الأمر واتجاهه وطرفه ومستودعه
  /// وعملته وبأسطر المتبقي بأسعاره المرجعية — فتخرج الفاتورة مرجعةً
  /// لأمرها ولا سطر فيها يتجاوز متبقاه (حرسا التخزين DQ-0707 وما
  /// بعده والواجهة عطّلت ما لا يجوز).

  Future<void> _convert() async {
    final h = _head;
    if (h == null || _busy) return;
    if (_state != OrderState.confirmed) {
      // الرمز DQ-0707 للسجل والمرجع لا نص المستخدم (س204 — م03).
      ScaffoldMessenger.of(context).showSnackBar(      SnackBar(
        content: Text(
            S.ordersConvertGate),
      ));
      return;
    }
    setState(() => _busy = true);
    try {
      final preview =
          await widget.db.prepareOrderConversion(widget.orderId);
      if (!mounted) return;
      setState(() => _busy = false);
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title:       Text(S.ordersConvertTitle),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(
                  S.ordersConvertBody(orderDisplayLabel(h)),
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                for (final f in preview.fulfilment)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(_itemNameOf(f.itemId)),
                    subtitle: Text(
                        S.ordersFulfillmentCompact(groupDigits(f.orderedQtyBase), groupDigits(f.fulfilledQtyBase), groupDigits(f.remainingQtyBase))),
                    trailing: f.remainingQtyBase <= 0
                        ? Icon(Icons.check_circle_outline,
                            color: diqqahLanesOf(context).positive.fg)
                        : Icon(Icons.pending_outlined,
                            color: diqqahLanesOf(context).attention.fg),
                  ),
                const SizedBox(height: 4),
                Text(
                  S.ordersConvertNote,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child:       Text(S.priceUpdateBack),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child:       Text(S.ordersOpenInvoiceForm),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
            builder: (_) => InvoiceEditScreen(
                  db: widget.db,
                  // النوع باتجاه الأمر من رأسه — بيع من بيع وشراء من
                  // شراء (لا انعكاس اتجاه في التحويل).
                  initialKind:
                      h.direction == OrderDirection.purchase.storageValue
                          ? InvoiceKind.purchase
                          : InvoiceKind.sale,
                  conversionSeed: preview,
                )),
      );
      // العودة من النموذج تُحدّث الوفاء المحسوب — فواتير جديدة مرجعة
      // للأمر غيّرت المتبقي فتُرى خلاصته واقعها.
      _reload();
    } on OrderValidationException catch (e) {
      await dqLog(widget.db, e, context: 'order.convert');
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(orderValidationErrorsText(e).join(S.periodsJoinSemicolon) + dqTag(e))));
    } catch (e) {
      await dqLog(widget.db, e, context: 'order.convert');
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e${dqTag(e)}')));
    }
  }

  Future<void> _editDraft() async {
    final h = _head;
    if (h == null || _busy) return;
    final dir = OrderDirection.fromStorage(h.direction);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
          builder: (_) => OrderEditScreen(
                db: widget.db,
                direction: dir,
                orderId: widget.orderId,
              )),
    );
    if (saved == true) _reload();
  }

  /// ═══ الطباعة ═══

  Future<void> _print() async {
    final h = _head;
    if (h == null || _busy) return;
    try {
      final bytes = await buildOrderPdf(
        db: widget.db,
        head: h,
        lines: _lines,
        unitNames: _unitNames,
        levelNames: _levelNames,
        currencyMinorUnits: _currencyMinorUnits,
        warehouseName: _warehouseName,
      );
      if (!mounted) return;
      await printPdfBytes(context, bytes);
    } catch (e) {
      await dqLog(widget.db, e, context: 'order.print');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.ordersPrintFailed(e, dqTag(e)))));
    }
  }

  /// D-258 (س244): مشاركة الأمر بمسار المشاركة — الصيغة (PDF للمطبوع
  /// القائم أو CSV أو أكسل لجدول أسطره — D-313) فالوجهة (تنزيل أو
  /// حفظ على الجهاز) — والمسار موحد بكل السجلات (D-257: توحيد المكان
  /// والسلوك) — ولا خطوة نطاق للمستند الواحد (نطاقه ذاته).
  Future<void> _share() async {
    final h = _head;
    if (h == null || _busy) return;
    final dir = orderDirectionLabelOf(h.direction);
    final label = h.number.isEmpty ? S.ordersDraft(dir) : '$dir ${h.number}';
    if (!mounted) return;
    await showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: S.ordersPdfName(label),
      csvName: S.ordersCsvName(label),
      excelName: S.ordersXlsxName(label),
      logContext: 'order.share',
    clientDocument: true,
      buildPdf: (scope) => buildOrderPdf(
        db: widget.db,
        head: h,
        lines: _lines,
        unitNames: _unitNames,
        levelNames: _levelNames,
        currencyMinorUnits: _currencyMinorUnits,
        warehouseName: _warehouseName,
      ),
      buildCsv: (scope, csvSeparator) =>
          _orderLinesCsv(h, csvSeparator),
      buildExcel: (scope) async => buildXlsxSnapshot(
        title: orderDisplayLabel(h),
        columns: [
          S.ordersUnitAbbr,
          S.printItemCol,
          S.stockDocsUnitCol,
          S.printQtyCol,
          S.ordersRefPriceLabel,
          S.ordersLineValue,
        ],
        rows: orderPdfRows(
          lines: _lines,
          unitNames: _unitNames,
          levelNames: _levelNames,
          currencyMinorUnits: _currencyMinorUnits,
        ),
        footer: _orderLinesCsvFooter(),
      ),
    );
  }

  /// تذييل شبكة الأسطر (D-313) — الخلاصة ذاتها التي يحملها CSV والمطبوع
  /// (عدد الأسطر ومجاميع الكميات بوحداتها) — مصدر واحد فلا انحراف.
  List<(String, String)> _orderLinesCsvFooter() {
    return [
      (S.ordersLinesCount, '${_lines.length}'),
      if (_lines.isNotEmpty)
        (
          S.ordersQtyTotal,
          groupedQuantitiesText(quantitiesByUnit([
            for (final l in _lines)
              (
                l.qty,
                l.unitLevelId == null
                    ? (_unitNames[l.unitId] ?? S.stockCountBaseUnit)
                    : (_levelNames[l.unitLevelId] ?? S.stockCountBaseUnit),
              ),
          ])),
        ),
    ];
  }

  /// CSV أسطر الأمر (D-258 — س244): جدول الأسطر بباني المجال النقي
  /// ذاته — **بصورة المطبوع القائم حرفاً** (عرف F-166: المطبوع
  /// والمصدّر صورة العرض ذاتها فلا انحراف): أعمدته بذاتها وصفوفه
  /// بمنشئها ذاته وخاتمته بخلاصة كمياته المجمعة — و[csvSeparator]
  /// ن-91 (م10): فاصل الإعدادات المختار.
  Future<String> _orderLinesCsv(OrderListRow h, String csvSeparator) async {
    return buildCsvSnapshot(
      title: orderDisplayLabel(h),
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
      rows: orderPdfRows(
        lines: _lines,
        unitNames: _unitNames,
        levelNames: _levelNames,
        currencyMinorUnits: _currencyMinorUnits,
      ),
      footer: _orderLinesCsvFooter(),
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
            title:       Text(S.ordersWord),
            automaticallyImplyLeading: !widget.embedded),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final head = _head;
    if (head == null) {
      return Scaffold(
        appBar: AppBar(
            title:       Text(S.ordersWord),
            automaticallyImplyLeading: !widget.embedded),
        body: Center(child: Text(_error ?? S.ordersGone)),
      );
    }
    final state = _state;
    final isDraft = state == OrderState.draft;
    final isConfirmed = state == OrderState.confirmed;
    final isTerminal = state?.isTerminal ?? false;
    final preview = _preview;
    final fullyFulfilled =
        preview == null || isOrderFullyFulfilled(preview.fulfilment);
    // ن-75 (س358): الإغلاق الجزئي بابُه منفّذٌ بعضُه — بلا تنفيذ فالإلغاء
    // طريقه والزر معطّل بلسانه.
    final anyFulfilled =
        preview != null && preview.fulfilment.any((f) => f.fulfilledQtyBase > 0);
    return Scaffold(
      // التسمية القائمة بالنوع والرقم — والطباعة والمشاركة أيقونتا الشريط
      // (لا زرّين بجسم التفاصيل — عقد أرشيف الفواتير القائم).
      // (د3/توحيد الشريط العلوي لشاشات التحرير والتفصيل.)
      appBar: diqqahDocTopBar(
        label: orderDisplayLabel(head),
        onPrint: _print,
        onShare: _share,
        busy: _busy,
        embedded: widget.embedded,
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              // س208: الهامش الأفقي التكيفي م06 على تفصيل الأمر —
              // العريض يتوسّط والضيّق هامشه الأساسي حرفاً.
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
                          Icon(orderDirectionIconOf(head.direction)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              orderDirectionLabelOf(head.direction),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium,
                            ),
                          ),
                          Chip(
                            label: Text(orderStateLabelOf(head.state)),
                            backgroundColor:
                                orderStateLaneOf(context, head.state).bg,
                            labelStyle: TextStyle(
                                color:
                                    orderStateLaneOf(context, head.state).fg,
                                fontWeight: FontWeight.bold),
                            visualDensity: VisualDensity.compact,
                          ),
                        ]),
                        const SizedBox(height: 8),
                        _infoRow(S.partyLabel, head.partyName ?? '—'),
                        _infoRow(S.dateLabel, head.orderDate),
                        if (head.expectedDate != null &&
                            head.expectedDate!.isNotEmpty)
                          _infoRow(S.ordersExpectedDelivery, head.expectedDate!),
                        // س246 (docs/21 §3/2): المرجع المزدوج — الأمر
                        // يعرض عرضه الأصل عند التحويل.
                        if (_originQuotationNumber != null)
                          _infoRow(S.quotationsOriginLabel,
                              _originQuotationNumber!),
                        if (_warehouseName != null)
                          _infoRow(S.stockCountWarehouseLabel, _warehouseName!),
                        _infoRow(S.ordersLinesCount, '${_lines.length}'),
                        if (head.narration != null &&
                            head.narration!.isNotEmpty)
                          _infoRow(S.deliveryNoteCol, head.narration!),
                        if (isTerminal)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              state == OrderState.closed
                                  ? S.ordersClosedNoAction
                                  : S.ordersCancelledNoAction,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (isConfirmed && preview != null) ...[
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
                          Text(S.ordersFulfillmentSection,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall),
                          const SizedBox(height: 6),
                          for (final f in preview.fulfilment)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                S.ordersFulfillmentLine(_itemNameOf(f.itemId), groupDigits(f.orderedQtyBase), groupDigits(f.fulfilledQtyBase), groupDigits(f.remainingQtyBase)),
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
                    margin:
                        const EdgeInsets.symmetric(vertical: 4),
                    child: ListTile(
                      title: Text(
                          '${l.itemSku ?? ''} ${l.itemName ?? ''}'
                              .trim()),
                      subtitle: Text(
                        // س245 (D-262): السعر المرجعي بعملة الأمر
                        // فلا رقم يتيم بلا هوية.
                        S.ordersQtyPhrase(groupDigits(l.qty), _lineUnitLabel(l), l.unitLevelId != null ? S.ordersInlineBaseEquivalent(groupDigits(l.qtyBase)) : '', l.unitPriceMinor > 0 ? S.ordersInlineRefPrice('${formatMoneyMinor(l.unitPriceMinor, _currencyMinorUnits)}${_currencyCode.isEmpty ? '' : ' $_currencyCode'}') : ''),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                if (isDraft)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // س486 (OQ-5): التأكيد والإلغاء فعل الترحيل.
                      FutureBuilder<bool>(
                        future: _canPost,
                        builder: (context, canPost) => FilledButton.icon(
                          onPressed: (canPost.data ?? true)
                              ? _confirm
                              : null,
                          icon: const Icon(Icons.task_alt_outlined),
                          label:       Text(S.ordersConfirmAndNumber),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _editDraft,
                        icon: const Icon(Icons.edit_outlined),
                        label:       Text(S.ordersEditAction),
                      ),
                      FutureBuilder<bool>(
                        future: _canPost,
                        builder: (context, canPost) => OutlinedButton.icon(
                          onPressed: (canPost.data ?? true)
                              ? _cancel
                              : null,
                          icon: const Icon(Icons.block_outlined),
                          label:       Text(S.stockCountCancelShort),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            foregroundColor:
                                Theme.of(context).colorScheme.error),
                        onPressed: _delete,
                        icon: const Icon(Icons.delete_outline),
                        label:       Text(S.ordersDeleteDraftAction),
                      ),
                    ],
                  ),
                if (isConfirmed)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // س486 (OQ-5): التحويل والإغلاق والإلغاء فعل
                      // الترحيل — أزرارها بيد من يملكه.
                      FutureBuilder<bool>(
                        future: _canPost,
                        builder: (context, canPost) => FilledButton.icon(
                          onPressed: (canPost.data ?? true)
                              ? _convert
                              : null,
                          icon: const Icon(Icons.receipt_long_outlined),
                          label:       Text(S.ordersConvertShortAction),
                        ),
                      ),
                      FutureBuilder<bool>(
                        future: _canPost,
                        builder: (context, canPost) => OutlinedButton.icon(
                          onPressed: (canPost.data ?? true)
                              ? (fullyFulfilled ? _close : null)
                              : null,
                          icon: const Icon(Icons.check_circle_outline),
                          label:       Text(S.ordersCloseAction),
                        ),
                      ),
                      // الإغلاق الجزئي — عفى المتبقي صراحةً لأمر نُفّذ بعضه (بقاؤه
                      // معلقاً كان أبوابه موصودة كلها قبلها). (ن-75/س358.)
                      if (!fullyFulfilled)
                        FutureBuilder<bool>(
                          future: _canPost,
                          builder: (context, canPost) => OutlinedButton.icon(
                            onPressed: (canPost.data ?? true)
                                ? (anyFulfilled ? _closePartially : null)
                                : null,
                            icon: const Icon(Icons.done_all_outlined),
                            label:       Text(S.ordersPartialCloseAction),
                          ),
                        ),
                      FutureBuilder<bool>(
                        future: _canPost,
                        builder: (context, canPost) => OutlinedButton.icon(
                          onPressed: (canPost.data ?? true)
                              ? _cancel
                              : null,
                          icon: const Icon(Icons.block_outlined),
                          label:       Text(S.stockCountCancelShort),
                        ),
                      ),
                    ],
                  ),
                if (isConfirmed && !fullyFulfilled)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      // الرمز DQ-0706 للسجل والمرجع لا نص المستخدم
                      // (س204 — م03).
                      S.ordersCloseDisabledHint,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
    );
  }
}
