import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'print_service.dart';
// س327 (مسار التجربة الموحد): شريط المستند الموحد لشاشات التفاصيل.
import 'doc_bar.dart';
import 'doc_labels.dart';
import 'adaptive.dart';
// س327 (مسار التجربة الموحد): شل سطح المكتب المزدوج لسجل السندات.
import 'desktop_shell.dart';
import 'context_menu.dart';
import 'form_guard.dart';
// س318 (د8 — D-321): ورقة الفلاتر الموحدة — المدى والفلاتر رقائق
// لكل تبويب من تبويبات السندات الثلاثة.
import 'filter_sheet.dart';
// س223: الحد المتدرج الموحد لقوائم المستندات (المتبقي من د5).
import 'list_display.dart';
import 'empty_state.dart';
import 'input_formatters.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'currency_display.dart';
import 'hijri_display.dart';
import 'session.dart';
import 'dq_log.dart';
import 'date_picker.dart';
import 'share_flow.dart';
import 'l10n/app_strings.dart';
import 'money_field.dart' show MoneyInputFormatter;
import 'voucher_chain_screen.dart';
import 'voucher_templates_screen.dart';

// الأجزاء الستة أدناه تكمل هذه المكتبة (نقل حرفي بس428 — الخطوة 8-ب/2):
// كل جزء وحدة متماسكة من السندات، والفصل تنظيمي فقط فالخصوصية والمفاتيح كما هي.
part 'adjustment_edit.part.dart';
part 'transfer_edit.part.dart';
part 'voucher_edit.part.dart';
part 'vouchers_detail.part.dart';
part 'vouchers_share.part.dart';
part 'vouchers_tab.part.dart';

/// س400 (ب-1): نطاق شاشة السندات — الأرشيف الجامع أو أحد الأبواب
/// الثلاثة من قاعدة «الطرف أو الحساب المباشر» القائمة (قرار الجولة
/// الرابعة س393): المقبوضات كل القبض والمدفوعات دفع بطرف جهة
/// والمصاريف دفع بحساب مباشر — فلتر عرض فوق القراءة لا مرشحات
/// محركية (سابقة س202: كل سند يوجد بابه وفي الجامع).
enum VouchersScope { archive, receipts, payments, expenses }

/// شاشة السندات والصناديق المالية — دفعة (6-ج) واجهات الإدخال
/// (س-89..س-94، D-094..D-096 معروض): قراءة لحظية من المرحّل ونماذج
/// إنشاء تفوّض الحكم كله للمحرك — المدقق البنيوي ثم الفحوص المحركية
/// ثم حواجز القاعدة (منع السالب الموحد) — والواجهة تعرض رسائل المدقق
/// العربية كما هي — وس400 (ب-1): سُحب تبويبا التحويلات والتسويات
/// لشاشتين مستقلتين فبقي أرشيف السندات وحده بزره «سند جديد» فقط،
/// وصارت أبواب المقبوضات والمدفوعات والمصاريف نطاقات لهذه الشاشة
/// ذاتها بأزرارها المعتمدة.
///
/// درس CI (س36): زر الإنشاء زرٌّ واحد في Scaffold الأم — وبلا تبويبات
/// أصلاً بعد سحب العائلتين.
/// ودفعة الإغلاق (س37): زر طباعة / PDF بكل صف (D-016).
class VouchersScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// س400 (ب-1): نطاق القائمة وزر الإنشاء — الأرشيف الجامع (الافتراضي
  /// القائم) أو أحد أبواب الإدخال الثلاثة.
  final VouchersScope scope;

  const VouchersScreen(
      {super.key, required this.db, this.scope = VouchersScope.archive});

  @override
  State<VouchersScreen> createState() => _VouchersScreenState();
}

class _VouchersScreenState extends State<VouchersScreen> {
  final GlobalKey<_VouchersTabState> _voucherTabKey =
      GlobalKey<_VouchersTabState>();

  /// س327 (مسار التجربة الموحد — الالتحاق بالقالب): اختيار اللوحة
  /// المضمّنة — والبيانات بصف القائمة ذاته فشاشات التفاصيل قراءة
  /// خالصة بلا جلب ولا حالة (لقطة كالقسيمة: ما تراه الورقة تراه
  /// الشاشة) — وس338 القائم: اللوحة للمختار وحده.
  VoucherListRow? _pickedVoucher;

  void _pickVoucher(VoucherListRow row) =>
      setState(() => _pickedVoucher = row);

  /// س327: جسم لوحة التفاصيل — الفراغ بلسانه قبل أول اختيار، وشاشة
  /// تفاصيل المستند المختار بعده.
  Widget _desktopDetailBody() {
    final voucher = _pickedVoucher;
    if (voucher != null) {
      return VoucherDetailScreen(db: widget.db, row: voucher, embedded: true);
    }
    return DiqqahEmptyState(
      icon: Icons.payments_outlined,
      message: S.desktopShellPickVoucher,
    );
  }

  /// د6 (س315): متانة صفوف القائمة — يغذيها التبويب عند انقلابها
  /// بإطار تالٍ مرة واحدة (عرف درس س301: تمكين زر مشاركة الأرشيف
  /// بالشريط العلوي يقيّم لحظة بناء الشريط وهو خارج بناء
  /// FutureBuilder فلا يتجدد إلا بإعادة بناء الشاشة).
  bool _hasRows = false;

  void _onTabRows(bool hasRows) {
    if (_hasRows == hasRows) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _hasRows = hasRows);
    });
  }

  /// س318 (د8 — D-321): عدّاد الفلاتر النشطة على كتف القُمع.
  int _activeFilters = 0;

  void _onTabFilters(int count) {
    if (_activeFilters == count) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _activeFilters = count);
    });
  }

  /// س318 (د8 — D-321): عدسة البحث بالشريط العلوي — كلمة واحدة للشاشة
  /// (رقم السند أو الجهة أو الصندوق) — والإغلاق يمسح الكلمة فلا يبقى
  /// شرط تصفية خفي (عرف D-273 بسجلات المستندات).
  final TextEditingController _search = TextEditingController();
  bool _searchOpen = false;

  void _closeSearch() {
    _search.clear();
    setState(() => _searchOpen = false);
  }

  /// س318 (د8): ورقة قمع القائمة بحالتها الحية (نمط مشاركة الأرشيف
  /// ذاته).
  Future<void> _openActiveTabFilters() async {
    await _voucherTabKey.currentState?.openFilterSheet();
  }

  /// د6 (س315): مشاركة أرشيف القائمة — يستدعي مشاركتها بمفاتيحها
  /// العالمية القائمة (نمط إعادة التحميل بعد النموذج).
  Future<void> _shareActiveTab() async {
    await _voucherTabKey.currentState?.shareList();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// س400 (ب-1): زر الإنشاء الواحد — نصه وهدفه بنطاق الشاشة من خريطة
  /// الأزرار المعتمدة (س393): الأرشيف «سند جديد» ببابه العام القائم،
  /// والمقبوضات «سند قبض جديد» تعبئة القبض، والمدفوعات «سند دفع جديد»
  /// دفعاً بطرف جهة، والمصاريف «سند صرف جديد» دفعاً بحساب مباشر
  /// (الدفع والصرف تخزيناً نوع واحد — التمايز تسمية إدخال).
  Future<void> _openCreate() async {
    final (VoucherKind kind, bool partyVoucher) = switch (widget.scope) {
      VouchersScope.archive => (VoucherKind.receipt, true),
      VouchersScope.receipts => (VoucherKind.receipt, true),
      VouchersScope.payments => (VoucherKind.payment, true),
      VouchersScope.expenses => (VoucherKind.payment, false),
    };
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => VoucherEditScreen(
        db: widget.db,
        initialKind: kind,
        initialPartyVoucher: partyVoucher,
      ),
    ));
    // بعد العودة من النموذج تُحدَّث القائمة.
    _voucherTabKey.currentState?.reload();
  }

  /// س403 (ب-2): زر «إدخال متعدد» الثانوي — بأبواب المقبوضات
  /// والمدفوعات والمصاريف حصراً (خريطة الأزرار المعتمدة س393 — والأرشيف
  /// «سند جديد» فقط)، ويفتح شاشة سلسلة السندات بنوع بابه ونمط طرفه
  /// الثانوي (كما يفتح النموذج المفرد ذاته — تعبئة الباب نفسها).
  Future<void> _openMultiEntry() async {
    final (VoucherKind kind, bool partyVoucher) = switch (widget.scope) {
      VouchersScope.archive => (VoucherKind.receipt, true),
      VouchersScope.receipts => (VoucherKind.receipt, true),
      VouchersScope.payments => (VoucherKind.payment, true),
      VouchersScope.expenses => (VoucherKind.payment, false),
    };
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => VoucherChainScreen(
        db: widget.db,
        kind: kind,
        partyVoucher: partyVoucher,
      ),
    ));
    // بعد العودة تُحدَّث القائمة (سندات السلسلة المرحّلة تظهر ببابها).
    _voucherTabKey.currentState?.reload();
  }

  /// س405 (ب-4 — قوالب السندات): زر «من قالب» الثانوي — الثالث من
  /// الثلاثية المعتمدة (سند جديد/إدخال متعدد/من قالب — وقرار موضعه
  /// «الزر أسفل السجل»): ورقة قوالب بابه فاختيار قالب يفتح النموذج
  /// المفرد معبأً (نصف الجاهز — الصندوق والجهة والملاحظة والمبلغ إن
  /// خُزن بخياره الصريح) بتعبئة النوع والنمط كبابه (بعرف ب-1).
  Future<void> _openFromTemplate() async {
    final door = switch (widget.scope) {
      VouchersScope.archive => VoucherTemplateDoor.receipts,
      VouchersScope.receipts => VoucherTemplateDoor.receipts,
      VouchersScope.payments => VoucherTemplateDoor.payments,
      VouchersScope.expenses => VoucherTemplateDoor.expenses,
    };
    final row = await showVoucherTemplatePicker(context, widget.db, door);
    if (row == null || !mounted) return;
    final (VoucherKind kind, bool partyVoucher) = switch (widget.scope) {
      VouchersScope.archive => (VoucherKind.receipt, true),
      VouchersScope.receipts => (VoucherKind.receipt, true),
      VouchersScope.payments => (VoucherKind.payment, true),
      VouchersScope.expenses => (VoucherKind.payment, false),
    };
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => VoucherEditScreen(
        db: widget.db,
        initialKind: kind,
        initialPartyVoucher: partyVoucher,
        initialPartyId: row.partyId,
        initialBoxId: row.cashBoxId,
        initialDirectAccountId: row.directAccountId,
        initialNarration: row.narration,
        initialAmountMinor: row.amountDocMinor,
      ),
    ));
    // بعد العودة تُحدَّث القائمة (سند القالب المرحَّل يظهر ببابه).
    _voucherTabKey.currentState?.reload();
  }

  /// س405 (ب-4): باب القوالب بالجامع — عرف س202 (كل شيء يوجد بابه
  /// وفي الجامع): القوالب مجتمعة بشاشة السندات الجامعة بفلتر النوع.
  Future<void> _openTemplatesManage() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => VoucherTemplatesScreen(db: widget.db),
    ));
  }

  @override
  Widget build(BuildContext context) {
    // س327 (مسار التجربة الموحد): فوق حد م06 يسكن سجل السندات شلَّ
    // سطح المكتب — قائمة وحيدة بلوحة التفاصيل للسجل المختار عموداً
    // ثانياً («الشل يهجر الشاشةَ الشاشة» docs/20 §1.5) — وعنده وأدنه
    // البنية القائمة كما هي حرفاً فلا موضع مختبر قائم يتحرك.
    final desktopShell = diqqahDesktopShellActive(context);
    final body = _VouchersTab(
      key: _voucherTabKey,
      db: widget.db,
      scope: widget.scope,
      search: _search,
      onPick: _pickVoucher,
      onFiltersChanged: _onTabFilters,
      onRowsChanged: _onTabRows,
    );
    return Scaffold(
      appBar: AppBar(
        // س318 (د8 — D-321): العدسة تفتح البحث مكان العنوان (الإغلاق
        // يمسح الكلمة فلا يبقى شرط تصفية خفي) والقُمع يفتح ورقة فلاتر
        // القائمة بحالتها الحية — والجسم للقائمة وحده لا سطر قبله.
        title: _searchOpen
            ? TextField(
                key: const ValueKey('vouchers_search_field'),
                controller: _search,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: S.searchVouchersHint,
                  isDense: true,
                  border: InputBorder.none,
                ),
              )
            : Text(_scopeTitle),
        actions: [
          // س418 (جولة العلاج الثانية — بأمر المالك «أختار رقعة اللوحة
          // لأيقونة القوالب، وموضعها الأيقونة الأولى على اليمين... على
          // يمين أيقونة البحث»): أيقونة رقعة اللوحة (grid_view) أول
          // أيقونة على اليمين — كان Icons.file_copy_outlined شكلها كأمر
          // النسخ وموضعها رابعًا كسر عرف الثلاثة القائمة (س417 بند 2)
          // — وبالأمر ذاته موضعها أقصى اليمين فالبحث يتلوها يسارًا.
          if (widget.scope == VouchersScope.archive)
            IconButton(
              key: const ValueKey('vouchers_templates_manage'),
              tooltip: S.templatesManageTitle,
              icon: const Icon(Icons.grid_view_outlined),
              onPressed: _openTemplatesManage,
            ),
          // س318: العدسة والإغلاق وجهان لعملة واحدة — الفتح يقيم الحقل
          // والإغلاق يمسح كلمته فلا يبقى شرط تصفية خفي (عرف D-273).
          if (_searchOpen)
            IconButton(
              key: const ValueKey('vouchers_search_close'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.close),
              onPressed: _closeSearch,
            )
          else
            IconButton(
              key: const ValueKey('vouchers_search_open'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.search),
              onPressed: () => setState(() => _searchOpen = true),
            ),
          // س318 (د8): قُمع القائمة وعلى كتفه عدّاد فلاترها النشطة.
          DiqqahFilterFunnelButton(
            activeCount: _activeFilters,
            onPressed: _openActiveTabFilters,
          ),
          // د6 (س315 — تعميم المشاركة الثنائية للسندات): مشاركة أرشيف
          // القائمة بمسار المشاركة الموحد (D-258/D-313) — والتمكين
          // بمتانة الصفوف فلا زر ميت (عرف زر تسليم الكل).
          IconButton(
            tooltip: S.shareAction,
            icon: const Icon(Icons.ios_share),
            onPressed: _hasRows ? _shareActiveTab : null,
          ),
        ],
      ),
      // زر واحد — ونصه بنطاق الشاشة من الخريطة المعتمدة (درس CI أعلاه).
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add_circle_outline),
        label: Text(_scopeFabLabel),
      ),
      // س327 (عقد السجلات الكبرى): على العريض زر الإنشاء يقيم جهة
      // البداية فوق عمود القائمة (اليمين بالعربية) لا فوق لوحة
      // التفاصيل — وعلى الضيّق موضعه القائم حرفاً.
      floatingActionButtonLocation: desktopShell
          ? FloatingActionButtonLocation.startFloat
          : null,
      // س403 (ب-2): زر «إدخال متعدد» أسفل السجل — الثانوي من الثلاثية
      // المعتمدة (س393/ب-4 قرار موضعه «الزر أسفل السجل») بأبواب
      // المقبوضات والمدفوعات والمصاريف حصراً — والأرشيف بلا زر.
      bottomNavigationBar: _multiEntryBar,
      body: desktopShell
          ? DiqqahDesktopShell(master: body, detail: _desktopDetailBody())
          : body,
    );
  }

  /// س405 (ب-4): شريط الثانويين أسفل السجل — «إدخال متعدد» و«من
  /// قالب» جنباً إلى جنب (الثلاثية المعتمدة: زر الإنشاء الرئيس مع
  /// ثانوييْها [قرر: الزر أسفل السجل]) — للأبواب الثلاثة حصراً،
  /// والأرشيف بلا شريط (زر الإنشاء المفرد يكفيه بخريطة س393 —
  /// والقوالب بابه س202 بأيقونتها بعنوان الجامع).
  Widget? get _multiEntryBar {
    if (widget.scope == VouchersScope.archive) return null;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              key: const ValueKey('vouchers_multi_entry'),
              onPressed: _openMultiEntry,
              icon: const Icon(Icons.dynamic_feed_outlined),
              label: Text(S.vouchersMultiEntry),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              key: const ValueKey('vouchers_from_template'),
              onPressed: _openFromTemplate,
              icon: const Icon(Icons.file_copy_outlined),
              label: Text(S.vouchersFromTemplate),
            ),
          ),
        ],
      ),
    );
  }

  /// س400 (ب-1): عنوان الشاشة بنطاقه — الأرشيف بلسانه القائم والأبواب
  /// بألسنة بلاطاتها (تسمية موحدة بين البلاطة والباب).
  String get _scopeTitle => switch (widget.scope) {
        VouchersScope.archive => S.homeVouchersNav,
        VouchersScope.receipts => S.homeReceiptsNav,
        VouchersScope.payments => S.homePaymentsNav,
        VouchersScope.expenses => S.homeExpensesNav,
      };

  /// س400 (ب-1): نص زر الإنشاء من خريطة الأزرار المعتمدة (س393).
  String get _scopeFabLabel => switch (widget.scope) {
        VouchersScope.archive => S.receivablesNewVoucher,
        VouchersScope.receipts => S.vouchersNewReceiptVoucher,
        VouchersScope.payments => S.vouchersNewPaymentVoucher,
        VouchersScope.expenses => S.vouchersNewExpenseVoucher,
      };
}

/// س318 (د8): اختصار المدى الموافق لمدى التبويب الحالي — للتلوين
/// الصادق عند فتح ورقة القُمع (عرف D-273 بسجل الفواتير ذاته:
/// مرور الشاشة الاختصار الموافق لمداها فيفتح الشريط بتلوين صادق).
DiqqahRangePreset? matchingRangePreset(
    TextEditingController from, TextEditingController to) {
  final f = from.text.trim();
  final t = to.text.trim();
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

/// بناء القائمة القرائية الموحد للتبويبات الثلاثة — رسالة المدقق تظهر
/// لا صمتاً، والفراغ رسالة إرشاد لا شاشة خاوية (F-162 روحاً).
Widget tabList<T>(BuildContext context, AsyncSnapshot<List<T>> snapshot,
    String emptyMessage, Widget Function(T row) builder,
    {required int displayLimit, required VoidCallback onExpand,
    List<T>? rows, required String loadTitle}) {
  if (snapshot.hasError) {
    // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل (بالتغليف
    // من قبلُ عند مصدر المستقبل).
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(dqLoadErrorText(snapshot.error!, loadTitle),
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ),
    );
  }
  if (!snapshot.hasData) {
    return const Center(child: CircularProgressIndicator());
  }
  // س318 (د8 — D-321): الصفوف المبحوثة إن مررها التبويب وإلا صفوف
  // القراءة — والفراغ بلسانين صادقين: فراغ الأصل بلسانه القائم
  // وفراغ البحث بلسان سجلات المستندات القائم (noSearchResults).
  final data = rows ?? snapshot.data!;
  if (data.isEmpty) {
    // س225 (خ6): حالة الفراغ الحية بدل النص العائم — واللسان
    // القائم لكل تبويب حرفاً فلا لسان يُبتدع هنا.
    return Center(
      child: DiqqahEmptyState(
        icon: snapshot.data!.isEmpty
            ? Icons.request_quote_outlined
            : Icons.search_off,
        message: snapshot.data!.isEmpty ? emptyMessage : S.noSearchResults,
      ),
    );
  }
  // س208 (الدفعة 2 — الاتساق): القائمة كسولة builder بهامش التكيف
  // م06 ونهاية مساحة الزر العائم — نمط شاشة القائمة المرجعي
  // (الطلبات س122/س123) لا بناء كامل الصفوف دفعة.
  // س223 (المتبقي من د5 — أمر المالك «قم بتنفيذ المتبقي من د5
  // بالكامل»): الحد المتدرج الموحد بنمط list_display.dart على
  // التبويبات الثلاثة — القراءة كاملة كما هي والحد بناء واجهة
  // حصراً (عقد س221) وزر التوسيع بعدّاد الباقي فالوجود كله متاح
  // بالتوسع المتكرر، والطباعة القائمة (D-016) على العرض المطبَّق
  // كاملاً كما كانت — الحد للشاشة لا للورقة.
  final shown = listDisplayPage(data, limit: displayLimit);
  final remaining = data.length - shown.length;
  // س327 (مسار التجربة الموحد): فوق الحد تسكن القائمة عمودها
  // الأول بهامشها الأساسي (عقد الفواتير والطلبات والعروض) — وعنده
  // وأدنه هامش م06 التكيفي القائم حرفاً.
  final horizontal = diqqahDesktopShellActive(context)
      ? kDiqqahAdaptiveBaseMargin
      : diqqahAdaptiveHorizontalMargin(context);
  return ListView.builder(
    padding: EdgeInsets.fromLTRB(horizontal, 8, horizontal, 88),
    itemCount: shown.length + (remaining > 0 ? 1 : 0),
    itemBuilder: (context, i) => i >= shown.length
        ? listDisplayExpandButton(
            context: context, remaining: remaining, onExpand: onExpand)
        : builder(shown[i]),
  );
}
