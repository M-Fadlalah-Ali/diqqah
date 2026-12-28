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

/// سطر النموذج قبل الحفظ — بنمط سطر نموذج الطلبات حرفاً (لقطة الوحدة
/// ثلاثية الأركان والكمية محسوبة بالواجهة قبل الاستدعاء).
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

/// نموذج مسودة عرض — الإنشاء والتعديل (المسودة حرة وما خرج مجمّد —
/// قاعدة 2). الاتجاه يثبت بالفتح لا مبدّل داخلي (عزل الإدخال)،
/// والترقيم ليس هنا — لحظة الإرسال حصراً (قاعدة 3).
///
/// الصلاحية (D-264): مدخلها أيام (الافتراض 10) والانتهاء محسوب
/// معروض لحظياً بجوارها، وانتقاء التقويم يعمل عكسه (التاريخ يُدخل
/// فيُحسب عدد الأيام) — فالبابان متفقان دائماً.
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
    // س251/D-280 (بكلمة المالك «نفذ حماية الفقدان» و«نفذ ما هو عليه
    // العرف»): لقطة النقاوة بعد اكتمال التحميل والتعبئة — حرس المغادرة
    // يقارن بها فما تغير محتوى غير محفوظ يُوقف على نافذة القرار.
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
      // س421 (ب — v56): لقطة العرض المخزنة تعبّئ الحقل بلسان الإنسان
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
    // س421: المعَبأ بلسان الإنسان (15000) لا المكبَّر (15000000).
    setState(() => _fxRate.text = displayRateToBase(rate.rateToBase));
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
      setState(() {
        _busy = false;
      });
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
                // D-288 (س272): لا بطاقة أخطاء علوية — الإشعار الموحد
                // قرب الزر يسمّي السبب.
                // D-285 (س272): حقل الطرف القابل للكتابة بتصفية فورية
                // وتطبيع عربي وترتيب الإعدادات والإضافة الفورية.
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
                // D-264 — مدخل الصلاحية أيام والانتهاء محسوب معروض
                // لحظياً بجواره، وانتقاء التقويم يعمل عكسه: يُدخل
                // التاريخ فيُحسب عدد الأيام عكسه فالبابان متفقان.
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
                        // D-264: الباب العكسي — انتقاء التقويم يُدخل
                        // تاريخ الانتهاء مباشرة فيُحسب عدد الأيام عكسه
                        // فالبابان متفقان دائماً (نمط منتقي س182 ذاته).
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

/// تفصيل العرض — معرفاته وأسطره وأفعاله محروسِة آلةَ الحالات: المسودة
/// إرسال وتعديل وحذف، والمُرسَل قبول أو رفض، والمقبول تحويل أو إغلاق
/// التحويل بكلمة صريحة، والأطراف النهائية عرضٌ حصراً. وللمقبول خلاصة
/// التحويل المحسوبة (المعروض والمحوَّل والمتبقي بالصنف) وبنوده
/// المحوَّلة مخطوطة، والأبناء الأوامر بروابطهم.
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
      // د3 (توحيد الشريط العلوي لشاشات التحرير والتفصيل): التسمية
      // القائمة بالنوع والرقم — والطباعة والمشاركة أيقونتا الشريط
      // بعد أن كانا زرّين بجسم التفاصيل (عقد أرشيف الفواتير القائم).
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
                      FilledButton.icon(
                        onPressed: _send,
                        icon: const Icon(Icons.send_outlined),
                        label: Text(S.quotationsSendAndNumber),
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
                      FilledButton.icon(
                        onPressed: _accept,
                        icon: const Icon(Icons.task_alt_outlined),
                        label: Text(S.quotationsAcceptAction),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            foregroundColor:
                                Theme.of(context).colorScheme.error),
                        onPressed: _reject,
                        icon: const Icon(Icons.block_outlined),
                        label: Text(S.quotationsRejectAction),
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
