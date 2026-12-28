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

/// سطر النموذج قبل الحفظ — لقطة الوحدة ثلاثية الأركان بنمط v21
/// (الأساسية أو مستوى تعبئة، والكمية بوحدة الإدخال ومكافؤها محسوبان
/// بالواجهة قبل الاستدعاء كما في الفواتير — المجال يتحقق لا يحسب).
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

/// نموذج مسودة أمر — الإنشاء والتعديل (المسودة حرة والمرقّم مجمّد
/// بالفحص الصريح والحاجز معاً فالتعديل من التفصيل لا يفتح إلا مسودة).
/// الاتجاه يثبت بالفتح لا مبدّل داخلي (عزل الإدخال)، والترقيم ليس
/// هنا — لحظة التأكيد حصراً (07 §1.9).
///
/// س246 (D-265 — تحويل عرض مقبول): [quotationSeed] يفتح النموذج
/// مبذوراً ببنود العرض المحددة (الافتراضي كلها) بأسعارها وطرفها
/// وعملتها، و[quotationSeedLineIds] الأسطر المحددة للتحويل الجزئي —
/// فالخارج أمر مسودة يحمل مرجع عرضه (orders.quotation_id).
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
      // س246 (D-265): بذرة التحويل من عرض مقبول — طرف العرض وعملته
      // وأسطره المحددة بأسعارها المعروضة (لقطة لحظية لا ربط حي —
      // عرف لقطة التكلفة س-57 ذاته).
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
          // س421 (ب — v56): الجسر — لقطة الأمر من لقطة عرضه الموعودة
          // (بلسان الإنسان) لا من الجدول الأحدث: الوعد بعملته سعرُه
          // الذي وُعد به — والقديم المفترض NULL فلا تعبئة ويبقى الجلب
          // الأحدث واليد الآدمية كما كانا.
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
    // س251/D-280 (بكلمة المالك «نفذ حماية الفقدان» و«نفذ ما هو عليه
    // العرف»): لقطة النقاوة بعد اكتمال التحميل والتعبئة — حرس المغادرة
    // يقارن بها فما تغير محتوى غير محفوظ يُوقف على نافذة القرار.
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
      // س421 (ب — v56): لقطة الأمر المخزنة تعبّئ الحقل بلسان الإنسان
      // — والقديم المفترض NULL يبقى الحقل فارغاً فيعبّئه من الجدول
      // أو يكتبه بيده عند الحفظ (المدقق يسميه إن فرغ بعملة أجنبية).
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
    // س421: المعَبأ بلسان الإنسان (15000) لا المكبَّر (15000000).
    setState(() => _fxRate.text = displayRateToBase(rate.rateToBase));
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
      // D-288 (س272): الإشعار الموحد قرب الزر يسمّي السبب — لا بطاقة
      // علوية صامتة لا يراها من بأسفل النموذج (شكوى المالك بالفاتورة
      // عممت على النماذج الثلاثة).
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
                // D-288 (س272): لا بطاقة أخطاء علوية — الإشعار الموحد
                // قرب الزر يسمّي السبب (لا شكوى «أكرر الضغط دون استجابة»).
                // D-285 (س272): حقل الطرف القابل للكتابة بتصفية فورية
                // وتطبيع عربي وترتيب الإعدادات والإضافة الفورية — والإضافة
                // الفورية ببطاقة كاملة معبأة الاسم والنوع من الاتجاه.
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
                    // س421 (ب — v56): تغيير العملة يعبّئ لقطةً من آخر
                    // سعر بالجدول إن كان الحقل فارغاً (D-070: الجدول
                    // ملء الافتراض فحسب) — والتحويل للأساسية يخليه.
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

/// تفصيل الأمر — معرفاته وأسطره وأفعاله محروسِة آلةَ الحالات: المسودة
/// تعديل وتأكيد وإلغاء وحذف، والمؤكدة تحويل وإغلاق وإلغاء، والنهائي
/// (مغلقة وملغاة) عرضٌ حصراً. وللمؤكدة خلاصة الوفاء المحسوبة
/// (المطلوب والمنفَّذ والمتبقي بالصنف) وزر التحويل النافذ.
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
      // د3 (توحيد الشريط العلوي لشاشات التحرير والتفصيل): التسمية
      // القائمة بالنوع والرقم — والطباعة والمشاركة أيقونتا الشريط
      // بعد أن كانا زرّين بجسم التفاصيل (عقد أرشيف الفواتير القائم).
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
                      FilledButton.icon(
                        onPressed: _confirm,
                        icon: const Icon(Icons.task_alt_outlined),
                        label:       Text(S.ordersConfirmAndNumber),
                      ),
                      OutlinedButton.icon(
                        onPressed: _editDraft,
                        icon: const Icon(Icons.edit_outlined),
                        label:       Text(S.ordersEditAction),
                      ),
                      OutlinedButton.icon(
                        onPressed: _cancel,
                        icon: const Icon(Icons.block_outlined),
                        label:       Text(S.stockCountCancelShort),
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
                      FilledButton.icon(
                        onPressed: _convert,
                        icon: const Icon(Icons.receipt_long_outlined),
                        label:       Text(S.ordersConvertShortAction),
                      ),
                      OutlinedButton.icon(
                        onPressed: fullyFulfilled ? _close : null,
                        icon: const Icon(Icons.check_circle_outline),
                        label:       Text(S.ordersCloseAction),
                      ),
                      // ن-75 (س358): الإغلاق الجزئي — عفى المتبقي
                      // صراحةً لأمر نُفّذ بعضه (وبقاؤه معلقاً كان أبوابه
                      // موصودة كلها قبلها).
                      if (!fullyFulfilled)
                        OutlinedButton.icon(
                          onPressed: anyFulfilled ? _closePartially : null,
                          icon: const Icon(Icons.done_all_outlined),
                          label:       Text(S.ordersPartialCloseAction),
                        ),
                      OutlinedButton.icon(
                        onPressed: _cancel,
                        icon: const Icon(Icons.block_outlined),
                        label:       Text(S.stockCountCancelShort),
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
