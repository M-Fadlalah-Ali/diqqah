import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dart:async' show Timer;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'dq_log.dart';
import 'session.dart';
import 'app_theme.dart';
import 'adaptive.dart';
import 'desktop_shell.dart';
import 'delivery_summary.dart';
import 'doc_bar.dart';
import 'input_formatters.dart';
import 'orders_screen.dart';
// س272: موجة توحيد البحث والاختيار (D-284..D-288).
import 'form_feedback.dart' show requiredLabel, showSaveErrorsBar;
import 'item_search_field.dart';
import 'party_search_field.dart';
import 'items_screen.dart' show ItemEditScreen;
import 'parties_screen.dart' show PartyEditScreen;
import 'date_picker.dart';
import 'context_menu.dart';
import 'hijri_display.dart';
import 'print_service.dart';
import 'share_flow.dart';
// س223: الحد المتدرج الموحد لقوائم المستندات.
import 'list_display.dart';
import 'empty_state.dart';
import 'filter_sheet.dart';
import 'form_guard.dart';
import 'document_line_card.dart';
import 'money_field.dart' show MoneyInputFormatter, setAmountMinor;
import 'l10n/app_strings.dart';

// الأجزاء أدناه تكمل هذه المكتبة (نقل حرفي — الخطوة 8-ب):
// كل جزء وحدة متماسكة، والفصل تنظيمي فقط فالخصوصية والمفاتيح كما هي.
part 'quotation_detail.part.dart';
part 'quotation_edit.part.dart';


/// عروض الأسعار بيعاً وشراءً — الواجهة (س246 — تنفيذ الوحدة بقرار المالك
/// D-254 وجلسة docs/21 v1.10 وكلمته «بالنسبة للمعلق اقترح علي في
/// التنفيذ وأنا أراجعك»).
///
/// العرض وعد لا التزام محاسبي (docs/21 §1): **لا قيد ولا حركة مخزون
/// ولا رقم دفتري** — فالأفعال هنا تشغيلية صرفة: الإرسال يرقّم، والقبول
/// يسجّل الاتفاق، والتحويل يفتح نموذج أمر ببنوده (المستند المولد يحمل
/// مرجع عرضه `orders.quotation_id` فالمرجع مزدوج).
///
/// الجهتان معاً (D-263): عرض البيع زيتوني بعائلة المبيعات وعرض الشراء
/// (RFQ) طيني بعائلة المشتريات — فالعائلة من اتجاه الوثيقة لا من
/// نوعها (docs/21 §5/2)، والاتجاه يميزه عمود الوثيقة وأيقونتها.
///
/// السجل توأم سجلّي الفواتير والطلبات (D-257/D-261): «اليوم» افتراض
/// الافتتاح وشريط المدى بقائمة القانون الخمسة، وبطاقة السجل بسطرها
/// الأول بالرقم والتاريخ حصراً (D-260) والمجموع بعملته (D-262) وشارة
/// الحالة محايدة (D-251 — النص يفرّق والحالة ليست هوية الوثيقة).
///
/// الصلاحية (D-264 — كلمة المالك «قابلة للتعديل، ولنجعلها أسبوعاً أو
/// 10 أيام» وسؤاله عن المدخل جوابه المعتمد بكلمة س246): المدخل أيام —
/// الافتراض 10 أيام، والانتهاء محسوب معروض لحظياً بجوار المدخل،
/// وانتقاء التقويم يُدخل التاريخ مباشرة فيُحسب عدد الأيام عكسه —
/// فالبابان مفتوحان والاثنان متفقان دائماً لا يتناقضان.
///
/// التحويل (D-265 — «الخياران، الافتراضي كل العرض، مع إمكانية تحويل
/// بعضه»): شاشة التحويل تفتح وبنود العرض كلها محددة سلفاً فتُرفع علامة
/// بعضها لتحويل بعضه — والجزئي لا يغلق العرض: يبقى «مقبولاً» تُعلَّم
/// بنوده المحوَّلة (خطُّها بالتفاصيل) حتى اكتمال آخر بنده أو إغلاقه
/// بكلمة صريحة فصار «محوَّلاً» نهائياً (docs/21 §3/1).
///
/// الطباعة والمشاركة من أول دفعة (D-266) بمسار المشاركة الثنائي D-258
/// ذاته (أيقونة المشاركة ← الصيغة فالوجهة).

/// ═══ ألسنة العرض المشتركة ═══

/// تسمية الحالة من قيمتها التخزينية (نمط move_detail الموثق v19).
String quotationStateLabelOf(String storageValue) {
  for (final s in QuotationState.values) {
    if (s.storageValue == storageValue) return s.label;
  }
  return storageValue;
}

/// زوق شارة الحالة (docs/21 §5/1 بشارات D-251 المحايدة): كل الحالات
/// محايدة — النص يفرّق والحالة ليست هوية الوثيقة.
DiqqahLane quotationStateLaneOf(BuildContext context, String storageValue) =>
    diqqahLanesOf(context).neutral;

/// م-0-3 (صياغة العروض المقررة 7-5): لسان اتجاه العرض — «عرض بيع»
/// و«عرض شراء» لا لسان الأوامر (الجذر: QuotationDirection معرّف
/// OrderDirection فورث محرر العروض لسان الأوامر حرفياً فظهر «أمر
/// بيع» بمسار العروض). القيمة الغالية تعود بلسان القائمة العام.
String quotationDirectionLabelOf(String storageValue) {
  for (final d in QuotationDirection.values) {
    if (d.storageValue == storageValue) {
      return d == QuotationDirection.sale
          ? S.quotationsSaleDirectionLabel
          : S.quotationsPurchaseDirectionLabel;
    }
  }
  return S.quotationsTitle;
}

/// نص خط التحقق النقي للعرض — الواجهة وحدها تقرر الصياغة (فصل المجال
/// عن العرض).
String quotationValidationErrorText(QuotationValidationError e) {
  switch (e.runtimeType) {
    case QuotationLinesRequired:
      return S.quotationsLinesEmpty;
    case QuotationPartyRequired:
      return S.quotationsPartyRequired;
    case QuotationQtyInvalid:
      return S.quotationsLineQtyInvalid((e as QuotationQtyInvalid).lineIndex);
    case QuotationValidityInvalid:
      return S.quotationsValidityInvalid;
    case QuotationTransitionInvalid:
      final t = e as QuotationTransitionInvalid;
      return S.quotationsTransitionInvalid(t.from.label, t.to.label);
    case QuotationNotConvertible:
      return S.quotationsConvertNotAccepted(
          (e as QuotationNotConvertible).state.label);
    case QuotationFrozen:
      // الرمز DQ-0902 للسجل والمرجع لا نص المستخدم (س204 — م03).
      return S.quotationsFrozen;
    // ن-74 (م9): التاريخ والسعر والعملة — ألسن صريحة والمشترك بمفتاحه
    // المشترك (س239) كلسان الكمية القائم.
    case QuotationDateInvalid:
      return S.quotationsDateInvalid;
    case QuotationPriceInvalid:
      return S.quotationsLinePriceInvalid((e as QuotationPriceInvalid).lineIndex);
    case QuotationPriceAboveCeiling:
      return S.quotationsLinePriceAboveCeiling(
          (e as QuotationPriceAboveCeiling).lineIndex);
    case QuotationCurrencyInvalid:
      return S.quotationsCurrencyInvalid;
    // س421 (ب — ترحيلة v56): لسان خطأ اللقطة — عين الفاتورة (D-082).
    case QuotationFxRateInvalid:
      return S.quotationsFxRateInvalid;
    default:
      return S.quotationsValidatorRejected;
  }
}

/// ألسنة أخطاء مدقق العروض دفعةً — للعرض في بطاقة الأخطاء بالنموذج.
List<String> quotationValidationErrorsText(QuotationValidationException e) =>
    [for (final err in e.errors) quotationValidationErrorText(err)];

/// عَلَم اتجاه العرض — بيع بلون المبيعات وشراء بلون المشتريات
/// (العائلة من اتجاه الوثيقة — docs/21 §5/2).
IconData quotationDirectionIconOf(String storageValue) =>
    storageValue == QuotationDirection.purchase.storageValue
        ? Icons.shopping_cart_outlined
        : Icons.local_mall_outlined;

/// عائلة العرض من اتجاهه (D-263/D-251): عرض البيع زيتوني بعائلة
/// المبيعات وعرض الشراء طيني بعائلة المشتريات.
DiqqahDocFamily quotationFamilyOf(String storageValue) =>
    storageValue == QuotationDirection.purchase.storageValue
        ? DiqqahDocFamily.purchases
        : DiqqahDocFamily.sales;

/// تسمية العرض في القائمة والطباعة — المرقّم برقمه والمسودة بنادِها
/// (لا رقم يُصدر بلا إرسال مكتوب — docs/21 §2 قاعدة 3).
String quotationDisplayLabel(QuotationListRow q) {
  final dir = quotationDirectionLabelOf(q.direction);
  return q.number.isEmpty
      ? S.quotationsDraft(dir)
      : S.quotationsDocAndNumber(dir, q.number);
}

/// ═══ الطباعة — مستند العرض (س246 — D-266 من أول دفعة) ═══
///
/// العرض وعد أسعار لا مستنداً محاسبياً فيُطبع بإفصاح صريح بأنه كذلك
/// (عرف ترويسة س119) — وترويسته تحمل الصلاحية والمجموع بعملته
/// (D-262: لا رقم يتيم بلا هوية).

/// صفوف جدول العرض للمطبوع — منسقة نصاً هنا فالاختبار النقي يقرأها.
List<List<String>> quotationPdfRows({
  required List<QuotationLineRow> lines,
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

/// توليد PDF مستند العرض — عنوان بلسانه وترويسة معرفاته (الطرف
/// والتاريخ والصلاحية والحالة) وجدول أسطره وخاتمة الكميات المجمعة
/// والمجموع المعروض.
Future<Uint8List> buildQuotationPdf({
  DiqqahDatabase? db,
  required QuotationListRow head,
  required List<QuotationLineRow> lines,
  required Map<int, String> unitNames,
  required Map<int, String> levelNames,
  required int currencyMinorUnits,
  String? currencyCode,
}) async {
  final dir = quotationDirectionLabelOf(head.direction);
  final title = head.number.isEmpty
      ? S.quotationsDraft(dir)
      : S.quotationsDocAndNumber(dir, head.number);
  final headerPairs = <(String, String)>[
    (S.partyLabel, head.partyName ?? '—'),
    (S.dateLabel, head.quoteDate),
    (S.quotationsValidUntilLabel, head.validUntil),
    (S.vouchersStatusLabel, quotationStateLabelOf(head.state)),
  ];
  final qtyByUnit = quantitiesByUnit([
    for (final l in lines)
      (
        l.qty,
        l.unitLevelId == null
            ? (unitNames[l.unitId] ?? S.stockCountBaseUnit)
            : (levelNames[l.unitLevelId] ?? S.stockCountBaseUnit),
      ),
  ]);
  return buildDocumentPdf(
    db: db,
    title: title,
    headerPairs: headerPairs,
    columns: [
      S.ordersUnitAbbr,
      S.printItemCol,
      S.stockDocsUnitCol,
      S.printQtyCol,
      S.ordersRefPriceLabel,
      S.ordersLineValue,
    ],
    rows: quotationPdfRows(
        lines: lines,
        unitNames: unitNames,
        levelNames: levelNames,
        currencyMinorUnits: currencyMinorUnits),
    footerPairs: [
      (S.ordersLinesCount, '${lines.length}'),
      if (qtyByUnit.isNotEmpty)
        (S.ordersQtyTotal, groupedQuantitiesText(qtyByUnit)),
      // D-262: المجموع بعملته — لا رقم يتيم بلا هوية.
      (
        S.totalLabel,
        '${formatMoneyMinor(head.totalDocMinor, currencyMinorUnits)}'
            '${currencyCode == null || currencyCode.isEmpty ? '' : ' $currencyCode'}'
      ),
      (S.ordersPricesSection, S.quotationsPricingNote),
    ],
    format: resolvePageFormat(docKind: 'invoice'),
  );
}

/// ═══ شاشة القائمة ═══

/// شاشة عروض الأسعار بيعاً وشراءً — القائمة بفلتري الاتجاه والحالة
/// (حرس التخزين listQuotations نفسُهما) و«اليوم» افتراض الافتتاح
/// (D-261 — توأم سجلّي الفواتير والطلبات)، وبطاقة كل عرض بسطرها
/// الأول بالرقم والتاريخ (D-260) والمجموع بعملته (D-262). الفتح من
/// بلاطة الرئيسية الرابعة (D-257/D-267) خلف صلاحية «quotations».
class QuotationsScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// س246 (D-261 — عقد سجلّي الفواتير والطلبات ذاته): مدى التاريخ
  /// عند الافتتاح — الافتراض «اليوم»، وnull الصريح يعني القائمة
  /// الكاملة.
  final DiqqahRangePreset? initialDatePreset;

  const QuotationsScreen(
      {super.key,
      required this.db,
      this.initialDatePreset = DiqqahRangePreset.today});

  @override
  State<QuotationsScreen> createState() => _QuotationsScreenState();
}

class _QuotationsScreenState extends State<QuotationsScreen> {
  /// س408 (ج-1 — كتالوق §6): أزرار الكتابة تختفي من واجهة دور
  /// القراءة فقط (الآلية المزدوجة — والمحرك يرفض الكتابة وحده):
  /// زر إنشاء هذا السطح يغيب لصاحب الدور القارئ.
  /// س409 (ج-2): وزيادة — فعل الإنشاء الفعّال (الدور + الاستثناء)
  /// تدرجه: من لا يملك إنشاء الوحدة لا يرى زره (المحرك يرفضه
  /// وحده — الآلية المزدوجة).
  late final Future<bool> _writesBlocked = loadSession(widget.db)
      .then((s) =>
          (s?.isReadOnly ?? false) ||
          !(s?.allowsAction('quotations', kQuotationsCreateKey) ?? true));


  QuotationDirection? _direction;
  QuotationState? _state;

  /// D-273 (س250 — سجل العروض توأم سجلّي الفواتير والطلبات بعقد الشريط
  /// العلوي ذاته: توحيد D-257): عدسة البحث تقيم حقل البحث مكان العنوان
  /// (الإغلاق يمسح الكلمة فلا يبقى شرط تصفية خفي) — والبحث رشحُ عرض
  /// بالطرف والرقم بتطبيع المجال (نمط أرشيف الفواتير حرفاً).
  final TextEditingController _search = TextEditingController();
  String _appliedQuery = '';
  Timer? _applyDebounce;
  bool _searchOpen = false;

  /// D-273: لقطة السذاجة الأولى — المدى وفلترا الاتجاه والحالة عند
  /// الافتتاح — يُحاسب عليها عدّاد القُمع فالافتراض «اليوم» ليس فلتراً.
  late final String _initialFrom;
  late final String _initialTo;

  /// D-273: مفتاح شريط المدى داخل ورقة القُمع — مسح الفلاتر الشامل
  /// يفرغه بمفتاحه (clear) فلا تكرار تحميل.
  final GlobalKey<DiqqahInstantRangeBarState> _rangeBarKey =
      GlobalKey<DiqqahInstantRangeBarState>();

  static final List<(QuotationDirection?, String)> _directionChoices = [
    (null, S.ordersAllDirections),
    (QuotationDirection.sale, S.quotationsSaleDirectionLabel),
    (QuotationDirection.purchase, S.quotationsPurchaseDirectionLabel),
  ];

  static final List<(QuotationState?, String)> _stateChoices = [
    (null, S.vouchersAllStatuses),
    (QuotationState.draft, QuotationState.draft.label),
    (QuotationState.sent, QuotationState.sent.label),
    (QuotationState.accepted, QuotationState.accepted.label),
    (QuotationState.rejected, QuotationState.rejected.label),
    (QuotationState.expired, QuotationState.expired.label),
    (QuotationState.converted, QuotationState.converted.label),
  ];

  Future<List<QuotationListRow>>? _rows;

  /// د3 (توحيد الشريط العلوي): صفوف العرض الحية بعد رشح البحث —
  /// قراءة تمكين زر مشاركة السجل بالشريط (نمط أرشيف الفواتير حرفاً).
  List<QuotationListRow>? _listRows;
  bool _rowsEmptyBeforeBuild = true;

  /// كود العملة لكل عرض — قراءة واحدة مع الشحنة فلا رقم يتيم (D-262).
  Map<int, String> _currencyCodes = const {};

  /// م-0-1 (CR-2): خانات كل عملة — مجموع كل عرض يعرض بخانات عملته.
  Map<int, int> _currencyUnits = const {};

  /// س223: الحد المتدرج لسجل العروض بنمط list_display.dart.
  int _displayLimit = kListDisplayPageSize;

  /// س326 (مسار التجربة الموحد): معرّف العرض المختار بلوحة شل سطح
  /// المكتب — فوق الحد يفتح الاختيار تفاصيله باللوحة لا بشاشة منبثقة
  /// (عقد الفواتير والطلبات القائم D-255).
  int? _desktopDetailId;

  /// س246 (D-261): حقلا المدى — يملآن «اليوم» عند الافتتاح.
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();

  @override
  void initState() {
    super.initState();
    // س246 (D-261): «اليوم» الافتراض — قبل أول تحميل.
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
  static bool _matchesQuery(QuotationListRow row, String query) {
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
  /// والطلبات بعقد الورقة ذاته: المدى بشريطه القائم والاتجاه والحالة
  /// رقائق أيقونة+لسان لحظية بلا زر تطبيق، و«مسح الفلاتر» بالقاع
  /// (يمسح ويغلق).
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
                    : (v == QuotationDirection.sale
                        ? Icons.north_east_outlined
                        : Icons.south_west_outlined),
                keyName: v?.storageValue ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _direction = v as QuotationDirection?);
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
            setState(() => _state = v as QuotationState?);
            _reload();
          },
        ),
      ],
      onClear: _clearFilters,
    );
  }

  void _reload() {
    setState(() {
      _displayLimit = kListDisplayPageSize;
      // D-273: البحث المكتوب يُطبّق لحظة إعادة التحميل حصراً.
      _appliedQuery = _search.text.trim();
      _rows = () async {
        final rows = await widget.db.listQuotations(
          direction: _direction,
          state: _state,
          dateFrom: _from.text.trim(),
          dateTo: _to.text.trim(),
        );
        // D-262: أكواد العملات للشحنة كلها بقراءة واحدة.
        _currencyCodes = rows.isEmpty
            ? const {}
            : {
                for (final c in await widget.db.currenciesOf())
                  c.id: c.code,
              };
        _currencyUnits = rows.isEmpty
            ? const {}
            : {
                for (final c in await widget.db.currenciesOf())
                  c.id: c.minorUnits,
              };
        return rows;
      }();
    });
  }

  /// د3 (توحيد الشريط العلوي — مشاركة أرشيف العروض الناقصة): مسار
  /// المشاركة الموحد بعقد أرشيف الفواتير (D-258/D-257/D-313) — الصيغة
  /// (PDF أو CSV أو أكسل) فالنطاق (المعروض بصفحه أو نتيجة الفلاتر
  /// كاملة أو كل السجلات) فالوجهة — وصورة السجل صورة عرض القائمة
  /// ذاتها (النوع والرقم والتاريخ والصلاحية والطرف والحالة وعدد
  /// الأسطر والإجمال بعملة كل عرض).
  static List<String> get _archiveColumns => [
    S.typeLabel,
    S.numberLabel,
    S.quotationsDateLabel,
    S.quotationsValidUntilLabel,
    S.partyLabel,
    S.vouchersStatusLabel,
    S.ordersLinesCount,
    S.amountLabel,
  ];

  List<List<String>> _archiveRows(List<QuotationListRow> rows) => [
        for (final q in rows)
          [
            quotationDirectionLabelOf(q.direction),
            q.number.isEmpty ? '—' : q.number,
            q.quoteDate,
            q.validUntil.isEmpty ? '—' : q.validUntil,
            q.partyName ?? '—',
            quotationStateLabelOf(q.state),
            '${q.linesCount}',
            // D-262: لا رقم يتيم بلا هوية — الإجمال بعملة عرضه (ومن
            // بلا كود عملة فالرقم وحده — بلا فراغ زائد).
            '${formatMoneyMinor(q.totalDocMinor, _currencyUnits[q.currencyId] ?? 2)}'
                '${(_currencyCodes[q.currencyId] ?? '').isEmpty ? '' : ' ${_currencyCodes[q.currencyId]}'}',
          ],
      ];

  /// د3: نطاق التصدير بعرف أرشيف الفواتير (D-313): المعروض بصفحه،
  /// ونتيجة الفلاتر والمدى والبحث السارية كاملة، وكل السجلات بلا مدى.
  Future<List<QuotationListRow>> _shareScopeRows(
      DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.displayed:
        return listDisplayPage(_listRows ?? const <QuotationListRow>[],
            limit: _displayLimit);
      case DiqqahShareScope.filtered:
        return _listRows ?? const <QuotationListRow>[];
      case DiqqahShareScope.allRecords:
        return await widget.db.listQuotations();
    }
  }

  Future<void> _shareList() async {
    final rows = _listRows;
    if (rows == null || rows.isEmpty) return;
    if (!mounted) return;
    await showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: S.quotationsLogPdf,
      csvName: S.quotationsLogCsv,
      excelName: S.quotationsLogXlsx,
      logContext: 'quotation.archive_share',
      scopes: DiqqahShareScope.values,
      buildPdf: (scope) async {
        final scoped = await _shareScopeRows(scope);
        return buildDocumentPdf(
          db: widget.db,
          title: S.quotationsLog,
          headerPairs: const [],
          columns: _archiveColumns,
          rows: _archiveRows(scoped),
          footerPairs: [
            (S.quotationsCount, '${scoped.length}'),
          ],
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _shareScopeRows(scope);
        // ن-91 (م10): الفاصل من الإعدادات.
        return buildCsvSnapshot(
          title: S.quotationsLog,
          columns: _archiveColumns,
          // ن-45 (س322): الطرف (4) عمود اسم حر.
          textColumns:
              const [false, false, false, false, true, false, false, false],
          rows: _archiveRows(scoped),
          footer: [(S.quotationsCount, '${scoped.length}')],
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _shareScopeRows(scope);
        return buildXlsxSnapshot(
          title: S.quotationsLog,
          columns: _archiveColumns,
          rows: _archiveRows(scoped),
          footer: [(S.quotationsCount, '${scoped.length}')],
        );
      },
    );
  }

  /// فتح نموذج عرض جديد — الجهة تُختار من ورقة سفلية بنمط بطاقة
  /// الفواتير («اختر بالضغط لا قائمة انتقاء») ثم تثبت بالنموذج فلا
  /// مبدّل اتجاه داخلي (عزل الإدخال س-163).
  Future<void> _newQuotation() async {
    final direction = await showModalBottomSheet<QuotationDirection>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(S.quotationsNewPickDirection),
            ),
            ListTile(
              leading: const Icon(Icons.local_mall_outlined),
              title: Text(S.quotationsSaleDirectionLabel),
              subtitle: Text(S.quotationsSalesCommitment),
              onTap: () =>
                  Navigator.of(ctx).pop(QuotationDirection.sale),
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart_outlined),
              title: Text(S.quotationsPurchaseDirectionLabel),
              subtitle: Text(S.quotationsPurchaseCommitment),
              onTap: () =>
                  Navigator.of(ctx).pop(QuotationDirection.purchase),
            ),
          ],
        ),
      ),
    );
    if (direction == null || !mounted) return;
    await _openEdit(direction: direction);
  }

  Future<void> _openEdit({
    required QuotationDirection direction,
    int? quotationId,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
          builder: (_) => QuotationEditScreen(
                db: widget.db,
                direction: direction,
                quotationId: quotationId,
              )),
    );
    if (saved == true) _reload();
  }

  Future<void> _openDetail(int quotationId) async {
    // س326 (مسار التجربة الموحد — الالتحاق بشل العمودين): فوق حد م06
    // تفتح البطاقة تفاصيلها بلوحة الشل لا بشاشة منبثقة — عقد الفواتير
    // والطلبات القائم (D-255: «الاختيار من القائمة يفتح التفاصيل في
    // اللوحة لا بشاشة منبثقة») — وعنده وأدنه الدفع بشاشة كاملة ثم
    // إنعاش القائمة كما كان حرفاً فلا موضع مختبر قائم يتحرك.
    if (diqqahDesktopShellActive(context)) {
      if (_desktopDetailId == quotationId) return;
      setState(() => _desktopDetailId = quotationId);
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
          builder: (_) =>
              QuotationDetailScreen(db: widget.db, quotationId: quotationId)),
    );
    // العودة من التفصيل تُحدّث القائمة — الأفعال فيه تغيّر الحالات
    // (إرسال وقبول ورفض وتحويل وإغلاق) فتُرى القائمة واقعها.
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    // س326 (مسار التجربة الموحد): فوق حد م06 يسكن سجل العروض شلَّ سطح
    // المكتب — قائمة البطاقات عموداً أول ولوحة تفاصيل العرض المختار
    // ثانياً («الشل يهجر الشاشةَ الشاشة» docs/20 §1.5 — العروض آخر
    // السجلات الثلاثة الكبرى التحاقاً) — وعنده وأدنه البنية القائمة
    // كما هي حرفاً فلا موضع مختبر قائم يتحرك.
    final desktopShell = diqqahDesktopShellActive(context);
    final listBody = _quotationsListBody(desktopShell);
    return Scaffold(
      // D-273 (س250 — السجل توأم سجلّي الفواتير والطلبات بعقد الشريط
      // العلوي ذاته: توحيد D-257): العدسة تقيم حقل البحث مكان العنوان
      // (الإغلاق يمسح الكلمة فلا يبقى شرط تصفية خفي) والقُمع يفتح ورقة
      // الفلاتر الموحدة — والجسم للقائمة وحده لا سطر قبله (سطر
      // المنسدلتين وشريط المدى القديمان انتقلا إلى الورقة).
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
            : Text(S.quotationsTitle),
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
          // د3 (توحيد الشريط العلوي — وصف المالك): مشاركة أرشيف العروض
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
        onPressed: _newQuotation,
        icon: const Icon(Icons.add),
        label: Text(S.quotationsNewAction),
      ),      ),
      // س326 (عقد الفواتير والطلبات): على العريض زر الإنشاء يقيم جهة
      // البداية فوق عمود القائمة (اليمين بالعربية) لا فوق لوحة
      // التفاصيل — وعلى الضيّق موضعه القائم حرفاً (endFloat الافتراضي
      // بلا مساس).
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

  /// س326 (مسار التجربة الموحد): جسم القائمة — الـFutureBuilder القائم
  /// بعينه (بادئه وأخطاؤه وفراغه وقائمته) — يُستعمل جسماً مفرداً على
  /// الضيّق وعمودَ القائمة الرئيسية على العريض (نمط التوأمين حرفاً).
  Widget _quotationsListBody(bool desktopShell) {
    return FutureBuilder<List<QuotationListRow>>(
              future: _rows,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(S.ordersLoadFailed(
                          snap.error, dqTag(snap.error!))),
                    ),
                  );
                }
                // D-273: البحث المطبّق يرشّح ألسنة العرض (الطرف والرقم)
                // بتطبيع المجال — رشحُ عرضٍ لا مساس بالاستعلام.
                final q = _appliedQuery;
                final allRows = snap.data ?? const <QuotationListRow>[];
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
                  return Center(
                    child: DiqqahEmptyState(
                      icon: allRows.isEmpty
                          ? Icons.price_check_outlined
                          : Icons.search_off,
                      message: allRows.isEmpty
                          ? S.quotationsEmptyHint
                          : S.noSearchResults,
                    ),
                  );
                }
                final shown = listDisplayPage(rows, limit: _displayLimit);
                final remaining = rows.length - shown.length;
                return ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                      desktopShell
                          ? kDiqqahAdaptiveBaseMargin
                          : diqqahAdaptiveHorizontalMargin(context),
                      4,
                      desktopShell
                          ? kDiqqahAdaptiveBaseMargin
                          : diqqahAdaptiveHorizontalMargin(context),
                      88),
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
                    final row = shown[i];
                    return _quotationCard(context, row);
                  },
                );
              },
    );
  }

  /// س326 (مسار التجربة الموحد): جسم لوحة التفاصيل — الفراغ بلسانه قبل
  /// أول اختيار، وشاشة تفاصيل العرض القائمة بعينها بعده (تضمين لا تعديل
  /// — عقد الفواتير والطلبات: أزرارها وأفعالها القائمة حرفاً) — والشريط
  /// المضمّن بلا رجوع والقراءة تتبع الاختيار (سليم من أول يوم).
  Widget _desktopDetailBody() {
    final id = _desktopDetailId;
    if (id == null) {
      return DiqqahEmptyState(
        icon: Icons.price_check_outlined,
        message: S.desktopShellPickQuotation,
      );
    }
    return QuotationDetailScreen(
        db: widget.db, quotationId: id, embedded: true);
  }

  /// بطاقة سجل العرض (D-246/D-251/D-260/D-262): شريط العائلة الرفيع
  /// (4px) بلون اتجاهه (زيتوني بيعاً وطيني شراءً) وسطر العنوان
  /// بالرقم والتاريخ والمجموع بعملته وشارة الحالة المحايدة.
  Widget _quotationCard(BuildContext context, QuotationListRow q) {
    final familyColor =
        diqqahFamilyColor(context, quotationFamilyOf(q.direction));
    final neutral = diqqahLanesOf(context).neutral;
    final currencyCode = _currencyCodes[q.currencyId] ?? '';
    return Card(
      key: ValueKey('quotation_row_${q.id}'),
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: RecordContextMenu(
        actions: [
          RecordContextAction(
            label: S.quotationsDetailsTitle,
            icon: Icons.description_outlined,
            onSelected: () => _openDetail(q.id),
          ),
          copyIdAction(context, q.id),
        ],
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // D-251: شريط العائلة — من اتجاه الوثيقة (D-263).
                Container(
                    width: kDiqqahFamilyStripWidth, color: familyColor),
                Expanded(
                  child: InkWell(
                    onTap: () => _openDetail(q.id),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // السطر الأول (D-260): الرقم والتاريخ حصراً —
                          // الجهة تحملها أيقونتها وشريط عائلته.
                          Row(children: [
                            Icon(quotationDirectionIconOf(q.direction),
                                color: familyColor, size: 18),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${q.number.isEmpty ? quotationStateLabelOf(q.state) : q.number}'
                                ' · ${displayDate(q.quoteDate)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${formatMoneyMinor(q.totalDocMinor, _currencyUnits[q.currencyId] ?? 2)}'
                              '${currencyCode.isEmpty ? '' : ' $currencyCode'}',
                              maxLines: 1,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontFeatures: [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ]),
                          const SizedBox(height: 4),
                          // السطر الثاني: الطرف والصلاحية وشارة الحالة
                          // المحايدة (D-251 — النص يفرّق).
                          Row(children: [
                            Expanded(
                              child: Text(
                                '${q.partyName ?? '—'} · '
                                '${S.quotationsValidUntilShort(q.validUntil)}',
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
                            ),
                            Container(
                              key: ValueKey('quotation_state_${q.id}'),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: neutral.bg,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: neutral.border),
                              ),
                              child: Text(
                                quotationStateLabelOf(q.state),
                                style: TextStyle(
                                  color: neutral.fg,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ]),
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

/// ═══ نموذج العرض (مسودة) ═══
