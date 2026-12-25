import 'package:flutter/material.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

// س400 (ب-1): الشاشة المستقلة تستعير مسار السندات القائم — أدوات
// القائمة والمشاركة ونماذج التحرير والتفصيل من مكتبة السندات نفسها.
import 'vouchers_screen.dart'
    show
        shareVoucherDoc,
        voucherShareTrailing,
        shareVoucherArchive,
        matchingRangePreset,
        tabList,
        AdjustmentEditScreen,
        AdjustmentDetailScreen;
import 'date_picker.dart';
import 'doc_labels.dart';
import 'hijri_display.dart';
import 'share_flow.dart';
import 'context_menu.dart';
import 'desktop_shell.dart';
import 'filter_sheet.dart';
import 'list_display.dart';
import 'empty_state.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'dq_log.dart';
import 'l10n/app_strings.dart';

/// شاشة التسويات المستقلة — س400 (ب-1، بقرار الجولة الرابعة س393):
/// كانت التسوية تبويباً بسجل السندات الجامع فسُحبت لبلاطتها المستقلة
/// وبابها صار هذه الشاشة — وزرها «تسوية جديدة» فقط حالياً (قرار
/// الجولة الرابعة (3): لا إدخال متعدد ولا قالب — وبابهما مفتوح لاحقاً
/// بكلمته) — والبنية نمط سجل السندات القائم حرفاً: العدسة والقُمع
/// والمشاركة بثلاث صورها ونطاقاتها، وعلى العريض شل العمودين بلوحة
/// التفصيل للمختار.
class CashAdjustmentsScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const CashAdjustmentsScreen({super.key, required this.db});

  @override
  State<CashAdjustmentsScreen> createState() => _CashAdjustmentsScreenState();
}

class _CashAdjustmentsScreenState extends State<CashAdjustmentsScreen> {
  final GlobalKey<_AdjustmentsTabState> _tabKey =
      GlobalKey<_AdjustmentsTabState>();

  /// س338 القائم بعينه (كان بتبويب): اختيار التسوية للوحة الشل.
  CashAdjustmentListRow? _pickedAdjustment;

  /// د6/س315 القائم: متانة الصفوف لتمكين زر مشاركة الأرشيف بالشريط.
  bool _hasRows = false;

  /// س318 (د8) القائم: عدّاد فلاتر القائمة على كتف القُمع.
  int _activeFilters = 0;

  /// س318 (د8) القائم: عدسة البحث — والإغلاق يمسح الكلمة.
  final TextEditingController _search = TextEditingController();
  bool _searchOpen = false;

  void _closeSearch() {
    _search.clear();
    setState(() => _searchOpen = false);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openCreate() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AdjustmentEditScreen(db: widget.db),
    ));
    // بعد العودة من النموذج تُجدَّد القائمة.
    _tabKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final desktopShell = diqqahDesktopShellActive(context);
    final body = _AdjustmentsTab(
      key: _tabKey,
      db: widget.db,
      search: _search,
      onPick: (row) => setState(() => _pickedAdjustment = row),
      onFiltersChanged: (count) {
        if (_activeFilters == count) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _activeFilters = count);
        });
      },
      onRowsChanged: (has) {
        if (_hasRows == has) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _hasRows = has);
        });
      },
    );
    return Scaffold(
      appBar: AppBar(
        // س318 (د8) القائم: العدسة مكان العنوان والإغلاق يمسح الكلمة.
        title: _searchOpen
            ? TextField(
                key: const ValueKey('adjustments_search_field'),
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: S.adjustmentsSearchHint,
                  isDense: true,
                  border: InputBorder.none,
                ),
              )
            : Text(S.homeAdjustmentsNav),
        actions: [
          if (_searchOpen)
            IconButton(
              key: const ValueKey('adjustments_search_close'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.close),
              onPressed: _closeSearch,
            )
          else
            IconButton(
              key: const ValueKey('adjustments_search_open'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.search),
              onPressed: () => setState(() => _searchOpen = true),
            ),
          // س318 (د8) القائم: قُمع القائمة وعلى كتفه عدّاد فلاترها.
          DiqqahFilterFunnelButton(
            activeCount: _activeFilters,
            onPressed: () =>
                _tabKey.currentState?.openFilterSheet(),
          ),
          // د6 (س315) القائم: مشاركة الأرشيف بمساره الموحد.
          IconButton(
            tooltip: S.shareAction,
            icon: const Icon(Icons.ios_share),
            onPressed: _hasRows ? () => _tabKey.currentState?.shareList() : null,
          ),
        ],
      ),
      // زر واحد — «تسوية جديدة» فقط حالياً (قرار الجولة الرابعة (3)).
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add_circle_outline),
        label: Text(S.vouchersNewAdjustment),
      ),
      floatingActionButtonLocation: desktopShell
          ? FloatingActionButtonLocation.startFloat
          : null,
      body: desktopShell
          ? DiqqahDesktopShell(
              master: body,
              // س338 القائم: اللوحة للمختار وحده — ولسان فراغه بعائلة
              // التسوية لا بلسان غيره.
              detail: _pickedAdjustment != null
                  ? AdjustmentDetailScreen(
                      db: widget.db, row: _pickedAdjustment!, embedded: true)
                  : DiqqahEmptyState(
                      icon: Icons.payments_outlined,
                      message: S.desktopShellPickAdjustment,
                    ),
            )
          : body,
    );
  }
}

/// تبويب تسويات الصناديق (س-17/F-067) — الاتجاه والسبب الظاهران بالصف.
class _AdjustmentsTab extends StatefulWidget {
  final DiqqahDatabase db;

  /// د6 (س315): إعلام الأم بمتانة الصفوف عند انقلابها — خدمة تمكين
  /// زر مشاركة الأرشيف بالشريط العلوي (عرف درس س301).
  final ValueChanged<bool>? onRowsChanged;

  /// س318 (د8 — D-321): عدسة البحث المشتركة من الأم (رقم التسوية أو
  /// صندوقها أو سببها) — طبقة عرض فوق القراءة.
  final TextEditingController? search;

  /// س318 (د8): إعلام الأم بعدّاد الفلاتر النشطة — خدمة كتف القُمع.
  final ValueChanged<int>? onFiltersChanged;

  /// س327 (مسار التجربة الموحد): ترفع البطاقةُ صفّها للأم فوق الحد
  /// فتُبنى لوحة الشل منه — وعنده وأدنه يدفع التبويب شاشة كاملة.
  final ValueChanged<CashAdjustmentListRow>? onPick;

  const _AdjustmentsTab({
    super.key,
    required this.db,
    this.onRowsChanged,
    this.search,
    this.onFiltersChanged,
    this.onPick,
  });

  @override
  State<_AdjustmentsTab> createState() => _AdjustmentsTabState();
}

class _AdjustmentsTabState extends State<_AdjustmentsTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();
  Future<List<CashAdjustmentListRow>>? _rows;

  /// د6 (س315): الصفوف المحلولة لقائمة التبويب — تُلتقط من باني
  /// القائمة بلا setState (عرف س301) لخدمة مشاركة الأرشيف ونطاقاتها.
  List<CashAdjustmentListRow>? _tabRows;

  /// د6 (س315): متانة الصفوف قبل البناء — انقلابها يستدعي إعلام الأم
  /// بإطار تالٍ مرة واحدة (درس س301 الموثق بجولته).
  bool _rowsEmptyBeforeBuild = true;

  /// س223 — الحد المتدرج لقائمة التبويب (المتبقي من د5 بنمط
  /// list_display.dart): شحنة [kListDisplayPageSize] صفّاً ثم توسيع
  /// بضغطة ويصفر مع كل استعلام جديد فالفلتر المنعش يبدأ من أعلى
  /// القائمة.
  int _displayLimit = kListDisplayPageSize;

  /// س318 (د8 — D-321): عدّاد الفلاتر النشطة للتبويب — المدى حصره
  /// (بلا حالة — لا خيارات كاذبة لعقد D-273).
  int get activeFilterCount =>
      (_from.text.trim().isNotEmpty || _to.text.trim().isNotEmpty) ? 1 : 0;

  /// س318 (د8): ورقة قمع التبويب — المدى بشريطه القائم حصراً (بتلوين
  /// صادق) و«مسح الفلاتر» بالقاع — لا أقسام فواتر كاذبة لمن لا فلاتر
  /// له (لا خيارات كاذبة — عرف المستند الواحد بس301 ذاته).
  Future<void> openFilterSheet() {
    return showDiqqahFilterSheet(
      context: context,
      title: Text(S.filtersAction),
      rangeBar: DiqqahInstantRangeBar(
        from: _from,
        to: _to,
        onReload: _reload,
        selectedPreset: matchingRangePreset(_from, _to),
      ),
      sectionsBuilder: () => const [],
      onClear: _clearFilters,
    );
  }

  /// س318 (د8): مسح فلاتر التبويب — يعيد السذاجة الأولى (بلا مدى).
  void _clearFilters() {
    _from.clear();
    _to.clear();
    _reload();
  }

  /// س318 (د8 — D-321): عدسة البحث فوق القراءة — رقم التسوية أو
  /// صندوقها أو سببها (عدسة الشاشة الواحدة بلسانها العام).
  List<CashAdjustmentListRow> _applySearch(
      List<CashAdjustmentListRow> rows) {
    final q = widget.search?.text.trim().toLowerCase() ?? '';
    if (q.isEmpty) return rows;
    return [
      for (final r in rows)
        if (r.number.toLowerCase().contains(q) ||
            r.boxName.toLowerCase().contains(q) ||
            r.reason.toLowerCase().contains(q))
          r
    ];
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _reload();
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
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _reload() {
    // س318 (د8): كتف القُمع يتغدى عند كل تحميل — عدّاد فلاتر التبويب.
    widget.onFiltersChanged?.call(activeFilterCount);
    setState(() {
      // س223: استعلام جديد فالحد المتدرج يصفر — البدء من أعلى القائمة.
      _displayLimit = kListDisplayPageSize;
      _rows = dqLogged(
          widget.db,
          'vouchers.adjustments',
          () => widget.db.cashAdjustmentsListReport(
              fromText: _from.text.trim(), toText: _to.text.trim()));
    });
  }

  /// س327 (مسار التجربة الموحد): النقرة تعرض التفاصيل — عقد سجلات
  /// المستندات القائم (D-246): فوق الحد لوحة الشل المضمّنة (ترفع
  /// الصف للأم)، وعنده وأدنه شاشة كاملة.
  void _openDetail(CashAdjustmentListRow row) {
    if (diqqahDesktopShellActive(context)) {
      widget.onPick?.call(row);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => AdjustmentDetailScreen(db: widget.db, row: row)));
  }

  /// د6 (س315): بناءات النطاق الثلاثة لمشاركة أرشيف التبويب —
  /// (ج) كل السجلات من البداية باستعلام جديد بلا مدى (عين س301)
  /// و(ب) نتيجة المدى الجاري كاملة — و(أ) صفح العرض بتدريجه (س223).
  Future<List<CashAdjustmentListRow>> _shareScopeRows(
      DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.displayed:
        final current = _tabRows;
        if (current == null) return const [];
        return listDisplayPage(current, limit: _displayLimit);
      case DiqqahShareScope.filtered:
        return _tabRows ?? const [];
      case DiqqahShareScope.allRecords:
        return await widget.db.cashAdjustmentsListReport();
    }
  }

  /// د6 (س315 — تعميم المشاركة الثنائية للسندات): مشاركة أرشيف
  /// التسويات بالصيغ الثلاث ونطاقاتها الثلاثة (F-166: الثلاث صورٌ
  /// واحدة لعرضٍ واحد).
  Future<void> shareList() async {
    final rows = _tabRows;
    if (rows == null || rows.isEmpty) return;
    if (!mounted) return;
    await shareVoucherArchive<CashAdjustmentListRow>(
      context: context,
      db: widget.db,
      logTitle: S.vouchersAdjustmentsLog,
      countLabel: S.vouchersAdjustmentsCount,
      columns: _adjustmentsLogColumns,
      rowGrid: _adjustmentsLogRows,
      // ن-45: الصندوق (3) والسبب (4) نصوص حرة.
      textColumns: const [false, false, false, true, true, false, false],
      scopeRows: _shareScopeRows,
      logContext: 'vouchers.adjustments_share',
    );
  }

  /// د6 (س315): أعمدة سجل التسويات — صورة عرض القائمة ذاتها (F-166).
  static List<String> get _adjustmentsLogColumns => [
    S.numberLabel,
    S.dateLabel,
    S.directionLabel,
    S.vouchersCashboxLabel,
    S.vouchersReasonLabel,
    S.vouchersStatusLabel,
    S.amountLabel,
  ];

  static List<List<String>> _adjustmentsLogRows(
          List<CashAdjustmentListRow> rows) =>
      [
        for (final row in rows)
          [
            row.number.isEmpty ? '—' : row.number,
            displayDate(row.adjustmentDate),
            cashAdjustmentRowDirectionLabel(row),
            row.boxName,
            row.reason,
            cashAdjustmentRowStateLabel(row),
            '${formatMinorAmount(row.amountDocMinor)} ${row.currencyCode}',
          ],
      ];

  /// إعادة التحميل من الأم (بعد العودة من نموذج إنشاء)
  void reload() => _reload();

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        // س318 (د8 — D-321): شريط المدى انتقل إلى ورقة القُمع بالشريط
        // العلوي (عقد D-273 — الجسم للقائمة وحده لا سطر قبله).
        Expanded(
          child: FutureBuilder<List<CashAdjustmentListRow>>(
            future: _rows,
            builder: (context, snapshot) {
              // س318 (د8 — D-321): العدسة فوق القراءة — الصفوف المبحوثة
              // مصدر العرض ونطاقَي المشاركة (ب) و(أ) فالبحث جارٍ كالفلاتر
              // — والالتقاط بلا setState عرف س301 — والانقلاب يستدعي
              // الأم بإطار تالٍ مرة واحدة (درس س301 بجولته).
              final searched = _applySearch(snapshot.data ?? const []);
              _tabRows = searched;
              final nowEmpty = !snapshot.hasData || searched.isEmpty;
              if (_rowsEmptyBeforeBuild != nowEmpty) {
                _rowsEmptyBeforeBuild = nowEmpty;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    widget.onRowsChanged?.call(!nowEmpty);
                  }
                });
              }
              return tabList<CashAdjustmentListRow>(
                context,
                snapshot,
                S.vouchersAdjustmentsEmptyHint,
                loadTitle: S.homeVouchersNav,
                (row) {
                  // س208: النمط الموحد — بطاقة بقائمة سياق س207 وأيقونة
                  // الاتجاه وسطر معلومات مقصوص (نمط الطلبات).
                  final onShare = () => shareVoucherDoc(
                        db: widget.db,
                        context,
                        title: cashAdjustmentRowDisplayLabel(row),
                        headerPairs: [
                          (S.dateLabel, row.adjustmentDate),
                          (S.vouchersStatusLabel, cashAdjustmentRowStateLabel(row)),
                          (S.vouchersCashboxLabel, row.boxName),
                          (S.printOrientation, cashAdjustmentRowDirectionLabel(row)),
                          (S.vouchersReasonLabel, row.reason),
                        ],
                        amountLabel: '${formatMinorAmount(row.amountDocMinor)} '
                            '${row.currencyCode}',
                      );
                  return Card(
                    key: ValueKey('cash_adjustment_row_${row.id}'),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: RecordContextMenu(
                      actions: [
                        RecordContextAction(
                          label: S.vouchersShareAdjustment,
                          icon: Icons.ios_share,
                          onSelected: onShare,
                        ),
                        copyIdAction(context, row.id),
                      ],
                      child: ListTile(
                        onTap: () => _openDetail(row),
                        leading: const Icon(Icons.balance_outlined),
                        title: Text(cashAdjustmentRowDisplayLabel(row)),
                        subtitle: Text(
                            S.vouchersAdjustmentLine(
                                row.adjustmentDate,
                                row.boxName,
                                cashAdjustmentRowDirectionLabel(row),
                                row.reason,
                                cashAdjustmentRowStateLabel(row)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        trailing: voucherShareTrailing(
                          amountText: '${formatMinorAmount(row.amountDocMinor)}'
                              ' ${row.currencyCode}',
                          onShare: onShare,
                        ),
                      ),
                    ),
                  );
                },
                displayLimit: _displayLimit,
                onExpand: () =>
                    setState(() => _displayLimit += kListDisplayPageSize),
                rows: searched,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// ═══ س327 (مسار التجربة الموحد) — شاشات تفاصيل العائلة الثلاثية ═══
///
/// قراءة خالصة ببيانات صف القائمة ذاته (لقطة عرض كالقسيمة: ما تراه
/// الورقة تراه الشاشة — لا جلب ولا حساب جديد ولا مساس قيد): البيانات
/// بالباني فلا حالة ولا initState أصلاً — فعيب اللوحة الجامدة (س326)
/// لا سبيل إليه هنا البتة، والنقرة تفتحها لوحةً مضمّنة فوق الحد (بلا
/// رجوع — الشل يملك التنقل) أو شاشة كاملة عنده وأدنه — وشارك القسيمة
/// أيقونة الشريط ذاتها (د6/س315 القائم).


