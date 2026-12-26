import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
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
        TransferEditScreen,
        TransferDetailScreen;
// س404 (ب-3): شاشة سلسلة التحويلات — إتاحة السلسلة بالتحويلات
// [قرر: نعم].
import 'transfer_chain_screen.dart';
// س405 (ب-4 — قوالب السندات): ورقة اختيار قالب باب التحويلات.
import 'voucher_templates_screen.dart';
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

/// شاشة التحويلات المستقلة — س400 (ب-1، بقرار الجولة الرابعة س393):
/// كان التحويل تبويباً بسجل السندات الجامع فسُحب لبلاطته المستقلة
/// وبابه صار هذه الشاشة — القائمة وزرها الواحد «تحويل جديد» (درس CI
/// س36: زر إنشاء واحد بالشاشة لا بكل تبويب — وهي هنا بلا تبويبات
/// أصلاً) — والبنية نمط سجل السندات القائم حرفاً: العدسة والقُمع
/// والمشاركة بثلاث صورها ونطاقاتها، وعلى العريض شل العمودين بلوحة
/// التفصيل للمختار.
class BoxTransfersScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const BoxTransfersScreen({super.key, required this.db});

  @override
  State<BoxTransfersScreen> createState() => _BoxTransfersScreenState();
}

class _BoxTransfersScreenState extends State<BoxTransfersScreen> {
  final GlobalKey<_TransfersTabState> _tabKey = GlobalKey<_TransfersTabState>();

  /// س338 القائم بعينه (كان بتبويب): اختيار التحويل للوحة الشل.
  BoxTransferListRow? _pickedTransfer;

  /// د6/س315 القائم: متانة الصفوف لتمكين زر مشاركة الأرشيف بالشريط.
  bool _hasRows = false;

  /// س318 (د8) القائم: عدّاد فلاتر التبويب الحي على كتف القُمع.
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
      builder: (_) => TransferEditScreen(db: widget.db),
    ));
    // بعد العودة من النموذج تُجدَّد القائمة.
    _tabKey.currentState?.reload();
  }

  /// س404 (ب-3): زر «إدخال متعدد» أسفل السجل — إتاحة السلسلة
  /// بالتحويلات [قرر: نعم] (س393: «الكلفة زر لا غير والتماثل أسهل
  /// تعلماً») — الصندوق المصدر أعلى النموذج وأسطره صناديق الاستقبال
  /// وفحص الرصيد على المجموع (بعد العودة تُجدَّد القائمة — تحويلات
  /// السلسلة المرحّلة تظهر بسجلها).
  Future<void> _openMultiEntry() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TransferChainScreen(db: widget.db),
    ));
    _tabKey.currentState?.reload();
  }

  /// س405 (ب-4 — قوالب السندات): زر «من قالب» الثانوي — الثالث من
  /// الثلاثية المعتمدة لبيت التحويلات (تحويل جديد/إدخال متعدد/من
  /// قالب — س393): ورقة قوالب التحويلات فاختيار قالب يفتح نموذج
  /// التحويل معبأً (المصدر والاستقبال والملاحظة والمبلغ إن خُزن
  /// بخياره الصريح [قرر]).
  Future<void> _openFromTemplate() async {
    final row = await showVoucherTemplatePicker(
        context, widget.db, VoucherTemplateDoor.transfers);
    if (row == null || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => TransferEditScreen(
        db: widget.db,
        initialFromBoxId: row.cashBoxId,
        initialToBoxId: row.destBoxId,
        initialNarration: row.narration,
        initialAmountMinor: row.amountDocMinor,
      ),
    ));
    _tabKey.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final desktopShell = diqqahDesktopShellActive(context);
    final body = _TransfersTab(
      key: _tabKey,
      db: widget.db,
      search: _search,
      onPick: (row) => setState(() => _pickedTransfer = row),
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
                key: const ValueKey('transfers_search_field'),
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: S.transfersSearchHint,
                  isDense: true,
                  border: InputBorder.none,
                ),
              )
            : Text(S.homeTransfersNav),
        actions: [
          if (_searchOpen)
            IconButton(
              key: const ValueKey('transfers_search_close'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.close),
              onPressed: _closeSearch,
            )
          else
            IconButton(
              key: const ValueKey('transfers_search_open'),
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
      // زر واحد — «تحويل جديد» (درس CI س36 القائم بعينه).
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add_circle_outline),
        label: Text(S.vouchersNewTransfer),
      ),
      // س404 (ب-3): شريط الإدخال المتعدد أسفل السجل — كلفته زر لا غير
      // (س393) — بعرف سلسلة السندات س403 نفسه.
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('transfers_multi_entry'),
                onPressed: _openMultiEntry,
                icon: const Icon(Icons.dynamic_feed_outlined),
                label: Text(S.transfersMultiEntry),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('transfers_from_template'),
                onPressed: _openFromTemplate,
                icon: const Icon(Icons.file_copy_outlined),
                label: Text(S.transfersFromTemplate),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: desktopShell
          ? FloatingActionButtonLocation.startFloat
          : null,
      body: desktopShell
          ? DiqqahDesktopShell(
              master: body,
              // س338 القائم: اللوحة للمختار وحده — ولسان فراغه بعائلة
              // التحويل لا بلسان غيره.
              detail: _pickedTransfer != null
                  ? TransferDetailScreen(
                      db: widget.db, row: _pickedTransfer!, embedded: true)
                  : DiqqahEmptyState(
                      icon: Icons.payments_outlined,
                      message: S.desktopShellPickTransfer,
                    ),
            )
          : body,
    );
  }
}

/// تبويب التحويلات بين الصناديق (س-16/D-087 معتمد) — القيد بسطرين
/// «صندوق المستلم مدين / صندوق المرسل دائن» والقراءة تعرض الطرفين.
class _TransfersTab extends StatefulWidget {
  final DiqqahDatabase db;

  /// د6 (س315): إعلام الأم بمتانة الصفوف عند انقلابها — خدمة تمكين
  /// زر مشاركة الأرشيف بالشريط العلوي (عرف درس س301).
  final ValueChanged<bool>? onRowsChanged;

  /// س318 (د8 — D-321): عدسة البحث المشتركة من الأم (رقم التحويل أو
  /// صناديقه) — طبقة عرض فوق القراءة.
  final TextEditingController? search;

  /// س318 (د8): إعلام الأم بعدّاد الفلاتر النشطة — خدمة كتف القُمع.
  final ValueChanged<int>? onFiltersChanged;

  /// س327 (مسار التجربة الموحد): ترفع البطاقةُ صفّها للأم فوق الحد
  /// فتُبنى لوحة الشل منه — وعنده وأدنه يدفع التبويب شاشة كاملة.
  final ValueChanged<BoxTransferListRow>? onPick;

  const _TransfersTab({
    super.key,
    required this.db,
    this.onRowsChanged,
    this.search,
    this.onFiltersChanged,
    this.onPick,
  });

  @override
  State<_TransfersTab> createState() => _TransfersTabState();
}

class _TransfersTabState extends State<_TransfersTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();
  Future<List<BoxTransferListRow>>? _rows;

  /// د6 (س315): الصفوف المحلولة لقائمة التبويب — تُلتقط من باني
  /// القائمة بلا setState (عرف س301) لخدمة مشاركة الأرشيف ونطاقاتها.
  List<BoxTransferListRow>? _tabRows;

  /// د6 (س315): متانة الصفوف قبل البناء — انقلابها يستدعي إعلام الأم
  /// بإطار تالٍ مرة واحدة (درس س301 الموثق بجولته).
  bool _rowsEmptyBeforeBuild = true;

  /// س223 — الحد المتدرج لقائمة التبويب (المتبقي من د5 بنمط
  /// list_display.dart): شحنة [kListDisplayPageSize] صفّاً ثم توسيع
  /// بضغطة ويصفر مع كل استعلام جديد فالفلتر المنعش يبدأ من أعلى
  /// القائمة.
  int _displayLimit = kListDisplayPageSize;

  /// س318 (د8 — D-321): عدّاد الفلاتر النشطة للتبويب — المدى حصره
  /// (بلا حالة ولا قصر — لا خيارات كاذبة لعقد D-273).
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

  /// س318 (د8 — D-321): عدسة البحث فوق القراءة — رقم التحويل أو
  /// صناديقه الطرفين (عدسة الشاشة الواحدة بلسانها العام).
  List<BoxTransferListRow> _applySearch(List<BoxTransferListRow> rows) {
    final q = widget.search?.text.trim().toLowerCase() ?? '';
    if (q.isEmpty) return rows;
    return [
      for (final r in rows)
        if (r.number.toLowerCase().contains(q) ||
            r.fromBoxName.toLowerCase().contains(q) ||
            r.toBoxName.toLowerCase().contains(q))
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
          'vouchers.transfers',
          () => widget.db.boxTransfersListReport(
              fromText: _from.text.trim(), toText: _to.text.trim()));
    });
  }

  /// س327 (مسار التجربة الموحد): النقرة تعرض التفاصيل — عقد سجلات
  /// المستندات القائم (D-246): فوق الحد لوحة الشل المضمّنة (ترفع
  /// الصف للأم)، وعنده وأدنه شاشة كاملة.
  void _openDetail(BoxTransferListRow row) {
    if (diqqahDesktopShellActive(context)) {
      widget.onPick?.call(row);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => TransferDetailScreen(db: widget.db, row: row)));
  }

  /// د6 (س315): بناءات النطاق الثلاثة لمشاركة أرشيف التبويب —
  /// (ج) كل السجلات من البداية باستعلام جديد بلا مدى (عين س301)
  /// و(ب) نتيجة المدى الجاري كاملة — و(أ) صفح العرض بتدريجه (س223).
  Future<List<BoxTransferListRow>> _shareScopeRows(
      DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.displayed:
        final current = _tabRows;
        if (current == null) return const [];
        return listDisplayPage(current, limit: _displayLimit);
      case DiqqahShareScope.filtered:
        return _tabRows ?? const [];
      case DiqqahShareScope.allRecords:
        return await widget.db.boxTransfersListReport();
    }
  }

  /// د6 (س315 — تعميم المشاركة الثنائية للسندات): مشاركة أرشيف
  /// التحويلات بالصيغ الثلاث ونطاقاتها الثلاثة (F-166: الثلاث صورٌ
  /// واحدة لعرضٍ واحد).
  Future<void> shareList() async {
    final rows = _tabRows;
    if (rows == null || rows.isEmpty) return;
    if (!mounted) return;
    await shareVoucherArchive<BoxTransferListRow>(
      context: context,
      db: widget.db,
      logTitle: S.vouchersTransfersLog,
      countLabel: S.vouchersTransfersCount,
      columns: _transfersLogColumns,
      rowGrid: _transfersLogRows,
      // ن-45: صندوقا المصدر والوجهة (2، 3) أسماء حرة.
      textColumns: const [false, false, true, true, false, false],
      scopeRows: _shareScopeRows,
      logContext: 'vouchers.transfers_share',
    );
  }

  /// د6 (س315): أعمدة سجل التحويلات — صورة عرض القائمة ذاتها (F-166).
  static List<String> get _transfersLogColumns => [
    S.numberLabel,
    S.dateLabel,
    S.vouchersFromCashbox,
    S.vouchersToCashbox,
    S.vouchersStatusLabel,
    S.amountLabel,
  ];

  static List<List<String>> _transfersLogRows(List<BoxTransferListRow> rows) =>
      [
        for (final row in rows)
          [
            row.number.isEmpty ? '—' : row.number,
            displayDate(row.transferDate),
            row.fromBoxName,
            row.toBoxName,
            boxTransferRowStateLabel(row),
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
          child: FutureBuilder<List<BoxTransferListRow>>(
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
              return tabList<BoxTransferListRow>(
                context,
                snapshot,
                S.vouchersTransfersEmptyHint,
                loadTitle: S.homeVouchersNav,
                (row) {
                  // س208: النمط الموحد — بطاقة بقائمة سياق س207 وأيقونة
                  // الاتجاه وسطر معلومات مقصوص (نمط الطلبات).
                  final onShare = () => shareVoucherDoc(
                        db: widget.db,
                        context,
                        title: boxTransferRowDisplayLabel(row),
                        headerPairs: [
                          (S.dateLabel, row.transferDate),
                          (S.vouchersStatusLabel, boxTransferRowStateLabel(row)),
                          (S.vouchersFromCashbox, row.fromBoxName),
                          (S.vouchersToCashbox, row.toBoxName),
                        ],
                        amountLabel: '${formatMinorAmount(row.amountDocMinor)} '
                            '${row.currencyCode}',
                      );
                  return Card(
                    key: ValueKey('cash_transfer_row_${row.id}'),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: RecordContextMenu(
                      actions: [
                        RecordContextAction(
                          label: S.vouchersShareTransfer,
                          icon: Icons.ios_share,
                          onSelected: onShare,
                        ),
                        copyIdAction(context, row.id),
                      ],
                      child: ListTile(
                        onTap: () => _openDetail(row),
                        leading: const Icon(Icons.swap_horiz_outlined),
                        title: Text(boxTransferRowDisplayLabel(row)),
                        subtitle: Text(
                            S.vouchersTransferLine(row.transferDate,
                                row.fromBoxName, row.toBoxName, boxTransferRowStateLabel(row)),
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

