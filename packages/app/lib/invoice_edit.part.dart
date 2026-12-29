part of 'invoices_screen.dart';

// جزء من هذه المكتبة (invoices_screen.dart — قُسِّم نقلًا حرفياً بالخطوة 8-ب):
// محرر الفاتورة (بيع وشراء ومردوداتهما) — أكبر وحدة بالواجهة.
// تاريخ القرارات والتجارب بسجل العمل.


class InvoiceEditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// عزل الإدخال (س-163/D-161): النوع يُحدد بزر القائمة الرئيسية ولا
  /// مبدّل نوع بالنموذج — والافتراضي شراء عرف النموذج الموحد قبل الأزرار
  /// (فتح برمجي مباشر كالاختبارات والأرشيف يمرره صريحاً).
  final InvoiceKind initialKind;

  /// س123: بذرة التحويل النافذ من أمر مؤكد (07 §3.2/D-026) — النافذة
  /// بشاشة الطلبات تفتح النموذج معبأً بالمتبقي من الأمر بأسعاره
  /// المرجعية فتخرج الفاتورة مرجعةً لأمرها (`order_id` بالمسودة) ولا
  /// سطر فيها يتجاوز متبقيه (حرسا التخزين). الغائب فاتورة حرة كما
  /// كانت كلها قبل س123 فلا مساس بالقائم حرفاً.
  final OrderConversionPreview? conversionSeed;

  /// س203: بذرة «مردود من هذه الفاتورة» — معرّف الأصل معبّأً في حقل
  /// الإلزام للمردود (س-05/س-11) فلا يدخل المالك يدوياً ما هو مرئي
  /// أمامه. الغائب فراغ كالقديم حرفاً.
  final int? initialOriginalInvoiceId;

  const InvoiceEditScreen({
    super.key,
    required this.db,
    this.initialKind = InvoiceKind.purchase,
    this.initialOriginalInvoiceId,
    this.conversionSeed,
  });

  @override
  State<InvoiceEditScreen> createState() => _InvoiceEditScreenState();
}

class _InvoiceEditScreenState extends State<InvoiceEditScreen> {
  late InvoiceKind _kind = widget.initialKind;

  /// النقدية استدلال من الصندوق — هذا المبدّل يحدد أي الحقلين يظهر
  /// (صندوق أو طرف) ولا يغذّي المسودة بنوع مستقل أبداً.
  bool _isCash = true;
  int? _boxId;
  int? _partyId;
  int? _warehouseId;
  int _currencyId = 1;

  /// ن-78 (م10): لسان عملة المستند لرسائل المدقق — من صفوف العملات
  /// الحية المحملة، والغائب بلا لسان فتبقى الأرقام خاماً صادقة.
  MessageCurrency? _messageCurrencyOf(int id) {
    for (final c in _currencies) {
      if (c.id == id) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  /// ن-78 (م10): لسان عملة الأساس — رصيد الصندوق بالأساسية.
  MessageCurrency? get _baseMessageCurrency {
    for (final c in _currencies) {
      if (c.isBase) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  final TextEditingController _date = TextEditingController();
  final TextEditingController _due = TextEditingController();
  final TextEditingController _fxRate = TextEditingController();
  final TextEditingController _discount = TextEditingController();

  /// D-298 (س275): نمط الخصم — نسبة افتراضاً (القائم كله)، والمبلغ
  /// بجواب المالك «يجب إتاحة خصم الفاتورة بالنسبة وبالمبلغ».
  _DiscountMode _discountMode = _DiscountMode.rate;
  final TextEditingController _original = TextEditingController();
  final TextEditingController _narration = TextEditingController();

  /// اقتراحات الإدخال (F-146/D-183): الطرف الأكثر تداولاً (يُحمّل مرة
  /// واحدة عند الفتح من المرحّل) وآخر سعر فعلي لكل صنف مع الطرف المختار
  /// (يُحمّل عند تعيينه ويُمسح مع تغيّره) — اقتراح بقبول بشري لا قرار.
  int? _mostActivePartyId;
  Map<int, List<LastPriceSuggestion>> _lastPrices = {};

  /// D-296 (س275): مجاميع تاريخ الشراء لكل صنف (كل التاريخ بلا سقف —
  /// شراء يخصم مردوده) — أساس تكلفة الوحدة للربح التقديري بالمجال.
  Map<int, PurchaseHistoryTotals> _purchaseTotals = {};

  // ── س304 (الموجة 6 الدفعة 3/ب — D-305/D-306/D-307): طبقة الضريبة ──
  /// النسب المفعلة (لسان البذرة والتعبئة) — وبلا نسب معرّفة أصلاً يخفى
  /// حقل ضريبة السطر فكل سطر صفر كالقائم (D-306: بلا افتراضات).
  List<TaxRateRow> _taxRates = const [];

  /// نسبة افتراض المنشأة المخزنة ×100 — لتعبئة السطر الجديد (0 بلا
  /// افتراض أو لافتراض «معفى» صفر).
  int _taxDefaultRate100 = 0;

  /// س304: الطبقة حية — حقل ضريبة السطر يظهر متى عُرّفت نسبة واحدة
  /// (والغياب الكامل يخفيه — الصدق بالعرض لا واجهة ضريبة فارغة).
  bool get _taxActive => _taxRates.isNotEmpty;

  // ── س305 (الموجة 6 الدفعة 3/ج — D-308): شريحة التسعير بالترويسة ──
  /// الشرائح المفعلة — جهة البيع حصراً (الشراء ببطاقته لا شريحة له
  /// — بطاقة الشراء ليست شريحة تسعير) — وبلا شرائح معرّفة أصلاً يخفى
  /// منتقي الشريحة كله (عرف D-306: الصدق بالعرض).
  List<PriceTierRow> _priceTiers = const [];

  /// الشريحة المختارة بترويسة المستند — null بلا شريحة (سعر البطاقة
  /// كما كان حرفاً) — والافتراض من الإعدادات عند الفتح (D-308:
  /// «وتحديد الافتراضي من الإعدادات»).
  int? _tierId;

  /// د4 (س312): الشريحة الافتراضية الجارية — لسانها بلسان «افتراضي»
  /// بدل نسبتها بمنتقي الترويسة (بقرار الطابور المعتمد 2026-12-10).
  int? _tierDefaultId;

  /// تجاوزات الأصناف المطلقة — itemId ← (tierId ← السعر) — لتعبئة سعر
  /// السطر عند تثبيت صنفه وإعادة التسعير عند تبديل الشريحة.
  Map<int, Map<int, int>> _tierOverrides = {};

  /// س305 (D-308): سعر الصنف بشريحته — تجاوزه المطلق أولى (الوضع
  /// المختلط) ثم اشتقاق سعر الأساس بنسبتها بمحرك المجال (tierPriceMinor)
  /// — والصفر عند غياب الأساس (عرف «بلا سعر بعد» س6: الحقل فارغ).
  int _tierPriceOf(Item item) {
    final tierId = _tierId;
    if (tierId == null) return 0;
    final own = _tierOverrides[item.id]?[tierId];
    if (own != null && own > 0) return own;
    for (final tr in _priceTiers) {
      if (tr.id == tierId) {
        if (item.salePriceMinor <= 0) return 0;
        // د4 (س312): السعر المشتق بتقريب الشريحة (خطوة واتجاه).
        return tierPriceMinor(
            basePriceMinor: item.salePriceMinor,
            rate100: tr.rate100,
            roundStepMinor: tr.roundStepMinor,
            roundMode: tr.roundMode);
      }
    }
    return 0;
  }

  /// س305: اسم الشريحة بمعرفها — لسان وسم مصدر السعر (F-146 عرفه).
  String _tierName(int id) {
    for (final tr in _priceTiers) {
      if (tr.id == id) return tr.name;
    }
    return '';
  }

  /// س304 (D-305): النسبة الفاعلة لصنف — تخصيصه أولى وافتراض المنشأة
  /// ثانياً وصفر الغياب — لِتعبئة سطره عند تثبيته.
  int _effectiveTaxRate100(Item item) {
    final own = item.defaultTaxId;
    if (own != null) {
      for (final t in _taxRates) {
        if (t.id == own) return t.rate100;
      }
    }
    return _taxDefaultRate100;
  }

  /// س304 (D-307): تعبئة ضريبة السطر بتثبيت صنفه — لقطة قابلة للتعديل
  /// بعدها (معدل السطر بيد صاحبه) والصفر يبقى فارغاً (عرف الحقول) —
  /// مع وسم مصدرها كعرف وسم مصدر السعر (F-146).
  void _fillDefaultTax(_LineUi line, Item item) {
    final own = item.defaultTaxId;
    final hasOwn = own != null && _taxRates.any((t) => t.id == own);
    final rate = _effectiveTaxRate100(item);
    line.tax.text = rate > 0 ? formatPercentRate(rate) : '';
    line.taxSource = rate > 0
        ? (hasOwn ? S.lineTaxSourceItem : S.lineTaxSourceDefault)
        : null;
  }

  final List<_LineUi> _lines = [_LineUi()];

  List<CashBoxReportRow> _boxes = [];
  List<Party> _parties = [];
  List<WarehouseRow> _warehouses = [];
  List<CurrencyRow> _currencies = [];

  /// س245 (D-262 — عملة الحركة بكل مكان بكلمة المالك): رمز عملة
  /// المستند بجوار إجمالي السطر — بمصادر بطاقة المجاميع ذاتها
  /// (_currencies و_currencyId) فلا مساران لواحد.
  String get _docSymbol {
    for (final c in _currencies) {
      if (c.id == _currencyId) return currencySymbol(c.code);
    }
    return '';
  }
  List<Item> _items = [];
  Map<int, String> _unitNames = {};

  /// س-10 (الدفعة 30): مستويات التعبئة وأسعارها لأصناف النموذج —
  /// قائمة الوحدة بالسطر وتعبئة سعر وحدة الاختيار (سعر المخزن لقطة
  /// الدفعة 27 وغيابه اشتقاق لحظي من الأساسية بعامل المستوى).
  List<UnitGroupLevel> _groupLevels = const [];
  Map<int, Map<int, (int, int)>> _levelPrices = {};
  Map<int, String> _levelNameById = {};

  /// فهرس الباركودات (س-132 — D-126): البحث السريع والمطابقة الكاملة
  /// بقارئ البلوتوث.
  Map<int, List<String>> _barcodesByItem = {};

  /// IT-1/IT-4 (س345 — م8-2): فهرس البحث المطبَّع — يُبنى مرة مع تحميل
  /// الأصناف والباركودات فلا يطبع البحث حرفاً بكل ضغطة مفتاح.
  ItemSearchIndex? _itemSearchIndex;

  // ── D-284 (س272): حقل الصنف الموحد — لا بحث سريع مستقل بعد اليوم
  // (بكلمة المالك: «حقل إدخال الصنف هو بحث بالرقم والاسم والباركود،
  // ومن خلاله تعرض شاشة المنتقي لاختيار أكثر من صنف») ولا اقتراحات
  // مسبقة بالفراغ («تستهلك المساحة ولا تقدم فائدة تذكر») — النتائج
  // المصغرة أثناء الكتابة حصراً (خمسة + عرض الكل + الإضافة الفورية)
  // والمنتقي ملء الشاشة للصبّ الجماعي بعقد س225/D-274 حرفاً.
  // والتحديد المتعدد والصبّ انتقلا إلى منتقي ملء الشاشة (س225
  // بمعقده: لمسة طويلة تدخل الوضع ثم النقر يحدد — والدخول مع
  // التحديد) — فالوضع القديم بأسطر النموذج زال بزوال حقله.

  /// D-283 (س272): خيار الترتيب الموحد من الإعدادات — يسري على
  /// الأصناف والأطراف معاً (يُقرأ عند الفتح: «الأقرب مطابقة» افتراضاً).
  SearchResultOrder _searchOrder = SearchResultOrder.closest;

  /// D-287 (س272): خيار «تبنّي آخر سعر للطرف» — الافتراضي المعتمد
  /// بكلمة المالك سعر البطاقة دائماً («الافتراضي دائماً سعر البطاقة»).
  bool _adoptLastPrice = false;

  /// D-310/D-312 (س280/س281 — الموجة 6 الدفعة 3): آلية الكلفة المشتقة
  /// المعتمدة — تُعدّ من الإعدادات حصراً (لا زر إعادة احتساب بوجهٍ
  /// من الواجهات) فكل كشف ربح تالٍ يعرض أساسها أساسَه الساري (جواب
  /// س280 النافذ: فاتورة الشهر الرابع تُفتح بالشهر الثامن فترى ربحها
  /// التقديري بآلية الكلفة السارية وقت العرض والمعطيات القائمة حينه).
  CostMechanism _costMechanism = CostMechanism.average;

  // ── D-288 (س272): وسم حقول الرأس الناقصة + مفاتيح الكشف التلقائي.
  final GlobalKey<State<StatefulWidget>> _dateKey = GlobalKey();
  // ن-54 (م8-4): مفتاح كشف الاستحقاق ووسم خطئه — بعين نمط D-288.
  final GlobalKey<State<StatefulWidget>> _dueKey = GlobalKey();
  final GlobalKey<State<StatefulWidget>> _partyKey = GlobalKey();
  final GlobalKey<State<StatefulWidget>> _boxKey = GlobalKey();
  final GlobalKey<State<StatefulWidget>> _fxKey = GlobalKey();
  String? _dateError;
  String? _dueError;
  String? _partyError;
  String? _boxError;
  String? _fxError;


  /// المتاح لكل صنف من المستودع المختار (D-106 قراءة خالصة — س-108).
  Map<int, int> _stockAvail = {};

  /// س102: خيار حجز المعلّقات وخريطته — بالإعداد المعتمد تُخصم حجوزات
  /// فواتير المندوب المعلّقة من العرض فيرى البائع والمندوب الحقيقة:
  /// المتاح (بعد الحجز) ومحجوز (مطالبات المعلّقات). الغائب صفر ولا
  /// عرض بلا إعداد (سلوك س101 القائم باقٍ مطفأً افتراضاً).
  bool _reserveEnabled = false;
  Map<int, int> _reservedQty = const {};

  bool _busy = false;

  /// بوابة التحميل: النموذج لا يُبنى قبل اكتمال القوائم الأولية —
  /// فقيم الحقول الابتدائية (initialValue) جاهزة قبل أول بناء (درس
  /// إبادة DropdownButtonFormField.value في Flutter الجديد: النماذج
  /// القديمة كله بها initialValue وitems_screen نمطها الموثق).
  bool _loaded = false;

  /// س164: جلسة صاحب النموذج — بهويتها يُسجل حدثُ إنشاء المسودة
  /// (فصل الأيدي: مسودة كل يد بيدِها)، والفراغ سقوط آمن بعرف
  /// الرئيسية (السلوك القديم بلا دور).
  SessionInfo? _session;

  @override
  void initState() {
    super.initState();
    // س-111 (D-108): التاريخ معبأ افتراضياً بتاريخ اليوم قابلاً للتعديل
    // — بلفظ المالك «حقل التاريخ في الفواتير أو السندات أو التقارير
    // يملأ افتراضياً بتاريخ اليوم» — ويذهب جذرو درس س-90.
    _date.text = todayIsoDate();
    // س203: معرّف الأصل المعبأ من «مردود من هذه الفاتورة» — للحقل
    // المرئي بالمردود حصراً والغائب فراغ كالقديم حرفاً.
    if (widget.initialOriginalInvoiceId != null) {
      _original.text = '${widget.initialOriginalInvoiceId}';
    }
    // س-120 (D-115): المجاميع وإجمالي السطر تتجدد مع كل ضغطة —
    // مستمعو الحقول يستدعون _touch فتُعاد البطاقات لحظياً.
    _discount.addListener(_touch);
    for (final l in _lines) {
      _listenLine(l);
    }
    _load();
  }

  /// س123: تطبيق بذرة التحويل — يُنادى بعد جاهزية القوائم (_load)
  /// لأن بذر الأسطر يحتاج أصنافها موجودة بالقوائم المحمّلة. النوع
  /// باتجاه الأمر (بيع من بيع وشراء من شراء — لا انعكاس اتجاه)،
  /// والطرف والمستودع والعملة من رأس الأمر، والأسطر بالمتبقي مجمعةً
  /// بالصنف (الصنف بسطرين يصير سطراً واحداً — عرف الوفاء المحسوب)
  /// بالمكافئ الأساسي ووحدة الإدخال للواجهة تختار — لا اقتران مستوى
  /// تعبئة في التحويل الآني (حد الدفعة الموثق س121). والأسعار من
  /// أسعار الأمر المرجعية قيمَ قابلة للتعديل قبل الترحيل بلفظ الدفعة
  /// الموثق، وما موفي صنفٌ كاملاً فلا سطر له بالنموذج (الأمانة:
  /// ما ليس له متبقٍ لا يمر عبر التحويل).
  void _applyConversionSeed() {
    final seed = widget.conversionSeed;
    if (seed == null) return;
    final dir = OrderDirection.fromStorage(seed.order.direction);
    _kind = dir == OrderDirection.sale
        ? InvoiceKind.sale
        : InvoiceKind.purchase;
    _isCash = false;
    // الطرف حاضر بقائمة الأطراف وإلا مسحٌ آمن — فالطرف المعطل بعد
    // تأكيد أمره لا يكسر قائمة النموذج (القيمة خارج القائمة علة
    // Dropdown معروفة).
    final pid = seed.order.partyId;
    _partyId =
        pid != null && _parties.any((p) => p.id == pid) ? pid : null;
    if (seed.order.warehouseId != null) {
      _warehouseId = seed.order.warehouseId;
    }
    _currencyId = seed.order.currencyId;
    // س421 (ب — ترحيلة v56): جسر الأمر→الفاتورة — لقطة الأمر الموعودة
    // تعبّئ حقل لقطة الصرف (بلسان الإنسان) قبل الجلب الأحدث فتخرج
    // الفاتورة بسعر وعد الأمر لا بالأحدث (والقديم المفترض NULL فلا
    // تعبئة فيبقى الجلب الأحدث واليد الآدمية كما كانا — والجسر أصل
    // اللقطة والجدول ملء الافتراض فحسب عرف D-070).
    if (seed.order.fxRate != null) {
      _fxRate.text = displayRateToBase(seed.order.fxRate!);
    }
    final remainingByItem = <int, int>{};
    final priceByItem = <int, int>{};
    for (final l in seed.lines) {
      final rem = seed.remainingQtyBaseOf(l.itemId);
      if (rem <= 0) continue; // الموفي كاملاً لا يُبذر
      remainingByItem[l.itemId] = rem;
      if (!priceByItem.containsKey(l.itemId) && l.unitPriceMinor > 0) {
        priceByItem[l.itemId] = l.unitPriceMinor;
      }
    }
    for (final l in _lines) {
      l.dispose();
    }
    _lines.clear();
    final seedItems = remainingByItem.keys
        .where((id) => _items.any((it) => it.id == id))
        .toList();
    for (final itemId in seedItems) {
      final line = _LineUi()
        ..itemId = itemId
        ..unitLevelId = null; // لا اقتران مستوى تعبئة في التحويل الآني
      line.qty.text = groupDigits(remainingByItem[itemId]!);
      final p = priceByItem[itemId] ?? 0;
      if (p > 0) {
        line.price.text = groupDigits(p);
        line.priceSource =
            S.orderReferencePrice(seed.order.number);
      }
      _lines.add(line);
      _listenLine(line);
    }
    if (_lines.isEmpty) {
      // أمر موفى كاملاً فُتحت نافذته — نموذج فارغ عادي والتحويل الحقيقي
      // حرسه الإغلاق (لا فاتورة على متبقٍ صفري).
      final line = _LineUi();
      _lines.add(line);
      _listenLine(line);
    }
  }

  /// م04 منتقي المردود (س205 — الدفعة الثالثة من فحص الواجهات وفق M3
  /// بأمر المالك «تابع في م06 التكيفي ثم بقية الرابعة»): أصل المردود
  /// من سجله لا من معرفه — نافذة مرشحي الأصل (المرحّل بنوعه المطلوب
  /// حصراً: بيع لمردود البيع وشراء لمردود الشراء) وبحثٌ على القائمة
  /// المحمّلة، والاختيار يبذر النموذج ببذرة الأصل بنمط بذرة التحويل
  /// (س123): المعرف والطرف والمستودع والعملة والأسطر بالمتبقي بعد
  /// مردودات المرحّل (حساب المحرك ذاته) وأسعار الأصل قابلة للتعديل.
  /// **والمسار القائم باقٍ حرفاً**: اليدوي خيار ثانٍ (عرف م02)،
  /// وفتح المردود من تفاصيل الأصل (س203) كما هو، وحرس المحرك
  /// (كمية السطر فوق المتبقي) حارسه الحقيقي بعد التعبئة.
  Future<void> _openReturnPicker() async {
    final expectedKind = _kind == InvoiceKind.saleReturn
        ? InvoiceKind.sale
        : InvoiceKind.purchase;
    final candidates = await widget.db
        .invoiceReturnCandidatesOf(expectedKind.storageValue);
    if (!mounted) return;
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _ReturnPickerSheet(
        candidates: candidates,
        // D-253 (س244): البحث بالرقم أو الطرف أو المادة — اللسان الموحد
        // للجهتين لأن المادة تُبحث في كلتيهما الآن.
        searchHint: S.searchReturnOriginHint,
      ),
    );
    if (picked == null || !mounted) return;
    final seed = await widget.db.invoiceReturnSeedOf(
      originalInvoiceId: picked,
      returnKind: _kind,
    );
    if (!mounted) return;
    if (seed == null) {
      ScaffoldMessenger.of(context).showSnackBar( SnackBar(
        content: Text(
            S.returnSeedFailed),
      ));
      return;
    }
    _applyReturnSeed(seed);
  }

  /// بذرة المردود من الأصل المنتقى — النقدية لا تُمسّ (خيار صاحب
  /// النموذج: مردود نقدي يدخل صندوقه وآجل بذمته) والطرف بحاضر
  /// قائمة الأطراف وإلا مسحٌ آمن (علم بذرة التحويل س123).
  void _applyReturnSeed(InvoiceReturnSeed seed) {
    final pid = seed.partyId;
    setState(() {
      _original.text = '${seed.originalId}';
      _partyId =
          pid != null && _parties.any((p) => p.id == pid) ? pid : null;
      if (seed.warehouseId != null) {
        _warehouseId = seed.warehouseId;
      }
      _currencyId = seed.currencyId;
      for (final l in _lines) {
        l.dispose();
      }
      _lines.clear();
      for (final sl in seed.lines) {
        if (!_items.any((it) => it.id == sl.itemId)) continue;
        final line = _LineUi()
          ..itemId = sl.itemId
          ..unitLevelId = null; // الإدخال بالأساسية كما هو بالتحويل
        line.qty.text = groupDigits(sl.remainingQtyBase);
        if (sl.unitPriceMinor > 0) {
          line.price.text = groupDigits(sl.unitPriceMinor);
          line.priceSource = S.originReferencePrice;
        }
        // س304 (D-307): المردود يرد ضريبته — بذرة سطره لقطة ضريبة
        // الأصل كعرف سعره ذاته (قابلة للتعديل قبل الحفظ).
        if (sl.taxRate > 0) {
          line.tax.text = formatPercentRate(sl.taxRate);
        }
        _lines.add(line);
        _listenLine(line);
      }
      if (_lines.isEmpty) {
        // أصله موفى بمردودات المرحّل كله — نموذج فارغ عادي وحرس
        // المحرك ذو الفحص الحي (كمية السطر فوق المتبقي) حارسه.
        final line = _LineUi();
        _lines.add(line);
        _listenLine(line);
      }
    });
    _prefillFxFromLedger(_currencyId);
    _reloadStock();
  }

  /// تحديث لحظي أثناء الكتابة (س-120/D-115) — كانت بطاقة المجاميع
  /// تتجدد عند تغيّرات القوائم حصراً لا مع كل ضغطة في الحقول.
  void _touch() {
    if (mounted) setState(() {});
  }

  void _listenLine(_LineUi l) {
    l.qty.addListener(_touch);
    l.price.addListener(_touch);
    l.discount.addListener(_touch);
    // س304: ضريبة السطر تجدد المجاميع لحظة كتابتها كأخواتها.
    l.tax.addListener(_touch);
  }

  Future<void> _load() async {
    final boxes = (await widget.db.cashBoxesReport())
        .where((b) => b.isActive)
        .toList();
    final warehouses =
        (await widget.db.warehousesOf()).where((w) => w.isActive).toList();
    final parties = await widget.db.select(widget.db.parties).get();
    final currencies = await widget.db.currenciesOf();
    final items = await widget.db.select(widget.db.items).get();
    final units = await widget.db.select(widget.db.units).get();
    // س-10 (الدفعة 30): مستويات المجموعات وأسعار الأصناف بها — قراءة
    // واحدة عند الفتح كأخواتها (درس لا Future داخل build).
    final groupLevels =
        await widget.db.select(widget.db.unitGroupLevels).get();
    final levelPrices = await widget.db
        .itemLevelPricesForItems([for (final i in items) i.id]);
    // س-132: فهرس الباركودات للبحث السريع — قراءة واحدة عند الفتح،
    // والإضافة من البطاقات تتجدد بفتح جديد للنموذج.
    final barcodes = await widget.db.barcodeIndexByItem();
    // المتاح لكل صنف من المستودع المختار (س-108/D-106 قراءة خالصة) —
    // إصلاح علة س-119 (D-114): القراءة كانت قبل تعيين المستودع الافتراضي
    // فتُقرأ خريطة فارغة أولَ فتح وتبقى حتى تبديل المستودع يدوياً —
    // صار التعيين قبل القراءة فيرى المالك متاح ما رحّله فور فتح النموذج
    // (بلفظه «لم يحدث التطبيق الكمية المتاحة» بعد فاتورة الشراء).
    final wid =
        _warehouseId ?? (warehouses.isEmpty ? null : warehouses.first.id);
    final avail = wid == null
        ? const <int, int>{}
        : await widget.db.stockQuantitiesByItem(warehouseId: wid);
    // س102: خيار الحجز وخريطته مع القراءات الأولى — من البذرة نفسها
    // فلا Future داخل build (درس القوائم الأولية الموثق أعلاه).
    final reserveOn = await widget.db.heldInvoicesReserveQty();
    final reserved = reserveOn && wid != null
        ? await widget.db.heldSaleReservationsByItem(warehouseId: wid)
        : const <int, int>{};
    // اقتراح «الأكثر تداولاً» (F-146/D-183): من المرحّل بعائلة الجهة
    // خلال آخر 90 يوماً — قراءة لا كتابة والقبول بضغطة.
    final sinceIso = DateTime.now()
        .subtract(const Duration(days: 90))
        .toIso8601String()
        .substring(0, 10);
    final usage = await widget.db.partyUsageCounts(
        salesSide: _kind.isSalesSide, sinceIso: sinceIso);
    // س101: الجلسة مع القراءات الأولى — من في الدخول يحدد زرّي الحفظ.
    final session = await loadSession(widget.db);
    // س237 (المرحلة ج — D-235): خيارا سطور الفاتورة مع القراءات
    // الأولى — السطر الحر وملاحظات السطور.
    final freeLineAllowed = await widget.db.invoiceFreeLineAllowed();
    final lineNotesEnabled = await widget.db.invoiceLineNotesEnabled();
    // D-283/D-287 (س272): خيارا الترتيب الموحد وتبنّي آخر سعر.
    final searchOrderKey = await widget.db.searchResultOrderKey();
    final adoptLast = await widget.db.adoptLastPartyPrice();
    // D-312 (س281 — الموجة 6 الدفعة 3): آلية الكلفة المشتقة المعتمدة —
    // الوسطي الافتراضي المعتمد (D-310) والغريب كالغائب بيد المجال.
    final costKey = await widget.db.costMechanismKey();
    // س304 (الموجة 6 الدفعة 3/ب — D-305/D-306): طبقة الضريبة — النسب
    // المفعلة وافتراض المنشأة (للتعبئة عند تثبيت الصنف).
    final taxRates = (await widget.db.taxesOf())
        .where((t) => t.isActive)
        .toList();
    final taxDefaultId = await widget.db.taxDefaultRateId();
    // س305 (الموجة 6 الدفعة 3/ج — D-308): الشرائح المفعلة وافتراض
    // المنشأة وتجاوزات الأصناف كلها (جدول صغير) — الشريحة بجهة البيع
    // حصراً فالشراء ببطاقته (null دوماً).
    final priceTiers = (await widget.db.tiersOf())
        .where((tr) => tr.isActive)
        .toList();
    final tierDefaultId = await widget.db.priceTierDefaultId();
    final tierOverrides = await widget.db.itemTierPriceOverrides();
    var taxDefaultRate100 = 0;
    if (taxDefaultId != null) {
      // تعبئة السطر بالنسبة الفاعلة لا بمعرفها — المعرف اختيار الإعدادات
      // وحقل السطر لسانه نسبته.
      for (final t in taxRates) {
        if (t.id == taxDefaultId) taxDefaultRate100 = t.rate100;
      }
    }
    // D-296 (س275): مجاميع تاريخ الشراء لكل صنف — أساس تكلفة الربح
    // التقديري (كل التاريخ بلا سقف — شراء يخصم مردوده).
    final purchaseTotals = await widget.db.purchaseHistoryTotalsByItem();
    if (!mounted) return;
    setState(() {
      _boxes = boxes;
      _warehouses = warehouses;
      _parties = parties.where((p) => p.isActive).toList();
      _currencies = currencies;
      _items = items.where((i) => i.isActive).toList();
      _unitNames = {for (final u in units) u.id: u.name};
      _groupLevels = groupLevels;
      _levelPrices = levelPrices;
      _levelNameById = {
        for (final l in groupLevels) l.id: l.name,
      };
      _barcodesByItem = barcodes;
      // IT-1/IT-4 (س345 — م8-2): الفهرس يُبنى مرة هنا مع كل تحميل — لا بكل ضغطة.
      _itemSearchIndex = ItemSearchIndex.build(_items, _barcodesByItem);
      _stockAvail = avail;
      _reserveEnabled = reserveOn;
      _reservedQty = reserved;
      // س237: الخياران مع أخويهما في الحالة.
      _freeLineAllowed = freeLineAllowed;
      _lineNotesEnabled = lineNotesEnabled;
      // D-283/D-287 (س272): الخياران الموحدان مع أخويهما.
      _searchOrder = SearchResultOrder.fromStorage(searchOrderKey);
      _adoptLastPrice = adoptLast;
      // D-312: الآلية السارية مع أخواتها عند الفتح (كل كشف تالٍ
      // يعرض أساسها أساسَه الساري — جواب س280 النافذ).
      _costMechanism = CostMechanism.fromStorage(costKey);
      // س304: الطبقة مع القراءات الأولى — كما أخواتها من الإعدادات.
      _taxRates = taxRates;
      _taxDefaultRate100 = taxDefaultRate100;
      // س305: الشرائح مع أخواتها — والشريحة الجارية افتراض المنشأة
      // عند جهة البيع (D-308) وبلا شريحة بالشراء حرفاً.
      _priceTiers = priceTiers;
      _tierId = _kind.isSalesSide ? tierDefaultId : null;
      _tierDefaultId = tierDefaultId;
      _tierOverrides = tierOverrides;
      // D-296 (س275): المجاميع مع أخواتها — قراءة واحدة عند الفتح.
      _purchaseTotals = purchaseTotals;
      // الافتراضي المعقول لصاحب المنشأة: أول صندوق وأول مستودع نشط —
      // والمستودع المعين قبل قراءة المتاح (إصلاح س-119/D-114 أعلاه).
      _boxId = _boxes.isEmpty ? null : _boxes.first.boxId;
      _warehouseId = wid;
      final base =
          _currencies.where((c) => c.isBase).toList();
      _currencyId = base.isEmpty ? 1 : base.first.id;
      _mostActivePartyId = suggestMostActiveParty(usage);
      _session = session;
      _loaded = true;
    });
    // س123: بذرة التحويل بعد جاهزية القوائم — النوع والطرف والمستودع
    // والعملة والأسطر، ثم قراءة المتاح والحجز بالمستودع المبذور (القراءة
    // الأولى كانت بقدر الافتراضي قبل البذرة) ولقطة الصرف بعملته.
    if (widget.conversionSeed != null) {
      setState(() => _applyConversionSeed());
      await _reloadStock();
      await _prefillFxFromLedger(_currencyId);
    }
    // س251/D-280 (بكلمة المالك «نفذ حماية الفقدان» و«نفذ ما هو عليه
    // العرف»): لقطة النقاوة بعد اكتمال التحميل والبذرة — حرس المغادرة
    // يقارن صورة النموذج بها فما تغير عنها محتوى غير محفوظ يُوقف على
    // نافذة القرار لا يُضيع بصمت الزر الراجع (عرف الصناعة القياسي).
    _capturePristineFormState();
  }

  /// س251/D-280: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// س251/D-280: صورة المحتوى القابل للتحرير — الأطراف والتواريخ
  /// والعملة والنقدية والوصف والخصم وأسطر البنود (بحث الصنف عابر فلا
  /// يدخل الصورة — والسطر الحر وصفه محتوى فيدخل).
  String _serializeFormState() => [
        '$_partyId|$_warehouseId|$_currencyId|$_isCash|$_boxId|$_tierId',
        _date.text,
        _narration.text,
        _discount.text,
        _fxRate.text,
        for (final l in _lines)
          '${l.isFree}|${l.itemId}|${l.unitLevelId}|'
          '${l.qty.text}|${l.price.text}|${l.discount.text}|'
          '${l.note.text}|${l.description.text}',
      ].join('¶');

  void _capturePristineFormState() =>
      _pristineSnapshot = _serializeFormState();

  /// س251/D-280: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  /// تحديث خريطة المتاح بعد تبديل المستودع (س-108/D-106) — وس102:
  /// وخريطة الحجز معها فلا يرى المستخدم حجوزات مستودع غريب.
  Future<void> _reloadStock() async {
    final wid = _warehouseId;
    if (wid == null) return;
    final avail = await widget.db.stockQuantitiesByItem(warehouseId: wid);
    final reserveOn = await widget.db.heldInvoicesReserveQty();
    final reserved = reserveOn
        ? await widget.db.heldSaleReservationsByItem(warehouseId: wid)
        : const <int, int>{};
    if (!mounted) return;
    setState(() {
      _stockAvail = avail;
      _reserveEnabled = reserveOn;
      _reservedQty = reserved;
    });
  }

  /// إعادة تحميل آخر الأسعار الفعلية للطرف المختار (F-146/D-183) —
  /// تُستدعى عند تعيين الطرف أو مسحه، وبلا طرف تكون الخريطة فارغة في
  /// يُقترح المرجعي كالعادة. قراءة لا كتابة.
  Future<void> _reloadLastPrices() async {
    final pid = _partyId;
    if (pid == null) {
      if (mounted) setState(() => _lastPrices = {});
      return;
    }
    final prices = await widget.db.lastPricesForParty(
        partyId: pid, salesSide: _kind.isSalesSide);
    if (!mounted) return;
    setState(() => _lastPrices = prices);
  }

  /// اسم الطرف من قائمة الجهة — وسم الاقتراح وحده لا منطق.
  String? _partyName(int? id) {
    if (id == null) return null;
    for (final p in _parties) {
      if (p.id == id) return p.name;
    }
    return null;
  }

  @override
  void dispose() {
    _date.dispose();
    _due.dispose();
    _fxRate.dispose();
    _discount.dispose();
    _original.dispose();
    _narration.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  /// الأطراف المناسبة لجهة الفاتورة: البيع ومردوده عملاء والشراء
  /// ومردوده موردون (خريطة الترحيل 05 §6 — الذمة على 112 أو 211).
  List<Party> get _sideParties => _parties
      .where((p) =>
          p.kind == (_kind.isSalesSide ? 'customer' : 'supplier'))
      .toList();

  /// الوحدة الأساسية للصنف المختار — إدخال م1 بها حصراً.
  int? _baseUnitIdOf(int? itemId) {
    if (itemId == null) return null;
    for (final i in _items) {
      if (i.id == itemId) return i.baseUnitId;
    }
    return null;
  }

  /// مستويات مجموعة الصنف — مرشّحو قائمة الوحدة بالسطر (س-10).
  List<UnitGroupLevel> _levelsOfItem(int? itemId) {
    final gid = _itemOf(itemId)?.unitGroupId;
    if (gid == null) return const [];
    return _groupLevels.where((l) => l.groupId == gid).toList();
  }

  /// عامل مستوى التعبئة من الحمولة الأولية — والأساسية 1 (المستويات
  /// لا تُحذف نمط المراجع 03 §6-3 فالغائب فقط بيانات تالفة يعامل
  /// كالأساسية حفاظاً على المسار).
  int _factorOfLevel(int levelId) {
    for (final l in _groupLevels) {
      if (l.id == levelId) return l.factor;
    }
    return 1;
  }

  /// لقطة الصرف: الأساسية لقطتها المحايدة (D-082) وغيرها من الحقل
  /// — والفراغ صفر يلتقطه مدقق البنية برسالته (InvoiceFxRateInvalid).
  /// س418 (الدولرة — معالجة الثغرات): الإدخال إنساني عشري (15000 أو
  /// 15000.5) كشاشة العملات ذاتها — المقياس ×10⁶ يبقى تخزيناً خالصاً.
  int get _fx => _currencyId == 1
      ? baseCurrencyFxRate
      : parseMoneyMinor(_fxRate.text.trim(), fxRateMinorDigits);

  /// تعبئة لقطة الصرف من آخر سعر مسجل بالجدول (F-121/D-194) — الجدول
  /// يملأ الافتراض فحسب: الحقل المكتوب يدوياً لا يُمس (D-070 اللقطة
  /// اليدوية باقية) وبلا سجل يبقى الحقل فارغاً ليدخله المالك.
  Future<void> _prefillFxFromLedger(int currencyId) async {
    if (currencyId == 1) return;
    if (_fxRate.text.trim().isNotEmpty) return;
    final rate = await widget.db.latestExchangeRate(currencyId);
    if (!mounted || rate == null) return;
    if (_fxRate.text.trim().isNotEmpty) return;
    // س418: المعَبأ بلسان الإنسان (15000) لا المكبَّر (15000000).
    setState(() => _fxRate.text = displayRateToBase(rate.rateToBase));
  }

  int _parsed(TextEditingController c) => parseGroupedInt(c.text.trim());

  /// D-298 (س275): المبلغ الثابت من الحقل بالنمط الحالي — null خارجه
  /// (نمط النسبة أو فراغ/صفر فلا خصم: الموجب حصراً هو المعتمد).
  int? _fixedDiscountOrNull() {
    if (_discountMode != _DiscountMode.fixed) return null;
    final v = _parsed(_discount);
    return v > 0 ? v : null;
  }

  /// D-298 (س275): مجموع قيم الأسطر الخام — مفتاح ترجمة النمطين
  /// بينهما (عرض فحسب؛ الحساب المقيَّد بمحرك المجال حصراً).
  int _linesGrossSumMinor() {
    var sum = 0;
    for (final l in _lines) {
      sum += _parsed(l.qty) * _parsed(l.price) - _parsed(l.discount);
    }
    return sum;
  }

  /// D-298 (س275): تبديل نمط الخصم — القيمة القائمة تُترجم للنمط
  /// الجديد فلا يضيع ما كتب المالك: النسبة تترجم مبلغها المقيَّد
  /// بصيغة المجال ذاتها (النصف بعيداً عن الصفر)، والمبلغ يترجم نسبته
  /// المكافئة بخانتين عشريتين (تقديرٌ للعرض فالتحرير بعده للإنسان،
  /// والمقيَّد بالنمط لا يمس) — وبطاقة المجاميع تري الصادق فوراً.
  void _switchDiscountMode(_DiscountMode mode) {
    if (mode == _discountMode) return;
    final subtotal = _linesGrossSumMinor();
    if (mode == _DiscountMode.fixed) {
      final rate100 = parsePercentRate100(_discount.text);
      final amount = (subtotal * rate100 + 5000) ~/ 10000;
      _discount.text = amount > 0 ? groupDigits(amount) : '';
    } else if (subtotal > 0) {
      final amount = _parsed(_discount);
      if (amount > 0) {
        final rate100 = (amount * 10000 + subtotal ~/ 2) ~/ subtotal;
        _discount.text = _percentText(rate100);
      } else {
        _discount.text = '';
      }
    } else {
      _discount.text = '';
    }
    _discountMode = mode;
  }

  /// D-298 (س275): نص النسبة بخانتين عشريتين بلا أذناب الأصفار —
  /// (350 → «3.5» و333 → «3.33» و1000 → «10»).
  String _percentText(int rate100) {
    if (rate100 % 100 == 0) return '${rate100 ~/ 100}';
    var t = (rate100 / 100).toStringAsFixed(2);
    while (t.endsWith('0')) {
      t = t.substring(0, t.length - 1);
    }
    if (t.endsWith('.')) t = t.substring(0, t.length - 1);
    return t;
  }

  /// السعر الافتراضي (D-287 بس272 — بكلمة المالك «الافتراضي دائماً
  /// سعر البطاقة» وبموافقته): **المرجعي (سعر البطاقة) هو الافتراضي
  /// دوماً** وآخر سعر فعلي مع الطرف لا يُقترض إلا بخيار الإعدادات
  /// «تبنّي آخر سعر للطرف» (نسخٌ لافتراض F-146/D-183 القديم بلا خيار)
  /// — بلسان س-108/D-107 ذاته: بيع ومردوده ← اتجاه البيع، شراء
  /// ومردوده ← اتجاه الشراء — و«بلا سعر بعد» (الصفر س6) يبقى الحقل
  /// فارغاً لا صفراً. ومصدر السعر المُقترض أو المختار من قائمة آخر
  /// ثلاثة يوسم على السطر ليُرى لا يُخفى، وبعد تعديل الإنسان يبقى
  /// رقمه هو رقمه (قبول بشري دائماً) — والقائمة نفسها معروضة تحت
  /// حقل السعر للطرف فالاختيار منها صريح بنقرة.
  void _fillDefaultPrice(_LineUi line) {
    final item = _itemOf(line.itemId);
    if (item == null) return;
    // س305 (D-308): الشريحة المختارة بترويسة المستند أساس تسعير أسطر
    // البيع — بذر السطر سعر شريحته (تجاوز الصنف المطلق أولى ثم الاشتقاق
    // من سعر الأساس) بوسم مصدره — وتبنّي آخر سعر للطرف يسري بلا شريحة
    // (قائمة السعر المختارة أولاً بأسعارها — D-287 كامل بوضعه).
    if (_kind.isSalesSide && _tierId != null) {
      final minor = _tierPriceOf(item);
      line.price.text = minor > 0 ? groupDigits(minor) : '';
      line.priceSource =
          minor > 0 ? S.linePriceSourceTier(_tierName(_tierId!)) : null;
      return;
    }
    final reference =
        _kind.isSalesSide ? item.salePriceMinor : item.purchasePriceMinor;
    final last = _lastPrices[line.itemId]?.firstOrNull;
    // ن-69 (م8-4): الاقتراض بعملته ووحدته — لا يُقترض تلقائياً سعر
    // بعملة أخرى (ليرة في فاتورة دولار) ولا سعر وحدة تعبئة (كرتونة)
    // في سطر أساسي: رقمٌ بلسان غير لسانه لا يُلصق تخميناً، فيسقط
    // الاقتراح إلى سعر البطاقة — والقائمة تحت حقل السعر باقية
    // للاختيار الصريح بنقرة (D-278).
    final adoptableLast = (last != null &&
            last.currencyId == _currencyId &&
            last.factor == 1)
        ? last
        : null;
    final minor = suggestLinePriceMinor(
        lastActualPriceMinor: adoptableLast?.priceMinor,
        referencePriceMinor: reference,
        adoptLastPartyPrice: _adoptLastPrice);
    line.price.text = minor > 0 ? groupDigits(minor) : '';
    line.priceSource =
        (_adoptLastPrice && adoptableLast != null && adoptableLast.priceMinor > 0 && minor == adoptableLast.priceMinor)
            ? S.lastPriceWithParty(_partyName(_partyId) ?? S.partyLabel, adoptableLast.docLabel)
            : null;
  }

  /// تعبئة سعر وحدة الاختيار (س-10): من أسعار المستويات المخزنة (لقطة
  /// الدفعة 27 — آلياً مشتقة ويدوياً مكتوبة)، وغيابها اشتقاق لحظي من
  /// الأساسية بعامل المستوى بمحرك المجال ذاته (D-187) — واقتراحٌ
  /// بقبول بشري كالسعر الافتراضي، والتعديل بعده رقم الإنسان هو رقمه
  /// (لقطة السعر في سطر المستند كما هي بلا مساس — D-187).
  void _fillLevelPrice(_LineUi line) {
    final levelId = line.unitLevelId;
    if (levelId == null) {
      _fillDefaultPrice(line);
      return;
    }
    // س305 (D-308): الشريحة أساس التسعير كله — سعر الشريحة تُشتق منه
    // مستويات التعبئة بعاملها (وليس أسعار المستويات المخزنة — ذاك
    // تسعير البطاقة بلا شريحة) بلسان الشريحة وسمَ مصدره.
    final tierId = _tierId;
    if (_kind.isSalesSide && tierId != null) {
      final factor = _factorOfLevel(levelId);
      final item = _itemOf(line.itemId);
      final tierBase = item == null ? 0 : _tierPriceOf(item);
      final minor = derivedLevelPriceMinor(
          basePriceMinor: tierBase, factor: factor);
      line.price.text = minor > 0 ? groupDigits(minor) : '';
      line.priceSource = minor > 0
          ? S.linePriceSourceTier(_tierName(tierId))
          : null;
      return;
    }
    final factor = _factorOfLevel(levelId);
    final stored = _levelPrices[line.itemId]?[levelId];
    final item = _itemOf(line.itemId);
    final baseMinor = _kind.isSalesSide
        ? (item?.salePriceMinor ?? 0)
        : (item?.purchasePriceMinor ?? 0);
    final minor = stored != null
        ? (_kind.isSalesSide ? stored.$1 : stored.$2)
        : derivedLevelPriceMinor(basePriceMinor: baseMinor, factor: factor);
    line.price.text = minor > 0 ? groupDigits(minor) : '';
    line.priceSource = stored != null
        ? S.storedPriceOf(_levelNameById[levelId] ?? S.levelLabel)
        : S.derivedFromBase(factor);
  }

  /// س305 (D-308): تبديل الشريحة بترويسة الفاتورة يعيد تسعير أسطر
  /// الأصناف كلها بسعر شريحتها («مع إمكانية تغييره في الفاتورة من
  /// الترويسة» بحرفه) — والسطر الحر لا يُمس (بلا صنف) والكميات
  /// والخصومات وضريبة السطر لا تتغير حرفاً — والاختيار الفارغ
  /// (بلا شريحة) يعيد سعر البطاقة كما كان قبل الدفعة.
  void _switchTier(int? newTierId) {
    setState(() => _tierId = newTierId);
    for (final line in _lines) {
      if (line.itemId == null) continue;
      if (line.unitLevelId == null) {
        _fillDefaultPrice(line);
      } else {
        _fillLevelPrice(line);
      }
    }
  }

  /// إجمالي السطر الخام — الكمية بوحدة الاختيار × سعرها − خصم السطر
  /// (س-120/D-115 وس-10: السعر لوحدة الاختيار) — وبالأساسية مطابق
  /// القائم، ويُعرض لحظياً في بطاقة البند.
  int _lineGrossMinor(_LineUi line) =>
      _parsed(line.qty) * _parsed(line.price) - _parsed(line.discount);

  /// D-294 (س274) وD-296 (س275) وD-300 (س276 — بجواب المالك على
  /// تجربة 0.308 «أعرض أربعة أرقام: حسب التكلفة الوسطي/آخر شراء/أعلى
  /// شراء/أدنى شراء»): أسس تكلفة وحدة السطر الأربعة — متوسط أسعار
  /// الشراء الفعلية من التاريخ كله بمرجحية الكمية (شراء يخصم مردوده
  /// — D-296) وقيمة سطر الشراء الأحدث وأقصى وأدنى كلفة وحدة فعلية
  /// بين أسطر الشراء (D-300)، كل غائب من تاريخه فسعر البطاقة — بمحرك
  /// المجال النقي (purchaseCostBasesMinor) مشتقاً لوحدة السطر بمحرك
  /// الاشتقاق ذاته (D-187)، أو أسس null حين لا مصدر معروف — فبلا
  /// سعر شراء لا ربح يُخمَّن.
  PurchaseCostBases? _lineCostBasesMinor(_LineUi line) {
    final item = _itemOf(line.itemId);
    if (item == null) return null;
    final totals = _purchaseTotals[line.itemId];
    final factor = line.unitLevelId == null
        ? 1
        : _factorOfLevel(line.unitLevelId!);
    int? derive(int? minor) {
      if (minor == null || minor <= 0) return null;
      return derivedLevelPriceMinor(basePriceMinor: minor, factor: factor);
    }
    final bases = purchaseCostBasesMinor(
      purchaseSpendMinor: totals?.spendBaseMinor,
      purchaseQtyBase: totals?.qtyBase ?? 0,
      lastPurchaseLineTotalMinor: totals?.lastLineTotalBaseMinor,
      lastPurchaseLineQtyBase: totals?.lastLineQtyBase ?? 0,
      highestPurchaseLineUnitCost: totals?.highestLineUnitCostBase,
      lowestPurchaseLineUnitCost: totals?.lowestLineUnitCostBase,
      cardPurchasePriceMinor: item.purchasePriceMinor,
    );
    return PurchaseCostBases(
      averageUnitCostMinor: derive(bases.averageUnitCostMinor),
      lastPurchaseUnitCostMinor: derive(bases.lastPurchaseUnitCostMinor),
      highestPurchaseUnitCostMinor: derive(bases.highestPurchaseUnitCostMinor),
      lowestPurchaseUnitCostMinor: derive(bases.lowestPurchaseUnitCostMinor),
    );
  }

  /// س276 (D-300): هل لهذا السطر محل في مسودة البناء؟ — الأسطر
  /// المجهزة (لا صنف ولا كمية ولا سعر ولا حر) لا تدخل المسودة متى
  /// وجد محتوى (عقد _buildDraft ذاته حرفاً — فربح الإجمالي يطابق
  /// المجاميع المعروضة حرفاً).
  bool _lineEntersDraft(_LineUi l) =>
      l.isFree ||
      l.itemId != null ||
      _parsed(l.qty) != 0 ||
      _parsed(l.price) != 0;

  /// س276 (D-300): أسطر المسودة بترتيبها — الفارغة كلها تدخل (فيرفضها
  /// المدقق برسالته) وذات المحتوى يدخل أسطرها المعبأة فقط — مرآة
  /// _buildDraft حرفاً فلا انفراج بين ربح الإجمالي المعروض والمجاميع
  /// المحسوبة.
  Iterable<_LineUi> _draftLineUis() {
    if (!_lines.any(_lineEntersDraft)) return _lines;
    return _lines.where(_lineEntersDraft);
  }

  /// س276 (D-300): أزواج الأسس الأربعة بمفاتيحها وترتيبها الثابت —
  /// الوسطي فآخر شراء فأعلى فأدنى (ترتيب جواب المالك بكلمته).
  List<(String, int?)> _basisEntries(PurchaseCostBases bases) => [
        ('avg', bases.averageUnitCostMinor),
        ('last', bases.lastPurchaseUnitCostMinor),
        ('high', bases.highestPurchaseUnitCostMinor),
        ('low', bases.lowestPurchaseUnitCostMinor),
      ];

  /// إضافة بند جديد وتركيز حقل الكمية فيه (س-109/D-110) — الإدخال
  /// بلوحة المفاتيح كاملاً بلا مسك الفأرة عند نهاية كل بند.

  /// س237 (D-235 — المرحلة ج): خانتا سياسات البيع — السطر الحر
  /// وملاحظات السطور (تُقرآن مع قراءات _load الأولى).
  bool _freeLineAllowed = false;
  bool _lineNotesEnabled = false;

  void _addLineFocused() {
    setState(() {
      _lines.add(_LineUi());
    });
    _listenLine(_lines.last);
    // بعد إعادة البناء — التأجيل يعطي الإطار فرصة التركيب.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(_lines.last.qtyFocus);
      }
    });
  }

  /// البنود ذات الصنف الفارغ — مسار البحث السريع يملأ الأول أولاً.
  _LineUi? get _firstEmptyLine {
    for (final l in _lines) {
      if (l.itemId == null) return l;
    }
    return null;
  }

  /// D-274 (عقد الصبّ القائم حرفاً بس225): صبّ المحدد من منتقي ملء
  /// الشاشة أسطراً — كل صنف بترتيب اختياره، يملأ أول سطر فارغ أولاً
  /// ثم يضيف الجديد، بحقل كمية فارغ يملؤه المستخدم بنفسه (بلا كمية
  /// افتراضية) وسعره الافتراضي (س-108/D-287)، والتركيز بعد البناء
  /// على كمية أول مضاف فتمرّ الكميات بالتوالي — وحرس الحفظ القائم
  /// يمنع الصفر والسالب فلا يُحفظ سطر بلا كمية.
  void _addItemsToLines(List<int> itemIds) {
    if (itemIds.isEmpty) return;
    _LineUi? firstAdded;
    setState(() {
      for (final id in itemIds) {
        var target = _firstEmptyLine;
        if (target == null) {
          final line = _LineUi();
          _lines.add(line);
          _listenLine(line);
          target = line;
        }
        target.itemId = id;
        target.unitLevelId = null; // تغيير الصنف يعيد الوحدة للأساسية
        _fillDefaultPrice(target);
        // س304 (D-307): ضريبة السطر تُبذر مع سعره بتثبيت صنفه.
        final item = _items.where((it) => it.id == id).toList();
        if (item.isNotEmpty) _fillDefaultTax(target, item.first);
        target.qty.text = '';
        firstAdded ??= target;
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

  /// D-284 (س272): بوابة الصبّ الجماعي المستقلة — زر «اختيار أصناف
  /// متعددة» بجوار «إضافة سطر» يفتح المنتقي بلا مرشّح (من دون نص
  /// بحث يبدأ المستخدم من القائمة كلها).
  Future<void> _openMultiPick() async {
    final picked = await Navigator.of(context).push<List<int>>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ItemPickerSheet(
          items: _items,
          barcodesByItem: _barcodesByItem,
          order: _searchOrder,
          subtitleOf: _itemSubtitle,
          searchIndex: _itemSearchIndex,
        ),
      ),
    );
    if (picked != null && picked.isNotEmpty) {
      _addItemsToLines(picked);
    }
  }

  /// D-286 (س272 — الإضافة الفورية للصنف): بطاقة الصنف **الكاملة**
  /// القائمة نفسها (بلا نموذج مكرر — وفاء «عرض البطاقة كاملة» بكلمة
  /// المالك «لأن المستخدم كسول وقد لا يعود») معبأة الاسم من البحث،
  /// موسومة العجالة للمتابعة — وبعد الحفظ يعود معرفها فيثبت في سطره
  /// الطالب فوراً بلا فقد سياق.
  Future<int?> _quickCreateItemFor(int index, String typed) async {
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
    final it = _itemOf(id);
    if (it != null && index >= 0 && index < _lines.length) {
      _fixItemLine(index, it);
    }
    return id;
  }

  /// D-286 (س272 — الإضافة الفورية للطرف): بطاقة الطرف الكاملة معبأة
  /// الاسم والنوع من جهة المستند (بيع ← عميل، شراء ← مورد — استنتاج
  /// قابل للتغيير بيد المستخدم) — وبعد الحفظ يعود معرفها فيُختار في
  /// الحقل فوراً.
  Future<int?> _quickCreateParty(String typed) async {
    final id = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PartyEditScreen(
          db: widget.db,
          prefillName: typed,
          prefillKind: _kind.isSalesSide ? 'customer' : 'supplier',
          quickCreate: true,
        ),
      ),
    );
    if (id == null || !mounted) return null;
    await _load();
    if (!mounted) return null;
    setState(() => _partyId = id);
    await _reloadLastPrices();
    return id;
  }

  /// D-286: السطر الحر من صفه في لوحة النتائج (س237 D-235 بنمطه
  /// القائم — الوصف معبأ من النص المدخل).
  void _makeFreeLine(int index, String typed) {
    final line = _lines[index];
    setState(() {
      line.isFree = true;
      line.description.text = typed;
      line.itemId = null;
      line.unitLevelId = null;
      line.itemQuery.clear();
    });
    FocusScope.of(context).requestFocus(line.qtyFocus);
  }

  /// D-285: الطرف المختار من قائمة الجهة (لسان الحقل الموحد).
  Party? _partyOf(int? id) {
    if (id == null) return null;
    for (final p in _parties) {
      if (p.id == id) return p;
    }
    return null;
  }

  Item? _itemOf(int? itemId) {
    if (itemId == null) return null;
    for (final i in _items) {
      if (i.id == itemId) return i;
    }
    return null;
  }

  CashBoxReportRow? _boxOf(int? boxId) {
    if (boxId == null) return null;
    for (final b in _boxes) {
      if (b.boxId == boxId) return b;
    }
    return null;
  }

  InvoiceDraft _buildDraft() {
    // س237 (D-235): الأسطر الفارغة المجهزة (لا صنف ولا كمية ولا
    // حر — سطر Enter التالي بعينه) لا تدخل المسودة متى وجد محتوى —
    // فجهيز السطر التالي إعداد واجهة لا بند فاتورة — وبالنموذج
    // الفارغ كله يبقى سطره فيُرفض برسالته المعهودة (س-87 كما كان).
    // س276 (D-300): المرآة _draftLineUis ذاتها تُغذي ربح الإجمالي
    // فلا انفراج بين المجاميع والربح المعروض (عقد واحد للطرفين).
    final lines = [
      for (final l in _draftLineUis())
        InvoiceLineDraft(
            // س237: السطر الحر بلا صنف — صفر توكيدياً (المجمعات
            // تجريه والخطة تتخطاه) ووصفه وملاحظته مع السطر.
            itemId: l.isFree ? 0 : (l.itemId ?? 0),
            unitId: l.isFree ? 0 : (_baseUnitIdOf(l.itemId) ?? 0),
            // س-10 (الدفعة 30): بالتعبئة الكمية بوحدة المستوى والأساسية
            // بعاملها واللقطة بالمستوى، وبالأساسية ما اعتاد م1 حرفاً
            // (qty = null فتساوي qtyBase).
            qty: l.unitLevelId == null ? null : _parsed(l.qty),
            unitLevelId: l.unitLevelId,
            qtyBase: _parsed(l.qty) *
                (l.unitLevelId == null
                    ? 1
                    : _factorOfLevel(l.unitLevelId!)),
            unitPriceMinor: _parsed(l.price),
            discountMinor: _parsed(l.discount),
            // س304 (D-307): لقطة ضريبة السطر — وبلا طبقة معرّفة
            // صفر دوماً (خارج يُدقق بالمجال برسالته).
            taxRate:
                _taxActive ? parsePercentRate100(l.tax.text) : 0,
            isFree: l.isFree,
            description: l.isFree ? l.description.text : null,
            note: l.note.text.trim().isEmpty ? null : l.note.text.trim(),
          ),
    ];
    return InvoiceDraft(
      kind: _kind,
      dateText: _date.text.trim(),
      dueDateText:
          _due.text.trim().isEmpty ? null : _due.text.trim(),
      partyId: _isCash ? null : _partyId,
      cashBoxId: _isCash ? _boxId : null,
      warehouseId: _warehouseId,
      currencyId: _currencyId,
      fxRate: _fx,
      // س-117/D-112: النسبة تُقرأ عشرية وتُخزن ×100 (3.5 → 350) —
      // وD-298 (س275): نمط المبلغ يقيَّد بالمبلغ حرفاً والنسبة صفراً
      // (الحصر متبادل بمدقق المجال).
      discountRate: _discountMode == _DiscountMode.rate
          ? parsePercentRate100(_discount.text)
          : 0,
      discountFixedDocMinor: _fixedDiscountOrNull(),
      originalInvoiceId: _kind.isReturn
          ? (int.tryParse(_original.text.trim()))
          : null,
      // س123: مرجع أمر التحويل — من البذرة حصراً ففاتورة الأزرار
      // الأربعة والأرشيف حرة كما كانت (الغائب null فلا مساس).
      orderId: widget.conversionSeed?.order.id,
      // س305 (D-308): شريحة التسعير المختارة بالترويسة — سجلُّ المستند
      // أيَّ شريحة سعّرته (جهة البيع حصراً — الشراء null دوماً) بلا أي
      // أثر حسابي (الأسطر أسعارها لقطاتها كما كانت دائماً).
      priceTierId: _kind.isSalesSide ? _tierId : null,
      narration:
          _narration.text.trim().isEmpty ? null : _narration.text.trim(),
      lines: lines,
    );
  }

  // ═══ F-164: تنبيه حد الائتمان — «البائع يرى ويقرر» (رسالة لا منع) ═══

  /// فحص السقف قبل الترحيل — نطاقه الصادق: **بيع آجل** (طرف بلا صندوق)
  /// لطرف له سقف معرف. فالشراء ذمّتُنا على المورد لا ائتمانُ عميل،
  /// والنقدي لا ذمة له، والمسودة لا تولد ذمة أصلاً. الرصيد من تقرير
  /// الذمم ذاته (منبع س-105/D-106 الواحد — لا حساب موازٍ).
  Future<_CreditWarning?> _creditLimitWarning(InvoiceDraft draft) async {
    if (draft.kind != InvoiceKind.sale) return null;
    if (draft.partyId == null || draft.cashBoxId != null) return null;
    Party? party;
    for (final p in _parties) {
      if (p.id == draft.partyId) party = p;
    }
    if (party == null || party.creditLimitBaseMinor == null) return null;
    final rows = await widget.db.receivablesPayablesReport();
    var net = 0;
    for (final r in rows) {
      if (r.partyId == party.id) {
        net = r.direction == PartyBalanceDirection.theyOweUs
            ? r.amountMinor
            : -r.amountMinor;
      }
    }
    // الإجمالي بمحرك المجال النقي ذاته — الرقم المُخزَّن لاحقاً حرفاً
    // (بالخصم الموزع ومكافئ الأساس) لا تقديرٌ موازٍ له.
    final totals = computeInvoiceTotals(draft);
    final excess = creditLimitExcessBaseMinor(
      creditLimitBaseMinor: party.creditLimitBaseMinor,
      netDebitBaseMinor: net,
      invoiceTotalBaseMinor: totals.totalBaseMinor,
    );
    if (excess == null) return null;
    return _CreditWarning(
      partyName: party.name,
      limitMinor: party.creditLimitBaseMinor!,
      netAfterMinor: net + totals.totalBaseMinor,
      excessMinor: excess,
    );
  }

  /// نافذة الرسالة: الأرقام كلها معروضة (الحصيلة والسقف والفائض) —
  /// و«حفظ على أي حال» مفتاحٌ صريح بالقرار، والرجوع يترك النموذج كما هو.
  Future<bool> _confirmCreditLimit(_CreditWarning w) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:  Text(S.creditLimitExceededTitle),
        content: Text(
          S.creditLimitExceededBody(w.partyName, formatMinorAmount(w.netAfterMinor), formatMinorAmount(w.limitMinor), formatMinorAmount(w.excessMinor)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:  Text(S.backToEdit),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:  Text(S.saveAnyway),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  Future<void> _save({required bool post}) async {
    if (_busy) return;
    final draft = _buildDraft();
    // الحرس الأول بالواجهة — مدقق البنية النقي ذاته الذي يمسك المحرك
    // فتُعرض الأخطاء العربية ذاتها مرتين متسقتين لا اختلافَ بينهما.
    final structure = validateInvoiceDraftStructure(draft);
    if (structure.isNotEmpty) {
      // D-288 (س272): الأخطاء الموحدة — لا بطاقة صامتة بأعلى النموذج
      // (شكوى المالك: «تظهر رسالة الخطأ في أعلى الشاشة وهي غير مرئية،
      // أكرر الضغط دون استجابة») بل إشعار قرب الزر يسمّي السبب ووسم
      // الحقل تحت نفسه والكشف التلقائي إلى أوله.
      _applySaveErrors(structure);
      return;
    }
    // F-164: تنبيه حد الائتمان عند الترحيل حصراً — المسودة لا تولد ذمة
    // أصلاً، والرسالة لا منع: «البائع يرى ويقرر» (الوجه اللين، س2).
    if (post) {
      final warning = await _creditLimitWarning(draft);
      if (warning != null) {
        if (!mounted) return;
        final proceed = await _confirmCreditLimit(warning);
        if (!proceed) return; // «رجوع للتعديل» — لا كتابة ولا انشغال
      }
    }
    setState(() {
      _busy = true;
    });
    try {
      final id = await widget.db.createInvoiceDraft(draft);
      if (post) {
        await widget.db.postInvoice(id);
      } else if (_session != null) {
        // س164: حدث هوية المنشئ على كل مسودة (كانت تقديم المعلقات
        // س101) — تدقيقٌ وبوابةُ فصل الأيدي لا شرطُ حفظ: فشلُه لا
        // يُفشل المسودة المحفوظة أصلاً (المسودة هي المستند)، والترحيل
        // يتحقق بحالة الفاتورة لا بحدثه — والغائب «غير معروف» صادق
        // والبوابة تحكمه.
        try {
          await widget.db.recordInvoiceSubmission(id,
              userId: _session!.user.id,
              userName: _session!.user.name,
              roleName: _session!.role.name);
        } catch (e) {
          await dqLog(widget.db, e, context: 'invoice.submission');
        }
      }
      if (!mounted) return;
      // س119: الترحيل يعيد معرف الفاتورة كي يفتح أمرَ الطباعة بنسختَيه
      // عند المنادي، والمسودة والإرسال للاعتماد يعيدان true كالقائم.
      Navigator.of(context).pop(post ? id : true);
    } on InvoiceValidationException catch (e) {
      await dqLog(widget.db, e, context: 'invoice.save');
      if (!mounted) return;
      // D-288: أخطاء المحرك بالإشعار الموحد كذلك — الزر لا يفشل
      // صامتاً أبداً — ن-78 (م10): ومبالغها بلسان عملتيها.
      setState(() => _busy = false);
      showSaveErrorsBar(
          context,
          [
            for (final err in e.errors)
              describeInvoiceValidationError(err,
                  doc: _messageCurrencyOf(draft.currencyId),
                  base: _baseMessageCurrency)
          ]);
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.save');
      if (!mounted) return;
      setState(() => _busy = false);
      showSaveErrorsBar(context, ['$e${dqTag(e)}']);
    }
  }

  /// D-288 (س272): تطبيق أخطاء الحفظ — الإشعار يسمّي أولها ويلحق
  /// عدد البقية، وكل خطأ يوسم حقل نفسه (الرأس أو سطره)، والكشف
  /// التلقائي إلى أول حقل موسوم (بحسب ترتيب الأخطاء ذاته).
  void _applySaveErrors(List<InvoiceValidationError> errors) {
    // ن-78 (م10): مبالغ الرسائل بلسان عملتي المستند والأساس.
    final texts = [
      for (final e in errors)
        describeInvoiceValidationError(e,
            doc: _messageCurrencyOf(_currencyId),
            base: _baseMessageCurrency)
    ];
    final ordered = <GlobalKey<State<StatefulWidget>>>[];
    setState(() {
      _dateError = null;
      _dueError = null;
      _partyError = null;
      _boxError = null;
      _fxError = null;
      for (final l in _lines) {
        l.qtyError = null;
        l.priceError = null;
        l.descError = null;
      }
      for (var i = 0; i < errors.length; i++) {
        final e = errors[i];
        final t = texts[i];
        if (e is InvoiceDateInvalid) {
          _dateError = t;
          ordered.add(_dateKey);
        } else if (e is InvoiceDueDateInvalid) {
          // ن-54 (م8-4): خطأ الاستحقاق بحقله — مرساة التنبيهات.
          _dueError = t;
          ordered.add(_dueKey);
        } else if (e is InvoiceMissingPaymentSide) {
          if (_isCash) {
            _boxError = t;
            ordered.add(_boxKey);
          } else {
            _partyError = t;
            ordered.add(_partyKey);
          }
        } else if (e is InvoiceFxRateInvalid) {
          _fxError = t;
          ordered.add(_fxKey);
        } else if (e is InvoiceLineQtyInvalid) {
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].qtyError = t;
            ordered.add(_lines[idx].lineKey);
          }
        } else if (e is InvoiceLineQtyAboveCeiling) {
          // ن-70 (م8-4): سقف الكمية بحقل كميته — بعين أخيه السالب.
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].qtyError = t;
            ordered.add(_lines[idx].lineKey);
          }
        } else if (e is InvoiceLinePriceAboveCeiling) {
          // ن-70 (م8-4): سقف السعر بحقل سعره — بعين أخيه السالب.
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].priceError = t;
            ordered.add(_lines[idx].lineKey);
          }
        } else if (e is InvoiceFreeLinePriceRequired) {
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].priceError = t;
            ordered.add(_lines[idx].lineKey);
          }
        } else if (e is InvoiceLinePriceInvalid) {
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].priceError = t;
            ordered.add(_lines[idx].lineKey);
          }
        } else if (e is InvoiceLineDescriptionRequired) {
          final idx = e.lineIndex;
          if (idx >= 0 && idx < _lines.length) {
            _lines[idx].descError = t;
            ordered.add(_lines[idx].lineKey);
          }
        }
        // ما سوى ذلك (لا أسطر، والصفر الإجمالي، والخصم الكلي،
        // والعملة، وأخطاء المجاميع) بالإشعار وحده — لا حقل له بعينه.
      }
    });
    showSaveErrorsBar(context, texts);
    if (ordered.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) revealFirstInvalid(ordered);
      });
    }
  }

  /// س123: عنوان النموذج — المبذّر من أمر يُعرف بعنوانه «فاتورة من
  /// أمر رقمها» فيرى المالك سياقه لا نموذجاً يتما، والحر فاتورة جديدة.
  String get _editTitle => widget.conversionSeed == null
      // د3 (توحيد الشريط العلوي): النوع بلسان الشريط — «فاتورة بيع
      // — جديد» بنادِ العائلات الموحد (نمط ordersNewBadge للطلبات والعروض).
      ? S.invoiceNewBadge(_kind.label)
      : S.invoiceFromOrder(widget.conversionSeed!.order.number);

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(_editTitle)),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final showFx = _currencyId != 1;
    // س251/D-280 — حماية الفقدان: المغادرة بمحتوى غير محفوظ تُوقف على
    // نافذة القرار («متابعة التحرير» أو «تجاهل والمغادرة») — والحفظ
    // الناجح يغلق بمساره المباشر فلا يمر بالبوابة (pop لا maybePop).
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
      appBar: AppBar(title: Text(_editTitle)),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          // م06 التكيفي لويندوز (س205): العريض يتوسّط بعرضه الأقصى
          // والضيّق بهامشه الأساسي كما كان حرفاً.
          : ListView(
              padding: EdgeInsets.symmetric(
                  horizontal: diqqahAdaptiveHorizontalMargin(context),
                  vertical: 12),
              children: [
                // D-288 (س272): لا بطاقة أخطاء علوية بعد اليوم — شكوى
                // المالك حرفاً: «أضغط مثلاً حفظ وترحيل ... فتظهر رسالة
                // الخطأ في أعلى الشاشة وهي غير مرئية، أكرر الضغط دون
                // استجابة للتنفيذ» — فالإشعار الآن أسفل الشاشة قرب
                // موضع الضغط يسمّي السبب، وكل حقل ناقص موسوم تحت نفسه،
                // والكشف التلقائي ينقل إلى أوله (_applySaveErrors).
                // عزل الإدخال (س-163/D-161): لا مبدّل نوع بالنموذج حصراً —
                // النوع من زر الدخول (بلاطة الرئيسية ثم ورقة الأرشيف —
                // س202) فلا انزلاق جهة بعد كتابة الأسطر، وعلة س-113
                // (الطرف القديم بعد تبديل الجهة) زالت بزوال التبديل ذاته،
                // والتعبئة الآلية والترحيل تلتزم نوع الدخول من أول سطر.
                Builder(builder: (laneContext) {
                  final lane = invoiceKindLane(laneContext, _kind);
                  // لافتة النوع بزوقه الدلالي (س186): الأصل معبأ والمردود
                  // مخطط الإطار بلا تعبئة — وزواياها 12 كالبطاقات سواء
                  // (س248/D-271: كانت حادة صفراً خرقاً لقاعدة حواف 12
                  // فصُححت بأمر المالك «هذا خرق مباشر لقاعدة التوحيد»).
                  return Card(
                    color: lane.bg,
                    shape: lane.outlined
                        ? RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: lane.border))
                        : null,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Icon(invoiceKindIcon(_kind), color: lane.fg),
                      title: Text(_kind.label,
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: lane.fg)),
                    ),
                  );
                }),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: _dateKey,
                        controller: _date,
                        keyboardType: TextInputType.datetime,
                        decoration: InputDecoration(
                            // D-288: النجمة للإلزامي بلون النص نفسه.
                            // D-291 (س273): التسمية قصيرة فلا تلتف بنصف
                            // العرض — والصيغة انتقلت إلى التلميح.
                            label: requiredLabel(S.dateLabel),
                            hintText: S.dateFormatHint,
                            errorText: _dateError,
                            suffixIcon:
                                calendarPickerSuffix(context, _date)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: _dueKey,
                        controller: _due,
                        keyboardType: TextInputType.datetime,
                        decoration: InputDecoration(
                            labelText: S.dueDateOptional,
                            errorText: _dueError,
                            suffixIcon:
                                calendarPickerSuffix(context, _due)),
                      ),
                    ),
                  ],
                ),
                // D-288 (س272 — طريقة الدفع بتصميم قابل للتوسع، بكلمة
                // المالك «أوافقك على طريقة الدفع من أجل التوسع مستقبلاً»):
                // التسمية الصريحة «طريقة الدفع» وقيمتها قائمة خيارات
                // قابلة للزيادة (بطاقة/حوالة/شيك بكلمته لاحقاً) لا مبدّل
                // نقدية ضمني — والتخزين القائم (صندوق = نقد، بلا صندوق
                // وطرف = آجل) لا يمس حرفاً في هذه الدفعة، فالتوسع
                // المستقبلي يضيف خياراً بعموده حين يبنيه بقراره.
                DropdownButtonFormField<bool>(
                  initialValue: _isCash,
                  decoration:  InputDecoration(
                      labelText: S.paymentMethodLabel),
                  items:  [
                    DropdownMenuItem<bool>(value: true, child: Text(S.cashOption)),
                    DropdownMenuItem<bool>(value: false, child: Text(S.creditOption)),
                  ],
                  onChanged: (value) => setState(() => _isCash = value ?? true),
                ),
                if (_isCash) ...[
                  DropdownButtonFormField<int>(
                    key: _boxKey,
                    initialValue: _boxId,
                    decoration:  InputDecoration(
                        label: requiredLabel(S.cashBoxLabel),
                        errorText: _boxError),
                    items: [
                      for (final b in _boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId,
                            child: Text('${b.name} (${b.currencyCode})')),
                    ],
                    onChanged: (value) => setState(() => _boxId = value),
                  ),
                  // س-106 (D-106): الرصيد الآن من تقرير الصناديق ذاته —
                  // يرى البائع قبل الحفظ أن الصندوق لا يكفي، بلا جداول
                  // جديدة ولا تخزين (روح D-088/D-089).
                  if (_boxOf(_boxId) != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        S.balanceNow(formatMinorAmount(_boxOf(_boxId)!.balanceBaseMinor), kBaseCurrencySymbol),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                ] else ...[
                  // اقتراح «الأكثر تداولاً» (F-146/D-183): رقاقة قبول
                  // بضغطة فوق القائمة — والقائمة تبقى يدوية كاملة،
                  // والاقتراح من المرحّل خلال آخر 90 يوماً لا قرار.
                  // (س272: اقتراحٌ واحد استباقي باقٍ بعقده — ليس ترتيب
                  // نتائج بحث فلا تمسه D-283 التي تنسخ «الأكثر تداولاً»
                  // من الترتيب حصراً بلسان المالك «لا أفضل فكرة الأكثر
                  // تداولاً لا في الأطراف ولا الأصناف» على الترتيب.)
                  if (_partyId == null && _mostActivePartyId != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: ActionChip(
                          avatar: const Icon(Icons.tips_and_updates_outlined,
                              size: 18),
                          label: Text(
                              S.suggestionMostUsed(_partyName(_mostActivePartyId!) ?? '')),
                          onPressed: () {
                            setState(
                                () => _partyId = _mostActivePartyId);
                            _reloadLastPrices();
                          },
                        ),
                      ),
                    ),
                  // D-285 (س272): حقل الطرف القابل للكتابة — تصفية فورية
                  // أثناء الكتابة بالتطبيع العربي القائم (PartySearchFields)
                  // وترتيب الإعدادات الموحد و«عرض الكل» بمنتقي ملء
                  // الشاشة والإضافة الفورية آخر الصفوف (استنساخ شكوى
                  // المالك: حقل الطرف كان قائمة منسدلة بلا كتابة).
                  KeyedSubtree(
                    key: _partyKey,
                    child: PartySearchField(
                      parties: _sideParties,
                      selected: _partyOf(_partyId),
                      order: _searchOrder,
                      label: _kind.isSalesSide
                          ? S.customerNeedsParty
                          : S.supplierNeedsParty,
                      requiredField: true,
                      errorText: _partyError,
                      onSelected: (p) {
                        setState(() => _partyId = p.id);
                        // إعادة تحميل آخر الأسعار للطرف الجديد (F-146).
                        _reloadLastPrices();
                      },
                      onCleared: () {
                        setState(() => _partyId = null);
                        _reloadLastPrices();
                      },
                      onQuickCreate: _quickCreateParty,
                    ),
                  ),
                ],
                // م10 نموذج الفاتورة (س205 — الدفعة الثالثة من فحص
                // الواجهات وفق M3): حقول الرأس المزدوجة بنمط التاريخ
                // والاستحقاق القائم (صفاً عمودين) — فالنموذج الطويل
                // المتراكَم رأسياً يُختصر نصفَ ارتفاعه بلا مساس بأي
                // لسان ولا فحص؛ والصف والنقدية بطاقة رأسه كما هي.
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _warehouseId,
                        decoration:  InputDecoration(
                            labelText:
                                S.warehouseForGoods),
                        items: [
                          for (final w in _warehouses)
                            DropdownMenuItem<int>(
                                value: w.id, child: Text(w.name)),
                        ],
                        onChanged: (value) {
                          setState(() => _warehouseId = value);
                          _reloadStock();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _currencyId,
                        decoration:  InputDecoration(
                            labelText: S.documentCurrency),
                        items: [
                          for (final c in _currencies)
                            DropdownMenuItem<int>(
                                value: c.id,
                                child: Text('${c.code} ${c.name}')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _currencyId = value ?? 1;
                          });
                          _prefillFxFromLedger(_currencyId);
                        },
                      ),
                    ),
                  ],
                ),
                // س305 (الموجة 6 الدفعة 3/ج — D-308): شريحة التسعير
                // بترويسة الفاتورة — جهة البيع حصراً (الشراء ببطاقته
                // لا شريحة له) وبلا شرائح معرّفة أصلاً يخفى المنتقي
                // (عرف D-306: الصدق بالعرض) — والافتراض من الإعدادات
                // عند الفتح والتبديل يعيد تسعير أسطر الأصناف كلها.
                if (_kind.isSalesSide && _priceTiers.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: DropdownButtonFormField<int?>(
                      key: const ValueKey('invoice_price_tier'),
                      initialValue: _tierId,
                      isExpanded: true,
                      decoration: InputDecoration(
                          labelText: S.invoicePriceTierLabel),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(S.invoiceNoPriceTier),
                        ),
                        for (final tr in _priceTiers)
                          DropdownMenuItem<int?>(
                            value: tr.id,
                            // د4 (س312): الافتراضية بلسان «افتراضي»
                            // بدل نسبتها — والبقية بنسبتها.
                            child: Text(tr.id == _tierDefaultId
                                ? '${tr.name} ${S.priceTierDefaultBadge}'
                                : '${tr.name} ${formatPercentRate(tr.rate100)}%'),
                          ),
                      ],
                      onChanged: (v) => _switchTier(v),
                    ),
                  ),
                // م10 (س205): لقطة الصرف وأصل المردود جنباً إلى جنب
                // حين يحضران معاً — وواحدُهما حاضر فهو بعرضه الكامل.
                Row(
                  children: [
                    if (showFx)
                      Expanded(
                        child: TextField(
                          key: _fxKey,
                          controller: _fxRate,
                          keyboardType: TextInputType.number,
                          // س418: إدخال إنساني عشري بست خانات (15000.5)
                          // كشاشة العملات — لا المكبَّر بفواصل.
                          inputFormatters: [
                            MoneyInputFormatter(
                                minorUnits: fxRateMinorDigits)
                          ],
                          decoration:  InputDecoration(
                              labelText:
                                  S.exchangeRateScaleHint,
                              errorText: _fxError),
                        ),
                      ),
                    if (showFx && _kind.isReturn)
                      const SizedBox(width: 8),
                    if (_kind.isReturn)
                      Expanded(
                        child: TextField(
                          controller: _original,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          // س206 (تصويب الجولة #404 — علّة س205 الموروثة):
                          // const InputDecoration لا تحتمل نداء توقيع
                          // الحالة _openReturnPicker (invalid_constant
                          // بعمود 42 كشفه المحلل على أول دفع للدفعة) —
                          // فالـconst مرفوع عن التزيين وحده والأيقونة
                          // الثابتة ولسان الزر باقيان بلا مساس بالسلوك.
                          decoration: InputDecoration(
                            // D-253 (س244 — نسخ س-05/س-11/F-056):
                            // الأصل اختياري للمردود — والمنتقي طرف الحقل
                            // بابٌ مساعد لا شرط دخول.
                            labelText:
                                S.originInvoiceIdOptional,
                            // م04 منتقي المردود (س205): زر المنتقي طرفي
                            // الحقل — فتح أصل المردود من سجله لا كتابة
                            // معرفه يدوياً، واليدوي خيار ثانٍ باقٍ حرفاً
                            // (عرف م02: اليدوي خيار ثانٍ).
                            suffixIcon: IconButton(
                              tooltip: S.returnPicker,
                              icon: const Icon(Icons.fact_check_outlined),
                              onPressed: _openReturnPicker,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                // س-110 (D-109): خصم الفاتورة في التذييل إلى جانب المجاميع
                // — بلفظ المالك «الخصم في التذييل» — فالقراءة الطبيعية:
                // المجموع ← الخصم ← الصافي، والمدققات كما هي.
                TextField(
                  controller: _narration,
                  decoration:  InputDecoration(
                      labelText: S.descriptionOptional),
                ),
                const SizedBox(height: 12),
                Text(S.linesBaseUnitOnly,
                    style: Theme.of(context).textTheme.titleMedium),
                for (var i = 0; i < _lines.length; i++) _lineCard(i),
                // D-284 (س272): بوابتا الإضافة جنباً إلى جنب — «إضافة
                // سطر» (سطر فارغ واحد) و«اختيار أصناف متعددة» (المنتقي
                // ملء الشاشة باب الصبّ الجماعي الذي كان للبحث السريع
                // الملغى — عقد س225/D-274 باقٍ حرفاً ببابه الجديد).
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: _addLineFocused,
                      icon: const Icon(Icons.add),
                      label:  Text(S.addLine),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      key: const ValueKey('multi_item_pick_button'),
                      onPressed: _openMultiPick,
                      icon: const Icon(Icons.grid_view_outlined),
                      label:  Text(S.multiItemPick),
                    ),
                  ],
                ),
                // س-110 (D-109): حقل الخصم إلى جانب بطاقة المجاميع في
                // التذييل — وله نمطان منذ س275 (D-298 — بجواب المالك
                // «يجب إتاحة خصم الفاتورة بالنسبة وبالمبلغ»): زرا
                // اختيار دائريان داخل سطر الخصم نفسه منذ س276 (D-301 —
                // بطلبه «أريد وضع زري الاختيار في سطر الخصم نفسه»):
                // الحقل يفتح السطر وزراه بتسميتيه تقلبان النمط
                // والقيمة تترجم بينهما فلا تضيع، والمكتوب بالمبلغ
                // يُقيَّد بالمبلغ حرفاً (المعروض مطابق المؤزر).
                // س-117 (D-112): الفاصلة العشرية مقبولة حتى خانتين
                // (3.5% مثال المالك) — ولا تناقض مع منع فواصل الألوف
                // عن النسب فهما فاصلتان مختلفتان (D-102 قائم: النسبة
                // بلا فواصل ألوف والمبلغ بها).
                //
                // D-284 (س272): خانة البحث السريع المستقلة أُلغيت بكلمة
                // المالك («أريد دمج خصائصه كاملة في حقل إدخال الصنف»)
                // — البحث بالاسم والكود والباركود والرمز الكامل يجلب
                // الصنف والمسح بكاميرا الجوال: كله الآن في حقل السطر
                // نفسه (ItemSearchField) ومنتقاه ملء الشاشة — فما بعد
                // البنود نظيف لا خانة عائمة.
                // D-301 (س276): زرا الاختيار في سطر الخصم نفسه — النسبة
                // أول ما يُقرأ ثم المبلغ بتسميته (D-298 قائم حرفاً:
                // الترجمة بين النمطين فلا يضيع ما كتب المالك) — والسلف
                // RadioGroup يدير الاختيار (لا معاملات مهجرة).
                RadioGroup<_DiscountMode>(
                  groupValue: _discountMode,
                  onChanged: (mode) {
                    if (mode == null) return;
                    setState(() => _switchDiscountMode(mode));
                  },
                  child: Row(
                    key: const ValueKey('discount_mode_switch'),
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('discount_field'),
                          controller: _discount,
                          keyboardType: _discountMode == _DiscountMode.rate
                              ? const TextInputType.numberWithOptions(
                                  decimal: true)
                              : TextInputType.number,
                          inputFormatters: [
                            if (_discountMode == _DiscountMode.rate)
                              const PercentDecimalInputFormatter()
                            else
                              const ThousandsSeparatorInputFormatter(),
                          ],
                          decoration: InputDecoration(
                              labelText: _discountMode == _DiscountMode.rate
                                  ? S.invoiceDiscountPercentHint
                                  : S.invoiceDiscountAmountHint),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _DiscountModeRadioButton(
                        key: const ValueKey('discount_mode_rate'),
                        label: S.discountModeRateLabel,
                        value: _DiscountMode.rate,
                        selected: _discountMode == _DiscountMode.rate,
                        onSelected: () => setState(
                            () => _switchDiscountMode(_DiscountMode.rate)),
                      ),
                      const SizedBox(width: 4),
                      _DiscountModeRadioButton(
                        key: const ValueKey('discount_mode_fixed'),
                        label: S.discountModeAmountLabel,
                        value: _DiscountMode.fixed,
                        selected: _discountMode == _DiscountMode.fixed,
                        onSelected: () => setState(
                            () => _switchDiscountMode(_DiscountMode.fixed)),
                      ),
                    ],
                  ),
                ),
                _totalsCard(),
                const SizedBox(height: 8),
                // س164: إفصاح المسودة قبل الحفظ — حفظُها لا يمس
                // المخزون والدفتر والذمة حتى تُرحَّل، وترحيلها بيده
                // من التفاصيل أو بيد من مُنح بوابة ترحيل مسودات
                // الآخرين (إظهار الواقع F-016).
                Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      S.draftExplainer(_reserveEnabled && _kind == InvoiceKind.sale ? S.draftHoldsStockNote : ''),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
                Row(
                  children: [
                    // س164: زرا الحفظ لكل الأدوار — التعليق ملغى فكل
                    // يد ترحّل ما تحفظه فوراً أو تُرجّئه مسودةً
                    // (فصل الأيدي على المحفوظ: ترحيلُه بيده من
                    // التفاصيل أو بيد البوابة).
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _save(post: true),
                        child:  Text(S.saveAndPost),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _save(post: false),
                        child:  Text(S.saveAsDraft),
                      ),
                    ),
                  ],
                ),
              ],
            ),
      ),
    );
  }

  /// سطر معلومات الصنف في قائمة الاختيار (س-108/D-107) — بترتيب
  /// المالك المعتمد حرفاً: «رقم الصنف – الاسم – الكمية – السعر»،
  /// والسعر بنوعه («سعر بيع» في البيع و«سعر شراء» في الشراء) مفصولاً
  /// (D-102)، والمتاح من المستودع المختار لحظياً (D-106).
  String _itemSubtitle(Item it) {
    final minor =
        _kind.isSalesSide ? it.salePriceMinor : it.purchasePriceMinor;
    final priceText =
        minor > 0 ? formatMinorAmount(minor) : S.noPriceYet;
    final priceLabel = _kind.isSalesSide ? S.salePriceLabel : S.purchasePriceLabel;
    final avail = _stockAvail[it.id] ?? 0;
    // التجميعي مخزوني برصيد جاهز (F-034) — فالمتاح عنده «الجاهز»
    // بلفظها، والبضاعة كما هي بحرفها القائم (D-106/س-108).
    final availLabel = it.kind == 'bundle' ? S.availableReady : S.availableLabel;
    // س102: بالإعداد المعتمد وبالبيع حصراً يظهر المحجوز حقيقةً (F-016):
    // «المتاح: 4 (محجوز 6)» — فيعلم البائع لماذا رُفض فوق المتاح،
    // ويعلم المندوب أن فاتورته المعلّقة تحجز فعلاً.
    final rsv = (_reserveEnabled && _kind == InvoiceKind.sale)
        ? (_reservedQty[it.id] ?? 0)
        : 0;
    final availText = rsv > 0
        ? S.availableWithReserved(groupDigits(avail), groupDigits(rsv))
        : groupDigits(avail);
    return it.kind == 'service'
        ? '$priceLabel: $priceText'
        : '$availLabel: $availText · $priceLabel: $priceText';
  }


  // D-284 (س272): اقتراحات الصنف الفورية وEnter وثبوت الأعلى — كلها
  // انتقلت إلى حقل السطر الموحد (ItemSearchField) بتطبيع المجال
  // القائم (ItemSearchFields — الاسم والكود والتصنيف والباركود
  // بالتطبيع العربي) بدل المطابقة الخام الحرفية القديمة، وبترتيب
  // الإعدادات الموحد (D-283) وبسلوك Enter الموحد (الباركود الكامل
  // فالمطابق الوحيد فالمنتقي) — وبلا اقتراحات مسبقة بالفراغ (D-284).

  /// س237: تثبيت الصنف — ينتقل للكمية (وبمسار Enter يجهز سطراً تالياً
  /// إن كان الأخير).
  void _fixItemLine(int index, Item it, {bool prepareNext = false}) {
    final line = _lines[index];
    setState(() {
      line.itemId = it.id;
      line.unitLevelId = null;
      line.itemQuery.clear();
      _fillDefaultPrice(line);
      // س304 (D-307): ضريبة السطر تُبذر بتثبيت صنفه — تخصيصه (D-305)
      // وإلا افتراض المنشأة، لقطةً قابلة للتعديل بعدها.
      _fillDefaultTax(line, it);
    });
    if (prepareNext && index == _lines.length - 1) _addLineFocused();
    FocusScope.of(context).requestFocus(line.qtyFocus);
  }

  // D-286 (س272): نافذتا «الصنف غير الموجود» و«البطاقة السريعة»
  // أُلغيتا — الإضافة الفورية صارت صفاً في لوحة نتائج حقل السطر
  // نفسه («إنشاء «X» صنفاً جديداً» آخر الصفوف دوماً — يظهر بلا نتائج
  // وبوجودها) وتفتح **البطاقة الكاملة** القائمة نفسها معبأة الاسم
  // (بكلمة المالك: «لأن المستخدم كسول وقد لا يعود» — فالبطاقة كاملة
  // أمامه من أول مرة) — والسطر الحر صفاً كذلك إن نافذ خياره.

  Widget _lineCard(int index) {
    final line = _lines[index];
    final unitId = _baseUnitIdOf(line.itemId);
    final unitName =
        unitId == null ? '' : (_unitNames[unitId] ?? '');
    return Card(
      key: line.lineKey,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            // س237 (D-235 — المرحلة ج/حقل الصنف): الكتابة الفورية
            // داخل السطر بالاسم أو الرمز باقتراحات فورية — وEnter يثبت
            // أعلى المطابقات وينتقل للكمية ويجهز سطراً تالياً، والصريح
            // الغائب يفتح نافذة الصنف غير الموجود (خياراتها الثلاثة) —
            // والبحث السريع متعدد الإدراج والباركود كما هما.
            if (line.isFree)
              TextField(
                controller: line.description,
                decoration:  InputDecoration(
                    label: requiredLabel(S.freeLineDescriptionLabel),
                    // د2 (س309): وسم «سطر حر» حامل بيانات حالة لا شرحاً —
                    // انتقل من خانة الشرح (helperText) إلى خانة البيانات
                    // (suffixText) فلا يبقى شرح ثابت داخل الواجهة.
                    suffixText: S.freeLineBadge,
                    errorText: line.descError),
                onSubmitted: (_) =>
                    FocusScope.of(context).requestFocus(line.qtyFocus),
              )
            else if (line.itemId == null)
              // D-284 (س272): حقل الصنف الموحد — بحث بالاسم والكود
              // والتصنيف والباركود بتطبيع المجال القائم (بلا اقتراحات
              // مسبقة بالفراغ — «تستهلك المساحة ولا تقدم فائدة تذكر»
              // بلفظ المالك)، ونتائج مصغرة أثناء الكتابة (خمسة +
              // «عرض الكل» + السطر الحر إن نافذ + الإضافة الفورية
              // آخراً) وEnter الموحد والمنتقي ملء الشاشة للصبّ
              // الجماعي — موحد في البيع والشراء والطلب والعرض
              // (وفاء توحيد D-257 الذي نقصته الطلبات والعروض).
              ItemSearchField(
                controller: line.itemQuery,
                items: _items,
                barcodesByItem: _barcodesByItem,
                order: _searchOrder,
                searchIndex: _itemSearchIndex,
                subtitleOf: _itemSubtitle,
                onSelected: (it, prepareNext) =>
                    _fixItemLine(index, it, prepareNext: prepareNext),
                onMultiSelected: _addItemsToLines,
                onQueryChanged: () => setState(() {}),
                onQuickCreate: (typed) => _quickCreateItemFor(index, typed),
                freeLineAllowed: _freeLineAllowed,
                onFreeLine: (typed) => _makeFreeLine(index, typed),
              )
            else
              InputDecorator(
                decoration: InputDecoration(
                  labelText: S.itemLabel,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: S.changeItemTooltip,
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() {
                      line.itemId = null;
                      line.unitLevelId = null;
                      line.itemQuery.clear();
                    }),
                  ),
                ),
                child: Text(
                  // س237: التسمية المركبة القائمة بترتيب المالك س-108
                  // («الرقم – الاسم – المتاح – السعر» بوسم اللواحق)
                  // — بحد سطرين كما جرت الجولات (لا تفقد معلومة).
                  '${_itemOf(line.itemId)!.sku} ${_itemOf(line.itemId)!.name}'
                  '${_itemOf(line.itemId)!.kind == 'service' ? S.serviceSuffix : _itemOf(line.itemId)!.kind == 'bundle' ? S.assemblySuffix : ''}'
                  ' — ${_itemSubtitle(_itemOf(line.itemId)!)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (line.noteVisible)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: TextField(
                  controller: line.note,
                  decoration:  InputDecoration(
                      labelText: S.lineNoteLabel, isDense: true),
                ),
              ),
            if (line.itemId != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // س-126 (D-118): مصغر الصورة بجوار اسم الصنف فور
                    // اختياره — المشتق المصغر حصراً لا الأصل (أداء
                    // القوائم الطويلة).
                    ItemImageBox(
                      imagePath: _itemOf(line.itemId)?.imageThumb,
                      itemName: _itemOf(line.itemId)!.name,
                      size: 44,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                                _itemSubtitle(_itemOf(line.itemId)!),
                                style:
                                    Theme.of(context).textTheme.bodySmall),
                          ),
                          if (unitName.isNotEmpty)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                  line.unitLevelId == null
                                      ? S.unitBase(unitName)
                                      : S.unitWithFactor(_levelNameById[line.unitLevelId] ?? '', _factorOfLevel(line.unitLevelId!)),
                                  style: Theme.of(context).textTheme.bodySmall),
                            ),
                          if (line.unitLevelId != null &&
                              _parsed(line.qty) > 0)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                // س-10 (السير الموثق 06): السعر يُدخل لوحدة
                                // الاختيار مع عرض مكافئ الأساسية — والفرق
                                // الحي بonChanged (درس س79).
                                S.equivalentInBase(groupDigits(_parsed(line.qty) * _factorOfLevel(line.unitLevelId!)), unitName),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            // D-299 (س275): إجمالي السطر مقرّ السحبة — سحب
                            // واحد من اليمين إلى اليسار عليه يكشف ربح السطر
                            // المكتوم كشفاً صلباً صاعداً ورفع الإصبع
                            // يبقيه ثلاث ثوانٍ للقراءة ثم يخفيه (D-302) —
                            // وبلا ربح معروف يبقى الإجمالي وحده كما كان.
                            child: _lineTotalWithProfitReveal(
                              line,
                              Text(
                                // س-120 (D-115): إجمالي السطر لحظياً — الكمية × السعر
                                // − خصم السطر، ويتجدد مع كل ضغطة (مستمعو الحقول أعلاه).
                                // س245 (D-262 — عملة الحركة بكل مكان): رمز
                                // عملة المستند بجوار المبلغ فلا رقم يتيم.
                                S.lineTotal(
                                    '${formatMinorAmount(_lineGrossMinor(line))}'
                                    '${_docSymbol.isEmpty ? '' : ' $_docSymbol'}'),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (line.itemId != null &&
                _levelsOfItem(line.itemId).isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: DropdownButtonFormField<int?>(
                  // س-10 (الدفعة 30): قائمة الوحدة — الأساسية ومستوياها،
                  // واختيار المستوى يعبّئ سعره ويظهر المكافئ اللحظي.
                  initialValue: line.unitLevelId,
                  isExpanded: true,
                  decoration:  InputDecoration(labelText: S.unitLabel),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(
                          S.baseUnitSuffix(_unitNames[_baseUnitIdOf(line.itemId)] ?? S.baseLabel)),
                    ),
                    for (final lv in _levelsOfItem(line.itemId))
                      DropdownMenuItem<int?>(
                        value: lv.id,
                        child: Text('${lv.name} ×${lv.factor}'),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    line.unitLevelId = value;
                    _fillLevelPrice(line);
                  }),
                ),
              ),
            Row(
              children: [
                Expanded(
                  // س-109 (D-110): Enter ينقل للحقل التالي، وTab/السهم
                  // السفلي يضيفان بنداً جديداً بلا قفزة خارج البطاقة.
                  child: KeyboardAddLine(
                    onAdd: _addLineFocused,
                    child: TextField(
                      controller: line.qty,
                      focusNode: line.qtyFocus,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        // الكميات من أهل الفواصل أيضاً (تنبيه المالك:
                        // «الفاصلة أيضاً تشمل الكميات والمبالغ»).
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: InputDecoration(
                        // D-288: النجمة للإلزامي بلون النص نفسه.
                        label: requiredLabel(S.quantityLabel),
                        errorText: line.qtyError,
                        // س-10: الكمية بوحدة الاختيار حينها — واسمها على
                        // الحقل ليُدخل بها لا بالأساسية.
                        helperText: line.unitLevelId == null
                            ? null
                            : S.inUnit(_levelNameById[line.unitLevelId] ?? ''),
                      ),
                      onSubmitted: (_) => FocusScope.of(context)
                          .requestFocus(line.priceFocus),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: KeyboardAddLine(
                    onAdd: _addLineFocused,
                    child: TextField(
                      controller: line.price,
                      focusNode: line.priceFocus,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration: InputDecoration(
                        labelText: S.unitPriceMinorUnit,
                        errorText: line.priceError,
                        // F-146/D-183 → D-287/D-293: وسم مصدر السعر
                        // (المُقترض بالخيار أو المختار من قائمة الأسعار)
                        // يُرى لا يُخفى، ويصمت بأول تعديل بشري فالرقم
                        // بعده رقمه هو.
                        helperText: line.priceSource,
                        helperMaxLines: 2,
                      ),
                      onChanged: (_) {
                        if (line.priceSource != null) {
                          setState(() => line.priceSource = null);
                        }
                      },
                      onSubmitted: (_) => FocusScope.of(context)
                          .requestFocus(line.discountFocus),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: KeyboardAddLine(
                    onAdd: _addLineFocused,
                    child: TextField(
                      controller: line.discount,
                      focusNode: line.discountFocus,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        ThousandsSeparatorInputFormatter(),
                      ],
                      decoration:  InputDecoration(
                          labelText: S.lineDiscountOptional),
                      onSubmitted: (_) {
                        if (!_taxActive) {
                          _addLineFocused();
                          return;
                        }
                        FocusScope.of(context)
                            .requestFocus(line.taxFocus);
                      },
                    ),
                  ),
                ),
                // س304 (الموجة 6 الدفعة 3/ب — D-307): معدل السطر
                // ضريبته — يظهر متى عُرّفت نسبة واحدة (وبلا نسب
                // معرّفة يخفى فالسطر صفر كالقائم — D-306) — نص عشري
                // كالخصم (3.5 = 3.5%) تعبّأ من الصنف عند تثبيته.
                if (_taxActive)
                  Expanded(
                    child: KeyboardAddLine(
                      onAdd: _addLineFocused,
                      child: TextField(
                        controller: line.tax,
                        focusNode: line.taxFocus,
                        keyboardType: TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          const PercentDecimalInputFormatter(),
                        ],
                        decoration: InputDecoration(
                          labelText: S.lineTaxRateOptional,
                          helperText: line.taxSource,
                        ),
                        // س304: وسم مصدر البذرة يصمت بأول تعديل بشري
                        // فالرقم بعده رقمه هو (عرف مصدر السعر F-146).
                        onChanged: (_) {
                          if (line.taxSource != null) {
                            setState(() => line.taxSource = null);
                          }
                        },
                        onSubmitted: (_) => _addLineFocused(),
                      ),
                    ),
                  ),
                // س237 (D-235): ملاحظة السطر — حقل صغير قابل
                // للتوسيع (خيار سياسات البيع).
                if (_lineNotesEnabled)
                  IconButton(
                    tooltip: S.lineNoteLabel,
                    icon: Icon(line.noteVisible
                        ? Icons.sticky_note_2
                        : Icons.sticky_note_2_outlined),
                    onPressed: () => setState(
                        () => line.noteVisible = !line.noteVisible),
                  ),
                IconButton(
                  tooltip: S.deleteLine,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _lines.length <= 1
                      ? null
                      : () => setState(() {
                            _lines[index].dispose();
                            _lines.removeAt(index);
                          }),
                ),
              ],
            ),
            // D-287 (س272) وD-296 (س275 — بلفظ المالك: «أما أن نعرض
            // أسعار البيع كلها تحت السطر فهذا قتل للشاشة وهدر للوظيفة
            // التي وضعت لأجلها» فيعود سقف «آخر ثلاثة» ناسخاً فتح D-293):
            // تحت حقل السعر بلسان الصف — آخر ثلاثة أسعار «كمية · سعر ·
            // تاريخ» بالترتيب المحاسبي (الكمية سابقة) والأحدث أولاً،
            // السعر بلون النص الأساسي شبه عريض والكمية والتاريخ بلون
            // ثانوي أضعف مقروء (تمييز لا إخفاء) — والنقر يختار السعر
            // صراحة بلسان مصدره. وبلا طرف لا قائمة (بكلمته: «الفاتورة
            // بدون طرف بدون تاريخ للأسعار») وبلا سجل كذلك — وأما التاريخ
            // كله بلا سقف فأساسٌ لاحتساب أسعار الشراء (D-296) لا للعرض
            // — وأما ربح السطر فمكتوم منذ D-299 (س275) يكشفه سحبٌ واحد
            // من اليمين إلى اليسار على إجمالي السطر ذاته (SwipeReveal).
            ..._priceHistoryBlock(line),
          ],
        ),
      ),
    );
  }

  /// D-294 (س274) وD-296 وD-299 (س275) وD-300 (س276 — بجواب المالك
  /// على تجربة 0.308 «أعرض أربعة أرقام: حسب التكلفة الوسطي/آخر شراء/
  /// أعلى شراء/أدنى شراء»): إجمالي السطر مقرّ السحبة — سحب واحد من
  /// اليمين إلى اليسار عليه يكشف ربح السطر المكتوم على الأسس الأربعة
  /// («حسب كذا: X ل.س - P٪» بكل أساس — مقدار الربح وهامشه على صافي
  /// بيع السطر) كشفاً صلباً صاعداً ورفعه يبقيه ثلاث ثوانٍ للقراءة
  /// ثم يخفيه (SwipeReveal — D-302): أسس تكلفة الشراء الأربعة (متوسط التاريخ كله وقيمة
  /// آخر شراء وأقصاه وأدناه — D-300) فسعر البطاقة عند غيابها مشتقة
  /// لوحدة السطر مقابل سعر سطره، والربح التقديري بينهما بالمجال النقي
  /// — قراءة لحظية لا قيد ولا تخزين، مكتومة افتراضاً لا تُعلنها شجرة
  /// الدلالة — وبلا مصدر معروف (لا كمية ولا سعر موجب ولا تكلفة) لا
  /// كاشف فالإجمالي وحده كما كان (لا تخمين ولا صفر أعمى — D-294
  /// بحرفه)، والمشتريات والمردود جهة تكلفة لا ربح فيها فلا كاشف بها
  /// البتة.
  Widget _lineTotalWithProfitReveal(_LineUi line, Widget total) {
    if (_kind != InvoiceKind.sale) return total;
    // س386 (IS-7 — جانب الصلاحية): أسرار التكلفة والهامش ببوابة
    // «التقارير المالية» كالقوائم المالية المحروسة بها — فالبائع
    // والمندوب لا كاشف بأسطرهم، والجلسة الخالية تمر بعرفها (س332
    // — الجهاز الواحد بلا أبواب)، والباقون كالحقيقة المحاسبية.
    // (معالجة عملة الهامش محجوزة لجلسة الدولرة — قسم 7-3 بالسجل.)
    if (_session != null && !_session!.canSeeFinancialReports) {
      return total;
    }
    final bases = _lineCostBasesMinor(line);
    final price = _parsed(line.price);
    final qty = _parsed(line.qty);
    if (bases == null || price <= 0 || qty <= 0) return total;
    final net = _lineGrossMinor(line);
    final rows = [
      for (final e in _basisEntries(bases))
        if (e.$2 != null && e.$2! > 0)
          _profitBasisRowText(
              e.$1,
              estimatedLineProfitMinor(
                  lineGrossMinor: net, qty: qty, unitCostMinor: e.$2!),
              net,
              // س303 (D-312): أساس الآلية السارية — عريض تمييزاً.
              active: e.$1 == _costMechanism.storageKey)
    ];
    if (rows.isEmpty) return total;
    return SwipeReveal(
      key: ValueKey('line_total_${line.itemId}'),
      revealKey: ValueKey('line_profit_${line.itemId}'),
      reveal: _profitRevealColumn(S.lineProfitCaption, rows),
      child: total,
    );
  }

  /// س276 (D-300): تسمية الأسس الأربعة بمفاتيحها الثابتة.
  String _basisLabel(String key) => switch (key) {
        'avg' => S.profitBasisAverageLabel,
        'last' => S.profitBasisLastPurchaseLabel,
        'high' => S.profitBasisHighestPurchaseLabel,
        _ => S.profitBasisLowestPurchaseLabel,
      };

  /// س276 (D-300 — بصيغة المالك «الربح = صافي سعر البيع (سعر البيع −
  /// الخصم) − الكلفة»): صف أساس واحد «حسب كذا: X ل.س - P٪» — مقدار
  /// الربح وهامشه على صافي البيع المحسوب بالمجال النقي
  /// (estimatedProfitMarginRate100) — وبلا صافي بيع موجب فالمقدار وحده
  /// (لا قسمة على صفر ولا صفر أعمى)، والسالب خسارة برقمها الصادق —
  /// وس303 (D-312): أساس الآلية السارية **عريضٌ تمييزاً** (أساسُ
  /// الكلفة المعتمدة وقت العرض — جواب س280 النافذ) والأسس الأربعة
  /// كلها معروضة بحرف D-300.
  Text _profitBasisRowText(String key, int profit, int netSaleMinor,
      {bool active = false}) {
    final margin = estimatedProfitMarginRate100(
        profitMinor: profit, netSaleMinor: netSaleMinor);
    return Text(
      key: ValueKey('profit_basis_$key'),
      margin == null
          ? S.profitByBasisAmountOnly(
              _basisLabel(key), formatMinorAmount(profit))
          : S.profitByBasisRow(_basisLabel(key),
              formatMinorAmount(profit), _percentText(margin)),
      style: TextStyle(
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: 13,
          fontWeight: active ? FontWeight.w700 : null),
    );
  }

  /// س276 (D-300): عمود الكشف — ترويسة المقرّ تسمّي المعروض (ربح
  /// السطر/ربح الفاتورة التقديري) وتحتها صفوف الأسس الأربعة بترتيب
  /// جواب المالك — وس303 (D-310/D-312): سطر الآلية السارية من
  /// الإعدادات تحت الترويسة (الكلفة مشتقة حية فأساس آليتها السارية
  /// وقت العرض هو المعتمد — الجديد بعد التغيير بلا إعادة حساب)،
  /// والكاشف دائماً بعتامة صفر خارج شجرة الدلالة
  /// (SwipeReveal/ExcludeSemantics) فلا يعلنه قارئ الشاشة.
  Widget _profitRevealColumn(String caption, List<Widget> rows) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            caption,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
          Text(
            key: const ValueKey('profit_mechanism_note'),
            S.profitActiveMechanismNote(costMechanismLabel(_costMechanism)),
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12),
          ),
          ...rows,
        ],
      );

  /// D-287 (س272) وD-296 (س275): كتلة أسعار الطرف — آخر ثلاثة أسعار
  /// للصنف مع هذا الطرف (الأحدث أولاً — سقف العرض عاد بلفظ المالك
  /// «قتل للشاشة وهدر للوظيفة التي وضعت لأجلها»)، أو قائمة فارغة حين
  /// لا تُعرض (بلا طرف أو بلا سجل — بكلمة المالك: «الفاتورة بدون طرف
  /// بدون تاريخ للأسعار»).
  List<Widget> _priceHistoryBlock(_LineUi line) {
    if (_partyId == null || line.itemId == null) return const [];
    final list = _lastPrices[line.itemId];
    if (list == null || list.isEmpty) return const [];
    final secondary = Theme.of(context).colorScheme.onSurfaceVariant;
    final primary = Theme.of(context).colorScheme.onSurface;
    return [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(S.priceHistoryCaption,
            style: Theme.of(context).textTheme.bodySmall),
      ),
      for (var i = 0; i < list.length; i++)
        InkWell(
          key: ValueKey('price_history_${line.itemId}_$i'),
          borderRadius: BorderRadius.circular(6),
          onTap: () {
            final p = list[i];
            setState(() {
              line.price.text = groupDigits(p.priceMinor);
              line.priceSource = S.lastPriceWithParty(
                  _partyName(_partyId) ?? S.partyLabel, p.docLabel);
            });
          },
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              children: [
                Text(groupDigits(list[i].qty),
                    style: TextStyle(
                        color: secondary,
                        fontSize: 13)),
                const Text(' · '),
                Text(formatMinorAmount(list[i].priceMinor),
                    style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
                Text(' · ${list[i].date}',
                    style: TextStyle(
                        color: secondary, fontSize: 13)),
              ],
            ),
          ),
        ),
    ];
  }


  /// المجاميع اللحظية بحساب المجال ذاته (computeInvoiceTotals) — تظهر
  /// حين تكتمل المدخلات فترى الإجمالي قبل الحفظ، وصمتها لا خطأ.
  ///
  /// س204 (م01 مرحلته الأولى — عناوين المبالغ ومعاينات «تعادل»):
  /// كل مبلغ بعنوانه الظاهر (عنوان صغير وقيمة كبيرة — نمط M3)،
  /// والإجمالي بأبرز دور مطبعي، والعملة برمزها المعتمد (س50/6)،
  /// والتعادل بالأساسية بغير عملة الأساس حصراً (س-159/D-157) بقيمة
  /// totalBaseMinor المحسوبة بالمجال ذاته لا إعادة حساب في العرض.
  /// D-294 (س274) وD-296 وD-299 (س275) وD-300 (س276 — بجواب المالك
  /// «والأمر نفسه للفاتورة كاملة»): إجمالي الفاتورة مقرّ السحبة —
  /// سحب واحد من اليمين إلى اليسار عليه يكشف ربح الفاتورة التقديري
  /// المكتوم على الأسس الأربعة كشفاً صلباً صاعداً ورفعه يبقيه ثلاث
  /// ثوانٍ للقراءة ثم يخفيه (D-302 — SwipeReveal): لكل أساس مجموع أرباح
  /// أسطر البيع ذات الصنف
  /// بسعر موجب، بصيغة المالك «الربح = صافي سعر البيع (سعر البيع − الخصم)
  /// − الكلفة» — فصافي السطر نصيبه من خصم الفاتورة (netDocMinor
  /// بالمحرك ذاته computeInvoiceTotals فلا توزيع مكرر) — قراءة محسوبة
  /// من أسس التاريخ الأربعة فالبطاقة احتياطاً (D-296/D-300) لا رقم
  /// محفوظ، وبلا سطر بربح معروف لأي أساس لا كاشف (لا صفر أعمى ولا
  /// تخمين سعر شراء غائب — D-294 بحرفه) — والمشتريات والمردود جهة
  /// تكلفة لا ربح فيها فإجماليها بلا كاشف البتة.
  Widget _invoiceTotalWithProfitReveal(Widget total, InvoiceTotals totals) {
    if (_kind != InvoiceKind.sale) return total;
    // س386 (IS-7 — جانب الصلاحية): البوابة ذاتها على كشف إجمالي
    // الفاتورة — أسرار التكلفة لا تُجزّأ باباً دون باب.
    if (_session != null && !_session!.canSeeFinancialReports) {
      return total;
    }
    final active = _draftLineUis().toList();
    final profitByKey = <String, int>{};
    final netByKey = <String, int>{};
    for (var i = 0; i < active.length; i++) {
      final line = active[i];
      final qty = _parsed(line.qty);
      final price = _parsed(line.price);
      if (qty <= 0 || price <= 0) continue;
      final bases = _lineCostBasesMinor(line);
      if (bases == null) continue;
      final netDoc = totals.lines[i].netDocMinor;
      for (final e in _basisEntries(bases)) {
        if (e.$2 == null || e.$2! <= 0) continue;
        profitByKey[e.$1] =
            (profitByKey[e.$1] ?? 0) + (netDoc - qty * e.$2!);
        netByKey[e.$1] = (netByKey[e.$1] ?? 0) + netDoc;
      }
    }
    if (profitByKey.isEmpty) return total;
    final rows = [
      for (final key in const ['avg', 'last', 'high', 'low'])
        if (profitByKey.containsKey(key))
          _profitBasisRowText(key, profitByKey[key]!, netByKey[key]!,
              // س303 (D-312): أساس الآلية السارية — عريض تمييزاً.
              active: key == _costMechanism.storageKey)
    ];
    return SwipeReveal(
      key: const ValueKey('invoice_total'),
      revealKey: const ValueKey('invoice_estimated_profit'),
      reveal: _profitRevealColumn(S.invoiceProfitCaption, rows),
      child: total,
    );
  }

  Widget _totalsCard() {
    try {
      final totals = computeInvoiceTotals(_buildDraft());
      final docMatches =
          _currencies.where((c) => c.id == _currencyId).toList();
      final docSymbol =
          docMatches.isEmpty ? '' : currencySymbol(docMatches.first.code);
      final showBase = _currencyId != 1;
      final labelStyle = Theme.of(context)
          .textTheme
          .bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
      return Card(
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.sumLabel, style: labelStyle),
                        Text(
                          '${formatMinorAmount(totals.subtotalDocMinor)} $docSymbol',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(S.discountLabel, style: labelStyle),
                        Text(
                          '${formatMinorAmount(totals.discountDocMinor)} $docSymbol',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // س304 (الموجة 6 الدفعة 3/ب — D-314): ضريبة المستند
              // بجملته سطر ثالث في المجاميع — والإجمالي المستحق بعدها
              // (الصافي + الضريبة) — وبلا ضريبة يخفى السطر فالمعروض
              // كالقائم حرفاً.
              if (totals.taxDocMinor != 0) ...[
                Text(S.taxLabel, style: labelStyle),
                Text(
                  '${formatMinorAmount(totals.taxDocMinor)} $docSymbol',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
              ],
              Text(S.totalLabel, style: labelStyle),
              // D-299 (س275) وD-300 (س276): إجمالي الفاتورة مقرّ
              // السحبة — سحب واحد من اليمين إلى اليسار عليه يكشف ربح
              // الفاتورة التقديري المكتوم على الأسس الأربعة كشفاً صلباً
              // صاعداً ورفع الإصبع يبقيه ثلاث ثوانٍ (SwipeReveal — D-302)
              // — وبلا ربح معروف يبقى
              // الإجمالي وحده كما كان (D-294 كذلك).
              _invoiceTotalWithProfitReveal(
                Text(
                  '${formatMinorAmount(totals.totalDocMinor)} $docSymbol',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                totals,
              ),
              if (showBase)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    S.equalsInBase(formatMinorAmount(totals.totalBaseMinor), kBaseCurrencySymbol),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }
}
