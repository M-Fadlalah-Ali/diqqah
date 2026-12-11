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
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart'
    show PartyBalanceDirection, ReceivablesPayablesRow;
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'aging_prefs.dart';
import 'empty_state.dart';
// س318 (د8 — D-321): ورقة الفلاتر الموحدة والقُمع — لتبويب الأرصدة.
import 'filter_sheet.dart';
import 'list_display.dart';
import 'vouchers_screen.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'app_theme.dart';
import 'l10n/app_strings.dart';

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

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // س318 (د8 — D-321): العدسة والقُمع لتبويب الأرصدة (الأرشيف)
        // حصراً — تبويب الأعمار عدسة فوهجه بجسمه وبلا فلاتر قُمع فلا
        // زر لهما عنده (لا خيارات كاذبة — عرف س301 ذاته).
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
      body: DiqqahAdaptiveCenter(child: TabBarView(
        controller: _tabs,
        children: [
          _BalancesTab(
              key: _balancesTabKey,
              db: widget.db,
              search: _search,
              onFiltersChanged: _onBalancesFilters),
          _AgingTab(db: widget.db),
        ],
      )),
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

  const _BalancesTab(
      {super.key, required this.db, this.search, this.onFiltersChanged});

  @override
  State<_BalancesTab> createState() => _BalancesTabState();
}

class _BalancesTabState extends State<_BalancesTab>
    with AutomaticKeepAliveClientMixin {
  /// المستقبل مرة واحدة لعمر الحالة — درس السرد الكسول الموثق.
  late final Future<List<ReceivablesPayablesRow>> _data =
      widget.db.receivablesPayablesReport();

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

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<List<ReceivablesPayablesRow>>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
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
                      return ListView(
                        children: [
                          for (final r in shown)
                            ListTile(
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
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PartyStatementPage(
                                    db: widget.db,
                                    partyId: r.partyId,
                                    partyName: r.partyName,
                                  ),
                                ),
                              ),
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
class PartyStatementPage extends StatelessWidget {
  final DiqqahDatabase db;
  final int partyId;
  final String partyName;

  const PartyStatementPage({
    super.key,
    required this.db,
    required this.partyId,
    required this.partyName,
  });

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
      appBar: AppBar(title: Text(S.receivablesStatementOf(partyName))),
      floatingActionButton: FloatingActionButton.extended(
        // س203: «+» كشف حساب الطرف — سند جديد بطرف الكشف معبّأً
        // من أول لحظة (عميل يفتح القبض ومورد الصرف) بضغطة أقل،
        // وعرف النوع بالضغط الصريح باقٍ (س-163).
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => VoucherEditScreen(
              db: db,
              initialPartyId: partyId,
            ),
          ),
        ),
        icon: const Icon(Icons.add_circle_outline),
        label:       Text(S.receivablesNewVoucher),
      ),
      body: DiqqahAdaptiveCenter(child: FutureBuilder<PartyStatementReport>(
        future: db.partyStatementReport(partyId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final r = snapshot.data!;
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

  const _AgingTab({required this.db});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: agingPresetIndex,
      builder: (context, index, _) {
        final thresholds = kAgingBucketPresets[index];
        return FutureBuilder<AgingReport>(
          // المفتاح بفوهج التهيئة — تغيّر الفهرس يعيد البناء من جديد.
          key: ValueKey<List<int>>(thresholds),
          future: db.agingReport(thresholds: thresholds),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('${snapshot.error}'));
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
                      Text(
                        S.receivablesTotalOf(formatMinorAmount(r.totalMinor)),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: r.parties.isEmpty
                      ?       Center(
                          child: Text(S.receivablesNoAging))
                      : ListView(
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
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
