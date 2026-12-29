part of 'orders_screen.dart';

// جزء من هذه المكتبة (orders_screen.dart — قُسِّم نقلًا حرفياً بالخطوة 8-ب):
// محرر أمر البيع/الشراء وبطاقة سطره.
// تاريخ القرارات والتجارب بسجل العمل.


/// سطر النموذج قبل الحفظ: لقطة الوحدة ثلاثية الأركان (الأساسية أو
/// مستوى تعبئة، والكمية ومكافؤها محسوبان بالواجهة قبل الاستدعاء) —
/// المجال يتحقق لا يحسب، كما في الفواتير. (نمط v21.)
class _OrderLineUi implements DocumentLineEditLine {
  @override
  int? itemId;
  @override
  int? unitLevelId;

  /// وسم مصدر السعر المرجعي حين عُبّئ آلياً من المرجعي أو المستوى
  /// المخزن — يُعرض صغيراً فيصدر الاقتراح من أين جاء (عرف س-108).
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

/// نموذج مسودة أمر — إنشاء وتعديل (المسودة حرة وما خرج مجمّد بالفحص
/// الصريح والحاجز معاً فالتعديل من التفصيل لا يفتح إلا مسودة).
/// الاتجاه يثبت بالفتح لا مبدّل داخلي (عزل الإدخال)، والترقيم لحظة
/// التأكيد حصراً.
/// التحويل من عرض مقبول: [quotationSeed] يفتحه مبذوراً ببنود العرض
/// (الافتراضي كلها) بأسعارها وطرفها وعملتها، و[quotationSeedLineIds]
/// أسطر التحديد للتحويل الجزئي — فالخارج أمر مسودة يحمل مرجع عرضه.
/// (س246/D-265/07 §1.9.)
class OrderEditScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final OrderDirection direction;

  /// معرف الأمر للتعديل — غايته إنشاء جديد.
  final int? orderId;

  /// س246: بذرة التحويل من عرض مقبول — غيابها أمر مستقل كما كان.
  final QuotationConversionPreview? quotationSeed;

  /// س246: أسطر البذرة المحددة (التحويل الجزئي — D-265) — غيابها مع
  /// البذرة يعني كل الأسطر (الافتراضي كل العرض).
  final Set<int>? quotationSeedLineIds;

  const OrderEditScreen({
    super.key,
    required this.db,
    required this.direction,
    this.orderId,
    this.quotationSeed,
    this.quotationSeedLineIds,
  });

  @override
  State<OrderEditScreen> createState() => _OrderEditScreenState();
}

class _OrderEditScreenState extends State<OrderEditScreen> {
  late OrderDirection _direction = widget.direction;

  final TextEditingController _date = TextEditingController();
  final TextEditingController _expected = TextEditingController();
  final TextEditingController _narration = TextEditingController();

  /// س421 (ب — ترحيلة v56): حقل لقطة الصرف — يظهر بعملة أجنبية حصراً
  /// (الأساسية لقطتها الثابتة 1,000,000 فلا حقل)، ويدخل بلسان الإنسان
  /// (15000 أو 15000.5) عين الفاتورة حرفاً (س418) — والمعبأ من آخر سعر
  /// بالجدول فحسب (D-070) أو من بذرة عرضه فالجسر أصل اللقطة والجدول
  /// ملء الافتراض.
  final TextEditingController _fxRate = TextEditingController();
  /// س443: آخر سعر معبأ متقادم؟ (ثلاثة أيام — الجواب 5).
  bool _rateStale = false;

  int? _partyId;
  int? _warehouseId;
  int _currencyId = 1;

  final List<_OrderLineUi> _lines = [_OrderLineUi()];

  List<Party> _parties = [];
  List<WarehouseRow> _warehouses = [];
  List<CurrencyRow> _currencies = [];

  /// س245 (D-262 — عملة الحركة بكل مكان بكلمة المالك): كود عملة
  /// الأمر الحالية — يُعرض بجوار أسعاره فلا رقم يتيم، والعملة حكم
  /// واحد للمستند كله (سؤال المالك عن مستند بعملتين — جواب الوثيقة:
  /// عملة حاكمة واحدة ومرآة أساسية للمجموع).
  String get _currencyCode {
    for (final c in _currencies) {
      if (c.id == _currencyId) return c.code;
    }
    return '';
  }

  /// م-0-1: خانات عملة الأمر الصغرى — بها تُقرأ أسعاره وتُعرض، فلا
  /// سعر بلا خانات عملته (CR-2: كانت الفاصلة العشرية تُمسح صامتاً).
  /// الغائب يعود بخانتين (عقد الليرة الأساسية D-017) لا بصمت.
  int get _currencyMinorUnits {
    for (final c in _currencies) {
      if (c.id == _currencyId) return c.minorUnits;
    }
    return 2;
  }
  List<Item> _items = [];
  Map<int, String> _unitNames = {};
  List<UnitGroupLevel> _groupLevels = const [];
  Map<int, Map<int, (int, int)>> _levelPrices = {};
  Map<int, String> _levelNameById = {};

  // س272 (D-283/D-284): خيار الترتيب الموحد وفهرس الباركودات لحقل
  // الصنف الموحد (الباركود الكامل يجلب الصنف — س-132 بعقد D-284).
  SearchResultOrder _searchOrder = SearchResultOrder.closest;
  Map<int, List<String>> _barcodesByItem = {};

  /// IT-1/IT-4 (س345 — م8-2): فهرس البحث المطبَّع — يُبنى مرة مع تحميل
  /// الأصناف والباركودات فلا يطبع البحث حرفاً بكل ضغطة مفتاح.
  ItemSearchIndex? _itemSearchIndex;
  bool _busy = false;

  /// بوابة التحميل — النموذج لا يُبنى قبل اكتمال القوائم الأولية
  /// (درس القوائم الأولية الموثق: قيم القوائم الجاهزة قبل أول بناء).
  bool _loaded = false;

  /// عنوان النموذج بلسان الاتجاه والوضع.
  String get _title => widget.orderId == null
      ? S.ordersNewBadge(_direction.label)
      : S.ordersEditDraftBadge(_direction.label);

  @override
  void initState() {
    super.initState();
    _date.text = todayIsoDate();
    _load();
  }

  @override
  void dispose() {
    _date.dispose();
    _expected.dispose();
    _narration.dispose();
    // س421 (ب — v56): حقل اللقطة يُفتك كأقرانه.
    _fxRate.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  /// جهة الأمر بأهليتها — أمر بيع لزبون وأمر شراء لمورد (DQ-0702
  /// بلسان المجال)، و«عميل ومورد معاً» يصلح للاتجاهين.
  bool _partyFitsDirection(Party p) {
    if (p.kind == PartyKind.both.storageValue) return true;
    return _direction == OrderDirection.sale
        ? p.kind == PartyKind.customer.storageValue
        : p.kind == PartyKind.supplier.storageValue;
  }

  Future<void> _load() async {
    final parties = await widget.db.select(widget.db.parties).get();
    final warehouses =
        (await widget.db.warehousesOf()).where((w) => w.isActive).toList();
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
      _warehouses = warehouses;
      _currencies = currencies;
      _items = items.where((i) => i.isActive).toList();
      _unitNames = {for (final u in units) u.id: u.name};
      _groupLevels = groupLevels;
      _levelPrices = levelPrices;
      _levelNameById = {for (final l in groupLevels) l.id: l.name};
      // س272: الترتيب الموحد والباركودات.
      _searchOrder = SearchResultOrder.fromStorage(searchOrderKey);
      _barcodesByItem = barcodes;
      // IT-1/IT-4 (س345 — م8-2): الفهرس يُبنى مرة هنا مع كل تحميل — لا بكل ضغطة.
      _itemSearchIndex = ItemSearchIndex.build(_items, _barcodesByItem);
      // س272: الترتيب الموحد والباركودات.
      _searchOrder = SearchResultOrder.fromStorage(searchOrderKey);
      _barcodesByItem = barcodes;
      // IT-1/IT-4 (س345 — م8-2): الفهرس يُبنى مرة هنا مع كل تحميل — لا بكل ضغطة.
      _itemSearchIndex = ItemSearchIndex.build(_items, _barcodesByItem);
      final base = _currencies.where((c) => c.isBase).toList();
      _currencyId = base.isEmpty ? 1 : base.first.id;
      _warehouseId = _warehouses.isEmpty ? null : _warehouses.first.id;
      _loaded = true;
    });
    // التعديل يعبأ من الأمر المخزن بعد جاهزية القوائم — فقيم القوائم
    // تُقرأ لا تُمس والحقول تأخذ لقطة الأمر كما هي.
    if (widget.orderId != null) {
      await _fillFromOrder(widget.orderId!);
    } else {
      // بذرة التحويل من عرض مقبول: طرف العرض وعملته وأسطره المحددة بأسعارها
      // المعروضة (لقطة لحظية لا ربط حي — عرف لقطة التكلفة ذاته).
      // (س246/D-265/س-57.)
      final seed = widget.quotationSeed;
      if (seed != null) {
        final wanted = widget.quotationSeedLineIds;
        final seedLines = wanted == null
            ? seed.lines
            : seed.lines.where((l) => wanted.contains(l.id)).toList();
        if (!mounted) return;
        setState(() {
          _partyId = seed.quotation.partyId;
          _currencyId = seed.quotation.currencyId;
          // الجسر: لقطة الأمر من لقطة عرضه الموعودة (بلسان الإنسان) لا من
          // الجدول الأحدث — الوعد بعملته سعرُه الذي وُعد به — والقديم المفترض
          // NULL فلا تعبئة ويبقى الجلب الأحدث واليد الآدمية كما كانا.
          // (س421 ب/v56.)
          if (seed.quotation.fxRate != null) {
            _fxRate.text = displayRateToBase(seed.quotation.fxRate!);
          }
          for (final l in _lines) {
            l.dispose();
          }
          _lines.clear();
          if (seedLines.isEmpty) {
            _lines.add(_OrderLineUi());
          } else {
            for (final l in seedLines) {
              final ui = _OrderLineUi()
                ..itemId = l.itemId
                ..unitLevelId = l.unitLevelId;
              ui.qty.text = groupDigits(l.qty);
              if (l.unitPriceMinor > 0) {
                setAmountMinor(ui.price, l.unitPriceMinor, _currencyMinorUnits);
              }
              _lines.add(ui);
            }
          }
        });
      }
    }
    // لقطة النقاوة بعد اكتمال التحميل والتعبئة — حرس المغادرة يقارن بها فما
    // تغير محتوى غير محفوظ يُوقف على نافذة القرار. (س251/D-280/كلمة المالك
    // «نفذ حماية الفقدان» و«نفذ ما هو عليه العرف».)
    _capturePristineFormState();
  }

  /// س251/D-280: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// س251/D-280: صورة المحتوى القابل للتحرير — الطرف والمستودع والعملة
  /// والتواريخ والوصف وأسطر البنود.
  String _serializeFormState() => [
        '$_partyId|$_warehouseId|$_currencyId',
        _date.text,
        _expected.text,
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

  Future<void> _fillFromOrder(int orderId) async {
    final detail = await widget.db.getOrderWithLines(orderId);
    if (!mounted || detail == null) return;
    final (head, lines) = detail;
    setState(() {
      _direction = OrderDirection.fromStorage(head.direction);
      _partyId = head.partyId;
      _warehouseId = head.warehouseId;
      _currencyId = head.currencyId;
      _date.text = head.orderDate;
      _expected.text = head.expectedDate ?? '';
      _narration.text = head.narration ?? '';
      // لقطة الأمر المخزنة تعبّئ الحقل بلسان الإنسان — والقديم المفترض NULL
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
        final ui = _OrderLineUi();
        _lines.add(ui);
      } else {
        for (final l in lines) {
          final ui = _OrderLineUi()
            ..itemId = l.itemId
            ..unitLevelId = l.unitLevelId;
          ui.qty.text = groupDigits(l.qty);
          if (l.unitPriceMinor > 0) {
            setAmountMinor(ui.price, l.unitPriceMinor, _currencyMinorUnits);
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

  /// عامل مستوى التعبئة — والأساسية 1 (المستويات لا تُحذف نمط المراجع
  /// 03 §6-3 فالغائب بيانات تالفة يعامل كالأساسية حفاظاً على المسار).
  int _factorOfLevel(int levelId) {
    for (final l in _groupLevels) {
      if (l.id == levelId) return l.factor;
    }
    return 1;
  }

  int _parsedQty(_OrderLineUi l) => parseGroupedInt(l.qty.text.trim());

  /// لقطة الصرف: الأساسية لقطتها المحايدة (D-082) وغيرها من الحقل
  /// — والفراغ صفر يلتقطه مدقق البنية برسالته (OrderFxRateInvalid).
  /// س421 (ب — v56): عين الفاتورة حرفاً — الإدخال إنساني عشري بست
  /// خانات (15000 أو 15000.5) والمقياس ×10⁶ تخزيناً خالصاً.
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
  /// يملأ الافتراض فحسب: الحقل المكتوب يدوياً لا يُمس (D-070 اللقطة
  /// اليدوية باقية) وبلا سجل يبقى الحقل فارغاً ليدخله المالك — س421
  /// (ب — v56): عين الفاتورة حرفاً والمعبأ بلسان الإنسان.
  Future<void> _prefillFxFromLedger(int currencyId) async {
    if (currencyId == _baseCurrencyId) return;
    if (_fxRate.text.trim().isNotEmpty) return;
    final rate = await widget.db.latestExchangeRate(currencyId);
    if (!mounted || rate == null) return;
    if (_fxRate.text.trim().isNotEmpty) return;
    // س421: المعَبأ بلسان الإنسان (15000) لا المكبَّر (15000000) —
    // وس443: وتقادمه يُبنَّه تحته (ثلاثة أيام — الجواب 5).
    setState(() {
      _fxRate.text = displayRateToBase(rate.rateToBase);
      _rateStale = isRateStale(rate);
    });
  }

  /// مكافئ السطر الأساسي — بالأساسية الكمية ذاتها وبمستوى التعبئة
  /// مضاعفةُ الكمية بالمعامل (حصة التخزين والمقارنة حصراً).
  int _qtyBaseOf(_OrderLineUi l) =>
      _parsedQty(l) * (l.unitLevelId == null ? 1 : _factorOfLevel(l.unitLevelId!));

  /// السعر المرجعي الافتراضي لوحدة الاختيار — عرف س-108 بسانه: بيع
  /// وأمر بيع ← سعر البيع المرجعي، شراء وأمر شراء ← سعر الشراء،
  /// وبالمستوى سعرُه المخزن وغيابه اشتقاق من الأساسية بعامله.
  void _fillReferencePrice(_OrderLineUi line) {
    final item = _itemOf(line.itemId);
    if (item == null) return;
    final levelId = line.unitLevelId;
    if (levelId != null) {
      final factor = _factorOfLevel(levelId);
      final stored = _levelPrices[item.id]?[levelId];
      final baseMinor = _direction == OrderDirection.sale
          ? item.salePriceMinor
          : item.purchasePriceMinor;
      final minor = stored != null
          ? (_direction == OrderDirection.sale ? stored.$1 : stored.$2)
          : derivedLevelPriceMinor(basePriceMinor: baseMinor, factor: factor);
      if (minor > 0) {
        setAmountMinor(line.price, minor, _currencyMinorUnits);
      } else {
        line.price.text = '';
      }
      line.priceSource = stored != null
          ? S.ordersStoredPrice(_levelNameById[levelId] ?? S.ordersUnitLevel)
          : S.ordersDerivedFromBase(factor);
      return;
    }
    final minor = _direction == OrderDirection.sale
        ? item.salePriceMinor
        : item.purchasePriceMinor;
    if (minor > 0) {
      setAmountMinor(line.price, minor, _currencyMinorUnits);
    } else {
      line.price.text = '';
    }
    line.priceSource = null;
  }

  void _setLineItem(_OrderLineUi line, int itemId) {
    setState(() {
      line.itemId = itemId;
      line.unitLevelId = null;
      _fillReferencePrice(line);
    });
  }

  // ── س272: موجة توحيد البحث والاختيار (D-284/D-286) ──

  /// لسان نتيجة الصنف بالطلب — السعر المرجعي بنوع اتجاهه (سعر البيع
  /// لطلب الشراء وسعر الشراء لطلب البيع إن عكسَ — بنمط _fillReferencePrice
  /// القائم بلسان سطر الطلب نفسه).
  String _itemSubtitleFor(Item it) {
    final forSale = _direction != OrderDirection.purchase;
    final minor = forSale ? it.salePriceMinor : it.purchasePriceMinor;
    final label = forSale ? S.salePriceLabel : S.purchasePriceLabel;
    return minor > 0
        ? '$label: ${formatMoneyMinor(minor, _currencyMinorUnits)}'
        : S.noPriceYet;
  }

  /// D-274 (عقد الصبّ بس225 حرفه): المحدد من المنتقي أسطراً جديدة بحقول
  /// كمية فارغة يملؤها المستخدم — التركيز على كمية أول مضاف.
  void _addItemsToLines(List<int> itemIds) {
    if (itemIds.isEmpty) return;
    _OrderLineUi? firstAdded;
    setState(() {
      for (final id in itemIds) {
        final line = _OrderLineUi();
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

  /// D-286: الإضافة الفورية ببطاقة الصنف الكاملة — الاسم معبأ من البحث
  /// والمُنشأ موسوم العجالة ويثبت في السطر الطالب فوراً (بكلمة المالك
  /// «لأن المستخدم كسول وقد لا يعود»: البطاقة كاملة من أول مرة).
  Future<int?> _quickCreateItemFor(_OrderLineUi line, String typed) async {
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

  /// D-286: الإضافة الفورية للطرف — النوع من اتجاه الطلب.
  Future<int?> _quickCreateParty(String typed) async {
    final id = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PartyEditScreen(
          db: widget.db,
          prefillName: typed,
          prefillKind: _direction == OrderDirection.purchase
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
      _lines.add(_OrderLineUi());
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

  /// بناء المسودة من النموذج — قيم خام للمجال يتحقق قبل أي كتابة،
  /// والعملة أسعارَ مرجعية لا قيداً (الأمر لا يُقيد أبداً).
  OrderSpec _buildSpec() {
    final lines = <OrderLineSpec>[
      for (final l in _lines)
        // D-292 (س273): بضاعة بالسطر تبقى بالمواصفة ولو كمية الصفر —
        // المدقق يسمّي السطر بالإشعار فلا حفظ صامت بضاعة ضائعة.
        if (l.itemId != null)
          OrderLineSpec(
            itemId: l.itemId!,
            unitId: _baseUnitIdOf(l.itemId) ?? 0,
            unitLevelId: l.unitLevelId,
            factorAtEntry: l.unitLevelId == null
                ? 1
                : _factorOfLevel(l.unitLevelId!),
            qty: _parsedQty(l),
            qtyBase: _qtyBaseOf(l),
            unitPriceMinor: parseMoneyMinor(l.price.text.trim(), _currencyMinorUnits),
          ),
    ];
    return OrderSpec(
      direction: _direction,
      partyId: _partyId,
      warehouseId: _warehouseId,
      orderDate: _date.text.trim(),
      expectedDate:
          _expected.text.trim().isEmpty ? null : _expected.text.trim(),
      // ن-74 (م9): العملة الصريحة للمدقق والمحرك — كانت تفحص بالمحرك
      // وحده بعد إدراج خام والمدقق لا يعرفها.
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
    // الحرس الأول بالواجهة — مدقق المجال النقي ذاته الذي يمسك التخزين
    // فتُعرض الأخطاء العربية ذاتها مرتين متسقتين لا اختلاف بينهما.
    final structure = validateOrderSpec(spec);
    if (structure.isNotEmpty) {
      // الإشعار الموحد قرب الزر يسمّي السبب — لا بطاقة علوية صامتة لا يراها
      // من بأسفل النموذج (شكوى المالك بالفاتورة عممت على النماذج الثلاثة).
      // (D-288/س272.)
      showSaveErrorsBar(
          context, [for (final e in structure) orderValidationErrorText(e)]);
      return;
    }
    setState(() {
      _busy = true;
    });
    try {
      final draft = OrderDraft(
        direction: _direction,
        partyId: spec.partyId,
        warehouseId: spec.warehouseId,
        orderDate: spec.orderDate,
        expectedDate: spec.expectedDate,
        currencyId: _currencyId,
        // س421 (ب — v56): اللقطة الصريحة مع المسودة (عين الفاتورة).
        fxRate: _fx,
        narration:
            _narration.text.trim().isEmpty ? null : _narration.text.trim(),
        // س246 (D-265): المرجع المزدوج — الأمر يحمل رقم عرضه عند
        // التحويل (وغائب البذرة null فالأمر مستقل كما كان).
        quotationId: widget.quotationSeed?.quotation.id,
        lines: [
          for (final l in spec.lines)
            OrderLineDraft(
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
      if (widget.orderId == null) {
        await widget.db.createOrderDraft(draft);
      } else {
        await widget.db.updateOrderDraft(widget.orderId!, draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on OrderValidationException catch (e) {
      await dqLog(widget.db, e, context: 'order.save');
      if (!mounted) return;
      setState(() => _busy = false);
      showSaveErrorsBar(context, orderValidationErrorsText(e));
    } catch (e) {
      await dqLog(widget.db, e, context: 'order.save');
      if (!mounted) return;
      setState(() => _busy = false);
      showSaveErrorsBar(context, ['$e${dqTag(e)}']);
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
      currencyCode: _currencyCode,
      currencyMinorUnits: _currencyMinorUnits,
      onItemPicked: (it) => _setLineItem(line, it.id),
      onItemsPicked: _addItemsToLines,
      onQuickCreate: (typed) => _quickCreateItemFor(line, typed),
      onUnitLevelChanged: () => _fillReferencePrice(line),
      onChanged: () => setState(() {}),
      canRemove: _lines.length > 1,
      onRemove: () => _removeLine(index),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final fittingParties =
        _parties.where(_partyFitsDirection).toList();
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
                // الإشعار الموحد قرب الزر يسمّي السبب — وحقل الطرف قابل
                // للكتابة بتصفية فورية وتطبيع عربي وترتيب الإعدادات والإضافة
                // الفورية ببطاقة كاملة معبأة الاسم والنوع من الاتجاه.
                // (س272/D-288/D-285.)
                PartySearchField(
                  parties: fittingParties,
                  selected: _partyOf(_partyId),
                  order: _searchOrder,
                  label: _direction == OrderDirection.sale
                      ? S.ordersCustomerLabel
                      : S.ordersSupplierLabel,
                  onSelected: (p) => setState(() => _partyId = p.id),
                  onCleared: () => setState(() => _partyId = null),
                  onQuickCreate: _quickCreateParty,
                ),
                DropdownButtonFormField<int?>(
                  initialValue: _warehouseId,
                  isExpanded: true,
                  decoration:       InputDecoration(labelText: S.stockCountWarehouseLabel),
                  items: [
                          DropdownMenuItem<int?>(
                        value: null, child: Text(S.ordersNoSelection)),
                    for (final w in _warehouses)
                      DropdownMenuItem<int?>(
                          value: w.id, child: Text(w.name)),
                  ],
                  onChanged: (value) =>
                      setState(() => _warehouseId = value),
                ),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _date,
                      decoration: InputDecoration(
                          // D-288: النجمة للإلزامي بلون النص نفسه.
                          // D-291 (س273): التسمية قصيرة والصيغة بالتلميح.
                          label: requiredLabel(S.orderDateLabel),
                          hintText: S.dateFormatHint,
                          suffixIcon:
                              calendarPickerSuffix(context, _date)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _expected,
                      decoration:       InputDecoration(
                          labelText: S.ordersExpectedDeliveryOptional),
                    ),
                  ),
                ]),
                DropdownButtonFormField<int>(
                  initialValue: _currencyId,
                  isExpanded: true,
                  decoration:       InputDecoration(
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
                  decoration:       InputDecoration(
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
                      label:       Text(S.ordersAddLine),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      key: const ValueKey('multi_item_pick_button'),
                      onPressed: _openMultiPick,
                      icon: const Icon(Icons.grid_view_outlined),
                      label:       Text(S.multiItemPick),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(widget.orderId == null
                      ? S.ordersSaveDraft
                      : S.ordersSaveEdit),
                ),
              ],
            ),
      ),
    );
  }
}

/// ═══ شاشة التفصيل ═══
