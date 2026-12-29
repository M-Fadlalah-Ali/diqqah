import 'dart:async' show Timer;
import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'item_images.dart';
import 'app_theme.dart';
import 'adaptive.dart';
// D-255 (الموجة 5 س299): شل سطح المكتب المزدوج — Master-Detail.
import 'desktop_shell.dart';
import 'dq_log.dart';
import 'doc_labels.dart';
import 'print_copies.dart';
import 'print_image_prefs.dart';
import 'print_service.dart';
import 'share_flow.dart';
import 'input_formatters.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'drilldown.dart' show showItemSheet;
import 'session.dart';
import 'tafqit.dart';
import 'delivery_summary.dart';
import 'doc_bar.dart';
import 'currency_display.dart';
import 'date_picker.dart';
import 'context_menu.dart';
import 'cost_mechanism_display.dart';
import 'hijri_display.dart';
import 'list_display.dart';
import 'empty_state.dart';
import 'filter_sheet.dart';
import 'form_guard.dart';
import 'form_feedback.dart';
import 'item_search_field.dart';
import 'party_search_field.dart';
// D-299 (س275): مقرّ السحبة — إجمالي السطر وإجمالي الفاتورة يكشفان
// ربحهما المكتوم بسحبة واحدة من اليمين إلى اليسار حصراً.
import 'swipe_reveal.dart';
// D-286: بطاقتا الإضافة الفورية — الكاملتان القائمتان نفسهما.
import 'items_screen.dart' show ItemEditScreen;
import 'parties_screen.dart' show PartyEditScreen;
import 'l10n/app_strings.dart';
import 'money_field.dart' show MoneyInputFormatter;

// الأجزاء أدناه تكمل هذه المكتبة (نقل حرفي — الخطوة 8-ب):
// كل جزء وحدة متماسكة، والفصل تنظيمي فقط فالخصوصية والمفاتيح كما هي.
part 'invoice_detail.part.dart';
part 'invoice_edit.part.dart';
part 'invoices_archive_bits.part.dart';
part 'invoices_print.part.dart';


/// شاشة الفواتير — دفعة (6-ج) واجهات الإدخال (س-86..س-88، D-094 معروض):
/// الوحدة مفتوحة من الهيكلية بعد اعتماد المالك لبوابة (6-ب) بلفظه
/// «اعتمدها» (س36)، والقائمة قراءة لحظية من المرحّل حصراً (لا جداول
/// تجميع — D-089)، والمدى والفلتر تحسينان للعرض لا قراراً — والمدى
/// المُدخل يُدقق قبل لمس القاعدة (D-077).
/// جهة الأرشيف (س202 — بأمر المالك «قم بتنفيذ المطلوب 1-5»): بلاطتا
/// «المبيعات»/«المشتريات» بالرئيسية تفتحان الأرشيف بجهته — البيع
/// ومردوده معاً أو الشراء ومردوده معاً — والفراغ مدخل الأرشيف المحايد
/// بكل الأنواع (مرجع الاختبارات والروابط الأخرى).
enum InvoiceArchiveSide {
  sales,
  purchases;

  /// س238 (المرحلة د-1): قيم المعرّف ثوابت ترجمة حصراً فلا تحمل S —
  /// الاسم واللسان يُحلّان وقت القراءة عبر الوكيل فيتبعان اللغة
  /// الفعالة (نقض موثق لثابت الترجمة — §79/D-241/1).

  /// اسم الجهة بلسان البلاطة — عنوان الشاشة به.
  String get title => switch (this) {
        sales => S.salesLabel,
        purchases => S.purchasesLabel,
      };

  /// لسان الجهة بورقة الإدخال.
  String get laneLabel => switch (this) {
        sales => S.salesAndReturns,
        purchases => S.purchasesAndReturns,
      };
}

/// قيمة فلتر الجهة بالمنسدل — المجموعتان المقبولتان بreport التخزين
/// حرفاً (س202)، فوراء كل منهما نوعاها معاً.
const String kSideFilterSales = 'sales';
const String kSideFilterPurchases = 'purchases';

class InvoicesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// س202: الجهة المبدئية من بلاطة الرئيسية — تضبط الفلتر عند الفتح
  /// وتحوّل ورقة الإدخال إلى نوعَي الجهة حصراً، والفراغ الأرشيف المحايد.
  final InvoiceArchiveSide? initialSide;

  /// س245 (D-261 — «اليوم» الافتراض بكلمة المالك «أطلب منك تعيين اليوم
  /// ليكون الافتراضي في سجل الفواتير والطلبات وعروض الأسعار»): مدى
  /// التاريخ عند افتتاح السجل — الافتراض «اليوم» فأول قائمة تصل محكومة
  /// به، وnull الصريح يعني المدى الفارغ (القائمة الكاملة) — عقد
  /// الاختبارات التي تريد السجل كاملاً وسبيل مسح الفلاتر ذاته.
  final DiqqahRangePreset? initialDatePreset;

  const InvoicesScreen(
      {super.key,
      required this.db,
      this.initialSide,
      this.initialDatePreset = DiqqahRangePreset.today});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  /// س408 (ج-1 — كتالوق §6): أزرار الكتابة تختفي من واجهة دور
  /// القراءة فقط (الآلية المزدوجة — والمحرك يرفض الكتابة وحده):
  /// زر إنشاء هذا السطح يغيب لصاحب الدور القارئ.
  /// س409 (ج-2): وزيادة — فعل الإنشاء الفعّال (الدور + الاستثناء)
  /// تدرجه: من لا يملك إنشاء الفواتير لا يرى زره (المحرك يرفضه
  /// وحده — الآلية المزدوجة).
  late final Future<bool> _writesBlocked = loadSession(widget.db)
      .then((s) =>
          (s?.isReadOnly ?? false) ||
          !(s?.allowsAction('invoices', kInvoicesCreateKey) ?? true));


  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();

  /// D-273 (س250 — بكلمة المالك «إذن انقل الأيقونات إلى الشريط العلوي»
  /// وهدفه «الهدف من ذلك ضغط ما يعرض قدر الإمكان»): لقطة السذاجة الأولى
  /// — المدى والنوع كما دخل السجل — يُحاسب عليها عدّاد القُمع فلا يعدّ
  /// الافتراض («اليوم» وفلتر جهة الدخول) نشطاً ويعدّ كل انحراف عنه
  /// (العدّاد يصعد بمدى أو فلتر وينزل بالمسح إلى صفره).
  late final String _initialFrom;
  late final String _initialTo;
  late final String? _initialKind;

  /// D-273: عدسة البحث — حقل البحث يقيم مكان عنوان الشريط العلوي
  /// (الإغلاق يمسح الكلمة فلا يبقى شرط تصفية خفي) والجسم للقائمة وحده.
  bool _searchOpen = false;

  /// س210 (بحث م11 — بأمر المالك «انتقال أرشيف الفواتير للقاعدة
  /// الزمنية الموحدة مع بحث م11»): حقل البحث المكتوب ينتظر زر
  /// «عرض» بعرف D-077 (الجاهز لحظي والمكتوب بزر عرض — قرار س208
  /// الموثق)، والنمط م11 بعنوانه الدائم وأيقونته المسبقة بنمط بحث
  /// الأطراف س206 حرفاً.
  final TextEditingController _search = TextEditingController();

  /// قيمة البحث المطبّقة لحظة آخر إعادة تحميل (عرض أو اختيار جاهز)
  /// — فالعرض المطبوع والمصدّر صورة العرض ذاتها (عرف F-166).
  String _appliedQuery = '';

  /// س301 (درس جولة CI 621): حالة فراغ الصفوف التي تحكم تمكين زر
  /// مشاركة الأرشيف بالشريط العلوي — تُتَتبَّع لتُعاد بناء الشاشة إن
  /// انقلبت فقط (مرة واحدة لا حلقة).
  bool _rowsEmptyBeforeBuild = true;

  /// قيمة التخزين لنوع الفلتر — null يعني الكل.
  String? _kind;

  /// س221 — حد العرض المتدرج للقائمة (إعادة تشكيل قوائم المستندات):
  /// شحنة [kListDisplayPageSize] صفّاً ثم توسيع بضغطة، ويصفر مع كل
  /// استعلام جديد فالفلتر المنعش يبدأ من أعلى القائمة.
  int _displayLimit = kListDisplayPageSize;

  /// الدفعة 21 (F-168): قيمة فلتر الاستلام — null الكل وإلا
  /// 'undelivered' أو 'partial' أو 'received'.
  String? _receipt;

  /// س164: فلتر الحالة — null الكل وإلا 'draft' (المسودات) أو
  /// 'posted' (المرحّلة) — لسان صاحب البوابة الذي يبحث عن مسودات
  /// الآخرين (التعليق ملغى س164).
  String? _state;

  /// س235: شريط المدى الفوري الموحد — المصدر الواحد لأزرار التاريخ
  /// الخمسة وحقلي من/إلى بحرسيه (التلوين والديبونس) — والمسح الشامل
  /// يفرّغه بمفتاحه (clear) فلا تكرار تحميل.
  final GlobalKey<DiqqahInstantRangeBarState> _rangeBarKey =
      GlobalKey<DiqqahInstantRangeBarState>();

  /// س234 (المرحلة ب/3): ديبونس البحث — زر «عرض» رُفع فالكتابة
  /// تُطبَّق بتأخير قصير (نصف ثانية بلا ضغط آخر حرف).
  Timer? _applyDebounce;

  /// D-255 (الموجة 5 س299 — شل سطح المكتب المزدوج): معرف الفاتورة
  /// المختارة بلوحة التفاصيل على العريض — null قبل أول اختيار (بديل
  /// الفراغ بلسانه) والاختيار يستبدل اللوحة فوراً بلا شاشة منبثقة —
  /// وعند الحد وأدنه لا قيمة له (المسار القائم شاشةً كاملة كما كان).
  int? _desktopDetailId;

  /// س101: خيارات فلتر الحالة — الثلاثية المألوفة.
  static final List<(String?, String)> _stateChoices = [
    (null, S.allStatuses),
    ('draft', S.draftsLabel),
    ('posted', S.postedLabel),
  ];

  /// س164: جلسة صاحب الأرشيف — أصحاب بوابة «ترحيل مسودات الآخرين»
  /// يرون زر الترحيل على المسودات، والفراغ (فشل قراءة أو لا دور) لا زر
  /// — الترحيل عملٌ مال فسقوطه مغلق لا مفتوح، ومسودة صاحب اليد
  /// تُرحَّل بيده من التفاصيل بلا بوابة (فصل الأيدي).
  SessionInfo? _session;

  bool get _canPostOthers => _session?.canPostOthersInvoices ?? false;
  /// الدفعة 21 (F-168): الصفوف المعروضة حالياً — بطاقة أزرار الطباعة
  /// والتصدير في الشريط العلوي تقرؤها، فالمطبوع والمصدّر صورة العرض
  /// ذاتها (عرف F-166).
  List<InvoiceListRow>? _listRows;

  Future<List<InvoiceListRow>>? _rows;

  /// س221 (عزل النوع بأمر المالك «النوع يعرض 7 خيارات نصفها للبيع
  /// ونصفها للمشتريات دون تمييز ينبغي العزل»): خيارات النوع بجهة
  /// الأرشيف — الجهة المفتوحة لا ترى أنواع الجهة الأخرى إطلاقاً
  /// (المبيعات ببيعها ومردوده والمشتريات بشرائها ومردوده، و«الكل»
  /// فيها جهتها كلها لا القاعدة كلها)، والدخول الحيادي (سجل الفواتير)
  /// يبقى جامعاً بألسنة معلّمة بالجهة فلا خيار بلا تمييز.
  List<(String?, String)> get _kindChoices => switch (widget.initialSide) {
        InvoiceArchiveSide.sales => [
          (kSideFilterSales, S.salesAllFilter),
          (InvoiceKind.sale.storageValue, InvoiceKind.sale.label),
          (InvoiceKind.saleReturn.storageValue, InvoiceKind.saleReturn.label),
        ],
        InvoiceArchiveSide.purchases => [
          (kSideFilterPurchases, S.purchasesAllFilter),
          (InvoiceKind.purchase.storageValue, InvoiceKind.purchase.label),
          (InvoiceKind.purchaseReturn.storageValue,
              InvoiceKind.purchaseReturn.label),
        ],
        null => [
          (null, S.allTypes),
          (kSideFilterSales, S.salesTypeFilter),
          (kSideFilterPurchases, S.purchasesTypeFilter),
          (InvoiceKind.sale.storageValue, S.salesInvoiceType),
          (InvoiceKind.saleReturn.storageValue, S.salesReturnType),
          (InvoiceKind.purchase.storageValue, S.purchaseInvoiceType),
          (InvoiceKind.purchaseReturn.storageValue, S.purchaseReturnType),
        ],
      };

  /// الدفعة 21 (F-168): خيارات فلتر الاستلام — ثلاث حالات لا اثنتان
  /// لأن الثنائية تخفي الجزئي (فاتورة سُلّم نصفها تظهر «غير مستلم»
  /// كذباً).
  static final List<(String?, String)> _receiptChoices = [
    (null, S.allLabel),
    ('undelivered', S.notReceived),
    ('partial', S.partialLabel),
    ('received', S.fullyReceived),
  ];

  @override
  void initState() {
    super.initState();
    // س202: بلاطة الجهة تفتح الأرشيف بفلتر جهتها من أول لحظة — المبيعات
    // تُرى ببيعها ومردودها والمشتريات بشرائها ومردودها بلا تبديل يدوي.
    _kind = switch (widget.initialSide) {
      InvoiceArchiveSide.sales => kSideFilterSales,
      InvoiceArchiveSide.purchases => kSideFilterPurchases,
      null => null,
    };
    // س245 (D-261): «اليوم» الافتراض — الحقلان يملآن قبل أول تحميل
    // فأول قائمة تصل محكومة به من غير ازدواج استعلام، والشريط يُخبره
    // بinitialPreset فيتلون اختصاره من أول بناء.
    if (widget.initialDatePreset != null) {
      final (f, t) =
          diqqahRangeShortcutDates(widget.initialDatePreset!);
      _from.text = f;
      _to.text = t;
    }
    // D-273 (س250): لقطة السذاجة الأولى بعد ملء الافتراضات — عدّاد
    // القُمع يحاسب الانحراف عنها فلا يعدّ الافتراض فلتراً نشطاً.
    _initialFrom = _from.text;
    _initialTo = _to.text;
    _initialKind = _kind;
    _reload();
    _loadSession();
    // س234 (المرحلة ب/3): التطبيق الفوري — البحث يستمع للكتابة
    // فيطبقها بتأخير قصير (والمدى بشريطه الموحد س235).
    _search.addListener(_onSearchTyped);
  }

  @override
  void dispose() {
    _applyDebounce?.cancel();
    _from.dispose();
    _to.dispose();
    _search.dispose();
    super.dispose();
  }

  /// س234: الكتابة بالبحث — تأخير قصير ثم التحميل (الديبونس بلا ضغط).
  void _onSearchTyped() {
    _applyDebounce?.cancel();
    _applyDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      _reload();
    });
  }

  /// D-273 (س250): إغلاق عدسة البحث — يمسح الكلمة فلا يبقى شرط تصفية
  /// خفي بعد إخفاء الحقل، ويلغي الديبونس المعلق ثم يطبق الفراغ فوره
  /// (لا عودة متأخرة بعد الإغلاق).
  void _closeSearch() {
    setState(() => _searchOpen = false);
    _search.clear();
    _applyDebounce?.cancel();
    _reload();
  }

  /// D-273 (س250): اختصار المدى الحالي — أيّ قائمة القانون الخمسة
  /// يطابق موعدي الحقلين حرفاً (للتلوين الصادق عند فتح ورقة القُمع)،
  /// وnull لمدى مخصص أو فارغ.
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

  /// D-273 (س250): عدّاد الفلاتر النشطة على القُمع — الانحراف عن السذاجة
  /// الأولى: المدى إن خالف موعدي الافتتاح، والنوع إن خالف جهة الدخول،
  /// والاستلام والحالة إن خُتما بغير الكل — يصعد بواحد وينزل بالمسح
  /// الشامل (البحث ليس فلتر قُمع — للعدسة إغلاقها ومسحها المستقلان).
  int get _activeFilterCount {
    var n = 0;
    if (_from.text.trim() != _initialFrom || _to.text.trim() != _initialTo) {
      n++;
    }
    if (_kind != _initialKind) n++;
    if (_receipt != null) n++;
    if (_state != null) n++;
    // D-285: فلتر الطرف فلتر قُمع كامل العدّ (عقد D-273).
    if (_partyFilterId != null) n++;
    return n;
  }

  /// D-273 (س250): ورقة القُمع الموحدة — ورقة سفلية واحدة تجمع المدى
  /// بشريطه القائم والفلاتر الثلاثة رقائق أيقونة+لسان بلا زر تطبيق
  /// (عقد D-234 يسري داخلها كما يسري خارجها)، و«مسح الفلاتر» بالقاع
  /// عقداً واحداً موحداً (يمسح ويغلق) — والجسم للقائمة وحده لا سطر
  /// قبله.
  Future<void> _openFilterSheet() {
    return showDiqqahFilterSheet(
      context: context,
      title: Text(S.filtersAction),
      // D-285 (س272): خانة الطرف — المكوّن المحلي المستقل يحمل حالته
      // داخل الورقة (الفوري كالرقائق بعقد D-273) ويبلغ الشاشة فتطبق.
      partySection: _ArchivePartyFilter(
        db: widget.db,
        initialPartyId: _partyFilterId,
        onChanged: (partyId) {
          setState(() => _partyFilterId = partyId);
          _reload();
        },
      ),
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
          keyName: 'kind',
          label: S.typeLabel,
          selected: _kind,
          choices: [
            for (final (v, label) in _kindChoices)
              DiqqahFilterChoice(
                value: v,
                label: label,
                icon: invoiceKindFilterIcon(v),
                keyName: v ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _kind = v as String?);
            _reload();
          },
        ),
        DiqqahFilterSection(
          keyName: 'receipt',
          label: S.receiptLabel,
          selected: _receipt,
          choices: [
            for (final (v, label) in _receiptChoices)
              DiqqahFilterChoice(
                value: v,
                label: label,
                icon: v == null
                    ? Icons.all_inclusive_outlined
                    : Icons.local_shipping_outlined,
                keyName: v ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _receipt = v as String?);
            _reload();
          },
        ),
        DiqqahFilterSection(
          keyName: 'state',
          label: S.statusLabel,
          selected: _state,
          choices: [
            for (final (v, label) in _stateChoices)
              DiqqahFilterChoice(
                value: v,
                label: label,
                icon: v == null
                    ? Icons.all_inclusive_outlined
                    : Icons.description_outlined,
                keyName: v ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _state = v as String?);
            _reload();
          },
        ),
      ],
      onClear: _clearFilters,
    );
  }

  /// س234 (المرحلة ب/3): مسح الفلاتر — البحث والمدى والنوع والاستلام
  /// والحالة إلى سذاجتها الأولى (النوع بجهة الدخول إن دخل ببلاطة
  /// جهة) ثم التحميل — فالبداية النظيفة بضغطة واحدة بلا تفكيك يدوي.
  void _clearFilters() {
    // D-273 (س250): المسح يستدعي مستمع البحث فيجدول ديبونساً جديداً —
    // فالإلغاء بعد المسح لا قبله (لا عودة متأخرة بعد الضغطة).
    _search.clear();
    _applyDebounce?.cancel();
    // س235: الشريط الموحد يفرّغ حقليه وتلوينه بلا تحميل (clear)
    // — والشاشة تفرغ ما عندها وتحمل مرة واحدة.
    _rangeBarKey.currentState?.clear();
    setState(() {
      _kind = switch (widget.initialSide) {
        InvoiceArchiveSide.sales => kSideFilterSales,
        InvoiceArchiveSide.purchases => kSideFilterPurchases,
        null => null,
      };
      _receipt = null;
      _state = null;
      // D-285: الطرف مع المسح الشامل.
      _partyFilterId = null;
    });
    _reload();
  }

  void _reload() {
    // المدى الفاسد يرمي داخل الـFuture فيُعرض بلسان المدقق من الـFutureBuilder
    // — لا صمت ولا انهيار (D-077: المدقق حرس أول).
    setState(() {
      // س210 (بحث م11): البحث المكتوب يُطبّق لحظة إعادة التحميل حصراً
      // — الكتابة وحدها لا تعيد شيئاً (القاعدة الزمنية الموحدة).
      _appliedQuery = _search.text.trim();
      // س221: استعلام جديد فالحد المتدرج يصفر — البدء من أعلى القائمة.
      _displayLimit = kListDisplayPageSize;
      // س202: مجموعتا الجهة تمرّان بفلتر الجهة لا بنوع مفرد — والنوع
      // الفردي يمرّ حرفاً كما كان.
      final isSide = _kind == kSideFilterSales || _kind == kSideFilterPurchases;
      // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
      _rows = dqLogged(
          widget.db,
          'invoices.list',
          () => widget.db.invoicesListReport(
                fromText: _from.text.trim(),
                toText: _to.text.trim(),
                kindStorageValue: isSide ? null : _kind,
                sideFilter: isSide ? _kind : null,
                // الدفعة 21 (F-168): فلتر الاستلام يمرّ للقاعدة مع البقية.
                receiptFilter: _receipt,
                // س101: فلتر الحالة — معلّقات المندوبين بلسان المعتمد.
                stateFilter: _state,
                // D-285 (س272): فلتر الطرف بعينه — بوابة س-147 القائمة.
                partyId: _partyFilterId,
              ));
    });
  }

  /// D-285 (س272): فلتر الطرف المختار بعينه (null الكل).
  int? _partyFilterId;

  /// س101: قراءة الجلسة مرة واحدة — من يملك الاعتماد يرى زره.
  Future<void> _loadSession() async {
    final s = await loadSession(widget.db);
    if (!mounted) return;
    setState(() => _session = s);
  }

  /// س164: نافذة تأكيد الترحيل — الترحيل يمس المخزون والدفتر
  /// والذمة فالقرار بضغطة واعية لا بصمت زر.
  Future<bool> _confirmApprove(InvoiceListRow row) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title:  Text(S.postDraftTitle),
        content: Text(
          S.postDraftBody(invoiceRowDisplayLabel(row), formatMinorAmount(row.totalDocMinor), row.currencyCode),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:  Text(S.keepAsDraft),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:  Text(S.postNow),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  /// س164: الترحيل من الأرشيف — المحرك ذاته (postInvoice) فلا مسار
  /// موازٍ، والخطأ بلسان مدققه والنجاح تحديثاً للقائمة.
  Future<void> _approve(InvoiceListRow row) async {
    if (!await _confirmApprove(row)) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.db.postInvoice(row.id);
      final posted = await widget.db.invoiceById(row.id);
      messenger.showSnackBar(SnackBar(
        content: Text(posted == null || posted.number.isEmpty
            ? S.invoicePosted
            : S.postedWithNumber(posted.number)),
      ));
      _reload();
      // س119: الترحيل من الأرشيف يفتح أمر الطباعة بنسختَيه أيضاً.
      if (!mounted) return;
      await showInvoicePrintCopiesDialog(context, widget.db, row.id);
    } on InvoiceValidationException catch (e) {
      await dqLog(widget.db, e, context: 'invoices.post');
      // الرمز DQ-1001 للسجل والمرجع لا نص المستخدم (س204 — م03) —
      // ن-78 (م10): ومبالغ الرسائل بلسان عملتي المستند والأساس
      // (كود الفاتورة الظاهر يفتح خاناته من جدول العملات).
      final currencies = await widget.db.currenciesOf();
      final doc = _archiveMessageCurrency(currencies, row.currencyCode);
      final base = _baseOf(currencies);
      messenger.showSnackBar(SnackBar(
        content: Text(
          S.postRejected(
            [
              for (final err in e.errors)
                describeInvoiceValidationError(err, doc: doc, base: base)
            ].join(' · ')
          ),
        ),
        duration: const Duration(seconds: 5),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoices.post');
      messenger.showSnackBar(SnackBar(
        content: Text(S.postFailed(e, dqTag(e))),
      ));
    }
  }

  void _openNew() async {
    // عزل الإدخال من الأرشيف أيضاً (س-163/D-161): النوع بالضغط الصريح لا
    // قائمة انتقاء بالنموذج، وورقة الاختيار سطور قائمة (D-272) بنمط
    // الطلبات وعروض الأسعار ذاته لا أزرار — فالورقة قائمة اختيار لا
    // إجراء موضعي، وبالأسر الأربعة نمط واحد: ورقة الإنشاء سطور.
    // س202: ورقة الاختيار بإدراك الجهة — من بلاطة المبيعات نوعاها حصراً
    // (البيع ثم مردوده) ومن المشتريات نوعاها، والبلا المحايد الأربعة
    // عرف س-163 — والضغط الصريح لا يزال هو التحديد لا انتقاء بالنموذج.
    final kinds = <InvoiceKind>[
      ...switch (widget.initialSide) {
        InvoiceArchiveSide.sales => [
            InvoiceKind.sale,
            InvoiceKind.saleReturn,
          ],
        InvoiceArchiveSide.purchases => [
            InvoiceKind.purchase,
            InvoiceKind.purchaseReturn,
          ],
        null => [
            InvoiceKind.sale,
            InvoiceKind.purchase,
            InvoiceKind.saleReturn,
            InvoiceKind.purchaseReturn,
          ],
      },
    ];
    final kind = await showModalBottomSheet<InvoiceKind>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // س249/D-272: ترويسة عادية كترقيمة الطلبات وعروض الأسعار —
            // بلا عريض فالورقة سطور هادئة والجاذب الأوحد زر الإضافة.
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                widget.initialSide == null
                    ? S.newInvoiceChooseType
                    : S.newInvoiceOfType(widget.initialSide!.laneLabel),
              ),
            ),
            for (final k in kinds) _sheetKindRow(sheetContext, k),
          ],
        ),
      ),
    );
    if (kind == null || !mounted) return;
    final created = await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
          builder: (_) => InvoiceEditScreen(db: widget.db, initialKind: kind)),
    );
    if (created == true) {
      _reload();
    } else if (created is int) {
      // س119: أمر الطباعة الواحد بعد إضافة/ترحيل الفاتورة — النسختان
      // مفعلتان افتراضياً والإزالة لهذه المرة فقط (الحالة لا تُكتب).
      _reload();
      if (!mounted) return;
      await showInvoicePrintCopiesDialog(context, widget.db, created);
    }
  }

  /// سطر نوع بورقة الإنشاء السفلية — س249/D-272: نمط سطور الطلبات
  /// وعروض الأسعار (اختيار بقائمة لا أزرار — الورقة قائمة اختيار لا
  /// إجراء موضعي)، والأيقونة بلون عائلة النوع (س186) إشارة دلالية
  /// هادئة بلا تلوين السطر كله، وبلا عنوان فرعي — فالفرق بين الفاتورة
  /// ومردودها بديهي لمحاسب (اتساقاً مع قوس تقليم النصوص D-270).
  Widget _sheetKindRow(BuildContext sheetContext, InvoiceKind kind) {
    final lane = invoiceKindLane(sheetContext, kind);
    return ListTile(
      leading: Icon(invoiceKindIcon(kind), color: lane.fg),
      title: Text(kind.label),
      onTap: () => Navigator.of(sheetContext).pop(kind),
    );
  }

  void _openDetail(int invoiceId) {
    // D-255 (الموجة 5 س299 — شل سطح المكتب المزدوج): فوق حد م06 تفتح
    // البطاقةُ تفاصيلَها بلوحة الشل لا بشاشة منبثقة — نص القرار: «الاختيار
    // من القائمة يفتح التفاصيل في اللوحة لا بشاشة منبثقة» — وعنده وأدنه
    // الدفع بشاشة كاملة كما كان حرفاً فلا موضع مختبر يتحرك.
    if (diqqahDesktopShellActive(context)) {
      if (_desktopDetailId == invoiceId) return;
      setState(() => _desktopDetailId = invoiceId);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvoiceDetailScreen(db: widget.db, invoiceId: invoiceId),
      ),
    );
  }

  /// س-133 (D-127، دفعة 11): الطباعة السريعة من القائمة مباشرة —
  /// كانت الطباعة أيقونتين مدفونتين بأعلى التفاصيل فلم يجدها المالك
  /// بلفظه «طباعة الفاتورة غير متاحة» — فالقسيمة الواحدة الآن بضغطة
  /// من كل صف (والآن خلف زر (⋯) بعقد D-246)، والفشل رسالة لا صمت.
  Future<void> _quickPrint(BuildContext context, int invoiceId) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await buildInvoicePrintoutBytes(widget.db, invoiceId);
      if (!context.mounted) return;
      await printPdfBytes(context, bytes);
    } catch (e) {
      await dqLog(widget.db, e, context: 'invoice.quick_print');
      messenger.showSnackBar(
        SnackBar(content: Text(S.printFailed(e, dqTag(e)))),
      );
    }
  }

  /// بطاقة سجل الأرشيف المزدوجة (D-246/D-252 — ملزمة بقرار المالك
  /// الخماسي 2026-12-02 + شريط العائلة D-251): سطران لا غير — الأول:
  /// الرقم (باسم نوعه) والتاريخ بادئين والمبلغ بالطرف المقابل برقم
  /// جدولي بفواصل الآلاف لا يتراكب أبداً، والثاني: اسم الزبون/المورد
  /// وشارة الحالة — والطباعة والتصدير خلف زر (⋯) لا أعمدة دائمة،
  /// وشريط العائلة الرفيع (4px) يحمل الهوية قبل قراءة أي نص، وزر
  /// ترحيل مسودة الآخرين (س164) ظاهر بعرف «فعل لا عرض»، والافتراضي
  /// نقر البطاقة عرض التفاصيل.
  Widget _archiveCard(BuildContext context, InvoiceListRow row) {
    final kind = InvoiceKind.fromStorage(row.kind);
    final familyColor =
        diqqahFamilyColor(context, invoiceKindFamily(kind));
    final neutral = diqqahLanesOf(context).neutral;
    return Card(
      key: ValueKey('invoice_row_${row.id}'),
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ClipRRect(
        // نفس زوايا البطاقة (س203) — يقصّ الشريط والموجة لحدّها.
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // D-251: شريط العائلة الرفيع — 4px بحافة البداية.
              Container(width: kDiqqahFamilyStripWidth, color: familyColor),
              Expanded(
                child: InkWell(
                  onTap: () => _openDetail(row.id),
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // السطر الأول (D-246 وس245/D-260 — كلمة المالك
                        // «إلغاء عبارة مردود بيع والاكتفاء بالرمز، الهدف
                        // أن يظهر تاريخ الفاتورة»): الرقم وحده بادئ
                        // السطر فالتاريخ يظهر معه — النوع تحمله أيقونته
                        // وشريط عائلته (والمردودان مخططان بعائلتيهما
                        // D-251) فلا ازدحام نصي، والمسودة بلا رقم فلسان
                        // حالتها القائم.
                        Row(children: [
                          Icon(invoiceKindIcon(kind),
                              color: familyColor, size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${row.number.isEmpty ? invoiceRowStateLabel(row) : row.number}'
                              ' · ${displayDate(row.invoiceDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${formatMinorAmount(row.totalDocMinor)}'
                            ' ${row.currencyCode}',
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
                        // السطر الثاني (D-246): اسم الطرف بادئاً وشارة
                        // الحالة مقابلة — وحالة الاستلام لسانها القائم
                        // (الدفعة 21/F-168 — لسان القائمة هو ذاته لسان
                        // المطبوع والCSV).
                        Row(children: [
                          Expanded(
                            child: Text(
                              '${row.counterpartLabel}'
                              ' · ${invoiceRowReceiptLabel(row)}',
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
                          // س164: زر الترحيل على المسودات لأصحاب
                          // البوابة حصراً — نفس المحرك لا مسار موازٍ.
                          if (row.state == 'draft' && _canPostOthers)
                            IconButton(
                              key: ValueKey('invoice_post_${row.id}'),
                              tooltip: S.postAction,
                              visualDensity: VisualDensity.compact,
                              icon:
                                  const Icon(Icons.task_alt_outlined),
                              onPressed: () => _approve(row),
                            ),
                          // شارة الحالة (D-246) — محايدة لا أحمر/أخضر
                          // (D-251: الهوية للعائلة والحالة يفرّقها النص).
                          Container(
                            key: ValueKey('invoice_state_${row.id}'),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: neutral.bg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: neutral.border),
                            ),
                            child: Text(
                              invoiceRowStateLabel(row),
                              style: TextStyle(
                                color: neutral.fg,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          // D-246: الطباعة والتصدير خلف زر (⋯) لا
                          // أعمدة دائمة.
                          _rowOverflowMenu(context, row),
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
    );
  }

  /// قائمة (⋯) لسجل الأرشيف (D-246): التفاصيل والطباعة السريعة ونسخ
  /// المعرّف — مفاتيحها المستقلة (س234) باقية داخل القائمة، وفعالياتها
  /// الأصل نفسها لا مسار جديد.
  Widget _rowOverflowMenu(BuildContext context, InvoiceListRow row) {
    PopupMenuItem<String> item(
      String value,
      Key key,
      IconData icon,
      String label,
    ) {
      return PopupMenuItem<String>(
        key: key,
        value: value,
        child: Row(children: [
          Icon(icon, size: 18),
          const SizedBox(width: 10),
          Text(label),
        ]),
      );
    }

    return PopupMenuButton<String>(
      key: ValueKey('invoice_more_${row.id}'),
      tooltip: S.moreActionsLabel,
      icon: const Icon(Icons.more_vert_outlined),
      onSelected: (value) async {
        switch (value) {
          case 'view':
            _openDetail(row.id);
          case 'print':
            await _quickPrint(context, row.id);
          case 'copy':
            await Clipboard.setData(
                ClipboardData(text: '${row.id}'));
            if (!mounted) return;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                  SnackBar(content: Text(kCopiedSnack)));
        }
      },
      itemBuilder: (menuContext) => [
        item('view', ValueKey('invoice_view_${row.id}'),
            Icons.visibility_outlined, S.invoiceDetailsTitle),
        item('print', ValueKey('invoice_print_${row.id}'),
            Icons.print_outlined, S.quickPrint),
        item('copy', ValueKey('invoice_copy_${row.id}'),
            kCopyIdIcon, kCopyIdLabel),
      ],
    );
  }

  /// س210 (بحث م11): مطابقة صف الأرشيف بالاستعلام على ألسنة العرض
  /// الثلاثة (الطرف والرقم والنوع) بتطبيع المجال الموثق D-064 —
  /// عرضٌ حصر فلا مساس بالمجال والتخزين حرفاً.
  ///
  /// D-303 (الموجة 6 — مفاتيح البحث أ و ب بإذن المالك «أوافق على
  /// تنفيذ ال3: أ و ب و ج...»): مفتاح أ (الملاحظة) — بيان الفاتورة
  /// وملاحظات أسطرها يُبحثان بذات التطبيع (الهمزات والتشكيل والأرقام
  /// الهندية) — ومفتاح ب (المبلغ) — أرقام مجموع الفاتورة المعروضة
  /// بلا فواصل الآلاف تطابق ما كُتب (بالفاصلة أو بالأرقام الهندية
  /// كلتاهما تُوحَّدان قبل المطابقة). ج (البحث بالصنف داخل الأسطر)
  /// بانتظار كلمة المالك فليس هنا.
  static bool _matchesArchiveQuery(InvoiceListRow row, String query) {
    final q = normalizeArabicForSearch(query);
    return normalizeArabicForSearch(row.counterpartLabel).contains(q) ||
        normalizeArabicForSearch(row.number).contains(q) ||
        normalizeArabicForSearch(invoiceRowDisplayLabel(row)).contains(q) ||
        normalizeArabicForSearch(row.narration ?? '').contains(q) ||
        normalizeArabicForSearch(row.lineNotes).contains(q) ||
        _matchesArchiveAmount(row, q);
  }

  /// D-303 (مفتاح ب): مطابقة المبلغ — الرقم المعروض بالبطاقة بفواصله
  /// يُقارن بالكتابة بلا فواصل، ف«115,000» يصيبها من كتب «115000» أو
  /// «١١٥٠٠٠» أو «115,000». الفارغ بعد التنظيف لا يطابق شيئاً حصراً
  /// (لا سطرًا بلا كلمة يظفر بالكل).
  static bool _matchesArchiveAmount(InvoiceListRow row, String normalizedQuery) {
    final q = normalizedQuery.replaceAll(',', '');
    if (q.isEmpty) return false;
    final digits =
        normalizeArabicForSearch(formatMinorAmount(row.totalDocMinor))
            .replaceAll(',', '');
    return digits.contains(q);
  }

  /// د7 (س316 — D-280)… ن-20 (س322): أعمدة أرشيف الفواتير — getter
  /// حي لا حقل مأسور: النصوص المبنية عند الإقلاع كانت تبقى بلغة
  /// الإقلاع بعد تبديل اللغة زمن التشغيل (س238) — والgetter يُبنى
  /// عند كل قراءة فيتبدل معها.
  static List<String> get _archiveColumns => [
        S.typeLabel,
        S.numberLabel,
        S.dateLabel,
        S.partyOrBoxLabel,
        S.statusLabel,
        S.receiptLabel,
        S.amountLabel,
      ];

  static List<List<String>> _archiveRows(List<InvoiceListRow> rows) => [
        for (final row in rows)
          [
            invoiceKindLabel(row.kind),
            row.number.isEmpty ? '—' : row.number,
            // الدفعة 23 (F-167/D-183): الهجري بجانب الميلادي حين يُفعَّل
            // الخيار — عرض لا إدخال والميلادي أساس التخزين دائماً.
            displayDate(row.invoiceDate),
            row.counterpartLabel,
            invoiceRowStateLabel(row),
            invoiceRowReceiptLabel(row),
            '${formatMinorAmount(row.totalDocMinor)} ${row.currencyCode}',
          ],
      ];

  /// الدفعة 21 (F-168) ثم D-258 (س244): مشاركة القائمة المعروضة
  /// بفلاترها كلها بمسار المشاركة — الصيغة (PDF أو CSV أو أكسل — D-313)
  /// فالنطاق فالوجهة (تنزيل أو حفظ على الجهاز) — فالزران المستقلان
  /// صارا أيقونة واحدة (D-257: الأيقونة لا النص، والبطاقة بلا أعمدة
  /// دائمة).
  ///
  /// D-313 (الموجة 6 — مرشح النطاقات): الثلاثة بترتيب الأوسع أولاً —
  /// (ج) كل السجلات من البداية بإعادة استعلام بلا مدى ولا فلاتر ولا
  /// بحث (الأوسط الافتراضي بطلب المالك «أريد النطاق الأوسع من البداية»)
  /// و(ب) نتيجة الفلاتر والمدى كاملة — عين التصدير القائم حرفاً —
  /// و(أ) المعروض حالياً — صفح العرض المعروضة بتدريجها لا كاملتها.
  Future<List<InvoiceListRow>> _shareScopeRows(
      DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.displayed:
        final current = _listRows;
        if (current == null) return const [];
        // صفح العرض المعروضة الآن — تدريج القائمة القائم حرفاً.
        return listDisplayPage(current, limit: _displayLimit);
      case DiqqahShareScope.filtered:
        // نتيجة الفلاتر والمدى والبحث السارية كاملة — عين القائم.
        return _listRows ?? const [];
      case DiqqahShareScope.allRecords:
        // كل السجلات من البداية — استعلام جديد بلا مدى ولا فلاتر.
        return await widget.db.invoicesListReport();
    }
  }

  Future<void> _shareList() async {
    final rows = _listRows;
    if (rows == null || rows.isEmpty) return;
    if (!mounted) return;
    await showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: S.invoicesLogPdf,
      csvName: S.invoicesLogCsv,
      excelName: S.invoicesLogXlsx,
      logContext: 'invoice.archive_share',
      scopes: DiqqahShareScope.values,
      buildPdf: (scope) async {
        final scoped = await _shareScopeRows(scope);
        return buildDocumentPdf(
          db: widget.db,
          title: S.invoicesLog,
          headerPairs: const [],
          columns: _archiveColumns,
          rows: _archiveRows(scoped),
          footerPairs: [
            (S.invoicesCount, '${scoped.length}'),
          ],
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _shareScopeRows(scope);
        // ن-91 (م10): الفاصل من الإعدادات — والعملة بلسان المبلغ
        // القائم (رسم الشاشة حرفاً F-166).
        return buildCsvSnapshot(
          title: S.invoicesLog,
          columns: _archiveColumns,
          // ن-45 (س322): الطرف/الصندوق (3) عمود اسم حر.
          textColumns: const [false, false, false, true, false, false, false],
          rows: _archiveRows(scoped),
          footer: [(S.invoicesCount, '${scoped.length}')],
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _shareScopeRows(scope);
        // D-313: أكسل بصورة العرض ذاتها — البنية التي يحملها CSV
        // والمطبوع حرفاً (باني المجال النقي).
        return buildXlsxSnapshot(
          title: S.invoicesLog,
          columns: _archiveColumns,
          rows: _archiveRows(scoped),
          footer: [(S.invoicesCount, '${scoped.length}')],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // D-255 (الموجة 5 س299 — شل سطح المكتب المزدوج): فوق حد م06
    // (800) يسكن سجل الفواتير شلَّ سطح المكتب — قائمة البطاقات
    // المزدوجة عموداً أول ولوحة تفاصيل السجل المختار ثانياً — وعنده
    // وأدنه البنية القائمة كما هي حرفاً فلا موضع مختبر يتحرك (docs/20
    // §5 بند 5: اختبارات الشاشات القائمة تجري تحت الحد).
    final desktopShell = diqqahDesktopShellActive(context);
    final listBody = _archiveListBody(desktopShell);
    return Scaffold(
      appBar: AppBar(
        // س202: عنوان الجهة بلسان بلاطتها — المبيعات/المشتريات من البلاطتين
        // والأرشيف المحايد بلسانه القائم.
        // D-273 (س250 — بكلمة المالك «إذن انقل الأيقونات إلى الشريط العلوي»):
        // العدسة تفتح البحث مكان العنوان (الإغلاق يمسح الكلمة فلا يبقى شرط
        // تصفية خفي) والقُمع يفتح ورقة الفلاتر الموحدة — والجسم للقائمة
        // وحده لا سطر قبله (ضغط ما يعرض قدر الإمكان).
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
            : Text(widget.initialSide?.title ?? S.invoicesTitle),
        actions: [
          // D-273: العدسة والإغلاق وجهان لعملة واحدة — الفتح يقيم الحقل
          // والإغلاق يمسح كلمته فلا يبقى شرط تصفية خفي بعد إخفائه.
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
          // D-273: القُمع وعلى كتفه عدّاد الفلاتر النشطة — لا زر ولا
          // سطر بالجسم (يصعد بمدى أو فلتر وينزل بالمسح الشامل).
          DiqqahFilterFunnelButton(
            activeCount: _activeFilterCount,
            onPressed: _openFilterSheet,
          ),
          // D-258 (س244): مسار المشاركة الثنائي — أيقونة مشاركة واحدة
          // بالشريط العلوي سطراً مستقلاً لا حشواً بصف فلاتر (درس س67)،
          // تفتح الخطوتين (الصيغة PDF/CSV فالوجهة تنزيل/حفظ) — وتعطيلها
          // بلا صفوف فلا زر ميت (عرف زر تسليم الكل). الزران القديمان
          // (طباعة القائمة وتصدير CSV) دخلا المسار فصارا خيارَي صيغته.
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
        onPressed: _openNew,
        icon: const Icon(Icons.receipt_long_outlined),
        label:  Text(S.newInvoice),
      ),      ),
      // D-255 (الموجة 5 س299): على العريض زر الإنشاء يقيم جهة البداية
      // فوق عمود القائمة (اليمين بالعربية) لا فوق لوحة التفاصيل — وعلى
      // الضيّق موضعه القائم حرفاً (endFloat الافتراضي بلا مساس).
      floatingActionButtonLocation: desktopShell
          ? FloatingActionButtonLocation.startFloat
          : null,
      // D-273 (س250 — بكلمة المالك «إذن انقل الأيقونات إلى الشريط العلوي»
      // وهدفه «الهدف من ذلك ضغط ما يعرض قدر الإمكان»): الجسم للقائمة
      // وحده لا سطر قبله — البحث خلف العدسة بالشريط العلوي والمدى
      // والفلاتر الثلاثة خلف القُمع بورقة سفلية واحدة فورية الاختيار
      // — وسطر الجسم القديم (البحث والمدى والمنسدلات الثلاث) انتقل
      // كله فلا يعود له موضع هنا (عقد D-257: مكان واحد للسجلات الثلاثة).
      // D-255 (الموجة 5 س299): وعلى العريض جسم الشاشة شلُّ العمودين —
      // القائمة عموداً أول ولوحة التفاصيل عموداً ثانياً (docs/20 §5).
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
  Widget _archiveListBody(bool desktopShell) {
    return FutureBuilder<List<InvoiceListRow>>(
      future: _rows,
      builder: (context, snapshot) {
                if (snapshot.hasError) {
                  // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        dqLoadErrorText(snapshot.error!, S.invoicesTitle),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final rows = snapshot.data!;
                // س210 (بحث م11): البحث المطبّق يُرشّح ألسنة العرض الثلاثة
                // بتطبيع المجال الموثق D-064 — والرشّح هنا لا في الاستعلام
                // فالمدى والفلاتر يبقيان حصتهما (عرضٌ لا قرار).
                final q = _appliedQuery;
                final visible = q.isEmpty
                    ? rows
                    : rows
                        .where((r) => _matchesArchiveQuery(r, q))
                        .toList();
                // الدفعة 21 (F-168): بطاقة الشريط العلوي تقرأ الصفوف
                // المعروضة ذاتها — والمطبوع والمصدّر صورة العرض.
                _listRows = visible;
                // س301 (درس جولة CI 621 — عيب حقيقي كشفه اختبار
                // المشاركة الجديد): زر مشاركة الأرشيف بالشريط العلوي
                // يقيّم تمكينه لحظة بناء الشريط — والشريط خارج بناء
                // FutureBuilder فلا يعيد تمكينه حين يصل البيانات إلا
                // بإعادة بناء الشاشة (كان معطلاً بإقلاع نظيف حتى أول
                // setState) — فإذا انقلبت حالة الفراغ (التي وحدها تحكم
                // التمكين) أعيد البناء بإطار تالٍ مرة واحدة لا حلقة.
                final nowEmpty = visible.isEmpty;
                if (_rowsEmptyBeforeBuild != nowEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() => _rowsEmptyBeforeBuild = nowEmpty);
                    }
                  });
                } else {
                  _rowsEmptyBeforeBuild = nowEmpty;
                }
                if (visible.isEmpty) {
                  return Center(
                    // س225 (خ6): حالة الفراغ الحية — القرص البني
                    // الهويّي بدل النص العائم، واللسان القائم حرفاً.
                    child: DiqqahEmptyState(
                      icon: rows.isEmpty
                          ? Icons.receipt_long_outlined
                          : Icons.search_off,
                      message: rows.isEmpty
                          ? S.noInvoicesYet
                          : S.noSearchResults,
                    ),
                  );
                }
                return ListView(
                  // D-255 (الموجة 5 س299): فوق الحد تسكن القائمة عمودها
                  // بهامشها الأساسي — التوسيط سقط عن الشاشة المهاجرة
                  // لأن العرض الواسع يُستثمر عمودين (docs/20 §5) — وعنده
                  // وأدنه هامش م06 التكيفي القائم حرفاً.
                  padding: EdgeInsets.symmetric(
                      horizontal: desktopShell
                          ? kDiqqahAdaptiveBaseMargin
                          : diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    // س210 (بحث م11): القائمة تصيّر المُرشَّح حصراً —
                    // فالعرض المطبوع والمصدّر صورة العرض ذاتها (F-166).
                    for (final row in listDisplayPage(visible,
                        limit: _displayLimit))
                      // D-246/D-252 (قرار المالك الخماسي 2026-12-02):
                      // أثر السجل بطاقة مزدوجة بشريط عائلتها وأفعالها
                      // خلف (⋯) — لا أزراراً دائمة ولا عموداً يفيض.
                      _archiveCard(context, row),
                    if (visible.length > _displayLimit)
                      listDisplayExpandButton(
                        context: context,
                        remaining: visible.length - _displayLimit,
                        onExpand: () => setState(() =>
                            _displayLimit += kListDisplayPageSize),
                      ),
                  ],
                );
              },
    );
  }

  /// D-255 (الموجة 5 س299): جسم لوحة التفاصيل — الفراغ بلسانه قبل أول
  /// اختيار، وشاشة التفاصيل القائمة بعينها بعده (تضمين لا تعديل —
  /// «لا هدم للبنية قبل بديلها»: أزرارها وأفعالها القائمة حرفاً).
  Widget _desktopDetailBody() {
    final id = _desktopDetailId;
    if (id == null) {
      return DiqqahEmptyState(
        icon: Icons.receipt_long_outlined,
        message: S.desktopShellPickInvoice,
      );
    }
    // س326: اللوحة المضمّنة بلا رجوع — شريط المستند embedded حصراً.
    return InvoiceDetailScreen(
        db: widget.db, invoiceId: id, embedded: true);
  }
}
