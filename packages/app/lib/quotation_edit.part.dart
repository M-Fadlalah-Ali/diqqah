part of 'quotations_screen.dart';

// جزء من هذه المكتبة (quotations_screen.dart — قُسِّم نقلًا حرفياً بالخطوة 8-ب):
// محرر عرض السعر وبطاقة سطره.
// تاريخ القرارات والتجارب بسجل العمل.


/// سطر النموذج قبل الحفظ: بنمط سطر نموذج الطلبات — لقطة الوحدة
/// ثلاثية الأركان والكمية محسوبة بالواجهة قبل الاستدعاء.
class _QuotationLineUi implements DocumentLineEditLine {
  @override
  int? itemId;
  @override
  int? unitLevelId;

  /// وسم مصدر السعر المعروض حين عُبّئ آلياً (عرف س-108).
  @override
  String? priceSource;

  @override
  final TextEditingController qty = TextEditingController();
  @override
  final TextEditingController price = TextEditingController();

  /// س272 (D-284): كتابة الصنف الفورية بالسطر — بحث الموحد.
  @override
  final TextEditingController itemQuery = TextEditingController();
  @override
  final FocusNode qtyFocus = FocusNode();

  void dispose() {
    qty.dispose();
    price.dispose();
    itemQuery.dispose();
    qtyFocus.dispose();
  }
}

/// نموذج مسودة عرض — إنشاء وتعديل (المسودة حرة وما خرج مجمّد).
/// الاتجاه يثبت بالفتح لا مبدّل داخلي، والترقيم لحظة الإرسال حصراً.
/// الصلاحية: مدخلها أيام (الافتراضي 10) والانتهاء محسوب معروض
/// لحظياً بجوارها — وانتقاء التقويم يعمل عكسه (التاريخ يُدخل فيُحسب
/// عدد الأيام) فالبابان متفقان دائماً. (D-264/قاعدة 2 وقاعدة 3.)
class QuotationEditScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final QuotationDirection direction;

  /// معرف العرض للتعديل — غيابه إنشاء جديد.
  final int? quotationId;

  const QuotationEditScreen({
    super.key,
    required this.db,
    required this.direction,
    this.quotationId,
  });

  @override
  State<QuotationEditScreen> createState() => _QuotationEditScreenState();
}

class _QuotationEditScreenState extends State<QuotationEditScreen> {
  late QuotationDirection _direction = widget.direction;

  final TextEditingController _date = TextEditingController();
  final TextEditingController _narration = TextEditingController();

  /// س421 (ب — ترحيلة v56): حقل لقطة الصرف — يظهر بعملة أجنبية حصراً
  /// (الأساسية لقطتها الثابتة 1,000,000 فلا حقل)، ويدخل بلسان الإنسان
  /// (15000 أو 15000.5) عين الفاتورة حرفاً (س418) — والمعبأ من آخر سعر
  /// بالجدول فحسب (D-070) — والوعد أصل السلسلة فبذرته تسافر بالجسر
  /// عرض→أمر→فاتورة.
  final TextEditingController _fxRate = TextEditingController();
  /// س443: آخر سعر معبأ متقادم؟ (ثلاثة أيام — الجواب 5).
  bool _rateStale = false;

  /// مدخل الصلاحية بالأيام (D-264 — الافتراض المقترح المعتمد 10 أيام).
  final TextEditingController _validityDays = TextEditingController(
      text: '${kQuotationDefaultValidityDays}');

  int? _partyId;
  int _currencyId = 1;

  final List<_QuotationLineUi> _lines = [_QuotationLineUi()];

  List<Party> _parties = [];
  List<CurrencyRow> _currencies = [];
  List<Item> _items = [];
  Map<int, String> _unitNames = {};
  List<UnitGroupLevel> _groupLevels = const [];
  Map<int, Map<int, (int, int)>> _levelPrices = {};
  Map<int, String> _levelNameById = {};

  // س272 (D-283/D-284): خيار الترتيب الموحد وفهرس الباركودات.
  SearchResultOrder _searchOrder = SearchResultOrder.closest;
  Map<int, List<String>> _barcodesByItem = {};

  /// IT-1/IT-4 (س345 — م8-2): فهرس البحث المطبَّع — يُبنى مرة مع تحميل
  /// الأصناف والباركودات فلا يطبع البحث حرفاً بكل ضغطة مفتاح.
  ItemSearchIndex? _itemSearchIndex;
  bool _busy = false;
  bool _loaded = false;

  String get _title => widget.quotationId == null
      ? S.quotationsNewBadge(quotationDirectionLabelOf(_direction.storageValue))
      : S.quotationsEditDraftBadge(
          quotationDirectionLabelOf(_direction.storageValue));

  /// الانتهاء المحسوب من تاريخ النموذج وأيام مدخله — يُعرض لحظياً
  /// (D-264: «10 أيام ← ينتهي 2026-12-12») بلا كتابة فلا يخطئ
  /// العرضُ أبداً في زوجه.
  String get _computedValidUntil {
    final days = parseGroupedInt(_validityDays.text.trim());
    final base = _date.text.trim();
    if (days <= 0 || base.length < 10) return '';
    try {
      return computeValidUntil(base, days);
    } catch (_) {
      return '';
    }
  }

  /// كود عملة العرض الحالية (D-262 — لا رقم يتيم بلا هوية).
  String get _currencyCodeOf {
    for (final c in _currencies) {
      if (c.id == _currencyId) return c.code;
    }
    return '';
  }

  /// م-0-1 (CR-2): خانات عملة العرض — بها تُقرأ أسعاره وتُعرض، فلا
  /// سعر بلا خانات عملته. الغائب بخانتين (عقد الليرة D-017).
  int get _currencyMinorUnitsOf {
    for (final c in _currencies) {
      if (c.id == _currencyId) return c.minorUnits;
    }
    return 2;
  }

  @override
  void initState() {
    super.initState();
    _date.text = todayIsoDate();
    _load();
  }

  @override
  void dispose() {
    _date.dispose();
    _narration.dispose();
    _validityDays.dispose();
    // س421 (ب — v56): حقل اللقطة يُفتك كأقرانه.
    _fxRate.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  /// جهة العرض بأهليتها — عرض بيع لزبون وعرض شراء لمورد (و«عميل
  /// ومورد معاً» يصلح للجهتين) بنمط نموذج الطلبات.
  bool _partyFitsDirection(Party p) {
    if (p.kind == PartyKind.both.storageValue) return true;
    return _direction == QuotationDirection.sale
        ? p.kind == PartyKind.customer.storageValue
        : p.kind == PartyKind.supplier.storageValue;
  }

  Future<void> _load() async {
    final parties = await widget.db.select(widget.db.parties).get();
    final currencies = await widget.db.currenciesOf();
    final items = await widget.db.select(widget.db.items).get();
    final units = await widget.db.select(widget.db.units).get();
    final groupLevels =
        await widget.db.select(widget.db.unitGroupLevels).get();
    final levelPrices = await widget.db
        .itemLevelPricesForItems([for (final i in items) i.id]);
    // س272 (D-283/D-284): الباركودات وخيار الترتيب الموحد.
    final barcodes = await widget.db.barcodeIndexByItem();
    final searchOrderKey = await widget.db.searchResultOrderKey();
    if (!mounted) return;
    setState(() {
      _parties = parties.where((p) => p.isActive).toList();
      _currencies = currencies;
      _items = items.where((i) => i.isActive).toList();
      _unitNames = {for (final u in units) u.id: u.name};
      _groupLevels = groupLevels;
      _levelPrices = levelPrices;
      _levelNameById = {for (final l in groupLevels) l.id: l.name};
      // س272: الترتيب الموحد والباركودات مع القراءات الأولى.
      _searchOrder = SearchResultOrder.fromStorage(searchOrderKey);
      _barcodesByItem = barcodes;
      // IT-1/IT-4 (س345 — م8-2): الفهرس يُبنى مرة هنا مع كل تحميل — لا بكل ضغطة.
      _itemSearchIndex = ItemSearchIndex.build(_items, _barcodesByItem);
      final base = _currencies.where((c) => c.isBase).toList();
      _currencyId = base.isEmpty ? 1 : base.first.id;
      _loaded = true;
    });
    // التعديل يعبأ من العرض المخزن بعد جاهزية القوائم.
    if (widget.quotationId != null) {
      await _fillFromQuotation(widget.quotationId!);
    }
    // لقطة النقاوة بعد اكتمال التحميل والتعبئة — حرس المغادرة يقارن بها فما
    // تغير محتوى غير محفوظ يُوقف على نافذة القرار. (س251/D-280/كلمة المالك
    // «نفذ حماية الفقدان» و«نفذ ما هو عليه العرف».)
    _capturePristineFormState();
  }

  /// س251/D-280: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// س251/D-280: صورة المحتوى القابل للتحرير — الطرف والعملة والتاريخ
  /// والصلاحية والوصف وأسطر البنود.
  String _serializeFormState() => [
        '$_partyId|$_currencyId',
        _date.text,
        _validityDays.text,
        _narration.text,
        for (final l in _lines)
          '${l.itemId}|${l.unitLevelId}|${l.qty.text}|${l.price.text}',
      ].join('¶');

  void _capturePristineFormState() =>
      _pristineSnapshot = _serializeFormState();

  /// س251/D-280: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  Future<void> _fillFromQuotation(int quotationId) async {
    final detail = await widget.db.getQuotationWithLines(quotationId);
    if (!mounted || detail == null) return;
    final (head, lines) = detail;
    setState(() {
      _direction = QuotationDirection.fromStorage(head.direction);
      _partyId = head.partyId;
      _currencyId = head.currencyId;
      _date.text = head.quoteDate;
      // D-264: الباب العكسي عند التعديل — الأيام تُحسب من لقطة
      // التاريخين المخزنين فالبابان متفقان من أول فتح.
      _validityDays.text =
          '${validityDaysBetween(head.quoteDate, head.validUntil)}';
      _narration.text = head.narration ?? '';
      // لقطة العرض المخزنة تعبّئ الحقل بلسان الإنسان — والقديم المفترض NULL
      // يبقى الحقل فارغاً فيعبّئه من الجدول أو يكتبه بيده عند الحفظ (المدقق
      // يسميه إن فرغ بعملة أجنبية). (س421 ب/v56.)
      _fxRate.text = head.fxRate == null
          ? ''
          : displayRateToBase(head.fxRate!);
      for (final l in _lines) {
        l.dispose();
      }
      _lines.clear();
      if (lines.isEmpty) {
        _lines.add(_QuotationLineUi());
      } else {
        for (final l in lines) {
          final ui = _QuotationLineUi()
            ..itemId = l.itemId
            ..unitLevelId = l.unitLevelId;
          ui.qty.text = groupDigits(l.qty);
          if (l.unitPriceMinor > 0) {
            setAmountMinor(ui.price, l.unitPriceMinor, _currencyMinorUnitsOf);
          }
          _lines.add(ui);
        }
      }
    });
  }

  Item? _itemOf(int? itemId) {
    if (itemId == null) return null;
    for (final i in _items) {
      if (i.id == itemId) return i;
    }
    return null;
  }

  int? _baseUnitIdOf(int? itemId) => _itemOf(itemId)?.baseUnitId;

  List<UnitGroupLevel> _levelsOfItem(int? itemId) {
    final gid = _itemOf(itemId)?.unitGroupId;
    if (gid == null) return const [];
    return _groupLevels.where((l) => l.groupId == gid).toList();
  }

  int _factorOfLevel(int levelId) {
    for (final l in _groupLevels) {
      if (l.id == levelId) return l.factor;
    }
    return 1;
  }

  int _parsedQty(_QuotationLineUi l) => parseGroupedInt(l.qty.text.trim());

  /// لقطة الصرف: الأساسية لقطتها المحايدة (D-082) وغيرها من الحقل
  /// — والفراغ صفر يلتقطه مدقق البنية برسالته
  /// (QuotationFxRateInvalid) — س421 (ب — v56): عين الفاتورة حرفاً
  /// (الإدخال إنساني عشري بست خانات والمقياس ×10⁶ تخزيناً خالصاً).
  int get _fx => _currencyId == _baseCurrencyId
      ? baseCurrencyFxRate
      : parseMoneyMinor(_fxRate.text.trim(), fxRateMinorDigits);

  /// معرف عملة الأساس من القوائم المحملة — الغائب 1 (الأساسية
  /// بالبذرة الأصلية عرف الجدول).
  int get _baseCurrencyId {
    for (final c in _currencies) {
      if (c.isBase) return c.id;
    }
    return 1;
  }

  /// تعبئة لقطة الصرف من آخر سعر مسجل بالجدول (F-121/D-194) — الجدول
  /// يملأ الافتراض فحسب: الحقل المكتوب يدوياً لا يُمس (D-070) وبلا
  /// سجل يبقى الحقل فارغاً ليدخله المالك — س421 (ب — v56): عين
  /// الفاتورة حرفاً والمعبأ بلسان الإنسان.
  Future<void> _prefillFxFromLedger(int currencyId) async {
    if (currencyId == _baseCurrencyId) return;
    if (_fxRate.text.trim().isNotEmpty) return;
    final rate = await widget.db.latestExchangeRate(currencyId);
    if (!mounted || rate == null) return;
    if (_fxRate.text.trim().isNotEmpty) return;
        // س421: المعَبأ بلسان الإنسان — وس443: وتقادمه يُبنَّه تحته.
    setState(() {
      _fxRate.text = displayRateToBase(rate.rateToBase);
      _rateStale = isRateStale(rate);
    });
  }

  int _qtyBaseOf(_QuotationLineUi l) =>
      _parsedQty(l) *
      (l.unitLevelId == null ? 1 : _factorOfLevel(l.unitLevelId!));

  /// السعر المعروض الافتراضي لوحدة الاختيار — عرف س-108 بسانه: عرض
  /// بيع ← سعر البيع المرجعي، وعرض شراء ← سعر الشراء.
  void _fillReferencePrice(_QuotationLineUi line) {
    final item = _itemOf(line.itemId);
    if (item == null) return;
    final levelId = line.unitLevelId;
    if (levelId != null) {
      final factor = _factorOfLevel(levelId);
      final stored = _levelPrices[item.id]?[levelId];
      final baseMinor = _direction == QuotationDirection.sale
          ? item.salePriceMinor
          : item.purchasePriceMinor;
      final minor = stored != null
          ? (_direction == QuotationDirection.sale ? stored.$1 : stored.$2)
          : derivedLevelPriceMinor(basePriceMinor: baseMinor, factor: factor);
      if (minor > 0) {
        setAmountMinor(line.price, minor, _currencyMinorUnitsOf);
      } else {
        line.price.text = '';
      }
      line.priceSource = stored != null
          ? S.ordersStoredPrice(
              _levelNameById[levelId] ?? S.ordersUnitLevel)
          : S.ordersDerivedFromBase(factor);
      return;
    }
    final minor = _direction == QuotationDirection.sale
        ? item.salePriceMinor
        : item.purchasePriceMinor;
    if (minor > 0) {
      setAmountMinor(line.price, minor, _currencyMinorUnitsOf);
    } else {
      line.price.text = '';
    }
    line.priceSource = null;
  }

  void _setLineItem(_QuotationLineUi line, int itemId) {
    setState(() {
      line.itemId = itemId;
      line.unitLevelId = null;
      _fillReferencePrice(line);
    });
  }

  // ── س272: موجة توحيد البحث والاختيار (D-284/D-286) ──

  /// لسان نتيجة الصنف — السعر المعروض بنوع اتجاه العرض (عرف
  /// _fillReferencePrice القائم بلسان سطر العرض نفسه).
  String _itemSubtitleFor(Item it) {
    final forSale = _direction != QuotationDirection.purchase;
    final minor = forSale ? it.salePriceMinor : it.purchasePriceMinor;
    final label = forSale ? S.salePriceLabel : S.purchasePriceLabel;
    return minor > 0
        ? '$label: ${formatMoneyMinor(minor, _currencyMinorUnitsOf)}'
        : S.noPriceYet;
  }

  /// D-274 (عقد الصبّ بس225 حرفه): المحدد أسطراً جديدة بكميات فارغة.
  void _addItemsToLines(List<int> itemIds) {
    if (itemIds.isEmpty) return;
    _QuotationLineUi? firstAdded;
    setState(() {
      for (final id in itemIds) {
        final line = _QuotationLineUi();
        _lines.add(line);
        line.itemId = id;
        line.unitLevelId = null;
        _fillReferencePrice(line);
        line.qty.text = '';
        firstAdded ??= line;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final added = firstAdded;
      if (added != null) {
        FocusScope.of(context).requestFocus(added.qtyFocus);
      }
    });
  }

  /// D-284: بوابة الصبّ الجماعي بلا مرشح.
  Future<void> _openMultiPick() async {
    final picked = await Navigator.of(context).push<List<int>>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ItemPickerSheet(
          items: _items,
          barcodesByItem: _barcodesByItem,
          order: _searchOrder,
          searchIndex: _itemSearchIndex,
          subtitleOf: _itemSubtitleFor,
        ),
      ),
    );
    if (picked != null && picked.isNotEmpty) {
      _addItemsToLines(picked);
    }
  }

  /// D-286: الإضافة الفورية ببطاقة الصنف الكاملة — الاسم معبأ والمُنشأ
  /// موسوم العجالة ويثبت في السطر الطالب فوراً (بكلمة المالك «لأن
  /// المستخدم كسول وقد لا يعود»: البطاقة كاملة من أول مرة).
  Future<int?> _quickCreateItemFor(
      _QuotationLineUi line, String typed) async {
    final id = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ItemEditScreen(
          db: widget.db,
          prefillName: typed,
          quickCreate: true,
        ),
      ),
    );
    if (id == null || !mounted) return null;
    await _load();
    if (!mounted) return null;
    setState(() {
      final fresh = _items.where((it) => it.id == id).toList();
      if (fresh.isNotEmpty) {
        line.itemId = id;
        line.unitLevelId = null;
        _fillReferencePrice(line);
        line.qty.text = '';
      }
    });
    return id;
  }

  /// D-286: الإضافة الفورية للطرف — النوع من اتجاه العرض.
  Future<int?> _quickCreateParty(String typed) async {
    final id = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PartyEditScreen(
          db: widget.db,
          prefillName: typed,
          prefillKind: _direction == QuotationDirection.purchase
              ? 'supplier'
              : 'customer',
          quickCreate: true,
        ),
      ),
    );
    if (id == null || !mounted) return null;
    await _load();
    if (!mounted) return null;
    setState(() => _partyId = id);
    return id;
  }

  /// D-285: الطرف المختار من القائمة.
  Party? _partyOf(int? id) {
    if (id == null) return null;
    for (final p in _parties) {
      if (p.id == id) return p;
    }
    return null;
  }
  void _addLine() {
    setState(() {
      _lines.add(_QuotationLineUi());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(_lines.last.qtyFocus);
      }
    });
  }

  void _removeLine(int index) {
    setState(() {
      _lines[index].dispose();
      _lines.removeAt(index);
    });
  }

  /// بناء المسودة من النموذج — الصلاحية تُبنى لحظتها من الزوج المتفق
  /// (التاريخ والأيام) فلا تناقض بين البابين (D-264).
  QuotationSpec _buildSpec() {
    final lines = <QuotationLineSpec>[
      for (final l in _lines)
        // D-292 (س273): بضاعة بالسطر تبقى بالمواصفة ولو كمية الصفر —
        // المدقق يسمّي السطر بالإشعار فلا حفظ صامت بضاعة ضائعة.
        if (l.itemId != null)
          QuotationLineSpec(
            itemId: l.itemId!,
            unitId: _baseUnitIdOf(l.itemId) ?? 0,
            unitLevelId: l.unitLevelId,
            factorAtEntry:
                l.unitLevelId == null ? 1 : _factorOfLevel(l.unitLevelId!),
            qty: _parsedQty(l),
            qtyBase: _qtyBaseOf(l),
            unitPriceMinor:
                parseMoneyMinor(l.price.text.trim(), _currencyMinorUnitsOf),
          ),
    ];
    final validUntil = _computedValidUntil;
    return QuotationSpec(
      direction: _direction,
      partyId: _partyId,
      quoteDate: _date.text.trim(),
      validUntil:
          validUntil.isEmpty ? _date.text.trim() : validUntil,
      // ن-74 (م9): العملة الصريحة للمدقق والمحرك — كالأمر حرفاً.
      currencyId: _currencyId,
      // س421 (ب — v56): لقطة الصرف الصريحة للمدقق (الأساسية ثابتة
      // والأجنبية من الحقل الإنساني).
      fxRate: _fx,
      lines: lines,
    );
  }

  Future<void> _save() async {
    if (_busy) return;
    final spec = _buildSpec();
    final structure = validateQuotationSpec(spec);
    if (structure.isNotEmpty) {
      // D-288 (س272): الإشعار الموحد قرب الزر يسمّي السبب.
      showSaveErrorsBar(
          context, [for (final e in structure) quotationValidationErrorText(e)]);
      return;
    }
    setState(() {
      _busy = true;
    });
    try {
      final draft = QuotationDraft(
        direction: spec.direction,
        partyId: spec.partyId,
        quoteDate: spec.quoteDate,
        validUntil: spec.validUntil,
        currencyId: _currencyId,
        // س421 (ب — v56): اللقطة الصريحة مع المسودة (عين الفاتورة).
        fxRate: _fx,
        narration:
            _narration.text.trim().isEmpty ? null : _narration.text.trim(),
        lines: [
          for (final l in spec.lines)
            QuotationLineDraft(
              itemId: l.itemId,
              unitId: l.unitId,
              unitLevelId: l.unitLevelId,
              factorAtEntry: l.factorAtEntry,
              qty: l.qty,
              qtyBase: l.qtyBase,
              unitPriceMinor: l.unitPriceMinor,
            ),
        ],
      );
      if (widget.quotationId == null) {
        await widget.db.createQuotationDraft(draft);
      } else {
        await widget.db.updateQuotationDraft(widget.quotationId!, draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on QuotationValidationException catch (e) {
      await dqLog(widget.db, e, context: 'quotation.save');
      if (!mounted) return;
      setState(() => _busy = false);
      showSaveErrorsBar(context, quotationValidationErrorsText(e));
    } catch (e) {
      await dqLog(widget.db, e, context: 'quotation.save');
      if (!mounted) return;
      // س482 (QS-1): فشل الحفظ لم يعد صامتاً — كان يُسجَّل ويُعاد الزر
      // بلا رسالة فتضيع العمل كلها بلا خبر.
      setState(() {
        _busy = false;
      });
      showSaveErrorsBar(
          context, [S.quotationsSaveFailed(e, dqTag(e))]);
    }
  }

  Widget _lineCard(int index) {
    final line = _lines[index];
    final baseUnitId = _baseUnitIdOf(line.itemId);
    // م-0-2: البطاقة المشتركة — البنية والحقول والألسنة واحدة
    // (87% تكرار الجرد س379) والمحرر يمرر بياناته وأفعاله.
    return DocumentLineCard(
      line: line,
      items: _items,
      barcodesByItem: _barcodesByItem,
      searchOrder: _searchOrder,
      searchIndex: _itemSearchIndex,
      itemSubtitleOf: _itemSubtitleFor,
      itemOf: _itemOf,
      levelsOfItem: _levelsOfItem,
      baseUnitIdOf: _baseUnitIdOf,
      unitNameOf: (id) => _unitNames[id] ?? '',
      qtyBase: _qtyBaseOf(line),
      baseUnitName:
          baseUnitId == null ? '' : (_unitNames[baseUnitId] ?? ''),
      currencyCode: _currencyCodeOf,
      currencyMinorUnits: _currencyMinorUnitsOf,
      onItemPicked: (it) => _setLineItem(line, it.id),
      onItemsPicked: _addItemsToLines,
      onQuickCreate: (typed) => _quickCreateItemFor(line, typed),
      onUnitLevelChanged: () => _fillReferencePrice(line),
      onChanged: () => setState(() {}),
      canRemove: _lines.length > 1,
      onRemove: () => _removeLine(index),
    );
  }

  /// ═══ البنية ═══

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final fittingParties = _parties.where(_partyFitsDirection).toList();
    final computedValidUntil = _computedValidUntil;
    // س251/D-280 — حماية الفقدان: المغادرة بمحتوى غير محفوظ تُوقف على
    // نافذة القرار — والحفظ الناجح يغلق بمساره المباشر (pop لا maybePop).
    return PopScope<Object?>(
      // canPop زائف دوماً والقرار في البوابة ذاتها — فالكتابة في حقلٍ
      // لا تُعيد بناء النموذج فلو قُرئت الحراسة وقت البناء لبقيت ساذجة
      // قديمة (درس الجولة المحلية) — البوابة تقرأ اللقطة لحظة المغادرة.
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (!_hasUnsavedEdits) {
          Navigator.of(context).pop();
          return;
        }
        confirmDiscardDraftForm(context);
      },
      child: Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                // لا بطاقة أخطاء علوية — الإشعار الموحد قرب الزر يسمّي السبب —
                // وحقل الطرف قابل للكتابة بتصفية فورية وتطبيع عربي وترتيب
                // الإعدادات والإضافة الفورية. (D-288/D-285/س272.)
                PartySearchField(
                  parties: fittingParties,
                  selected: _partyOf(_partyId),
                  order: _searchOrder,
                  label: _direction == QuotationDirection.sale
                      ? S.ordersCustomerLabel
                      : S.ordersSupplierLabel,
                  onSelected: (p) => setState(() => _partyId = p.id),
                  onCleared: () => setState(() => _partyId = null),
                  onQuickCreate: _quickCreateParty,
                ),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _date,
                      decoration: InputDecoration(
                          // D-288: النجمة للإلزامي بلون النص نفسه.
                      label: requiredLabel(S.quotationsDateLabel),
                          suffixIcon:
                              calendarPickerSuffix(context, _date)),
                    ),
                  ),
                ]),
                // مدخل الصلاحية أيام والانتهاء محسوب معروض لحظياً بجواره،
                // وانتقاء التقويم يعمل عكسه: يُدخل التاريخ فيُحسب عدد الأيام
                // عكسه فالبابان متفقان. (D-264.)
                TextField(
                  key: const ValueKey('quotation_validity_days'),
                  controller: _validityDays,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsSeparatorInputFormatter()],
                  decoration: InputDecoration(
                    labelText: S.quotationsValidityDaysLabel,
                    suffixIcon: IconButton(
                      key: const ValueKey(
                          'quotation_validity_calendar'),
                      tooltip: S.quotationsPickValidUntil,
                      icon: const Icon(Icons.event_outlined),
                      onPressed: () async {
                        // الباب العكسي: انتقاء التقويم يُدخل تاريخ الانتهاء مباشرة
                        // فيُحسب عدد الأيام عكسه فالبابان متفقان دائماً (نمط منتقي
                        // س182 ذاته). (D-264.)
                        final initial =
                            DateTime.tryParse(computedValidUntil);
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: initial ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100, 12, 31),
                        );
                        if (picked == null || !mounted) return;
                        final pickedIso =
                            picked.toIso8601String().substring(0, 10);
                        final days = _date.text.trim().length >= 10
                            ? validityDaysBetween(
                                _date.text.trim(), pickedIso)
                            : kQuotationDefaultValidityDays;
                        setState(() {
                          _validityDays.text =
                              '${days > 0 ? days : kQuotationDefaultValidityDays}';
                        });
                      },
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (computedValidUntil.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      // D-264: «10 أيام ← ينتهي 2026-12-12» معروضاً
                      // لحظياً بجوار المدخل.
                      S.quotationsValidityComputed(
                          _validityDays.text.trim(), computedValidUntil),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                DropdownButtonFormField<int>(
                  initialValue: _currencyId,
                  isExpanded: true,
                  decoration: InputDecoration(
                      labelText: S.ordersPricesCurrency),
                  items: [
                    for (final c in _currencies)
                      DropdownMenuItem<int>(
                          value: c.id, child: Text('${c.code} ${c.name}')),
                  ],
                  onChanged: (value) {
                    setState(() => _currencyId = value ?? 1);
                    // تغيير العملة يعبّئ لقطةً من آخر سعر بالجدول إن كان الحقل
                    // فارغاً (الجدول ملء الافتراض فحسب) — والتحويل للأساسية
                    // يخليه. (س421 ب/v56/D-070.)
                    if (_currencyId == _baseCurrencyId) {
                      _fxRate.clear();
                    } else {
                      _prefillFxFromLedger(_currencyId);
                    }
                  },
                ),
                // س421 (ب — ترحيلة v56): حقل لقطة الصرف — بعملة أجنبية
                // حصراً (الأساسية لقطتها الثابتة) بإدخال إنساني عشري
                // عين الفاتورة حرفاً (س418: 15000 أو 15000.5 لا المكبَّر).
                if (_currencyId != _baseCurrencyId) ...[
                  TextField(
                    controller: _fxRate,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      MoneyInputFormatter(
                          minorUnits: fxRateMinorDigits)
                    ],
                    decoration: InputDecoration(
                        labelText: S.exchangeRateScaleHint),
                  ),
                  // س443: تحذير التقادم (ثلاثة أيام — الجواب 5).
                  if (_rateStale)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          S.fxRateStaleWarning(3),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                ],
                TextField(
                  controller: _narration,
                  decoration: InputDecoration(
                      labelText: S.ordersNoteOptional),
                ),
                const SizedBox(height: 8),
                Text(S.deliverySummaryLines,
                    style: Theme.of(context).textTheme.titleSmall),
                for (var i = 0; i < _lines.length; i++) _lineCard(i),
                // D-284: بوابتا الإضافة — سطر واحد أو اختيار متعدد
                // بالمنتقي (عقد س225/D-274 ببابه الجديد).
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: _addLine,
                      icon: const Icon(Icons.add),
                      label: Text(S.ordersAddLine),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      key: const ValueKey('multi_item_pick_button'),
                      onPressed: _openMultiPick,
                      icon: const Icon(Icons.grid_view_outlined),
                      label: Text(S.multiItemPick),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(widget.quotationId == null
                      ? S.ordersSaveDraft
                      : S.ordersSaveEdit),
                ),
                const SizedBox(height: 4),
                Text(
                  S.quotationsDraftNote,
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
      ),
    );
  }
}

/// ═══ شاشة التفصيل ═══
