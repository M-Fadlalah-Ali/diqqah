/// شاشة الذمم — الوحدة المفتوحة الرابعة عشرة (س125 — بأمر المالك
/// الحرفي «بعد الانتهاء نتوجه إلى تفعيل الذمم والدفتر المحاسبي»
/// بعد إغلاق b36 بأمره «قم ببناء b36»).
///
/// الإصدار 1 قراءة خالصة فوق البنية المنجزة م1 بلا ترحيلة ولا مساس
/// بالقلب المحاسبي — عين روح الطلبات (س121: الأساس قائم فالواجهة
/// تستكمل):
/// - تبويب «أرصدة الأطراف»: receivablesPayablesReport (س-73/س-81)
///   بلسان المالك الموثق: المدينة «هم يدينون لنا» أولاً ثم الدائنة
///   «نحن مدينون لهم» — وكل مجموعة بأسمائها — وفلاتر الكل/المدينة/الدائنة
///   بنمط تقرير التقارير اليومية ذاته (المصدر واحد فالعرض واحد).
/// - الضغط على طرف يفتح «كشف حساب الطرف» (partyStatementReport):
///   أسطر القيود المرحّلة المجمدة لا يعاد حسابها (07 §2) بخلاصة
///   مدين/دائن وصافٍ تراكمي بصيغة الذمم (مدين − دائن).
/// - تبويب «أعمار الذمم» (س-151/D-149): agingReport بفوهج aging_prefs
///   القابلة للتهيئة — المفهرس الجاهز حصراً (درس D-149: القيمة تطابق
///   بالهوية) — والمفهرس مشترك ValueNotifier فتتجدد الشاشة لحظياً
///   وتُحفظ بالتفضيل ذاته فالشاشتان (هنا والتقارير) بلسان واحد.
///
/// الحدود الصادقة (الإصدار 1): لا تسويات من هنا — التصحيح سند
/// أو مردود بمساره القائم — ولا إرسال ولا طباعة دفعة هذه، والحدود
/// الائتمانية ببطاقة الطرف الموجودة لا هنا.
///
/// س339 (بأمر المالك «لننه خطوة الذمم وأعمارها» — تتمة مسار التجربة
/// الموحد س326..س331): فوق حد م06 تسكن الشاشة شل سطح المكتب —
/// التبويبان بعمود القائمة الرئيسية ولوحة التفاصيل للمختار عموداً
/// ثانياً: الأرصدة كشفُ حساب مختارها المضمّن بلا رجوع (الشاشة
/// القائمة بعينها — عرف F-166) والأعمار أعمارُ ذمة مختارها بفوهجها
/// وفواتيرها المفتوحة (قراءة فوق صف التقرير حصراً) — وعنده وأدنه
/// البنية القائمة كما هي حرفاً (الأرصدة تدفع الكشف شاشة كاملة
/// والأعمار بلا نقرة أصلاً) — ولا موضع مختبر قائم يتحرك.
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart'
    show
        PartyBalanceDirection,
        ReceivablesPayablesRow,
        RolePermissions,
        roleCanViewPartyStatement;
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'aging_prefs.dart';
import 'dq_log.dart';
import 'empty_state.dart';
// س318 (د8 — D-321): ورقة الفلاتر الموحدة والقُمع — لتبويب الأرصدة.
import 'filter_sheet.dart';
import 'list_display.dart';
import 'vouchers_screen.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'app_theme.dart';
import 'l10n/app_strings.dart';

// س339: الشل المزدوج وجسم أعمار الذمة من بيت الأجسام الموحد.
import 'desktop_shell.dart';
import 'statement_views.dart' show AgingPartyDetailBody;

/// س318 (د8 — D-321): الشاشة صارت Stateful — عدسة البحث وTabController
/// والمفتاح العام لتبويب الأرصدة لخدمة القُمع من الشريط العلوي للأم
/// (نمط شاشة السندات ذاته).
class ReceivablesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const ReceivablesScreen({super.key, required this.db});

  @override
  State<ReceivablesScreen> createState() => _ReceivablesScreenState();
}

class _ReceivablesScreenState extends State<ReceivablesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  final GlobalKey<_BalancesTabState> _balancesTabKey =
      GlobalKey<_BalancesTabState>();

  // س339 (لوحتا الشل): لكل عائلة اختيارها المستقل — درس س338 المسطر
  // (اختيار الأرصدة لا يمس اختيار الأعمار وكلٌ بانتظار عودته بتبويبه
  // فلا يضيع بالتنقل ولا يتسرب جسم لعائلة أخرى).
  ReceivablesPayablesRow? _panelBalance;
  AgingPartyRow? _panelAging;

  /// س339: لسان فوهج التقرير المختار منه طرف الأعمار — يمر مع
  /// الاختيار فلا تُبنى الفوهج من مصدر ثانٍ (عقد D-149: القيمة
  /// تطابق بالهوية).
  List<String> _panelAgingLabels = const [];

  /// س318 (د8 — D-321): عدسة البحث — تخص تبويب الأرصدة (الأرشيف) لا
  /// تبويب الأعمار — والإغلاق يمسح الكلمة فلا يبقى شرط تصفية خفي
  /// (عرف D-273).
  final TextEditingController _search = TextEditingController();
  bool _searchOpen = false;

  /// س318 (د8): عدّاد فلاتر التبويب على كتف القُمع — يغذّيه التبويب
  /// عند تغير فلاتره (نمط شاشة السندات ذاته).
  int _balancesActiveFilters = 0;

  void _onBalancesFilters(int count) {
    if (_balancesActiveFilters == count) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _balancesActiveFilters = count);
    });
  }

  void _closeSearch() {
    _search.clear();
    setState(() => _searchOpen = false);
  }

  Future<void> _openBalancesFilters() async {
    await _balancesTabKey.currentState?.openFilterSheet();
  }

  /// س339: تبدّل فوهج الأعمار يبدأ عرضها من فراغ صادق — فأرقام
  /// الفوهة القديمة لا تبقى بلوحة العرض بعد تبدّل عدستها.
  void _onAgingPresetChanged() {
    if (!mounted || _panelAging == null) return;
    setState(() => _panelAging = null);
  }

  /// س339: اختيارا اللوحة — كل عائلة ترفع مختارها إلى الأم فتبنى به
  /// لوحة الشل (نمط السندات س327/س338 ذاته).
  void _pickBalance(ReceivablesPayablesRow row) =>
      setState(() => _panelBalance = row);

  void _pickAging(AgingPartyRow row, List<String> labels) => setState(() {
        _panelAging = row;
        _panelAgingLabels = labels;
      });

  /// س339: جسم لوحة الشل — بلسان التبويب النشط حصراً (درس س338):
  /// تبويب الأرصدة كشفُ مختاره أو لسان فراغه، وتبويب الأعمار أعمارُ
  /// مختاره أو لسانه — فلا يبقى باللوحة محتوى عائلة غير نشطة.
  Widget _desktopDetailBody() {
    switch (_tabs.index) {
      case 0:
        final balance = _panelBalance;
        if (balance != null) {
          return PartyStatementPage(
            db: widget.db,
            partyId: balance.partyId,
            partyName: balance.partyName,
            embedded: true,
          );
        }
        return DiqqahEmptyState(
          icon: Icons.account_balance_wallet_outlined,
          message: S.desktopShellPickBalance,
        );
      default:
        final aging = _panelAging;
        if (aging != null) {
          return AgingPartyDetailBody(
            party: aging,
            bucketLabels: _panelAgingLabels,
          );
        }
        return DiqqahEmptyState(
          icon: Icons.schedule_outlined,
          message: S.desktopShellPickAging,
        );
    }
  }

  @override
  void initState() {
    super.initState();
    // س339: مستمع تبدّل الفوهج (أعلاه).
    agingPresetIndex.addListener(_onAgingPresetChanged);
  }

  @override
  void dispose() {
    agingPresetIndex.removeListener(_onAgingPresetChanged);
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // س339 (مسار التجربة الموحد — تتمة س326..س331): فوق حد م06 تسكن
    // شاشة الذمم شلّ سطح المكتب — التبويبان بعمود القائمة الرئيسية
    // ولوحة التفاصيل للمختار عموداً ثانياً («الشل يهجر الشاشةَ الشاشة»
    // docs/20 §1.5) — وعنده وأدنه البنية القائمة كما هي حرفاً فلا
    // موضع مختبر قائم يتحرك.
    final desktopShell = diqqahDesktopShellActive(context);
    final tabsBody = TabBarView(
      controller: _tabs,
      children: [
        _BalancesTab(
            key: _balancesTabKey,
            db: widget.db,
            search: _search,
            onPick: _pickBalance,
            onFiltersChanged: _onBalancesFilters),
        _AgingTab(db: widget.db, onPick: _pickAging),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        title: AnimatedBuilder(
          animation: _tabs,
          builder: (context, _) => (_tabs.index == 0 && _searchOpen)
              ? TextField(
                  key: const ValueKey('receivables_search_field'),
                  controller: _search,
                  autofocus: true,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: S.searchReceivablesHint,
                    isDense: true,
                    border: InputBorder.none,
                  ),
                )
              : Text(S.homePayablesNav),
        ),
        actions: [
          AnimatedBuilder(
            animation: _tabs,
            builder: (context, _) => _tabs.index == 0
                ? Row(
                    children: [
                      // س318: العدسة والإغلاق وجهان لعملة واحدة (عرف
                      // D-273).
                      if (_searchOpen)
                        IconButton(
                          key: const ValueKey('receivables_search_close'),
                          tooltip: S.searchAction,
                          icon: const Icon(Icons.close),
                          onPressed: _closeSearch,
                        )
                      else
                        IconButton(
                          key: const ValueKey('receivables_search_open'),
                          tooltip: S.searchAction,
                          icon: const Icon(Icons.search),
                          onPressed: () =>
                              setState(() => _searchOpen = true),
                        ),
                      // س318 (د8): القُمع وعلى كتفه عدّاد الفلاتر النشطة.
                      DiqqahFilterFunnelButton(
                        activeCount: _balancesActiveFilters,
                        onPressed: _openBalancesFilters,
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: S.receivablesTitle),
            Tab(text: S.receivablesAging),
          ],
        ),
      ),
      // س339: فوق الحد الشل المزدوج — القائمة عموداً ولوحة المختار
      // عموداً — وعنده وأدنه توسيط م06 القائم حرفاً.
      body: desktopShell
          ? DiqqahDesktopShell(
              master: tabsBody,
              // س338: اللوحة تُبنى بلسان التبويب النشط لحظياً —
              // AnimatedBuilder على واجهة التبويب فيتجدد جسم اللوحة
              // مع كل تبدل تبويب (نقرة ترويسة أو سحب الصفحات) فلا
              // يبقى فيها محتوى عائلة غير نشطة.
              detail: AnimatedBuilder(
                animation: _tabs,
                builder: (context, _) => _desktopDetailBody(),
              ),
            )
          : DiqqahAdaptiveCenter(child: tabsBody),
    );
  }
}

/// تبويب الأرصدة — المدينة أولاً بلفظ المالك الموثق (س-73/س-81)
/// ثم الدائنة، وكل مجموعة بأسمائها — والفلاتر الثلاثة.
class _BalancesTab extends StatefulWidget {
  final DiqqahDatabase db;

  /// س318 (د8 — D-321): عدسة البحث من الأم — بحث بالطرف فوق القراءة.
  final TextEditingController? search;

  /// س318 (د8): إعلام الأم بعدّاد الفلاتر النشطة — خدمة كتف القُمع.
  final ValueChanged<int>? onFiltersChanged;

  /// س339 (لوحة الشل): رفع المختار إلى الأم — فوق الحد تبنى به لوحة
  /// التفاصيل (نمط السندات س327 ذاته).
  final ValueChanged<ReceivablesPayablesRow>? onPick;

  const _BalancesTab(
      {super.key, required this.db, this.search, this.onPick, this.onFiltersChanged});

  @override
  State<_BalancesTab> createState() => _BalancesTabState();
}

class _BalancesTabState extends State<_BalancesTab>
    with AutomaticKeepAliveClientMixin {
  /// المستقبل مرة واحدة لعمر الحالة — درس السرد الكسول الموثق.
  /// س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
  late final Future<List<ReceivablesPayablesRow>> _data = dqLogged(
      widget.db, 'receivables.balances',
      () => widget.db.receivablesPayablesReport());

  /// قيمة الفلتر: null = الكل، true = مدينة (هم يدينون لنا)،
  /// false = دائنة (نحن مدينون لهم) — بنمط تقرير التقارير ذاته.
  bool? _kind;

  /// د6 (س315 — التقسيم المتدرج للشاشات الناقصة): الحد المتدرج بنمط
  /// list_display.dart (س221/س223) — شحنة [kListDisplayPageSize] صفّاً
  /// ثم توسيع بضغطة ويصفر مع كل تبديل فلتر فالفلتر المنعش يبدأ من
  /// أعلى القائمة — والقراءة كاملة والحد بناء واجهة حصراً.
  int _displayLimit = kListDisplayPageSize;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    // س318 (د8): الكتابة بالعدسة تُطبق فورها — والحد المتدرج يصفر
    // معها (عقد س223).
    widget.search?.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    if (!mounted) return;
    setState(() => _displayLimit = kListDisplayPageSize);
  }

  @override
  void dispose() {
    widget.search?.removeListener(_onSearchChanged);
    super.dispose();
  }

  /// س318 (د8 — D-321): عدّاد الفلاتر النشطة — الاتجاه حصره (البحث
  /// ليس فلتر قُمع — عرف D-273).
  int get activeFilterCount => _kind != null ? 1 : 0;

  void _notifyFilters() {
    widget.onFiltersChanged?.call(activeFilterCount);
  }

  /// س318 (د8 — D-321): ورقة قمع التبويب — بلا شريط مدى (أرصدة لا
  /// تاريخ فيها — D-321: الغائب لا يُحشى شريطاً كاذباً) وقسم الاتجاه
  /// رقائق والكتابة فورية و«مسح الفلاتر» يمسح ويغلق — والفلاتر الثلاثة
  /// القائمة أنفسها (الكل/المدينة/الدائنة) انتقلت من الجسم إلى الورقة
  /// (عقد D-273: الجسم للقائمة وحده).
  Future<void> openFilterSheet() {
    return showDiqqahFilterSheet(
      context: context,
      title: Text(S.filtersAction),
      sectionsBuilder: () => [
        DiqqahFilterSection(
          keyName: 'kind',
          label: S.directionLabel,
          selected: _kind,
          choices: [
            DiqqahFilterChoice(
              value: null,
              label: S.allLabel,
              icon: Icons.all_inclusive_outlined,
              keyName: 'all',
            ),
            DiqqahFilterChoice(
              value: true,
              label: S.receivablesDebitBadge,
              icon: Icons.call_received,
              keyName: 'debit',
            ),
            DiqqahFilterChoice(
              value: false,
              label: S.receivablesCreditBadge,
              icon: Icons.call_made,
              keyName: 'credit',
            ),
          ],
          onSelected: (v) {
            setState(() {
              _kind = v as bool?;
              // د6 (س315): فلتر جديد فالحد المتدرج يصفر (عقد س223).
              _displayLimit = kListDisplayPageSize;
            });
            _notifyFilters();
          },
        ),
      ],
      onClear: () {
        setState(() => _kind = null);
        _notifyFilters();
      },
    );
  }

  /// س318 (د8 — D-321): عدسة البحث فوق القراءة — مطابقة باسم الطرف
  /// (لسان العدسة ذاته).
  List<ReceivablesPayablesRow> _applySearch(
      List<ReceivablesPayablesRow> rows) {
    final q = widget.search?.text.trim().toLowerCase() ?? '';
    if (q.isEmpty) return rows;
    return [
      for (final r in rows)
        if (r.partyName.toLowerCase().contains(q)) r
    ];
  }

  String _directionLabel(PartyBalanceDirection d) => d == PartyBalanceDirection.theyOweUs
      ? S.receivablesDebitNote
      : S.receivablesCreditNote;

  /// س339 (مسار التجربة الموحد): النقرة تعرض الكشف — فوق الحد لوحة
  /// الشل المضمّنة (ترفع الصف للأم)، وعنده وأدنه شاشة كاملة كما كانت
  /// حرفاً (عقد D-246: الافتراضي نقر البطاقة عرض التفاصيل).
  void _openStatement(ReceivablesPayablesRow row) {
    if (diqqahDesktopShellActive(context)) {
      widget.onPick?.call(row);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartyStatementPage(
          db: widget.db,
          partyId: row.partyId,
          partyName: row.partyName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<List<ReceivablesPayablesRow>>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
          return Center(
              child: Text(dqLoadErrorText(
                  snapshot.error!, S.receivablesPayablesTitle)));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final all = snapshot.data!;
        if (all.isEmpty) {
          // د6 (س315 — حالة الفراغ للشاشات الناقصة): القرص الهويّي
          // (س225) بدل النص العائم — واللسان القائم حرفاً.
          return Center(
            child: DiqqahEmptyState(
              icon: Icons.account_balance_wallet_outlined,
              message: S.receivablesAllSettled,
            ),
          );
        }
        // الترتيب الافتراضي بلفظ المالك: المدينة ثم الدائنة — وكل
        // مجموعة بأسمائها (المصدر واحد فالعرض واحد مع تقرير التقارير).
        final sorted = [...all]..sort((a, b) {
            final ka = a.direction == PartyBalanceDirection.theyOweUs ? 0 : 1;
            final kb = b.direction == PartyBalanceDirection.theyOweUs ? 0 : 1;
            if (ka != kb) return ka - kb;
            return a.partyName.compareTo(b.partyName);
          });
        // س318 (د8 — D-321): العدسة فوق القراءة — فلتر الاتجاه ثم البحث
        // بالطرف (كلاهما طبقة عرض فوق القراءة الخالصة الواحدة).
        final filtered = _kind == null
            ? sorted
            : sorted
                .where((r) =>
                    (r.direction == PartyBalanceDirection.theyOweUs) ==
                    _kind!)
                .toList();
        final rows = _applySearch(filtered);
        return Column(
          children: [
            // س318 (د8 — D-321): فلاتر الاتجاه الثلاثة انتقلت من الجسم
            // إلى ورقة القُمع بالشريط العلوي (عقد D-273 — الجسم للقائمة
            // وحده لا سطر قبله).
            Expanded(
              child: rows.isEmpty
                  ? Center(
                      // س318 (د8): فراغ مُفلتر بلسانين صادقين — فراغ الفلتر
                      // بلسانه القائم وفراغ البحث بلسان سجلات المستندات
                      // القائم (noSearchResults) بأيقونة البحث.
                      child: DiqqahEmptyState(
                        icon: (_kind == null &&
                                (widget.search?.text.trim() ?? '')
                                    .isNotEmpty)
                            ? Icons.search_off
                            : Icons.filter_alt_outlined,
                        message: (_kind == null &&
                                (widget.search?.text.trim() ?? '')
                                    .isNotEmpty)
                            ? S.noSearchResults
                            : S.receivablesNoneInFilter,
                      ),
                    )
                  : Builder(builder: (context) {
                      // د6 (س315 — التقسيم المتدرج): شحنة
                      // [kListDisplayPageSize] صفّاً ثم زر التوسيع
                      // بعدّاد الباقي (س221/س223).
                      final shown = listDisplayPage(rows,
                          limit: _displayLimit);
                      final remaining = rows.length - shown.length;
                      // س339: فوق الحد تسكن القائمة عمودها الأول
                      // بهامشها الأساسي (عقد الفواتير — درس س330) — وعنده
                      // وأدنه بلا هامش كما كانت حرفاً.
                      final horizontal =
                          diqqahDesktopShellActive(context)
                              ? kDiqqahAdaptiveBaseMargin
                              : 0.0;
                      return ListView(
                        padding: EdgeInsets.symmetric(
                            horizontal: horizontal),
                        children: [
                          for (final r in shown)
                            ListTile(
                              key: ValueKey(
                                  'receivable_row_${r.partyId}'),
                              leading: Icon(
                                r.direction == PartyBalanceDirection.theyOweUs
                                    ? Icons.call_received
                                    : Icons.call_made,
                                color: r.direction ==
                                        PartyBalanceDirection.theyOweUs
                                    ? diqqahLanesOf(context).positive.fg
                                    : diqqahLanesOf(context).negative.fg,
                              ),
                              title: Text(r.partyName),
                              subtitle: Text(_directionLabel(r.direction)),
                              trailing: Text(
                                formatMinorAmount(r.amountMinor),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              onTap: () => _openStatement(r),
                            ),
                          if (remaining > 0)
                            listDisplayExpandButton(
                              context: context,
                              remaining: remaining,
                              onExpand: () => setState(() =>
                                  _displayLimit += kListDisplayPageSize),
                            ),
                        ],
                      );
                    }),
            ),
          ],
        );
      },
    );
  }
}

/// كشف حساب الطرف — partyStatementReport: أسطر القيود المرحّلة
/// المجمدة لا يعاد حسابها (07 §2) بخلاصته بصيغة الذمم (مدين − دائن).
///
/// س339: صارت Stateful — المستقبل مرة واحدة لعمر الحالة (درس السرد
/// الكسول: لا Future داخل build — فلوحة الشل تُبنى بكل تبدل تبويب)
/// ويعاد عند تبدّل الطرف المختار بdidUpdateWidget (نمط تفاصيل الفاتورة
/// س326 ذاته).
class PartyStatementPage extends StatefulWidget {
  final DiqqahDatabase db;
  final int partyId;
  final String partyName;

  /// س339: المضمّنة بلا رجوع (لوحة الشل تملك التنقل — القائمة بجوارها
  /// أبداً لا تختفي) والكاملة برجوعها القائم — عرف F-166: الفتحان
  /// مصدر واحد.
  final bool embedded;

  const PartyStatementPage({
    super.key,
    required this.db,
    required this.partyId,
    required this.partyName,
    this.embedded = false,
  });

  @override
  State<PartyStatementPage> createState() => _PartyStatementPageState();
}

class _PartyStatementPageState extends State<PartyStatementPage> {
  /// س339: المستقبل مرة واحدة لعمر الحالة — ويعاد عند تبدّل الطرف
  /// المختار باللوحة (لو بدّل المستخدم طرفه فوق العريض). س366: ومعه
  /// صلاحيات الجلسة — الكشف ببابه (الأطراف + بوابته الفرعية) فلا يُعرض
  /// لحامل الوحدة دون البوابة من هذا المدخل كغيره.
  late Future<(PartyStatementReport, RolePermissions?)> _data =
      // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
      dqLogged(widget.db, 'receivables.party_statement', () async {
    final perms = await widget.db.sessionPermissions();
    final report = await widget.db.partyStatementReport(widget.partyId);
    return (report, perms);
  });

  @override
  void didUpdateWidget(covariant PartyStatementPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.partyId != widget.partyId) {
      _data = dqLogged(widget.db, 'receivables.party_statement', () async {
        final perms = await widget.db.sessionPermissions();
        final report = await widget.db.partyStatementReport(widget.partyId);
        return (report, perms);
      });
    }
  }

  String _closingLabel(int net) {
    if (net > 0) return S.receivablesNetTheyOwe(formatMinorAmount(net));
    if (net < 0) {
      return S.receivablesNetWeOwe(formatMinorAmount(-net));
    }
    return S.receivablesNetSettled;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // س339: المضمّنة بلا رجوع — الشل يملك التنقل.
        automaticallyImplyLeading: !widget.embedded,
        title: Text(S.receivablesStatementOf(widget.partyName)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        // س203: «+» كشف حساب الطرف — سند جديد بطرف الكشف معبّأً
        // من أول لحظة (عميل يفتح القبض ومورد الصرف) بضغطة أقل،
        // وعرف النوع بالضغط الصريح باقٍ (س-163).
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => VoucherEditScreen(
              db: widget.db,
              initialPartyId: widget.partyId,
            ),
          ),
        ),
        icon: const Icon(Icons.add_circle_outline),
        label:       Text(S.receivablesNewVoucher),
      ),
      body: DiqqahAdaptiveCenter(
          child: FutureBuilder<(PartyStatementReport, RolePermissions?)>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
            return Center(
                child: Text(dqLoadErrorText(
                    snapshot.error!, S.drillPartyStatementTitle)));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final (r, perms) = snapshot.data!;
          // س366: حارسا كشف الطرف — الأطراف والبوابة معاً (رسالة لا صمت).
          if (perms != null && !roleCanViewPartyStatement(perms)) {
            return Center(
                child: Text(S.drillTileDenied(S.drillHisStatement)));
          }
          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.receivablesDebitCreditLine(formatMinorAmount(r.totalDebitMinor), formatMinorAmount(r.totalCreditMinor))),
                      const SizedBox(height: 4),
                      Text(
                        _closingLabel(r.closingNetDebitMinor),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: r.entries.isEmpty
                    ?       Center(child: Text(S.receivablesNoEntries))
                    : ListView(
                        children: [
                          for (final e in r.entries)
                            ListTile(
                              dense: true,
                              title: Text('${e.moveNumber} — ${e.moveDate}'),
                              subtitle: Text(
                                '${e.accountCode}'
                                '${e.narration == null || e.narration!.isEmpty ? '' : ' • ${e.narration}'}',
                              ),
                              trailing: SizedBox(
                                width: 170,
                                child: Text(
                                  S.receivablesTotalsBlock(formatMinorAmount(e.debitMinor), formatMinorAmount(e.creditMinor), formatMinorAmount(e.runningNetDebitMinor)),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11.5,
                                      height: 1.25),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      )),
    );
  }
}

/// تبويب أعمار الذمم (س-151/D-149) — الفوهج من aging_prefs بالفهرس
/// الجاهز حصراً والمفهرس مشترك فتتجدد الشاشة لحظياً بنمط الخط.
class _AgingTab extends StatelessWidget {
  final DiqqahDatabase db;

  /// س339 (لوحة الشل): رفع مختار الأعمار إلى الأم مع لسان فوهج
  /// تقريره — فوق الحد تبنى به لوحة التفاصيل (لا شاشة كاملة له
  /// فعنده وأدنه لا نقرة أصلاً كما كانت — لا موضع مختبر قائم يتحرك).
  final void Function(AgingPartyRow party, List<String> bucketLabels)? onPick;

  const _AgingTab({required this.db, this.onPick});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: agingPresetIndex,
      builder: (context, index, _) {
        final thresholds = kAgingBucketPresets[index];
        return FutureBuilder<AgingReport>(
          // المفتاح بفوهج التهيئة — تغيّر الفهرس يعيد البناء من جديد.
          key: ValueKey<List<int>>(thresholds),
        future: dqLogged(
            db, 'receivables.aging', () => db.agingReport(thresholds: thresholds)),
        builder: (context, snapshot) {
            if (snapshot.hasError) {
              // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
              return Center(
                  child: Text(dqLoadErrorText(snapshot.error!, S.agingTitle)));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final r = snapshot.data!;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                            Text(S.receivablesAgingLensPrefix),
                      DropdownButton<int>(
                        value: index,
                        items: [
                          for (var i = 0;
                              i < kAgingBucketPresets.length;
                              i++)
                            DropdownMenuItem(
                              value: i,
                              child: Text(agingPresetLabel(
                                  kAgingBucketPresets[i])),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) saveAgingPreset(v);
                        },
                      ),
                      const Spacer(),
                      // س339: الخلاصة تتقلص لا تفيض — ترويسة الأعمار صارت
                      // تسكن عمود الشل الأول (أضيق من الشاشة كاملة فما
                      // كان يتسع يتجاوز) فتُضغط للأسفل حصراً وقت الضيق:
                      // لا شي مخفي ولا التفاف يبدّل بنية العرض حين يتسع
                      // (الخطوة الأولى من الجولة الحمراء الموثقة).
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            S.receivablesTotalOf(
                                formatMinorAmount(r.totalMinor)),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: r.parties.isEmpty
                      ?       Center(
                          child: Text(S.receivablesNoAging))
                      : Builder(builder: (context) {
                          // س339: فوق الحد تسكن القائمة عمودها الأول
                          // بهامشها الأساسي (عقد الفواتير — درس س330)
                          // — وعنده وأدنه بلا هامش كما كانت حرفاً.
                          final horizontal =
                              diqqahDesktopShellActive(context)
                                  ? kDiqqahAdaptiveBaseMargin
                                  : 0.0;
                          return ListView(
                          padding: EdgeInsets.symmetric(
                              horizontal: horizontal),
                          children: [
                            // ترويسة الفوهج — بطول الفوهج + 2 دائماً
                            // (الفوهج + تجاوز آخر فوهة + الإجمالي).
                            ListTile(
                              dense: true,
                              title:       Text(S.partyLabel,
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                r.bucketLabels.join(' · '),
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                            const Divider(height: 1),
                            for (final p in r.parties)
                              ListTile(
                                dense: true,
                                key: ValueKey('aging_row_${p.partyId}'),
                                // س339: النقرة ترفع الطرف إلى لوحة الشل
                                // حصراً — وعند الحد وأدنه لا نقرة أصلاً
                                // كما كانت (لا تمويج كاذب بنقر بلا أثر).
                                onTap: diqqahDesktopShellActive(context)
                                    ? () => onPick?.call(
                                        p, r.bucketLabels)
                                    : null,
                                title: Text(p.partyName),
                                subtitle: Text(
                                  p.theyOweUs ? S.receivablesDebitBadge : S.receivablesCreditBadge,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                trailing: Text(
                                  formatMinorAmount(p.bucketMinor.fold(
                                      0, (a, b) => a + b)),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            const Divider(height: 1),
                            ListTile(
                              dense: true,
                              title:       Text(S.receivablesLensTotal,
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(r.bucketLabels.join(' · ')),
                              trailing: Text(
                                formatMinorAmount(r.totalMinor),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        );
                        }),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
