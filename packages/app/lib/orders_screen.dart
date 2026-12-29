import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dart:async' show Timer;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'dq_log.dart';
import 'session.dart';
import 'app_theme.dart';
import 'adaptive.dart';
// D-255 (الموجة 5 س299): شل سطح المكتب المزدوج — Master-Detail.
import 'desktop_shell.dart';
import 'delivery_summary.dart';
import 'doc_bar.dart';
import 'input_formatters.dart';
import 'invoices_screen.dart';
// س272: موجة توحيد البحث والاختيار (D-284..D-288).
import 'form_feedback.dart' show requiredLabel, showSaveErrorsBar;
import 'item_search_field.dart';
import 'party_search_field.dart';
import 'items_screen.dart' show ItemEditScreen;
import 'parties_screen.dart' show PartyEditScreen;
import 'document_line_card.dart';
import 'money_field.dart' show MoneyInputFormatter, setAmountMinor;
// س272: موجة توحيد البحث والاختيار (D-284..D-288).
// س272: موجة توحيد البحث والاختيار (D-284..D-288).
// س272: موجة توحيد البحث والاختيار (D-284..D-288).
import 'date_picker.dart';
import 'context_menu.dart';
import 'print_service.dart';
import 'share_flow.dart';
// س223: الحد المتدرج الموحد لقوائم المستندات (المتبقي من د5).
import 'list_display.dart';
import 'empty_state.dart';
import 'filter_sheet.dart';
import 'form_guard.dart';
import 'l10n/app_strings.dart';

// الأجزاء أدناه تكمل هذه المكتبة (نقل حرفي — الخطوة 8-ب):
// كل جزء وحدة متماسكة، والفصل تنظيمي فقط فالخصوصية والمفاتيح كما هي.
part 'order_detail.part.dart';
part 'order_edit.part.dart';


/// طلبات البيع والشراء — الواجهة (س123 — الدفعة الثانية لتفعيل الطلبات
/// بنفس أمر المالك الحرفي «أريد تفعيل طلبات البيع والشراء»).
///
/// الأساس الكامل س121 (ترحيلة v27 والمجال والتخزين وحرسا التحويل على
/// الفواتير — 09 §18) والواجهة هنا تستهلكه لا تعيد بناءه: القائمة
/// بفلتري الاتجاه والحالة، والنموذج مسودةَ الأمر (الترقيم لحظة التأكيد
/// حصراً — 07 §1.9)، والتفصيل بأفعاله محروسِة بآلة الحالات (مسودة
/// فتأكيد أو إلغاء أو حذف، ومؤكد فتحويل أو إغلاق أو إلغاء، والنهائي
/// لا فعل عليه)، والتحويل النافذ يفتح نموذج الفاتورة معبأً بالمتبقي
/// من الأمر بأسعاره المرجعية فتخرج الفاتورة مرجعةً لأمرها
/// (`invoices.order_id`) بلا سطر يتجاوز متبقاه — والحرسان طبقة طبقة
/// (الواجهة تعطل ما انتقاله مرفوض والتخزين يرفض ما خالفه).
///
/// الحدود الصادقة الموثقة س121 باقية: الأمر لا يُقيد ولا يحرك مخزوناً
/// أبداً — الفاتورة وحدها المستند المالي، والأسعار على الأمر مرجعية
/// وقت الأمر لا إلزامية، والتحويل يبذر النموذج بالمكافئ الأساسي ووحدة
/// الإدخال للواجهة تختار — لا اقتران مستوى تعبئة في التحويل الآني.
///
/// ═══ ألسنة العرض المشتركة ═══

/// تسمية الاتجاه من قيمته التخزينية — والقيمة التالفة لسان نائب لا
/// استثناء في قراءة عرضية.
String orderDirectionLabelOf(String storageValue) {
  for (final d in OrderDirection.values) {
    if (d.storageValue == storageValue) return d.label;
  }
  return S.ordersTitleNarrow;
}

/// تسمية الحالة من قيمتها التخزينية (نمط move_detail الموثق v19:
/// القيم إنجليزية والعرض بترجمتها).
String orderStateLabelOf(String storageValue) {
  for (final s in OrderState.values) {
    if (s.storageValue == storageValue) return s.label;
  }
  return storageValue;
}

/// زوق حالة الأمر (D-251 — تحييد الأحمر/الأخضر من شارات الحالة):
/// مسودة محايدة باهتة (التزام غير معلن)، مؤكدة انتباه أزرق (التزام
/// معلن — والأزرق ليس من الأحمر/الأخضر المحجوزَين للخلايا المالية)،
/// ومغلقة وملغاة محايدتان — **النص يفرّق والحالة ليست هوية الوثيقة**
/// (كانتا إيجابياً وسلبياً بس186 فنُسخ توظيفهما بD-251).
DiqqahLane orderStateLaneOf(BuildContext context, String storageValue) {
  final lanes = diqqahLanesOf(context);
  switch (storageValue) {
    case 'confirmed':
      return lanes.attention;
    default:
      return lanes.neutral;
  }
}

/// نص خط التحقق النقي للعرض — الواجهة وحدها تقرر الصياغة (فصل المجال
/// عن العرض، نمط describeInvoiceValidationError في اللسان لا الموضع:
/// المجال النقي لا يعرف شيئاً عن حزم فوقه بعرف F-010).
String orderValidationErrorText(OrderValidationError e) {
  switch (e.runtimeType) {
    case OrderLinesRequired:
      return S.ordersLinesEmpty;
    case OrderPartyRequired:
      return S.ordersPartyRequired;
    case OrderQtyInvalid:
      return S.ordersLineQtyInvalid((e as OrderQtyInvalid).lineIndex);
    case OrderTransitionInvalid:
      final t = e as OrderTransitionInvalid;
      return S.ordersTransitionInvalid(t.from.label, t.to.label);
    case OrderCloseIncomplete:
      // الرمز DQ-0706 للسجل والمرجع لا نص المستخدم (س204 — م03).
      return S.ordersCloseBlockedByRemaining;
    // ن-75 (س358): لا إغلاق جزئي بلا تنفيذ — الإلغاء طريق ما لم يُنفّذ.
    case OrderPartialCloseNothingFulfilled:
      return S.ordersPartialCloseNothingFulfilled;
    case OrderNotConvertible:
      return S.ordersConvertNotConfirmed((e as OrderNotConvertible).state.label);
    case OrderFrozen:
      // الرمز DQ-0702 للسجل والمرجع لا نص المستخدم (س204 — م03).
      return S.ordersConfirmedFrozen;
    // ن-74 (م9): التاريخ والسعر والعملة — ألسنة صريحة لا العام.
    case OrderDateInvalid:
      return S.ordersDateInvalid;
    case OrderExpectedDateInvalid:
      return S.ordersExpectedDateInvalid;
    case OrderPriceInvalid:
      return S.ordersLinePriceInvalid((e as OrderPriceInvalid).lineIndex);
    case OrderPriceAboveCeiling:
      return S.ordersLinePriceAboveCeiling(
          (e as OrderPriceAboveCeiling).lineIndex);
    case OrderCurrencyInvalid:
      return S.ordersCurrencyInvalid;
    // س421 (ب — ترحيلة v56): لسان خطأ اللقطة — عين الفاتورة (D-082).
    case OrderFxRateInvalid:
      return S.ordersFxRateInvalid;
    default:
      return S.ordersValidatorRejected;
  }
}

/// ألسنة أخطاء مدقق الطلبات دفعةً — للعرض في بطاقة الأخطاء بالنموذج.
List<String> orderValidationErrorsText(OrderValidationException e) =>
    [for (final err in e.errors) orderValidationErrorText(err)];

/// عَلَم أمر بيع أو شراء بلون اتجاهه — عرف بطاقة الفواتير (البيع
/// يميناً بلون اللافتة) والشراء بآخره.
IconData orderDirectionIconOf(String storageValue) =>
    storageValue == OrderDirection.purchase.storageValue
        ? Icons.shopping_cart_outlined
        : Icons.local_mall_outlined;

/// تسمية الأمر في القائمة والطباعة — المرقّم برقمه والمسودة بنادِها
/// (لا رقم يُصدر بلا أمر مؤكد مكتوب — 07 §1.9).
String orderDisplayLabel(OrderListRow o) {
  final dir = orderDirectionLabelOf(o.direction);
  return o.number.isEmpty ? S.ordersDraft(dir) : S.ordersDocAndNumber(dir, o.number);
}

/// ═══ الطباعة — مستند الأمر (س123) ═══
///
/// الأمر وثيقة التزام تشغيلية فتُطبع بأسعاره المرجعية مع إفصاح صريح
/// بأن الفاتورة هي المستند المالي — كي لا تدور الورقة بين الأيدي
/// وثيقةً محاسبية وهي ليست (عرف ترويسة نسخة أمين المستودع س119).
/// القياس A5 طولي عرف الفواتير والسندات (D-101) وقالب القياسات
/// س119 خاص بالفواتير حصراً — أمر الطباعة هنا ثابت الافتراض.

/// صفوف جدول الأمر للمطبوع — منسقة نصاً هنا فالاختبار النقي يقرأها
/// بلا بايتات، والطباعة تمررها للبنّاء العام كما هي.
List<List<String>> orderPdfRows({
  required List<OrderLineRow> lines,
  required Map<int, String> unitNames,
  required Map<int, String> levelNames,
  required int currencyMinorUnits,
}) {
  final rows = <List<String>>[];
  for (var i = 0; i < lines.length; i++) {
    final l = lines[i];
    final unitLabel = l.unitLevelId == null
        ? (unitNames[l.unitId] ?? '')
        : (levelNames[l.unitLevelId] ?? '');
    final priceText = l.unitPriceMinor > 0
        ? formatMoneyMinor(l.unitPriceMinor, currencyMinorUnits)
        : '—';
    final valueText = l.unitPriceMinor > 0
        ? formatMoneyMinor(l.qty * l.unitPriceMinor, currencyMinorUnits)
        : '—';
    rows.add([
      '${i + 1}',
      '${l.itemSku ?? ''} ${l.itemName ?? ''}'.trim(),
      unitLabel,
      groupDigits(l.qty),
      priceText,
      valueText,
    ]);
  }
  return rows;
}

/// توليد PDF مستند الأمر — عنوان بلسان الأمر (المرقّم برقمه والمسودة
/// بنادِها) وترويسة معرفاته وجدول أسطره وخاتمة الكميات المجمعة
/// بوحداتها (جمع وحدات مختلفة ممنوع — درس ميزانية السحب س119).
Future<Uint8List> buildOrderPdf({
  DiqqahDatabase? db,
  required OrderListRow head,
  required List<OrderLineRow> lines,
  required Map<int, String> unitNames,
  required Map<int, String> levelNames,
  required int currencyMinorUnits,
  String? warehouseName,
}) async {
  final dir = orderDirectionLabelOf(head.direction);
  final title = head.number.isEmpty ? S.ordersDraft(dir) : S.ordersDocAndNumber(dir, head.number);
  final headerPairs = <(String, String)>[
    (S.partyLabel, head.partyName ?? '—'),
    (S.dateLabel, head.orderDate),
    if (head.expectedDate != null && head.expectedDate!.isNotEmpty)
      (S.ordersExpectedDelivery, head.expectedDate!),
    (S.vouchersStatusLabel, orderStateLabelOf(head.state)),
    if (warehouseName != null) (S.stockCountWarehouseLabel, warehouseName),
  ];
  final qtyByUnit = quantitiesByUnit([
    for (final l in lines)
      (
        l.qty,
        l.unitLevelId == null
            ? (unitNames[l.unitId] ?? S.stockCountBaseUnit)
            : (levelNames[l.unitLevelId] ?? S.stockCountBaseUnit)
      ),
  ]);
  return buildDocumentPdf(
    db: db,
    title: title,
    headerPairs: headerPairs,
    columns:       [
      S.ordersUnitAbbr,
      S.printItemCol,
      S.stockDocsUnitCol,
      S.printQtyCol,
      S.ordersRefPriceLabel,
      S.ordersLineValue,
    ],
    rows: orderPdfRows(
        lines: lines,
        unitNames: unitNames,
        levelNames: levelNames,
        currencyMinorUnits: currencyMinorUnits),
    footerPairs: [
      (S.ordersLinesCount, '${lines.length}'),
      if (qtyByUnit.isNotEmpty)
        (S.ordersQtyTotal, groupedQuantitiesText(qtyByUnit)),
      (S.ordersPricesSection, S.ordersPricingNote),
    ],
    format: resolvePageFormat(docKind: 'invoice'),
  );
}

/// ═══ شاشة القائمة ═══

/// شاشة طلبات البيع والشراء — القائمة بفلتري الاتجاه والحالة (حرسا
/// التخزين listOrders نفسُهما) وبطاقة كل أمر بمعرفاته وحالته، والنقر
/// يفتح التفصيل بأفعاله. الفتح من بلاطة الرئيسية خلف صلاحية «orders»
/// («طلبات الشراء والبيع» — المفتاح جاهز بالصلاحيات منذ اليوم الأول
/// F-080) كما أخواتها من الشاشات.
class OrdersScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// س245 (D-261 — «اليوم» الافتراض بكلمة المالك في سجلات الفواتير
  /// والطلبات وعروض الأسعار): مدى التاريخ عند افتتاح السجل — الافتراض
  /// «اليوم»، وnull الصريح يعني المدى الفارغ (القائمة الكاملة) — عقد
  /// الفواتير ذاته فالسجلان توأمان.
  final DiqqahRangePreset? initialDatePreset;

  const OrdersScreen(
      {super.key,
      required this.db,
      this.initialDatePreset = DiqqahRangePreset.today});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  /// س408 (ج-1 — كتالوق §6): أزرار الكتابة تختفي من واجهة دور
  /// القراءة فقط (الآلية المزدوجة — والمحرك يرفض الكتابة وحده):
  /// زر إنشاء هذا السطح يغيب لصاحب الدور القارئ.
  /// س409 (ج-2): وزيادة — فعل الإنشاء الفعّال (الدور + الاستثناء)
  /// تدرجه: من لا يملك إنشاء الوحدة لا يرى زره (المحرك يرفضه
  /// وحده — الآلية المزدوجة).
  late final Future<bool> _writesBlocked = loadSession(widget.db)
      .then((s) =>
          (s?.isReadOnly ?? false) ||
          !(s?.allowsAction('orders', kOrdersCreateKey) ?? true));


  /// فلترا القائمة — القيمة التخزينية وnull الكل (عرف فلتر الأرشيف).
  OrderDirection? _direction;
  OrderState? _state;

  /// D-273 (س250 — سجل الطلبات توأم سجل الفواتير بعقد الشريط العلوي
  /// ذاته: توحيد D-257): عدسة البحث تقيم حقل البحث مكان العنوان
  /// (الإغلاق يمسح الكلمة فلا يبقى شرط تصفية خفي) — والبحث رشحُ عرض
  /// بالطرف والرقم بتطبيع المجال (نمط أرشيف الفواتير حرفاً).
  final TextEditingController _search = TextEditingController();
  String _appliedQuery = '';
  Timer? _applyDebounce;
  bool _searchOpen = false;

  /// D-273: لقطة السذاجة الأولى — المدى وفلترا الاتجاه والحالة عند
  /// الافتتاح — يُحاسب عليها عدّاد القُمع (الانحراف عنها يصعد والمسح
  /// ينزل إلى صفره) فالافتراض «اليوم» ليس فلتراً نشطاً.
  late final String _initialFrom;
  late final String _initialTo;

  /// D-273: مفتاح شريط المدى داخل ورقة القُمع — مسح الفلاتر الشامل
  /// يفرغه بمفتاحه (clear) فلا تكرار تحميل.
  final GlobalKey<DiqqahInstantRangeBarState> _rangeBarKey =
      GlobalKey<DiqqahInstantRangeBarState>();

  static final List<(OrderDirection?, String)> _directionChoices = [
    (null, S.ordersAllDirections),
    (OrderDirection.sale, OrderDirection.sale.label),
    (OrderDirection.purchase, OrderDirection.purchase.label),
  ];

  static final List<(OrderState?, String)> _stateChoices = [
    (null, S.vouchersAllStatuses),
    (OrderState.draft, OrderState.draft.label),
    (OrderState.confirmed, OrderState.confirmed.label),
    (OrderState.closed, OrderState.closed.label),
    (OrderState.cancelled, OrderState.cancelled.label),
  ];

  Future<List<OrderListRow>>? _rows;

  /// د3 (توحيد الشريط العلوي): صفوف العرض الحية بعد رشح البحث —
  /// قراءة تمكين زر مشاركة السجل بالشريط (نمط أرشيف الفواتير حرفاً).
  List<OrderListRow>? _listRows;
  bool _rowsEmptyBeforeBuild = true;

  /// س242 (D-252 — تجربة سطر الملخص): أزواج (كمية، وحدة) لكل أمر
  /// محمّل — تُجلب مع الشحنة ذاتها باستعلام واحد فلا استعلام لكل صف،
  /// وتُسند قبل إكمال المستقبل فتظهر مع أول بناء للقائمة (بلا setState
  /// إضافي — إكمال المستقبل ذاته يجدد البناء).
  Map<int, List<(int, String)>> _qtyPairs = const {};

  /// س223 — الحد المتدرج لأرشيف الطلبات (المتبقي من د5 بنمط
  /// list_display.dart): شحنة [kListDisplayPageSize] صفّاً ثم توسيع
  /// بضغطة ويصفر مع كل استعلام جديد فالفلتر المنعش يبدأ من أعلى
  /// القائمة.
  int _displayLimit = kListDisplayPageSize;

  /// D-255 (الموجة 5 س299 — شل سطح المكتب المزدوج): معرف الأمر
  /// المختار بلوحة التفاصيل على العريض — null قبل أول اختيار (بديل
  /// الفراغ بلسانه) والاختيار يستبدل اللوحة فوراً بلا شاشة منبثقة —
  /// وعند الحد وأدنه لا قيمة له (المسار القائم شاشةً كاملة كما كان).
  int? _desktopDetailId;

  /// س245 (D-261): حقلا المدى — يملآن «اليوم» عند الافتتاح ويمسحهما
  /// «مخصص» المستخدم بتحريرهما.
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();

  @override
  void initState() {
    super.initState();
    // س245 (D-261): «اليوم» الافتراض — قبل أول تحميل فأول قائمة تصل
    // محكومة به (نمط سجل الفواتير حرفاً).
    if (widget.initialDatePreset != null) {
      final (f, t) =
          diqqahRangeShortcutDates(widget.initialDatePreset!);
      _from.text = f;
      _to.text = t;
    }
    // D-273 (س250): لقطة السذاجة الأولى بعد ملء الافتراض — عدّاد القُمع
    // يحاسب الانحراف عنها فلا يعدّ الافتراض فلتراً نشطاً.
    _initialFrom = _from.text;
    _initialTo = _to.text;
    // D-273: البحث يستمع للكتابة فيطبقها بتأخير قصير (نمط الفواتير).
    _search.addListener(_onSearchTyped);
    _reload();
  }

  @override
  void dispose() {
    _applyDebounce?.cancel();
    _from.dispose();
    _to.dispose();
    _search.dispose();
    super.dispose();
  }

  /// D-273: الكتابة بالبحث — تأخير قصير ثم التحميل (ديبونس بلا ضغطة).
  void _onSearchTyped() {
    _applyDebounce?.cancel();
    _applyDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      _reload();
    });
  }

  /// D-273: إغلاق العدسة — يمسح الكلمة فلا يبقى شرط تصفية خفي ويلغي
  /// الديبونس المعلق ويطبق الفراغ فوره.
  void _closeSearch() {
    setState(() => _searchOpen = false);
    _search.clear();
    _applyDebounce?.cancel();
    _reload();
  }

  /// D-273: مطابقة صف الأرشيف بالبحث — الطرف والرقم بتطبيع المجال
  /// (نمط أرشيف الفواتير حرفاً: عرضٌ حصر لا مساس بالاستعلام).
  static bool _matchesQuery(OrderListRow row, String query) {
    final q = normalizeArabicForSearch(query);
    return normalizeArabicForSearch(row.partyName ?? '').contains(q) ||
        normalizeArabicForSearch(row.number).contains(q);
  }

  /// D-273: اختصار المدى الحالي — للتلوين الصادق عند فتح ورقة القُمع.
  DiqqahRangePreset? get _currentRangePreset {
    final f = _from.text.trim();
    final t = _to.text.trim();
    for (final p in const [
      DiqqahRangePreset.today,
      DiqqahRangePreset.yesterday,
      DiqqahRangePreset.last7Days,
      DiqqahRangePreset.thisMonth,
      DiqqahRangePreset.lastMonth,
    ]) {
      final (pf, pt) = diqqahRangeShortcutDates(p);
      if (f == pf && t == pt) return p;
    }
    return null;
  }

  /// D-273: عدّاد الفلاتر النشطة على القُمع — المدى والاتجاه والحالة
  /// (البحث للعدسة لا القُمع) — يصعد بمدى أو فلتر وينزل بالمسح الشامل.
  int get _activeFilterCount {
    var n = 0;
    if (_from.text.trim() != _initialFrom || _to.text.trim() != _initialTo) {
      n++;
    }
    if (_direction != null) n++;
    if (_state != null) n++;
    return n;
  }

  /// D-273: مسح الفلاتر الشامل — البحث والمدى والاتجاه والحالة إلى
  /// سذاجتها الأولى ثم تحميل واحد (عقد موحد بين السجلات الثلاثة).
  void _clearFilters() {
    // D-273 (س250): الإلغاء بعد المسح — فلا عودة متأخرة بعد الضغطة.
    _search.clear();
    _applyDebounce?.cancel();
    _rangeBarKey.currentState?.clear();
    setState(() {
      _direction = null;
      _state = null;
    });
    _reload();
  }

  /// D-273 (س250): ورقة القُمع الموحدة — السجل توأم سجلّي الفواتير
  /// وعروض الأسعار بعقد الورقة ذاته: المدى بشريطه القائم والاتجاه
  /// والحالة رقائق أيقونة+لسان لحظية بلا زر تطبيق، و«مسح الفلاتر»
  /// بالقاع (يمسح ويغلق).
  Future<void> _openFilterSheet() {
    return showDiqqahFilterSheet(
      context: context,
      title: Text(S.filtersAction),
      rangeBar: DiqqahInstantRangeBar(
        key: _rangeBarKey,
        from: _from,
        to: _to,
        onReload: _reload,
        initialPreset: widget.initialDatePreset,
        selectedPreset: _currentRangePreset,
        presets: const [
          DiqqahRangePreset.today,
          DiqqahRangePreset.yesterday,
          DiqqahRangePreset.last7Days,
          DiqqahRangePreset.thisMonth,
          DiqqahRangePreset.lastMonth,
        ],
      ),
      sectionsBuilder: () => [
        DiqqahFilterSection(
          keyName: 'direction',
          label: S.printOrientation,
          selected: _direction,
          choices: [
            for (final (v, label) in _directionChoices)
              DiqqahFilterChoice(
                value: v,
                label: label,
                icon: v == null
                    ? Icons.all_inclusive_outlined
                    : (v == OrderDirection.sale
                        ? Icons.north_east_outlined
                        : Icons.south_west_outlined),
                keyName: v?.storageValue ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _direction = v as OrderDirection?);
            _reload();
          },
        ),
        DiqqahFilterSection(
          keyName: 'state',
          label: S.vouchersStatusLabel,
          selected: _state,
          choices: [
            for (final (v, label) in _stateChoices)
              DiqqahFilterChoice(
                value: v,
                label: label,
                icon: v == null
                    ? Icons.all_inclusive_outlined
                    : Icons.description_outlined,
                keyName: v?.storageValue ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _state = v as OrderState?);
            _reload();
          },
        ),
      ],
      onClear: _clearFilters,
    );
  }

  void _reload() {
    setState(() {
      // س223: استعلام جديد فالحد المتدرج يصفر — البدء من أعلى القائمة.
      _displayLimit = kListDisplayPageSize;
      // D-273: البحث المكتوب يُطبّق لحظة إعادة التحميل حصراً.
      _appliedQuery = _search.text.trim();
      _rows = () async {
        final rows = await widget.db.listOrders(
          direction: _direction,
          state: _state,
          // س245 (D-261): مدى التاريخ بمعاملي التخزين الجديدين —
          // والفاسد يرمي بلسان مدقق التقارير داخل الـFuture (D-077).
          dateFrom: _from.text.trim(),
          dateTo: _to.text.trim(),
        );
        // س242/D-252: أزواج الكميات للشحنة كلها باستعلام واحد — قبل
        // إكمال المستقبل فتُقرأ البطاقات أول ظهور للقائمة.
        _qtyPairs = rows.isEmpty
            ? const {}
            : await widget.db
                .orderQtyPairsByOrder([for (final r in rows) r.id]);
        // عرف الفشل المغلق: القائمة الفارغة «لا أوامر بعد» لا صمت شاشة.
        return rows;
      }();
    });
  }

  /// د3 (توحيد الشريط العلوي — مشاركة أرشيف الطلبات الناقصة): مسار
  /// المشاركة الموحد بعقد أرشيف الفواتير (D-258/D-257/D-313) — الصيغة
  /// (PDF أو CSV أو أكسل) فالنطاق (المعروض بصفحه أو نتيجة الفلاتر
  /// كاملة أو كل السجلات) فالوجهة — وصورة السجل صورة عرض القائمة
  /// ذاتها (النوع والرقم والتاريخ والطرف والحالة وعدد الأسطر).
  static List<String> get _archiveColumns => [
    S.typeLabel,
    S.numberLabel,
    S.dateLabel,
    S.partyLabel,
    S.statusLabel,
    S.ordersLinesCount,
  ];

  static List<List<String>> _archiveRows(List<OrderListRow> rows) => [
        for (final o in rows)
          [
            orderDirectionLabelOf(o.direction),
            o.number.isEmpty ? '—' : o.number,
            o.orderDate,
            o.partyName ?? '—',
            orderStateLabelOf(o.state),
            '${o.linesCount}',
          ],
      ];

  /// د3: نطاق التصدير بعرف أرشيف الفواتير (D-313): المعروض بصفحه،
  /// ونتيجة الفلاتر والمدى والبحث السارية كاملة، وكل السجلات بلا مدى.
  Future<List<OrderListRow>> _shareScopeRows(DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.displayed:
        return listDisplayPage(_listRows ?? const <OrderListRow>[],
            limit: _displayLimit);
      case DiqqahShareScope.filtered:
        return _listRows ?? const <OrderListRow>[];
      case DiqqahShareScope.allRecords:
        return await widget.db.listOrders();
    }
  }

  Future<void> _shareList() async {
    final rows = _listRows;
    if (rows == null || rows.isEmpty) return;
    if (!mounted) return;
    await showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: S.ordersLogPdf,
      csvName: S.ordersLogCsv,
      excelName: S.ordersLogXlsx,
      logContext: 'order.archive_share',
      scopes: DiqqahShareScope.values,
      buildPdf: (scope) async {
        final scoped = await _shareScopeRows(scope);
        return buildDocumentPdf(
          db: widget.db,
          title: S.ordersLog,
          headerPairs: const [],
          columns: _archiveColumns,
          rows: _archiveRows(scoped),
          footerPairs: [
            (S.ordersCount, '${scoped.length}'),
          ],
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _shareScopeRows(scope);
        // ن-91 (م10): الفاصل من الإعدادات.
        return buildCsvSnapshot(
          title: S.ordersLog,
          columns: _archiveColumns,
          // ن-45 (س322): الطرف (3) عمود اسم حر — تعطيل بادئات المعادلات.
          textColumns: const [false, false, false, true, false, false],
          rows: _archiveRows(scoped),
          footer: [(S.ordersCount, '${scoped.length}')],
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _shareScopeRows(scope);
        return buildXlsxSnapshot(
          title: S.ordersLog,
          columns: _archiveColumns,
          rows: _archiveRows(scoped),
          footer: [(S.ordersCount, '${scoped.length}')],
        );
      },
    );
  }

  /// فتح نموذج أمر جديد — الاتجاه يُختار من ورقة سفلية بنمط بطاقة
  /// الفواتير («اختر النوع بالضغط لا قائمة انتقاء») ثم يثبت بالنموذج
  /// فلا مبدّل اتجاه داخلي (عزل الإدخال س-163).
  Future<void> _newOrder() async {
    final direction = await showModalBottomSheet<OrderDirection>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
                  Padding(
              padding: EdgeInsets.all(12),
              child: Text(S.ordersNewPickDirection),
            ),
            ListTile(
              leading: const Icon(Icons.local_mall_outlined),
              title: Text(OrderDirection.sale.label),
              subtitle:       Text(S.ordersSalesCommitment),
              onTap: () => Navigator.of(ctx).pop(OrderDirection.sale),
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart_outlined),
              title: Text(OrderDirection.purchase.label),
              subtitle:
                        Text(S.ordersPurchaseCommitment),
              onTap: () => Navigator.of(ctx).pop(OrderDirection.purchase),
            ),
          ],
        ),
      ),
    );
    if (direction == null || !mounted) return;
    await _openEdit(direction: direction);
  }

  Future<void> _openEdit({
    required OrderDirection direction,
    int? orderId,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
          builder: (_) => OrderEditScreen(
                db: widget.db,
                direction: direction,
                orderId: orderId,
              )),
    );
    if (saved == true) _reload();
  }

  Future<void> _openDetail(int orderId) async {
    // D-255 (الموجة 5 س299 — شل سطح المكتب المزدوج): فوق حد م06 تفتح
    // البطاقةُ تفاصيلَها بلوحة الشل لا بشاشة منبثقة — نص القرار: «الاختيار
    // من القائمة يفتح التفاصيل في اللوحة لا بشاشة منبثقة» — وعنده وأدنه
    // الدفع بشاشة كاملة ثم إنعاش القائمة كما كان حرفاً.
    if (diqqahDesktopShellActive(context)) {
      if (_desktopDetailId == orderId) return;
      setState(() => _desktopDetailId = orderId);
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
          builder: (_) => OrderDetailScreen(db: widget.db, orderId: orderId)),
    );
    // العودة من التفصيل تُحدّث القائمة — الأفعال فيه تغيّر الحالات
    // (تأكيد وإلغاء وإغلاق وتحويل) فتُرى القائمة واقعها بعد العودة.
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    // D-255 (الموجة 5 س299 — شل سطح المكتب المزدوج): فوق حد م06
    // (800) يسكن سجل الطلبات شلَّ سطح المكتب — قائمة البطاقات
    // المزدوجة عموداً أول ولوحة تفاصيل السجل المختار ثانياً — وعنده
    // وأدنه البنية القائمة كما هي حرفاً فلا موضع مختبر يتحرك (docs/20
    // §5 بند 5: اختبارات الشاشات القائمة تجري تحت الحد).
    final desktopShell = diqqahDesktopShellActive(context);
    final listBody = _ordersListBody(desktopShell);
    return Scaffold(
      // D-273 (س250 — السجل توأم سجلّي الفواتير وعروض الأسعار بعقد
      // الشريط العلوي ذاته: توحيد D-257): العدسة تقيم حقل البحث مكان
      // العنوان (الإغلاق يمسح الكلمة فلا يبقى شرط تصفية خفي) والقُمع
      // يفتح ورقة الفلاتر الموحدة — والجسم للقائمة وحده لا سطر قبله
      // (سطر المنسدلتين وشريط المدى القديمان انتقلا إلى الورقة).
      appBar: AppBar(
        title: _searchOpen
            ? TextField(
                key: const ValueKey('archive_search_field'),
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: S.searchPartyOrNumber,
                  isDense: true,
                  border: InputBorder.none,
                ),
              )
            : Text(S.ordersTitle),
        actions: [
          if (_searchOpen)
            IconButton(
              key: const ValueKey('archive_search_close'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.close),
              onPressed: _closeSearch,
            )
          else
            IconButton(
              key: const ValueKey('archive_search_open'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.search),
              onPressed: () => setState(() => _searchOpen = true),
            ),
          DiqqahFilterFunnelButton(
            activeCount: _activeFilterCount,
            onPressed: _openFilterSheet,
          ),
          // د3 (توحيد الشريط العلوي — وصف المالك): مشاركة أرشيف الطلبات
          // الناقصة تلتحق بعقد أرشيف الفواتير القائم (D-258/D-257) —
          // أيقونة واحدة تفتح مسار المشاركة (صيغة فنطاق فوجهة)
          // وتعطيلها بلا صفوف فلا زر ميت (عرف زر تسليم الكل).
          IconButton(
            tooltip: S.shareAction,
            icon: const Icon(Icons.ios_share),
            onPressed: (_listRows == null || _listRows!.isEmpty)
                ? null
                : _shareList,
          ),
        ],
      ),
      floatingActionButton: FutureBuilder<bool>(
        future: _writesBlocked,
        builder: (fabContext, writes) =>
            (writes.data ?? false)
                ? const SizedBox.shrink()
                : FloatingActionButton.extended(
        onPressed: _newOrder,
        icon: const Icon(Icons.add),
        label:       Text(S.ordersNewAction),
      ),      ),
      // D-255 (الموجة 5 س299): على العريض زر الإنشاء يقيم جهة البداية
      // فوق عمود القائمة (اليمين بالعربية) لا فوق لوحة التفاصيل — وعلى
      // الضيّق موضعه القائم حرفاً (endFloat الافتراضي بلا مساس).
      floatingActionButtonLocation: desktopShell
          ? FloatingActionButtonLocation.startFloat
          : null,
      body: desktopShell
          ? DiqqahDesktopShell(
              master: listBody,
              detail: _desktopDetailBody(),
            )
          : listBody,
    );
  }

  /// D-255 (الموجة 5 س299): جسم القائمة — الـFutureBuilder القائم بعينه
  /// (بادئه وأخطاؤه وفراغه وقائمته) — يُستعمل جسماً مفرداً على الضيّق
  /// وعمودَ القائمة الرئيسية على العريض.
  Widget _ordersListBody(bool desktopShell) {
    return FutureBuilder<List<OrderListRow>>(
      future: _rows,
      builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                          S.ordersLoadFailed(snap.error, dqTag(snap.error!))),
                    ),
                  );
                }
                // D-273: البحث المطبّق يرشّح ألسنة العرض (الطرف والرقم)
                // بتطبيع المجال — رشحُ عرضٍ لا مساس بالاستعلام (نمط
                // أرشيف الفواتير حرفاً).
                final q = _appliedQuery;
                final allRows = snap.data ?? const <OrderListRow>[];
                final rows = q.isEmpty
                    ? allRows
                    : allRows
                        .where((r) => _matchesQuery(r, q))
                        .toList();
                // د3: صفوف الرشح الحية — قراءة زر مشاركة السجل
                // بالشريط (الشريط خارج بناء المستقبل فقلب الفراغ يعيد
                // البناء بإطار تالٍ مرة واحدة لا حلقة — درس س301/جولة 621).
                _listRows = rows;
                final nowEmpty = rows.isEmpty;
                if (_rowsEmptyBeforeBuild != nowEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() => _rowsEmptyBeforeBuild = nowEmpty);
                    }
                  });
                } else {
                  _rowsEmptyBeforeBuild = nowEmpty;
                }
                if (rows.isEmpty) {
                  // س225 (خ6): حالة الفراغ الحية — القرص البني الهويّي
                  // ولسان الشاشة القائم حرفاً (وD-273: البحث الفارغ
                  // النتائج لسانُ «لا نتائج مطابقة» لا «لا أوامر»).
                  return Center(
                    child: DiqqahEmptyState(
                      icon: allRows.isEmpty
                          ? Icons.assignment_outlined
                          : Icons.search_off,
                      message: allRows.isEmpty
                          ? S.ordersEmptyHint
                          : S.noSearchResults,
                    ),
                  );
                }
                // س223 (المتبقي من د5): الشحنة من الاستعلام الكامل حصراً
                // — النمط الموحد بعقد الشريحة.
                final shown = listDisplayPage(rows, limit: _displayLimit);
                final remaining = rows.length - shown.length;
                return ListView.builder(
                  // س208 (الدفعة 2 — الاتساق): الهامش الأفقي التكيفي م06
                  // — العريض يتوسّط والضيّق هامشه الأساسي حرفاً — وثغرة
                  // م06 الموثقة على الطلبات تنقضي هنا.
                  // س223 (المتبقي من د5): الحد المتدرج الموحد بنمط
                  // list_display.dart — القراءة كاملة كما هي والحد بناء
                  // واجهة حصراً (عقد س221) وزر التوسيع بعدّاد الباقي.
                  // D-255 (الموجة 5 س299): فوق الحد تسكن القائمة عمودها
                  // بهامشها الأساسي — التوسيط سقط عن الشاشة المهاجرة
                  // لأن العرض الواسع يُستثمر عمودين (docs/20 §5) — وعنده
                  // وأدنه هامش م06 التكيفي القائم حرفاً.
                  padding: EdgeInsets.fromLTRB(
                      desktopShell
                          ? kDiqqahAdaptiveBaseMargin
                          : diqqahAdaptiveHorizontalMargin(context), 4,
                      desktopShell
                          ? kDiqqahAdaptiveBaseMargin
                          : diqqahAdaptiveHorizontalMargin(context), 88),
                  itemCount:
                      shown.length + (remaining > 0 ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i >= shown.length) {
                      return listDisplayExpandButton(
                        context: context,
                        remaining: remaining,
                        onExpand: () => setState(
                            () => _displayLimit += kListDisplayPageSize),
                      );
                    }
                    final o = shown[i];
                    return _orderCard(context, o);
                  },
                );
              },
    );
  }

  /// D-255 (الموجة 5 س299): جسم لوحة التفاصيل — الفراغ بلسانه قبل أول
  /// اختيار، وشاشة تفاصيل الأمر القائمة بعينها بعده (تضمين لا تعديل
  /// — «لا هدم للبنية قبل بديلها»: أفعالها القائمة حرفاً).
  Widget _desktopDetailBody() {
    final id = _desktopDetailId;
    if (id == null) {
      return DiqqahEmptyState(
        icon: Icons.assignment_outlined,
        message: S.desktopShellPickOrder,
      );
    }
    return OrderDetailScreen(
        db: widget.db, orderId: id, embedded: true);
  }

  /// بطاقة سجل الأمر (D-251 + D-252): شريط العائلة الرفيع (4px) بلون
  /// الطلبات الرمادي المزرق يحمل الهوية، وسطر العنوان بالأمر وشارة
  /// حالته، وسطر الطرف والتاريخ، و**سطر الملخص تجربةً** — عدد الأصناف
  /// والكميات بوحدة كل صنف (عرف D-138: لا عدد مفبرك يجمع قلماً بعلبة)
  /// بسجل الطلبات حصراً (A/B — فإن نجحت عُمّمت على المبيعات بكلمة
  /// المالك)، وقائمة السياق الموحدة (س207) باقية كما كانت.
  Widget _orderCard(BuildContext context, OrderListRow o) {
    final familyColor =
        diqqahFamilyColor(context, DiqqahDocFamily.orders);
    final qtyText =
        groupedQuantitiesText(quantitiesByUnit(_qtyPairs[o.id] ?? const []));
    return Card(
      key: ValueKey('order_row_${o.id}'),
      margin: const EdgeInsets.symmetric(vertical: 4),
      // س207 (بند 2): قائمة السياق الموحدة — فعالياتها القائمة
      // حصراً بنمط الفواتير.
      child: RecordContextMenu(
        actions: [
          RecordContextAction(
            label: S.ordersDetailsTitle,
            icon: Icons.description_outlined,
            onSelected: () => _openDetail(o.id),
          ),
          copyIdAction(context, o.id),
        ],
        child: ClipRRect(
          // نفس زوايا البطاقة (س203) — يقصّ الشريط والموجة لحدّها.
          borderRadius: BorderRadius.circular(12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // D-251: شريط العائلة — الطلبات رمادي مزرق.
                Container(
                    width: kDiqqahFamilyStripWidth, color: familyColor),
                Expanded(
                  child: InkWell(
                    onTap: () => _openDetail(o.id),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // السطر الأول: الأمر وشارة حالته — الشارة
                          // محايدة/انتباه لا أحمر/أخضر (D-251).
                          Row(children: [
                            Icon(orderDirectionIconOf(o.direction),
                                color: familyColor, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                orderDisplayLabel(o),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            Builder(builder: (chipContext) {
                              final lane =
                                  orderStateLaneOf(chipContext, o.state);
                              return Chip(
                                key: ValueKey('order_state_${o.id}'),
                                label: Text(orderStateLabelOf(o.state)),
                                backgroundColor: lane.bg,
                                labelStyle: TextStyle(
                                    color: lane.fg,
                                    fontWeight: FontWeight.bold),
                                visualDensity: VisualDensity.compact,
                              );
                            }),
                          ]),
                          const SizedBox(height: 4),
                          // السطر الثاني: الطرف والتاريخ.
                          Text(
                            '${o.partyName ?? '—'} · ${o.orderDate}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant),
                          ),
                          // السطر الثالث (D-252 — التجربة): عدد الأصناف
                          // والكميات بوحدة كل صنف.
                          if (qtyText.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              S.ordersQtySummary(o.linesCount, qtyText),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ═══ نموذج الأمر (مسودة) ═══
