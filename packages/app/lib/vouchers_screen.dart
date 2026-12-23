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

/// تصفية صفوف التوزيع الحية (س202 — علّة الدفع الجزئي الموثقة): كانت
/// المسودة تُرسل كل صفوف المطابقة المعروضة بما فيها غير الممسوسة
/// (المطبَّق صفر) فيرفضها حرس المجال برسالته «مطبَّق الفاتورة رقم X
/// يجب أن يكون أكبر من صفر» — فيُعاد النموذج وما أراده المالك دفعَ
/// جزءٍ حصراً (شكواه الموثقة: دفع 325 فأُلزم إعادة الإدخال مرات).
/// فالصفرية تُصفّى هنا ولا يُرسل إلا ما دخل المالك فعلاً، والحرس
/// ن-78 (م10): لسان عملة الأساس لرسائل المدقق بلا صفوف محملة —
/// قراءة لحظية من جدول العملات حيث يطلبها المستدعي.
Future<MessageCurrency?> _baseMessageCurrencyOf(DiqqahDatabase db) async {
  final rows = await db.currenciesOf();
  for (final c in rows) {
    if (c.isBase) {
      return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
    }
  }
  return null;
}

/// المجالي (voucher.dart) باقٍ حارساً لما يعبر إليه — والفائض غير
/// المطابق رصيد مقدَّم على الذمة بعرفه القائم (س-12/س5).
/// ن-78 (م10): الصف الثالث رقم الفاتورة الظاهر — تحمله المطابقة
/// فتذكر رسائل المدقق رقمَ فاتورته لا معرفها الداخلي.
List<VoucherAllocationDraft> liveVoucherAllocations(
        List<(int invoiceId, int appliedDocMinor, String? invoiceNumber)>
            rows) =>
    [
      for (final (invoiceId, applied, invoiceNumber) in rows)
        if (applied > 0)
          VoucherAllocationDraft(
              invoiceId: invoiceId,
              appliedDocMinor: applied,
              invoiceNumber: invoiceNumber),
    ];

/// د6 (س315 — طابور ما بعد الهوية): مشاركة سند أو تحويل أو تسوية
/// بمسار المشاركة الموحد (D-258/D-313) — الصيغ الثلاث دائماً (PDF
/// القسيمة القائمة لا يُحذف وCSV وأكسل بجدول بياناته — F-166: الثلاث
/// صورٌ واحدة لعرضٍ واحد) فالوجهة (تنزيل أو حفظ) — وبلا خطوة نطاق
/// للمستند الواحد (نطاقه ذاته — لا خيارات كاذبة). القسيمة القائمة
/// (D-101 أ-5 طولية) بياناتها المرسلة حصراً لا حساب جديد.
Future<void> _shareVoucherDoc(
  BuildContext context, {
  required DiqqahDatabase db,
  required String title,
  required List<(String, String)> headerPairs,
  required String amountLabel,
}) async {
  await showDiqqahShareFlow(
    context,
    db: db,
    pdfName: '$title.pdf',
    csvName: '$title.csv',
    excelName: '$title.xlsx',
    logContext: 'voucher.share',
    buildPdf: (scope) => buildDocumentPdf(
      db: db,
      title: title,
      headerPairs: headerPairs,
      columns: const [],
      rows: const [],
      footerPairs: [(S.printAmountCol, amountLabel)],
      format: resolvePageFormat(docKind: 'voucher'),
    ),
    buildCsv: (scope, csvSeparator) async => buildCsvSnapshot(
      title: title,
      columns: [S.descriptionLabel, S.valueLabel],
      // ن-45 (س322): عمود القيمة حر (اسم الطرف/البيان) — عمود
      // المعادلات يُعطَّل فيه لا في الأرقام.
      textColumns: const [false, true],
      rows: [
        for (final pair in headerPairs) [pair.$1, pair.$2],
      ],
      footer: [(S.printAmountCol, amountLabel)],
      // ن-91 (م10): الفاصل من الإعدادات.
      separator: csvSeparator,
    ),
    buildExcel: (scope) async => buildXlsxSnapshot(
      title: title,
      columns: [S.descriptionLabel, S.valueLabel],
      rows: [
        for (final pair in headerPairs) [pair.$1, pair.$2],
      ],
      footer: [(S.printAmountCol, amountLabel)],
    ),
  );
}

/// زر مشاركة صف السند — بجوار المبلغ في نفس السطر (د6: أيقونة المشاركة
/// الواحدة عرف D-257 — زر الطباعة القديم دخل مسار المشاركة فصار خيار
/// صيغته الأولى).
Widget _voucherShareTrailing({
  required VoidCallback onShare,
  required String amountText,
}) =>
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: S.shareAction,
          icon: const Icon(Icons.ios_share),
          onPressed: onShare,
        ),
        Text(amountText),
      ],
    );

/// د6 (س315): مشاركة أرشيف التبويب بمسار المشاركة الموحد — عامّة
/// للتبويبات الثلاثة (السندات والتحويلات والتسويات) — الأعمدة وصفوفها
/// والعدّاد مصادر موحدة للمطبوع والمصدَّر فالثلاثة صورٌ واحدة لعرضٍ
/// واحد (F-166) — والنطاقات بثلاثتها الصادقة (ج كل السجلات من
/// البداية بلا فلاتر / ب نتيجة الفلاتر الجارية / أ المعروض بتدريجه).
Future<void> _shareVoucherArchive<T>({
  required BuildContext context,
  required DiqqahDatabase db,
  required String logTitle,
  required String countLabel,
  required List<String> columns,
  required List<List<String>> Function(List<T>) rowGrid,
  // ن-45 (س322): مواضع الأعمدة النصية الحرة لكل تبويب — تعطيل
  // بادئات المعادلات في CSV حصراً (الأكسل خزائن مكتوبة فلا حقن فيه).
  required List<bool> textColumns,
  required Future<List<T>> Function(DiqqahShareScope) scopeRows,
  required String logContext,
}) async {
  await showDiqqahShareFlow(
    context,
    db: db,
    pdfName: '$logTitle.pdf',
    csvName: '$logTitle.csv',
    excelName: '$logTitle.xlsx',
    logContext: logContext,
    scopes: DiqqahShareScope.values,
    buildPdf: (scope) async {
      final scoped = await scopeRows(scope);
      return buildDocumentPdf(
        db: db,
        title: logTitle,
        headerPairs: const [],
        columns: columns,
        rows: rowGrid(scoped),
        footerPairs: [(countLabel, '${scoped.length}')],
        format: resolvePageFormat(docKind: 'report'),
      );
    },
    buildCsv: (scope, csvSeparator) async {
      final scoped = await scopeRows(scope);
      // ن-91 (م10): الفاصل من الإعدادات — والعملة بلسان صفها القائم.
      return buildCsvSnapshot(
        title: logTitle,
        columns: columns,
        textColumns: textColumns,
        rows: rowGrid(scoped),
        footer: [(countLabel, '${scoped.length}')],
        separator: csvSeparator,
      );
    },
    buildExcel: (scope) async {
      final scoped = await scopeRows(scope);
      return buildXlsxSnapshot(
        title: logTitle,
        columns: columns,
        rows: rowGrid(scoped),
        footer: [(countLabel, '${scoped.length}')],
      );
    },
  );
}

/// شاشة السندات والصناديق المالية — دفعة (6-ج) واجهات الإدخال
/// (س-89..س-94، D-094..D-096 معروض): ثلاث تبويبات قراءة لحظية من
/// المرحّل (السندات الطرفية وغير الطرفية، التحويلات، التسويات) ونماذج
/// إنشاء يفوض الحكم كله للمحرك — المدقق البنيوي ثم الفحوص المحركية
/// ثم حواجز القاعدة (منع السالب الموحد) — والواجهة تعرض رسائل المدقق
/// العربية كما هي.
///
/// درس CI (س36): زر الإنشاء زرٌّ واحد في Scaffold الأم يتبدل نصه وعمله
/// بالتبويب النشط — لا FAB داخل كل تبويب فتتكدس الأزرار في
/// PageView ويتحجب بعضها بعضاً في الاختبارات ولا يُضرب.
/// ودفعة الإغلاق (س37): زر طباعة / PDF بكل صف (D-016).
class VouchersScreen extends StatefulWidget {
  final DiqqahDatabase db;
  const VouchersScreen({super.key, required this.db});

  @override
  State<VouchersScreen> createState() => _VouchersScreenState();
}

class _VouchersScreenState extends State<VouchersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  final GlobalKey<_VouchersTabState> _voucherTabKey =
      GlobalKey<_VouchersTabState>();
  final GlobalKey<_TransfersTabState> _transfersTabKey =
      GlobalKey<_TransfersTabState>();
  final GlobalKey<_AdjustmentsTabState> _adjustmentsTabKey =
      GlobalKey<_AdjustmentsTabState>();

  /// س327 (مسار التجربة الموحد — الالتحاق بالقالب): اختيار اللوحة
  /// المضمّنة للعائلة الثلاثية — والبيانات بصف القائمة ذاته فشاشات
  /// التفاصيل قراءة خالصة بلا جلب ولا حالة (لقطة كالقسيمة: ما تراه
  /// الورقة تراه الشاشة).
  ///
  /// س338 (خلل المالك على 0.314 ويندوز): كان الاختيار خانة واحدة
  /// مشتركة فبقي السند المختار معروضاً بعد الانتقال إلى التحويلات أو
  /// التسويات — فصار لكل عائلة اختيارها، واللوحة تعرض مختار
  /// التبويب النشط حصراً: سندٌ بتبويبه وتحويلٌ بتبويبه وتسويةٌ
  /// بتبويبها — فلا محتوى من عائلة غير نشطة يبقى باللوحة، ولا
  /// يضيع اختيار العائلة بالتنقل بين تبويباتها (كلٌّ بانتظار عودته).
  VoucherListRow? _pickedVoucher;
  BoxTransferListRow? _pickedTransfer;
  CashAdjustmentListRow? _pickedAdjustment;

  void _pickVoucher(VoucherListRow row) =>
      setState(() => _pickedVoucher = row);

  void _pickTransfer(BoxTransferListRow row) =>
      setState(() => _pickedTransfer = row);

  void _pickAdjustment(CashAdjustmentListRow row) =>
      setState(() => _pickedAdjustment = row);

  /// س327: جسم لوحة التفاصيل — الفراغ بلسانه قبل أول اختيار، وشاشة
  /// تفاصيل المستند المختار بعده (عقد الفواتير والطلبات والعروض:
  /// اللوحة المضمّنة بلا رجوع — الشل يملك التنقل).
  ///
  /// س338: اللسان والاختيار بتبويبه النشط — فبديل الفراغ يسمّي
  /// عائلة التبويب لا السندات وحدها.
  Widget _desktopDetailBody() {
    switch (_tabs.index) {
      case 0:
        final voucher = _pickedVoucher;
        if (voucher != null) {
          return VoucherDetailScreen(
              db: widget.db, row: voucher, embedded: true);
        }
        return DiqqahEmptyState(
          icon: Icons.payments_outlined,
          message: S.desktopShellPickVoucher,
        );
      case 1:
        final transfer = _pickedTransfer;
        if (transfer != null) {
          return TransferDetailScreen(
              db: widget.db, row: transfer, embedded: true);
        }
        return DiqqahEmptyState(
          icon: Icons.payments_outlined,
          message: S.desktopShellPickTransfer,
        );
      default:
        final adjustment = _pickedAdjustment;
        if (adjustment != null) {
          return AdjustmentDetailScreen(
              db: widget.db, row: adjustment, embedded: true);
        }
        return DiqqahEmptyState(
          icon: Icons.payments_outlined,
          message: S.desktopShellPickAdjustment,
        );
    }
  }

  /// د6 (س315): متانة صفوف كل تبويب — يغذيها التبويب عند انقلابها
  /// بإطار تالٍ مرة واحدة (عرف درس س301: تمكين زر مشاركة الأرشيف
  /// بالشريط العلوي يقيّم لحظة بناء الشريط وهو خارج بناء
  /// FutureBuilder فلا يتجدد إلا بإعادة بناء الشاشة).
  final Map<int, bool> _tabHasRows = {0: false, 1: false, 2: false};

  void _onTabRows(int index, bool hasRows) {
    if (_tabHasRows[index] == hasRows) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _tabHasRows[index] = hasRows);
    });
  }

  /// س318 (د8 — D-321): عدّاد الفلاتر النشطة للتبويب النشط على كتف
  /// القُمع — يغذّيه كل تبويب عند تغير فلاتره (نمط إعلام الأم بمتانة
  /// الصفوف ذاته — عرف درس س301: الزر بالشريط خارج بناء التبويب
  /// فلا يتجدد إلا بإعادة بناء الأم).
  final Map<int, int> _tabActiveFilters = {0: 0, 1: 0, 2: 0};

  void _onTabFilters(int index, int count) {
    if (_tabActiveFilters[index] == count) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _tabActiveFilters[index] = count);
    });
  }

  /// س318 (د8 — D-321): عدسة البحث بالشريط العلوي — كلمة واحدة للشاشة
  /// تتبع التبويب النشط بمفاتيحه (رقم السند أو الجهة أو الصندوق)
  /// — والإغلاق يمسح الكلمة فلا يبقى شرط تصفية خفي (عرف D-273
  /// بسجلات المستندات يسري على الثانوية ذاته).
  final TextEditingController _search = TextEditingController();
  bool _searchOpen = false;

  void _closeSearch() {
    _search.clear();
    setState(() => _searchOpen = false);
  }

  /// س318 (د8): ورقة قمع التبويب النشط — كل تبويب يفتح ورقته بحالته
  /// الحية (نمط مشاركة الأرشيف للتبويب النشط ذاته).
  Future<void> _openActiveTabFilters() async {
    switch (_tabs.index) {
      case 0:
        await _voucherTabKey.currentState?.openFilterSheet();
      case 1:
        await _transfersTabKey.currentState?.openFilterSheet();
      default:
        await _adjustmentsTabKey.currentState?.openFilterSheet();
    }
  }

  /// د6 (س315): مشاركة أرشيف التبويب النشط — يستدعي مشاركة التبويب
  /// الجاري بمفاتيحه العالمية القائمة (نمط إعادة التحميل بعد النموذج).
  Future<void> _shareActiveTab() async {
    switch (_tabs.index) {
      case 0:
        await _voucherTabKey.currentState?.shareList();
      case 1:
        await _transfersTabKey.currentState?.shareList();
      default:
        await _adjustmentsTabKey.currentState?.shareList();
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _openCreate() async {
    final Widget target = switch (_tabs.index) {
      0 => VoucherEditScreen(db: widget.db),
      1 => TransferEditScreen(db: widget.db),
      _ => AdjustmentEditScreen(db: widget.db),
    };
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => target),
    );
    // بعد العودة من النموذج تُحدّث قائمة التبويب المنشئ حصراً
    switch (_tabs.index) {
      case 0:
        _voucherTabKey.currentState?.reload();
      case 1:
        _transfersTabKey.currentState?.reload();
      default:
        _adjustmentsTabKey.currentState?.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    // س327 (مسار التجربة الموحد): فوق حد م06 يسكن سجل السندات شلّ
    // سطح المكتب — التبويبات الثلاثة بعمود القائمة الرئيسية ولوحة
    // التفاصيل للسجل المختار عموداً ثانياً («الشل يهجر الشاشةَ الشاشة»
    // docs/20 §1.5 — بعد الفواتير والطلبات والعروض) — وعنده وأدنه
    // البنية القائمة كما هي حرفاً فلا موضع مختبر قائم يتحرك.
    final desktopShell = diqqahDesktopShellActive(context);
    final tabsBody = TabBarView(
      controller: _tabs,
      children: [
        _VouchersTab(
            key: _voucherTabKey,
            db: widget.db,
            search: _search,
            onPick: _pickVoucher,
            onFiltersChanged: (c) => _onTabFilters(0, c),
            onRowsChanged: (v) => _onTabRows(0, v)),
        _TransfersTab(
            key: _transfersTabKey,
            db: widget.db,
            search: _search,
            onPick: _pickTransfer,
            onFiltersChanged: (c) => _onTabFilters(1, c),
            onRowsChanged: (v) => _onTabRows(1, v)),
        _AdjustmentsTab(
            key: _adjustmentsTabKey,
            db: widget.db,
            search: _search,
            onPick: _pickAdjustment,
            onFiltersChanged: (c) => _onTabFilters(2, c),
            onRowsChanged: (v) => _onTabRows(2, v)),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        // س318 (د8 — D-321): العدسة تفتح البحث مكان العنوان (الإغلاق
        // يمسح الكلمة فلا يبقى شرط تصفية خفي) والقُمع يفتح ورقة فلاتر
        // التبويب النشط بحالته الحية — والجسم للقائمة وحده لا سطر
        // قبله (عقد D-273 بسجلات المستندات يسري على الثانوية ذاته).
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
            : Text(S.homeVouchersNav),
        actions: [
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
          // س318 (د8): قُمع التبويب النشط وعلى كتفه عدّاد فلاتره
          // النشطة — يفتح ورقة فلاتر التبويب بحالته الحية (نمط مشاركة
          // الأرشيف للتبويب النشط ذاته).
          AnimatedBuilder(
            animation: _tabs,
            builder: (context, _) => DiqqahFilterFunnelButton(
              activeCount: _tabActiveFilters[_tabs.index] ?? 0,
              onPressed: _openActiveTabFilters,
            ),
          ),
          // د6 (س315 — تعميم المشاركة الثنائية للسندات): مشاركة أرشيف
          // التبويب النشط بمسار المشاركة الموحد (D-258/D-313) — أيقونة
          // واحدة بالشريط العلوي سطراً مستقلاً (D-257) تفتح الصيغ الثلاث
          // فالنطاقات الثلاثة فالوجهة — والتمكين بمتانة صفوف التبويب
          // النشط فلا زر ميت (عرف زر تسليم الكل).
          AnimatedBuilder(
            animation: _tabs,
            builder: (context, _) => IconButton(
              tooltip: S.shareAction,
              icon: const Icon(Icons.ios_share),
              onPressed:
                  (_tabHasRows[_tabs.index] ?? false) ? _shareActiveTab : null,
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: S.homeVouchersNav),
            Tab(text: S.vouchersTransfersTab),
            Tab(text: S.vouchersAdjustmentsTab),
          ],
        ),
      ),
      // زر واحد لا ثلاثة — والنص يتبدل بالتبويب (درس CI أعلاه)
      floatingActionButton: AnimatedBuilder(
        animation: _tabs,
        builder: (context, _) => FloatingActionButton.extended(
          onPressed: _openCreate,
          icon: const Icon(Icons.add_circle_outline),
          label: Text(switch (_tabs.index) {
            0 => S.receivablesNewVoucher,
            1 => S.vouchersNewTransfer,
            _ => S.vouchersNewAdjustment,
          }),
        ),
      ),
      // س327 (عقد السجلات الكبرى): على العريض زر الإنشاء يقيم جهة
      // البداية فوق عمود القائمة (اليمين بالعربية) لا فوق لوحة
      // التفاصيل — وعلى الضيّق موضعه القائم حرفاً.
      floatingActionButtonLocation: desktopShell
          ? FloatingActionButtonLocation.startFloat
          : null,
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
          : tabsBody,
    );
  }
}

/// س318 (د8): اختصار المدى الموافق لمدى التبويب الحالي — للتلوين
/// الصادق عند فتح ورقة القُمع (عرف D-273 بسجل الفواتير ذاته:
/// مرور الشاشة الاختصار الموافق لمداها فيفتح الشريط بتلوين صادق).
DiqqahRangePreset? _matchingRangePreset(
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
Widget _tabList<T>(BuildContext context, AsyncSnapshot<List<T>> snapshot,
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

/// تبويب السندات (قبض/دفع — س-12..س-15، D-105) — القائمة الطرفية وغير الطرفية
/// معاً والمميزان بحقليهما.
class _VouchersTab extends StatefulWidget {
  final DiqqahDatabase db;

  /// د6 (س315): إعلام الأم بمتانة الصفوف عند انقلابها — خدمة تمكين
  /// زر مشاركة الأرشيف بالشريط العلوي (عرف درس س301).
  final ValueChanged<bool>? onRowsChanged;

  /// س318 (د8 — D-321): عدسة البحث المشتركة من الأم — طبقة عرض فوق
  /// القراءة (رقم السند أو الجهة أو الصندوق) تُطبق على الصفوف المحمّولة.
  final TextEditingController? search;

  /// س318 (د8): إعلام الأم بعدّاد الفلاتر النشطة — خدمة كتف القُمع.
  final ValueChanged<int>? onFiltersChanged;

  /// س327 (مسار التجربة الموحد): ترفع البطاقةُ صفّها للأم فوق الحد
  /// فتُبنى لوحة الشل منه — وعنده وأدنه يدفع التبويب شاشة كاملة.
  final ValueChanged<VoucherListRow>? onPick;

  const _VouchersTab({
    super.key,
    required this.db,
    this.onRowsChanged,
    this.search,
    this.onFiltersChanged,
    this.onPick,
  });

  @override
  State<_VouchersTab> createState() => _VouchersTabState();
}

class _VouchersTabState extends State<_VouchersTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();

  /// س104: فلتر الحالة — null الكل وإلا 'held' (المعلقة — في الطريق)
  /// أو 'posted' (المرحّلة) — بلسان المعتمد الذي يبحث عن تحصيلات
  /// المندوبين (عرف فلتر الفواتير س101).
  String? _state;

  static final List<(String?, String)> _stateChoices = [
    (null, S.vouchersAllStatuses),
    ('held', S.vouchersPendingInTransit),
    ('posted', S.vouchersPosted),
  ];

  /// س104: جلسة صاحب القائمة — المعتمدون وحدهم يرون زرَي الاعتماد
  /// والرفض وبطاقة العهدة، والفراغ لا زر — عملُ مالٍ فسقوطه مغلق
  /// (عرف الأرشيف س101).
  SessionInfo? _session;

  /// س162: القصر التفصيلي «تحصيلاتي» — بنص س104 الموثق «عرض فوق القراءة
  /// مؤجل بترتيب المالك» (وس105 «القصر التفصيلي «تحصيلاتي» مؤجلان»):
  /// الغائب مطابق القائم حرفاً (كل السندات للجميع)، وتفعيله يقصر القائمة
  /// على ما آخر تقديمه بهوية الجلسة الحالية — عرضٌ فوق القراءة فلا شرط
  /// SQL جديد ولا حالة مخزنة ولا ترحيلة.
  bool _mineOnly = false;

  bool get _canApprove => _session?.canApproveHeldReceipts ?? false;

  /// عدّاد بطاقة العهدة — تتجدد مع كل إعادة تحميل للقائمة.
  int _custodyTick = 0;

  /// س105: لسان صف العهدة — العدد والمجموع وأقدم تحصيلاته (أعمار
  /// العهدة من طوابع التقديم لا نصاً مخزناً) وما تبقّى تحت السقف إن
  /// وُجد، والتجاوز يُعرض صادقاً (قد يخفض المالك السقف دون معلّقات
  /// قائمة فيظهر ما فوقه بلسان الواقع لا صمتاً).
  String _custodyLine(HeldCollectionCustodyRow c, int cap) {
    final buf = StringBuffer(S.vouchersGroupHeader(
        c.userName, c.count, formatMinorAmount(c.totalBaseMinor)));
    final age = _custodyAgeText(c.oldestSubmittedAtMs);
    if (age != null) buf.write(S.vouchersOldestSuffix(age));
    if (cap > 0) {
      final remaining = cap - c.totalBaseMinor;
      buf.write(remaining >= 0
          ? S.vouchersUnderCeilingSuffix(formatMinorAmount(remaining))
          : S.vouchersOverCeilingSuffix(formatMinorAmount(-remaining)));
    }
    return buf.toString();
  }

  /// لسان العمر بالعربية من طابع التقديم — يوم/يومين/أيام/يوماً،
  /// والفارغ (مجموعة «غير معروف») لا عمرَ له بلسان.
  String? _custodyAgeText(int? submittedAtMs) {
    if (submittedAtMs == null) return null;
    final days = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(submittedAtMs))
        .inDays;
    if (days <= 0) return S.vouchersAgoUnderDay;
    if (days == 1) return S.vouchersAgoOneDay;
    if (days == 2) return S.vouchersAgoTwoDays;
    if (days <= 10) return S.vouchersAgoDaysPlural(days);
    return S.vouchersAgoDays(days);
  }

  /// س162: سطر شرائح العهدة — مدخلات المانِح توزع بالدالة النقية
  /// custodyAgeSliceDistribution (حدود 0-7/8-15/16-30/فوق 30 بنص
  /// التوثيق س105) والشرائح غير الخالية بلسان واحد، والمجموعة بلا
  /// طابع («غير معروف») أو بلا مدخلات لا سطر لها (نمط F-016).
  String? _custodySlicesLine(int userId, List<HeldCustodyEntry> entries) {
    final now = DateTime.now();
    final mine = <({int ageDays, int totalBaseMinor})>[
      for (final e in entries)
        if (e.userId == userId && e.submittedAtMs != null)
          (
            ageDays: now
                .difference(
                    DateTime.fromMillisecondsSinceEpoch(e.submittedAtMs!))
                .inDays,
            totalBaseMinor: e.amountBaseMinor,
          ),
    ];
    if (mine.isEmpty) return null;
    final slices = custodyAgeSliceDistribution(mine);
    if (slices.isEmpty) return null;
    return S.vouchersCustodySlices(slices
        .map((s) => '${s.$1}: ${s.$2} (${formatMinorAmount(s.$3)})')
        .join(' · '));
  }

  Future<List<VoucherListRow>>? _rows;

  /// د6 (س315): الصفوف المحلولة لقائمة التبويب — تُلتقط من باني
  /// القائمة بلا setState (عرف س301) لخدمة مشاركة الأرشيف ونطاقاتها.
  List<VoucherListRow>? _tabRows;

  /// د6 (س315): متانة الصفوف قبل البناء — انقلابها يستدعي إعلام الأم
  /// بإطار تالٍ مرة واحدة (درس س301 الموثق بجولته).
  bool _rowsEmptyBeforeBuild = true;

  /// س223 — الحد المتدرج لقائمة التبويب (المتبقي من د5 بنمط
  /// list_display.dart): شحنة [kListDisplayPageSize] صفّاً ثم توسيع
  /// بضغطة ويصفر مع كل استعلام جديد فالفلتر المنعش يبدأ من أعلى
  /// القائمة.
  int _displayLimit = kListDisplayPageSize;

  /// س318 (د8 — D-321): عدّاد الفلاتر النشطة للتبويب — المدى والقصر
  /// «تحصيلاتي» وفلتر الحالة (البحث ليس فلتر قُمع — للعدسة إغلاقها
  /// ومسحها المستقلان — عرف D-273 بسجل الفواتير ذاته).
  int get activeFilterCount =>
      ((_from.text.trim().isNotEmpty || _to.text.trim().isNotEmpty) ? 1 : 0) +
      (_state != null ? 1 : 0) +
      (_mineOnly ? 1 : 0);

  /// س318 (د8): ورقة قمع التبويب — المدى بشريطه القائم (بتلوين صادق
  /// لمدى التبويب الحالي) وفلتر الحالة رقائق والقصر «تحصيلاتي» بقسم
  /// «القائم بالتحصيل» — والتطبيق فوري بلا زر (عقد D-234/D-273)
  /// و«مسح الفلاتر» بالقاع يمسح ويغلق (يمسح المدى والحالة والقصر معاً).
  Future<void> openFilterSheet() {
    return showDiqqahFilterSheet(
      context: context,
      title: Text(S.filtersAction),
      rangeBar: DiqqahInstantRangeBar(
        from: _from,
        to: _to,
        onReload: _reload,
        selectedPreset: _matchingRangePreset(_from, _to),
      ),
      sectionsBuilder: () => [
        DiqqahFilterSection(
          keyName: 'state',
          label: S.vouchersStatusLabel,
          selected: _state,
          choices: [
            for (final (value, label) in _stateChoices)
              DiqqahFilterChoice(
                value: value,
                label: label,
                icon: value == null
                    ? Icons.all_inclusive_outlined
                    : value == 'held'
                        ? Icons.hourglass_top_outlined
                        : Icons.task_alt_outlined,
                keyName: value ?? 'all',
              ),
          ],
          onSelected: (v) {
            setState(() => _state = v as String?);
            _reload();
          },
        ),
        // س162 بالقصر القائم (س318: انتقل من الجسم إلى الورقة) — الكل
        // رقيقة كسواها فالعودة بضغطة واحدة والقصر خيار لا حالة مدينة.
        DiqqahFilterSection(
          keyName: 'collector',
          label: S.vouchersCollectorLabel,
          selected: _mineOnly ? true : null,
          choices: [
            DiqqahFilterChoice(
              value: null,
              label: S.allLabel,
              icon: Icons.all_inclusive_outlined,
              keyName: 'all',
            ),
            DiqqahFilterChoice(
              value: true,
              label: S.vouchersMyCollections,
              icon: Icons.person_outline,
              keyName: 'mine',
            ),
          ],
          onSelected: (v) {
            setState(() => _mineOnly = v == true);
            _reload();
          },
        ),
      ],
      onClear: _clearFilters,
    );
  }

  /// س318 (د8): مسح فلاتر التبويب — يعيد السذاجة الأولى (بلا مدى
  /// وبكل الحالات وبلا قصر) ثم يعيد التحميل.
  void _clearFilters() {
    _from.clear();
    _to.clear();
    setState(() {
      _state = null;
      _mineOnly = false;
    });
    _reload();
  }

  /// س318 (د8 — D-321): عدسة البحث فوق القراءة — مطابقة غير واعية
  /// بالحالة برقم السند أو الجهة أو الصندوق (لسان العدسة ذاته).
  List<VoucherListRow> _applySearch(List<VoucherListRow> rows) {
    final q = widget.search?.text.trim().toLowerCase() ?? '';
    if (q.isEmpty) return rows;
    return [
      for (final r in rows)
        if (r.number.toLowerCase().contains(q) ||
            voucherRowCounterpartLabel(r).toLowerCase().contains(q) ||
            r.boxName.toLowerCase().contains(q))
          r
    ];
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _reload();
    _loadSession();
    // س318 (د8): الكتابة بالعدسة تُطبق فورها على العرض — والحد المتدرج
    // يصفر معها (عقد س223: الفلتر المنعش يبدأ من أعلى القائمة).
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
    // س318 (د8): كتف القُمع يتغدى عند كل تحميل — عدّاد فلاتر التبويب
    // الحي (تصويباً بعد المسح أيضاً).
    widget.onFiltersChanged?.call(activeFilterCount);
    setState(() {
      // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
      _rows = dqLogged(widget.db, 'vouchers.list', _loadRows);
      // س223: استعلام جديد فالحد المتدرج يصفر — البدء من أعلى القائمة.
      _displayLimit = kListDisplayPageSize;
      _custodyTick++;
    });
  }

  /// س327 (مسار التجربة الموحد): النقرة تعرض التفاصيل — عقد سجلات
  /// المستندات القائم (D-246: الافتراضي نقر البطاقة عرض التفاصيل):
  /// فوق الحد لوحة الشل المضمّنة (ترفع الصف للأم)، وعنده وأدنه شاشة
  /// كاملة كما كان سادس السجلات.
  void _openDetail(VoucherListRow row) {
    if (diqqahDesktopShellActive(context)) {
      widget.onPick?.call(row);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => VoucherDetailScreen(db: widget.db, row: row)));
  }

  /// س162: القائمة بفلتر الحالة من القاعدة — والقصر «تحصيلاتي» طبقة
  /// عرض فوقها بهوية آخر تقديم (voucherIdsSubmittedBy) فلا مسار موازٍ.
  Future<List<VoucherListRow>> _loadRows() async {
    final rows = await widget.db.vouchersListReport(
      fromText: _from.text.trim(),
      toText: _to.text.trim(),
      // س104: فلتر الحالة يمر للقاعدة مع البقية.
      stateFilter: _state,
    );
    if (!_mineOnly) return rows;
    final ids = await widget.db.voucherIdsSubmittedBy(_session?.user.id ?? 0);
    return [
      for (final r in rows)
        if (ids.contains(r.id)) r
    ];
  }

  /// د6 (س315): بناءات النطاق الثلاثة لمشاركة أرشيف التبويب —
  /// (ج) كل السجلات من البداية باستعلام جديد بلا مدى ولا حالة ولا
  /// قصر «تحصيلاتي» (عين س301) — و(ب) نتيجة الفلاتر الجارية كاملة
  /// — و(أ) صفح العرض المعروضة بتدريجها (س223).
  Future<List<VoucherListRow>> _shareScopeRows(DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.displayed:
        final current = _tabRows;
        if (current == null) return const [];
        return listDisplayPage(current, limit: _displayLimit);
      case DiqqahShareScope.filtered:
        return _tabRows ?? const [];
      case DiqqahShareScope.allRecords:
        return await widget.db.vouchersListReport();
    }
  }

  /// د6 (س315 — تعميم المشاركة الثنائية للسندات): مشاركة أرشيف
  /// السندات بالصيغ الثلاث ونطاقاتها الثلاثة — الأعمدة وصفوفها
  /// والعدّاد بمصادر موحدة للمطبوع والمصدّر (F-166).
  Future<void> shareList() async {
    final rows = _tabRows;
    if (rows == null || rows.isEmpty) return;
    if (!mounted) return;
    await _shareVoucherArchive<VoucherListRow>(
      context: context,
      db: widget.db,
      logTitle: S.vouchersLog,
      countLabel: S.vouchersCount,
      columns: _vouchersLogColumns,
      rowGrid: _vouchersLogRows,
      // ن-45: الطرف (3) والصندوق (4) أعمدة أسماء حرة.
      textColumns: const [false, false, false, true, true, false, false],
      scopeRows: _shareScopeRows,
      logContext: 'vouchers.archive_share',
    );
  }

  /// د6 (س315): أعمدة سجل السندات — صورة عرض القائمة ذاتها
  /// (عرف F-166: العنوان ففراغ فترويسة فصفوف فتذييل زوجاً).
  static List<String> get _vouchersLogColumns => [
    S.vouchersTypeLabel,
    S.numberLabel,
    S.dateLabel,
    S.vouchersPartyLabel,
    S.vouchersCashboxLabel,
    S.vouchersStatusLabel,
    S.amountLabel,
  ];

  static List<List<String>> _vouchersLogRows(List<VoucherListRow> rows) => [
        for (final row in rows)
          [
            voucherKindLabel(row.kind),
            row.number.isEmpty ? '—' : row.number,
            displayDate(row.voucherDate),
            voucherRowCounterpartLabel(row),
            row.boxName,
            voucherRowStateLabel(row),
            '${formatMinorAmount(row.amountDocMinor)} ${row.currencyCode}',
          ],
      ];

  /// إعادة التحميل من الأم (بعد العودة من نموذج إنشاء)
  void reload() => _reload();

  /// س104: قراءة الجلسة مرة — من يملك الاعتماد يرى أدواته.
  Future<void> _loadSession() async {
    final s = await loadSession(widget.db);
    if (!mounted) return;
    setState(() => _session = s);
  }

  /// س104: نافذة تأكيد الاعتماد — الاعتماد تسليمٌ يدخل الصندوق ويُرقِّم
  /// فالقرار بضغطة واعية لا بصمت زر (عرف الفواتير س101).
  Future<bool> _confirmApprove(VoucherListRow row) async {
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.vouchersApproveTitle),
        content: Text(
          S.vouchersApproveBody(
              voucherRowDisplayLabel(row),
              formatMinorAmount(row.amountDocMinor),
              row.currencyCode,
              row.boxName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(S.vouchersLeavePending),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(S.vouchersApproveAndHand),
          ),
        ],
      ),
    );
    return proceed == true;
  }

  /// س104: الاعتماد من القائمة — المحرك ذاته (approveHeldVoucher) فلا
  /// مسار موازٍ، والخطأ بلسان مدققه والنجاح تحديثاً للقائمة والعهدة.
  /// س386 (VC-1): صار بهوية المعتمِب — حدث الاعتماد بصاحبه وحركة
  /// الصندوق بيده (كأخيه الرفض) فلا اعتماد بلا صاحب.
  Future<void> _approve(VoucherListRow row) async {
    if (!await _confirmApprove(row)) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final session = _session;
      await widget.db.approveHeldVoucher(
        row.id,
        userId: session?.user.id ?? 0,
        userName: session?.user.name ?? S.vouchersUnknownParty,
        roleName: session?.role.name ?? '—',
      );
      final posted = await widget.db.voucherById(row.id);
      messenger.showSnackBar(SnackBar(
        content: Text(posted == null || posted.number.isEmpty
            ? S.vouchersApprovedDone
            : S.vouchersApprovedNumber(posted.number)),
      ));
      _reload();
    } on VoucherValidationException catch (e) {
      await dqLog(widget.db, e, context: 'voucher.approve');
      // الرمز DQ-1002 للسجل والمرجع لا نص المستخدم (س204 — م03).
      // ن-78 (م10): مبالغ سقف العهدة بلسان عملة الأساس.
      final base = await _baseMessageCurrencyOf(widget.db);
      messenger.showSnackBar(SnackBar(
        content: Text(
          [
            for (final err in e.errors)
              describeVoucherValidationError(err, base: base)
          ].join('\n'),
        ),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'voucher.approve');
      messenger.showSnackBar(SnackBar(content: Text('$e${dqTag(e)}')));
    }
  }

  /// س104: نافذة الرفض مع سبب اختياري — الرفض عكسٌ محاسبي حرف لقيد
  /// الطريق فيعود ما حُقّق للذمة، والسبب يوثق بالحدث بلسان الرافع.
  /// والسبب يعود قيمةَ pop لا بقراءة لاحقة — فمتحكم الحقل من نافذة
  /// الحوار ولا يُلمس بعد إغلاقها (درس الاستثناء الموثق بالجولة).
  Future<void> _reject(VoucherListRow row) async {
    final reasonController = TextEditingController();
    final result = await showDialog<(bool, String)>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.vouchersRejectTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.vouchersRejectBody(voucherRowDisplayLabel(row),
                  formatMinorAmount(row.amountDocMinor), row.currencyCode),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(labelText: S.syncRevokeReason),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop((false, '')),
            child: Text(S.vouchersLeavePending),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(ctx).pop((true, reasonController.text.trim())),
            child: Text(S.vouchersRejectAndReverse),
          ),
        ],
      ),
    );
    if (result == null || !result.$1) return;
    final reason = result.$2;
    final session = _session;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.db.rejectHeldVoucher(
        row.id,
        userId: session?.user.id ?? 0,
        userName: session?.user.name ?? S.vouchersUnknownParty,
        roleName: session?.role.name ?? '—',
        reason: reason.isEmpty ? null : reason,
      );
      messenger.showSnackBar(SnackBar(content: Text(S.vouchersRejectedDone)));
      _reload();
    } on VoucherValidationException catch (e) {
      await dqLog(widget.db, e, context: 'voucher.reject');
      // الرمز DQ-1002 للسجل والمرجع لا نص المستخدم (س204 — م03).
      // ن-78 (م10): مبالغ سقف العهدة بلسان عملة الأساس.
      final base = await _baseMessageCurrencyOf(widget.db);
      messenger.showSnackBar(SnackBar(
        content: Text(
          [
            for (final err in e.errors)
              describeVoucherValidationError(err, base: base)
          ].join('\n'),
        ),
      ));
    } catch (e) {
      await dqLog(widget.db, e, context: 'voucher.reject');
      messenger.showSnackBar(SnackBar(content: Text('$e${dqTag(e)}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        // س318 (د8 — D-321): المدى وفلتر الحالة والقصر «تحصيلاتي»
        // انتقلوا كلهم إلى ورقة القُمع بالشريط العلوي (عقد D-273:
        // الجسم للقائمة وحده لا سطر قبله) — فبقي الجسم بطاقة العهدة
        // والقائمة حصرهما.
        // س104: بطاقة العهدة للمعتمد حصراً — من بيده الاعتماد يعلم من
        // يحمل نقد المنشأة الآن، والقراءة خالصة تتجدد مع القائمة.
        // س105: مع السقف إن وُجد — الأعمار من طوابع التقديم والمتباح
        // تحت السقف (نمط القلب: التخزين يقرأ واللسان هنا).
        if (_canApprove)
          FutureBuilder<
              (List<HeldCollectionCustodyRow>, int, List<HeldCustodyEntry>)>(
            key: ValueKey(_custodyTick),
            future: () async {
              final custody = await widget.db.heldReceiptCustody();
              final cap = await widget.db.heldReceiptCustodyCap();
              // س162: مدخلات العهدة للشرائح — قراءة خالصة موازية للصف المجمّع.
              final entries = await widget.db.heldReceiptCustodyEntries();
              return (custody, cap, entries);
            }(),
            builder: (context, snap) {
              final custody =
                  snap.data?.$1 ?? const <HeldCollectionCustodyRow>[];
              final cap = snap.data?.$2 ?? 0;
              final entries = snap.data?.$3 ?? const <HeldCustodyEntry>[];
              return Card(
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(S.vouchersInTransitTitle,
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      if (custody.isEmpty)
                        Text(S.vouchersNoPending,
                            style: Theme.of(context).textTheme.bodySmall)
                      else
                        for (final c in custody) ...[
                          Text(_custodyLine(c, cap),
                              style: Theme.of(context).textTheme.bodySmall),
                          // س162: شرائح الأعمار بنص س105 «توزيع الأعمار
                          // بشرائح (0-7/8-15/…)» — والتوزيع نقي بالتطبيق
                          // والمجموعة بلا طابع («غير معروف») لا شرائح لها.
                          if (_custodySlicesLine(c.userId, entries) != null)
                            Padding(
                              padding:
                                  const EdgeInsets.only(right: 12, bottom: 2),
                              child: Text(
                                  _custodySlicesLine(c.userId, entries)!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontStyle: FontStyle.italic)),
                            ),
                        ],
                    ],
                  ),
                ),
              );
            },
          ),
        Expanded(
          child: FutureBuilder<List<VoucherListRow>>(
            future: _rows,
            builder: (context, snapshot) {
              // س318 (د8 — D-321): العدسة فوق القراءة — الصفوف المبحوثة
              // مصدر العرض ونطاقَي المشاركة (ب) و(أ) فالبحث جارٍ كالفلاتر
              // (لسان التسليم ذاته) — والالتقاط بلا setState عرف س301
              // — والانقلاب يستدعي الأم بإطار تالٍ مرة واحدة (درس س301).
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
              return _tabList<VoucherListRow>(
                context,
                snapshot,
                S.vouchersEmptyHint,
                loadTitle: S.homeVouchersNav,
                (row) {
                  // س208: النمط الموحد — بطاقة بقائمة سياق س207 بفعاليات
                  // المضيف القائمة حصراً (المشاركة د6 — د6/س315) ونسخ
                  // المعرّف، وأيقونة الاتجاه قبض/دفع وسطر معلومات مقصوص.
                  final onShare = () => _shareVoucherDoc(
                        db: widget.db,
                        context,
                        title: voucherRowDisplayLabel(row),
                        headerPairs: [
                          (S.dateLabel, row.voucherDate),
                          (
                            S.vouchersTypeLabel,
                            voucherKindLabel(row.kind)
                          ),
                          (S.vouchersStatusLabel, voucherRowStateLabel(row)),
                          (S.vouchersPartyLabel, voucherRowCounterpartLabel(row)),
                          (S.vouchersCashboxLabel, row.boxName),
                          if (row.narration != null &&
                              row.narration!.isNotEmpty)
                            (S.vouchersDescriptionLabel, row.narration!),
                        ],
                        amountLabel: '${formatMinorAmount(row.amountDocMinor)} '
                            '${row.currencyCode}',
                      );
                  return Card(
                    key: ValueKey('voucher_row_${row.id}'),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: RecordContextMenu(
                      actions: [
                        RecordContextAction(
                          label: S.vouchersShareVoucher,
                          icon: Icons.ios_share,
                          onSelected: onShare,
                        ),
                        copyIdAction(context, row.id),
                      ],
                      child: ListTile(
                        onTap: () => _openDetail(row),
                        leading: Icon(VoucherKind.fromStorage(row.kind) ==
                                VoucherKind.receipt
                            ? Icons.south_west_outlined
                            : Icons.north_east_outlined),
                        title: Text(voucherRowDisplayLabel(row)),
                        subtitle: Text(
                            '${row.voucherDate}'
                            ' · ${voucherRowCounterpartLabel(row)}'
                            ' · ${row.boxName}'
                            ' · ${voucherRowStateLabel(row)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // س104: زرا الاعتماد والرفض على المعلق للمعتمدين
                            // حصراً — نفس المحرك لا مسار موازٍ، والمعلّق لا
                            // يرى أدوات الاعتماد أصلاً.
                            // س386 (VC-1): مقدّم التحصيل لا يعتمد تحصيله
                            // هو — المحرك يحرسها (ن-28) والواجهة تقارن
                            // وجهياً فتصدق قبل النقر: زر الاعتماد يخلي
                            // مكانه لإفصاح يسمّي الحقيقة (F-016)، والرفض
                            // باقٍ بيده (عكسٌ محاسبي لا اعتماد).
                            if (row.state == 'held' && _canApprove) ...[
                              if (row.submitterUserId != null &&
                                  row.submitterUserId == _session?.user.id)
                                Padding(
                                  padding: const EdgeInsets.only(
                                      left: 4, right: 4),
                                  child: Text(
                                    S.vouchersSelfHeldNote,
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant),
                                  ),
                                )
                              else
                                IconButton(
                                  tooltip: S.vouchersApproveToCashbox,
                                  icon: const Icon(Icons.task_alt_outlined),
                                  onPressed: () => _approve(row),
                                ),
                              IconButton(
                                tooltip: S.vouchersRejectAndReverse,
                                icon: const Icon(Icons.cancel_outlined),
                                onPressed: () => _reject(row),
                              ),
                            ],
                            _voucherShareTrailing(
                              amountText:
                                  '${formatMinorAmount(row.amountDocMinor)}'
                                  ' ${row.currencyCode}',
                              onShare: onShare,
                            ),
                          ],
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
        selectedPreset: _matchingRangePreset(_from, _to),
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
    await _shareVoucherArchive<BoxTransferListRow>(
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
              return _tabList<BoxTransferListRow>(
                context,
                snapshot,
                S.vouchersTransfersEmptyHint,
                loadTitle: S.homeVouchersNav,
                (row) {
                  // س208: النمط الموحد — بطاقة بقائمة سياق س207 وأيقونة
                  // الاتجاه وسطر معلومات مقصوص (نمط الطلبات).
                  final onShare = () => _shareVoucherDoc(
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
                        trailing: _voucherShareTrailing(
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
        selectedPreset: _matchingRangePreset(_from, _to),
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
    await _shareVoucherArchive<CashAdjustmentListRow>(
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
              return _tabList<CashAdjustmentListRow>(
                context,
                snapshot,
                S.vouchersAdjustmentsEmptyHint,
                loadTitle: S.homeVouchersNav,
                (row) {
                  // س208: النمط الموحد — بطاقة بقائمة سياق س207 وأيقونة
                  // الاتجاه وسطر معلومات مقصوص (نمط الطلبات).
                  final onShare = () => _shareVoucherDoc(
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
                        trailing: _voucherShareTrailing(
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

/// سطر معلومات موحد بشاشات العائلة — تسمية بعرض ثابت وقيمة تتمدد
/// (نمط سطر معلومات التفاصيل القائم بسجلات المستندات).
Widget _voucherFamilyInfoRow(
    BuildContext context, String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child:
              Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

/// سطر المبلغ — رقم جدولي بفواصل الآلاف بجرأة (عرف بطاقات العائلة).
Widget _voucherFamilyAmountRow(String amountText) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        amountText,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );

/// تفاصيل سند القبض/الدفع — أزواج القسيمة ذاتها على الشاشة.
class VoucherDetailScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final VoucherListRow row;

  /// س327: اللوحة المضمّنة بلا رجوع — والشاشة الكاملة برجوعها القائم.
  final bool embedded;

  const VoucherDetailScreen({
    super.key,
    required this.db,
    required this.row,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final amountLabel =
        '${formatMinorAmount(row.amountDocMinor)} ${row.currencyCode}';
    return Scaffold(
      appBar: diqqahDocTopBar(
        label: voucherRowDisplayLabel(row),
        onShare: () => _shareVoucherDoc(
          context,
          db: db,
          title: voucherRowDisplayLabel(row),
          headerPairs: _headerPairs,
          amountLabel: amountLabel,
        ),
        embedded: embedded,
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: diqqahAdaptiveHorizontalMargin(context),
            vertical: 12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (label, value) in _headerPairs)
                    _voucherFamilyInfoRow(context, label, value),
                  _voucherFamilyAmountRow(amountLabel),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// أزواج القسيمة القائمة ذاتها — مصدر واحد للورقة والشاشة (F-166:
  /// الثلاث صورٌ واحدة لعرضٍ واحد).
  List<(String, String)> get _headerPairs => [
        (S.dateLabel, row.voucherDate),
        (S.vouchersTypeLabel,
            voucherKindLabel(row.kind)),
        (S.vouchersStatusLabel, voucherRowStateLabel(row)),
        (S.vouchersPartyLabel, voucherRowCounterpartLabel(row)),
        (S.vouchersCashboxLabel, row.boxName),
        if (row.narration != null && row.narration!.isNotEmpty)
          (S.vouchersDescriptionLabel, row.narration!),
      ];
}

/// تفاصيل التحويل بين صندوقين — الطرفان والمبلغ كما بالقسيمة.
class TransferDetailScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final BoxTransferListRow row;
  final bool embedded;

  const TransferDetailScreen({
    super.key,
    required this.db,
    required this.row,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final amountLabel =
        '${formatMinorAmount(row.amountDocMinor)} ${row.currencyCode}';
    final headerPairs = <(String, String)>[
      (S.dateLabel, row.transferDate),
      (S.vouchersStatusLabel, boxTransferRowStateLabel(row)),
      (S.vouchersFromCashbox, row.fromBoxName),
      (S.vouchersToCashbox, row.toBoxName),
    ];
    return Scaffold(
      appBar: diqqahDocTopBar(
        label: boxTransferRowDisplayLabel(row),
        onShare: () => _shareVoucherDoc(
          context,
          db: db,
          title: boxTransferRowDisplayLabel(row),
          headerPairs: headerPairs,
          amountLabel: amountLabel,
        ),
        embedded: embedded,
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: diqqahAdaptiveHorizontalMargin(context),
            vertical: 12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (label, value) in headerPairs)
                    _voucherFamilyInfoRow(context, label, value),
                  _voucherFamilyAmountRow(amountLabel),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// تفاصيل تسوية الصندوق — الاتجاه والسبب والمبلغ كما بالقسيمة.
class AdjustmentDetailScreen extends StatelessWidget {
  final DiqqahDatabase db;
  final CashAdjustmentListRow row;
  final bool embedded;

  const AdjustmentDetailScreen({
    super.key,
    required this.db,
    required this.row,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    final amountLabel =
        '${formatMinorAmount(row.amountDocMinor)} ${row.currencyCode}';
    final headerPairs = <(String, String)>[
      (S.dateLabel, row.adjustmentDate),
      (S.vouchersStatusLabel, cashAdjustmentRowStateLabel(row)),
      (S.vouchersCashboxLabel, row.boxName),
      (S.printOrientation, cashAdjustmentRowDirectionLabel(row)),
      (S.vouchersReasonLabel, row.reason),
    ];
    return Scaffold(
      appBar: diqqahDocTopBar(
        label: cashAdjustmentRowDisplayLabel(row),
        onShare: () => _shareVoucherDoc(
          context,
          db: db,
          title: cashAdjustmentRowDisplayLabel(row),
          headerPairs: headerPairs,
          amountLabel: amountLabel,
        ),
        embedded: embedded,
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: diqqahAdaptiveHorizontalMargin(context),
            vertical: 12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (label, value) in headerPairs)
                    _voucherFamilyInfoRow(context, label, value),
                  _voucherFamilyAmountRow(amountLabel),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// حالة حقل مطابقة — تحكم نصي لكل فاتورة مفتوحة يعبئه المستخدم
/// أو المقترح الآلي بالأقدمية.
class _AllocationUi {
  final int invoiceId;

  /// ن-78 (م10): رقم الفاتورة الظاهر — رسائل المدقق تذكره.
  final String? invoiceNumber;
  final String label;
  final int remainingDocMinor;
  final TextEditingController applied = TextEditingController();

  _AllocationUi({
    required this.invoiceId,
    required this.invoiceNumber,
    required this.label,
    required this.remainingDocMinor,
  });

  void dispose() {
    applied.dispose();
  }
}

/// نموذج سند قبض/دفع (س-89/س-90، D-105): الطرفي بمطابقاته «يدوياً أو آلياً
/// بالأقدمية مع إمكانية التعديل» (05 §4.2/م-21) والفائض غير المطابق
/// «رصيد مقدَّم» على الذمة (س-12/س5)؛ وبغير طرف على حساب مباشر (311
/// ضخ رأس مال — 321 مسحوبات — 54x مصروف) بلا دخول الإيرادات (س-13/س-15).
class VoucherEditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// س203: تعبئة الطرف من «+» كشف حساب الطرف — الطرف المعبأ يحدد
  /// جهة السند (عميل يفتح القبض ومورد الصرفَ — خريطة الذمم 05 §5)
  /// بضغطة أقل، وعرف النوع بالضغط الصريح باقٍ (س-163). الغائب
  /// نموذج حر كما كان حرفاً.
  final int? initialPartyId;

  const VoucherEditScreen({
    super.key,
    required this.db,
    this.initialPartyId,
  });

  @override
  State<VoucherEditScreen> createState() => _VoucherEditScreenState();
}

class _VoucherEditScreenState extends State<VoucherEditScreen> {
  VoucherKind _kind = VoucherKind.receipt;
  bool _partyVoucher = true;
  int? _boxId;
  int? _partyId;
  int? _directAccountId;

  final TextEditingController _date = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _narration = TextEditingController();

  List<CashBoxReportRow> _boxes = [];
  List<Party> _parties = [];
  List<AccountInfo> _accounts = [];
  List<CurrencyRow> _currencies = [];

  /// لقطة صرف السند لغير الأساسية — الافتراضي لقطة الأساسية المحايدة
  /// (D-082)، وحقلها يظهر إذا كانت عملة الصندوق غير الأساسية.
  final TextEditingController _fx = TextEditingController();

  List<_AllocationUi> _allocations = [];
  List<String>? _errors;
  bool _busy = false;

  /// بوابة التحميل — فقيم الحقول الابتدائية جاهزة قبل أول بناء
  /// (نمط items_screen الموثق بالـinitialValue).
  bool _loaded = false;

  /// س104: جلسة صاحب النموذج — أدوار تعلق قبضها («مندوب») لا ترى منسدلَي
  /// النوع والجهة أصلاً (قبض طرفي حصراً — بوابة لا تفشل على الحفظ بل
  /// لا تُعرض) ولا «حفظ وترحيل» بل «حفظ وإرسال للاعتماد» بالمحرك
  /// createHeldVoucher، والفراغ سقوط آمن بعرف الرئيسية (السلوك القديم
  /// بلا دور).
  SessionInfo? _session;

  bool get _holdsForApproval => _session?.holdsReceiptsForApproval ?? false;

  /// س105: سقف العهدة وما استهلكه المانِح منه — لسان «المتباح» في
  /// نموذج المعلّق قبل أن يفصل المحرك (الإظهار قبل الفصل F-016)،
  /// والصفر بلا سقف فلا لسان (سلوك س104 القائم افتراضاً).
  int _custodyCap = 0;
  int _custodyUsed = 0;

  @override
  void initState() {
    super.initState();
    // س-111 (D-108): التاريخ الافتراضي بتاريخ اليوم قابلاً للتعديل —
    // ويذهب جذر درس س-90 (حفظ بتاريخ فارغ) — والنماذج الثلاثة.
    _date.text = todayIsoDate();
    _load();
  }

  Future<void> _load() async {
    final boxes =
        (await widget.db.cashBoxesReport()).where((b) => b.isActive).toList();
    final parties = await widget.db.select(widget.db.parties).get();
    final accounts = await widget.db.allLedgerAccounts();
    final currencies = await widget.db.currenciesOf();
    // أرصدة الأطراف الجارية (س-105/D-106) — قراءة خالصة من تقرير الذمم.
    final balances = await widget.db.receivablesPayablesReport();
    // س104: الجلسة مع القراءات الأولى — من في الدخول يحدد النموذج كله.
    final session = await loadSession(widget.db);
    // س105: السقف وعهدة المانِح الحالية — لنموذج المعلّق حصراً،
    // ولسان المتباح من القراءتين لا من نص مخزن (نمط القلب).
    final custodyCap = await widget.db.heldReceiptCustodyCap();
    final custodyUsed = session != null && session.holdsReceiptsForApproval
        ? await widget.db.heldCustodyTotalOf(session.user.id)
        : 0;
    if (!mounted) return;
    setState(() {
      _boxes = boxes;
      _parties = parties.where((p) => p.isActive).toList();
      _accounts = accounts.where((a) => a.isActive && a.isLeaf).toList();
      _currencies = currencies;
      _session = session;
      _custodyCap = custodyCap;
      _custodyUsed = custodyUsed;
      _partyBalances
        ..clear()
        ..addEntries([for (final r in balances) MapEntry(r.partyId, r)]);
      // الصندوق الافتراضي أول الصناديق النشطة — سطر استُردّ بالجولة #394
      // (علّة تحرير س203: كان محوَلاً بحذفه عند زرع كتلة تعبئة الطرف
      // فبقي الصندوق بلا اختيار: لا «الرصيد الآن» (س-121/D-116) ولا
      // مطابقات الطرف (س-90) ولا حفظَ المندوب المعلق وسقف عهدته
      // (س104/س105) — فالمسودة cashBoxId=0 يرفضها المحرك برسالته).
      _boxId = _boxes.isEmpty ? null : _boxes.first.boxId;
      // س203: تعبئة الطرف من «+» الكشف — والغائب بالأطراف النشطة
      // يُسقط صامتاً فلا قيمة فانتقائية بالقائمة ولا انكسار.
      final initialParty = widget.initialPartyId;
      if (initialParty != null) {
        final matches = _parties.where((p) => p.id == initialParty).toList();
        if (matches.isNotEmpty) {
          final p = matches.first;
          // العميل يفتح القبض عرف النموذج، والمورد يقلب النوع للصرف
          // (خريطة الذمم 05 §5) — ولا جهة يفتح نموذجاً فانتقائياً.
          if (p.kind == 'supplier') {
            _kind = VoucherKind.payment;
          }
          if (p.kind == (_kind.isReceipt ? 'customer' : 'supplier')) {
            _partyId = p.id;
          }
        }
      }
      _loaded = true;
    });
    // س203: المطابقات للطرف المعبأ تُبنى فوراً لا بانتظار تغيير يدوي —
    // المقترحات بيد المستخدم ولا تُحسب سواها (س-163 روحاً).
    if (_partyId != null) {
      await _reloadOpenInvoices();
    }
    // د7 (س316 — حماية الفقدان لبقية النماذج، عرف D-280 بس251): لقطة
    // النقاوة بعد اكتمال التحميل والبذرة والمطابقات — النموذج النقي
    // يغادر حراً وما تغير عنها يُوقف على نافذة القرار عند المغادرة.
    _capturePristineFormState();
  }

  /// د7/س316: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — النوع والجهة والصندوق
  /// والطرف والحساب المباشر والتاريخ والمبلغ والبيان وصرف العملة
  /// ومطابقات الفواتير (كل سطر بمقداره المطبق).
  String _serializeFormState() => [
        '$_partyVoucher|$_kind|$_boxId|$_partyId|$_directAccountId',
        _date.text,
        _amount.text,
        _narration.text,
        _fx.text,
        for (final a in _allocations) '${a.invoiceId}:${a.applied.text}',
      ].join('¶');

  void _capturePristineFormState() => _pristineSnapshot = _serializeFormState();

  /// د7/س316: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  @override
  void dispose() {
    _date.dispose();
    _amount.dispose();
    _narration.dispose();
    _fx.dispose();
    for (final a in _allocations) {
      a.dispose();
    }
    super.dispose();
  }

  /// ن-78 (م10): لسان عملة المستند لرسائل المدقق — من صفوف العملات
  /// الحية المحملة، والغائب بلا لسان فتبقى الأرقام خاماً صادقة.
  MessageCurrency? _messageCurrencyOf(int id) {
    for (final c in _currencies) {
      if (c.id == id) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  /// ن-78 (م10): لسان عملة الأساس — مبالغ العهدة والصناديق بها.
  MessageCurrency? get _baseMessageCurrency {
    for (final c in _currencies) {
      if (c.isBase) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  /// عملة الصندوق المختار — سند الصندوق بعملته حصراً (D-086 معتمد).
  CashBoxReportRow? get _box {
    for (final b in _boxes) {
      if (b.boxId == _boxId) return b;
    }
    return null;
  }

  CurrencyRow _currencyOf(CashBoxReportRow box) {
    for (final c in _currencies) {
      if (c.code == box.currencyCode) return c;
    }
    return _currencies.first;
  }

  /// الحسابات المباشرة المتاحة — الورقية النشطة دون حسابات الصناديق
  /// (111x): المحرك يمنعها برسالته فلا تُعرض أصلاً (س-13/س-15).
  List<AccountInfo> get _directChoices => _accounts
      .where((a) => !a.code.startsWith('111') && a.isLeaf && a.isActive)
      .toList();

  /// أطراف جهة السند: القبض عملاء والدفع موردون (خريطة الذمم 05 §5).
  List<Party> get _sideParties => _parties
      .where((p) => p.kind == (_kind.isReceipt ? 'customer' : 'supplier'))
      .toList();

  /// رصيد الطرف الجاري (س-105/D-106) — من تقرير الذمم ذاته (المرحّل
  /// حصراً) — بالاتجاهين: هم يدينون لنا أو نحن ندن له.
  final Map<int, ReceivablesPayablesRow> _partyBalances = {};

  /// صياغة الرصيد المعروضة: «50,000 لنا» أو «نحن ندن له بـ20,000» —
  /// والطرف بلا ذمة صف «بلا ذمة بعد» (الصفر يخرج من التقرير أصلاً).
  String _partyBalanceText(int partyId) {
    final row = _partyBalances[partyId];
    if (row == null) return S.vouchersNoBalance;
    return switch (row.direction) {
      PartyBalanceDirection.theyOweUs =>
        S.vouchersWeAreOwed(formatMinorAmount(row.amountMinor)),
      PartyBalanceDirection.weOweThem =>
        S.vouchersWeOwe(formatMinorAmount(row.amountMinor)),
    };
  }

  /// الفواتير المفتوحة للطرف بعملة الصندوق — وحقول المطابقة تُبنى
  /// من جديد عند كل تحميل (المسودات مقترحات لا تُحسب).
  Future<void> _reloadOpenInvoices() async {
    final box = _box;
    if (!_partyVoucher || _partyId == null || box == null) {
      if (mounted) {
        setState(() {
          for (final a in _allocations) {
            a.dispose();
          }
          _allocations = [];
        });
      }
      return;
    }
    final currency = _currencyOf(box);
    final open = await widget.db.openInvoicesForParty(
      kind: _kind,
      partyId: _partyId!,
      currencyId: currency.id,
    );
    if (!mounted) return;
    setState(() {
      for (final a in _allocations) {
        a.dispose();
      }
      _allocations = [
        for (final c in open)
          _AllocationUi(
            invoiceId: c.invoiceId,
            invoiceNumber: c.number,
            label: S.vouchersPartyBalanceLine(
                c.number,
                formatMinorAmount(c.remainingDocMinor),
                displayDate(c.dateText)),
            remainingDocMinor: c.remainingDocMinor,
          ),
      ];
    });
  }

  /// المقترح الآلي بالأقدمية (proposeOldestAllocations عبر المرحّل) —
  /// يعبئ الحقول ويبقى كل حقل قابلاً للتعديل (م-21: يدوياً أو آلياً
  /// مع إمكانية التعديل).
  Future<void> _proposeAutomatically() async {
    final box = _box;
    if (_partyId == null || box == null) return;
    // D-102: الحقل مفصول أثناء الكتابة — والقراءة تنزع الفواصل
    // (كسر CI س39: int.tryParse على «30,000» صفر فتوقف المقترح بلا تعبئة)
    final amount = parseGroupedInt(_amount.text.trim());
    if (amount <= 0) return;
    final currency = _currencyOf(box);
    final proposed = await widget.db.proposeVoucherAllocations(
      kind: _kind,
      partyId: _partyId!,
      currencyId: currency.id,
      amountDocMinor: amount,
    );
    if (!mounted) return;
    for (final a in _allocations) {
      a.applied.clear();
    }
    for (final p in proposed) {
      for (final a in _allocations) {
        if (a.invoiceId == p.invoiceId) {
          // مفصولاً (D-102): التعبئة البرمجية تعرض بالفواصل كالكتابة.
          a.applied.text = groupDigits(p.appliedDocMinor);
        }
      }
    }
    setState(() {});
  }

  int get _appliedTotal {
    var total = 0;
    for (final a in _allocations) {
      total += parseGroupedInt(a.applied.text.trim());
    }
    return total;
  }

  int get _amountValue => parseGroupedInt(_amount.text.trim());

  /// لقطة صرف السند — عملة الصندوق الأساسية لقطتها المحايدة (D-082)
  /// وغيرها من الحقل، والفراغ صفر يلتقطه المدقق برسالته.
  int get _fxValue {
    final box = _box;
    if (box == null) return baseCurrencyFxRate;
    return _currencyOf(box).isBase
        ? baseCurrencyFxRate
        : (parseGroupedInt(_fx.text.trim()));
  }

  /// تعبئة لقطة الصرف من آخر سعر مسجل بالجدول (F-121/D-194) — الجدول
  /// يملأ الافتراض فحسب والحقل المكتوب يدوياً لا يُمس (D-070 اللقطة
  /// اليدوية باقية) وبلا سجل يبقى الحقل فارغاً ليدخله المالك.
  Future<void> _prefillFxFromLedger() async {
    final box = _box;
    if (box == null) return;
    final currency = _currencyOf(box);
    if (currency.isBase) return;
    if (_fx.text.trim().isNotEmpty) return;
    final rate = await widget.db.latestExchangeRate(currency.id);
    if (!mounted || rate == null) return;
    if (_fx.text.trim().isNotEmpty) return;
    setState(() => _fx.text = '${rate.rateToBase}');
  }

  VoucherDraft _buildDraft() {
    return VoucherDraft(
      kind: _kind,
      dateText: _date.text.trim(),
      partyId: _partyVoucher ? _partyId : null,
      directAccountId: _partyVoucher ? null : _directAccountId,
      cashBoxId: _boxId ?? 0,
      currencyId: _box == null ? 1 : _currencyOf(_box!).id,
      fxRate: _fxValue,
      amountDocMinor: _amountValue,
      narration: _narration.text.trim().isEmpty ? null : _narration.text.trim(),
      // س202: الصفوف الصفرية غير الممسوسة لا تُرسل — liveVoucherAllocations
      // أعلاه — فيستقيم الدفع الجزئي والمطابقة الآلية بالأقدمية معاً،
      // والحرس المجالي باقٍ على ما يعبر.
      allocations: liveVoucherAllocations([
        for (final a in _allocations)
          (
            a.invoiceId,
            // D-102: الحقل مفصول — والقراءة تنزع الفواصل (كسر CI جولة
            // 114: رسالة المدقق الحرفية «مطبَّق الفاتورة رقم 2 يجب أن
            // يكون أكبر من صفر» كشفتها بطاقة الرسائل المعادة للنافذة)
            parseGroupedInt(a.applied.text.trim()),
            // ن-78 (م10): رقم الفاتورة الظاهر — لسان رسائل المدقق.
            a.invoiceNumber,
          )
      ]),
    );
  }

  Future<void> _save({required bool post}) async {
    if (_busy) return;
    final draft = _buildDraft();
    final structure = validateVoucherDraftStructure(draft);
    if (structure.isNotEmpty) {
      // ن-78 (م10): مبالغ الرسائل بلسان عملتيها (المستند والأساس).
      setState(() => _errors = [
            for (final e in structure)
              describeVoucherValidationError(e,
                  doc: _messageCurrencyOf(draft.currencyId),
                  base: _baseMessageCurrency)
          ]);
      return;
    }
    setState(() {
      _busy = true;
      _errors = null;
    });
    try {
      // س104: المعلّق مساره الوحيد createHeldVoucher — قبضه يُقيد على
      // حساب الطريق لحظة الحفظ ولا يدخل الصندوق ولا يُرقَّم إلا
      // باعتماد صاحب الصلاحية، بهوية المانِح من الجلسة (عرف س101).
      if (_holdsForApproval) {
        final s = _session!;
        await widget.db.createHeldVoucher(
          draft,
          userId: s.user.id,
          userName: s.user.name,
          roleName: s.role.name,
        );
      } else {
        final id = await widget.db.createVoucherDraft(draft);
        if (post) {
          await widget.db.postVoucher(id);
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on VoucherValidationException catch (e) {
      await dqLog(widget.db, e, context: 'voucher.save');
      if (!mounted) return;
      // ن-78 (م10): مبالغ الرسائل بلسان عملتيها (المستند والأساس).
      setState(() {
        _errors = [
          for (final err in e.errors)
            describeVoucherValidationError(err,
                doc: _messageCurrencyOf(draft.currencyId),
                base: _baseMessageCurrency)
        ];
        _busy = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'voucher.save');
      if (!mounted) return;
      setState(() {
        _errors = ['$e${dqTag(e)}'];
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(S.receivablesNewVoucher)),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final directChoices = _directChoices;
    final box = _box;
    final unapplied = _amountValue - _appliedTotal;
    // د7/س316 (D-280): حماية الفقدان — المغادرة بمحتوى غير محفوظ
    // تُوقف على نافذة القرار («متابعة التحرير» أو «تجاهل والمغادرة») —
    // والحفظ الناجح يغلق بمساره المباشر (pop) فلا يمر بالبوابة.
    return PopScope<Object?>(
      // canPop زائف دوماً والقرار في البوابة ذاتها — فالكتابة في حقلٍ
      // لا تُعيد بناء النموذج فلو قُرئت الحراسة وقت البناء لبقيت ساذجة
      // قديمة (درس الجولة المحلية بس251) — البوابة تقرأ اللقطة لحظة
      // المغادرة.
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
        appBar: AppBar(title: Text(S.receivablesNewVoucher)),
        body: _busy
            ? const Center(child: CircularProgressIndicator())
            // م06 التكيفي لويندوز (س205): العريض يتوسّط بعرضه الأقصى
            // والضيّق بهامشه الأساسي كما كان حرفاً — بنماذج السندات الثلاثة.
            : ListView(
                padding: EdgeInsets.symmetric(
                    horizontal: diqqahAdaptiveHorizontalMargin(context),
                    vertical: 12),
                children: [
                  if (_errors != null)
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final e in _errors!)
                              Text(e,
                                  style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onErrorContainer)),
                          ],
                        ),
                      ),
                    ),
                  // س104: أدوار تعلق قبضها («مندوب») لا ترى منسدلَي النوع
                  // والجهة أصلاً — القبض الطرفي حصراً فرضٌ مسبق لا خيار
                  // يُعطَّل (بوابة لا تفشل بل لا تُعرض — عرف س101).
                  if (!_holdsForApproval)
                    DropdownButtonFormField<String>(
                      initialValue: _kind.storageValue,
                      decoration:
                          InputDecoration(labelText: S.vouchersTypeOfVoucher),
                      items: [
                        for (final k in VoucherKind.values)
                          DropdownMenuItem<String>(
                              value: k.storageValue,
                              child: Text(voucherKindLabel(k.storageValue))),
                      ],
                      onChanged: (value) => setState(() {
                        _kind = VoucherKind.values
                            .firstWhere((k) => k.storageValue == value);
                        _partyId = null;
                      }),
                    ),
                  if (!_holdsForApproval)
                    DropdownButtonFormField<bool>(
                      initialValue: _partyVoucher,
                      decoration:
                          InputDecoration(labelText: S.vouchersPartyKind),
                      items: [
                        DropdownMenuItem<bool>(
                            value: true, child: Text(S.vouchersPartyKindParty)),
                        DropdownMenuItem<bool>(
                            value: false,
                            child: Text(S.vouchersPartyKindDirect)),
                      ],
                      onChanged: (value) =>
                          setState(() => _partyVoucher = value ?? true),
                    ),
                  if (_partyVoucher)
                    DropdownButtonFormField<int>(
                      initialValue: _partyId,
                      decoration: InputDecoration(
                          labelText: _kind.isReceipt
                              ? S.vouchersPartyCustomer
                              : S.vouchersPartySupplier),
                      items: [
                        for (final p in _sideParties)
                          DropdownMenuItem<int>(
                              value: p.id,
                              child: Text('${p.number} ${p.name} — '
                                  '${_partyBalanceText(p.id)}')),
                      ],
                      onChanged: (value) {
                        setState(() => _partyId = value);
                        _reloadOpenInvoices();
                      },
                    )
                  else
                    DropdownButtonFormField<int>(
                      initialValue: _directAccountId,
                      decoration:
                          InputDecoration(labelText: S.vouchersDirectAccount),
                      items: [
                        for (final a in directChoices)
                          DropdownMenuItem<int>(
                              value: a.id, child: Text('${a.code} ${a.name}')),
                      ],
                      onChanged: (value) =>
                          setState(() => _directAccountId = value),
                    ),
                  DropdownButtonFormField<int>(
                    initialValue: _boxId,
                    decoration: InputDecoration(
                        labelText: S.vouchersCashboxCurrencyNote),
                    items: [
                      for (final b in _boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId,
                            child: Text('${b.name} (${b.currencyCode})')),
                    ],
                    onChanged: (value) {
                      setState(() => _boxId = value);
                      _prefillFxFromLedger();
                      _reloadOpenInvoices();
                    },
                  ),
                  if (_box != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        // س-121 (D-116): رصيد الصندوق المختار قبل الحفظ —
                        // بنفس سطر الفاتورة النقدية (س-105/D-106) — بلفظ
                        // المالك «رصيد الصندوق في السندات غير موجود»،
                        // ويتجدد مع تبديل الصندوق (القائمة محملة بأرصدتها).
                        S.vouchersBalanceNow(
                            formatMinorAmount(_box!.balanceBaseMinor),
                            kBaseCurrencySymbol),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  TextField(
                    controller: _date,
                    keyboardType: TextInputType.datetime,
                    decoration: InputDecoration(
                        labelText: S.currenciesDateHint,
                        suffixIcon: calendarPickerSuffix(context, _date)),
                  ),
                  TextField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandsSeparatorInputFormatter()],
                    // تصويب الجولة #401 (علّة حية كشفها التشخيص الذاتي
                    // بالجولتين #400/#401): المعاينة تُقيّم وقت البناء
                    // حصراً والكتابة بالمتحكّم تحدثه دون إعادة بناء فبقيت
                    // المعاينة على حالة آخر setState — ف«لحظة الكتابة»
                    // الموعودة بس204 تتطلب النبض ذاته بنمط الفواتير
                    // (onChanged → setState) — وهو يحيي المتبقي عن
                    // المطابقات أيضاً.
                    onChanged: (_) => setState(() {}),
                    decoration:
                        InputDecoration(labelText: S.vouchersAmountMinor),
                  ),
                  // س204 (م01 مرحلته الأولى — معاينات «تعادل»): المكافئ
                  // بالأساسية لحظة الكتابة حين الصندوق بغير العملة
                  // الأساسية — بحساب المجال ذاته convertToBaseMinor بلقطة
                  // السند المعتمدة (لا حساب عرض جديد) — وبعملة الأساس لا
                  // معاينة (المكافئ = المبلغ — س-159/D-157 بنفس العرف).
                  if (box != null &&
                      !_currencyOf(box).isBase &&
                      _amountValue > 0 &&
                      _fxValue > 0)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        S.vouchersEqualsInBase(
                            groupDigits(
                                convertToBaseMinor(_amountValue, _fxValue)),
                            kBaseCurrencySymbol),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (_partyVoucher && _partyId != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        S.vouchersCurrentAccountBalance(
                            _partyBalanceText(_partyId!)),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  if (box != null && !_currencyOf(box).isBase)
                    TextField(
                      controller: _fx,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter()],
                      // ونفس النبض للقطة الصرف — يديةً كانت أو معبأة آلياً —
                      // فالمعاينة تقرأها وقت البناء (درس الجولة #401).
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                          labelText: S.vouchersRateSnapshotHint),
                    ),
                  if (_partyVoucher) ...[
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: _proposeAutomatically,
                        icon: const Icon(Icons.auto_awesome),
                        label: Text(S.vouchersAutoMatchHint),
                      ),
                    ),
                    if (_allocations.isEmpty && _partyId != null)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(S.vouchersNoOpenInvoices),
                      ),
                    for (final a in _allocations)
                      ListTile(
                        dense: true,
                        title: Text(a.label),
                        subtitle: TextField(
                          controller: a.applied,
                          keyboardType: TextInputType.number,
                          inputFormatters: [ThousandsSeparatorInputFormatter()],
                          decoration: InputDecoration(
                              labelText: S.vouchersAppliedMinor),
                        ),
                      ),
                    if (_allocations.isNotEmpty)
                      Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            S.vouchersAppliedAndSurplus(
                                formatMinorAmount(_appliedTotal),
                                formatMinorAmount(
                                    unapplied < 0 ? 0 : unapplied)),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ),
                  ],
                  TextField(
                    controller: _narration,
                    decoration:
                        InputDecoration(labelText: S.vouchersNoteOptional),
                  ),
                  const SizedBox(height: 8),
                  // س104: لسان الدور قبل الحفظ — بلسان الحقيقة المحاسبية:
                  // التحصيل يُقيد على حساب الطريق وتصفو ذمة العميل بوقوع
                  // القبض، ولا صندوق ولا رقم إلا بالاعتماد (إظهار الواقع F-016).
                  if (_holdsForApproval)
                    Card(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              S.vouchersAgentRoleNote(_session!.role.name),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            // س105: لسان المتباح تحت السقف قبل أن يفصل
                            // المحرك — والفوق السقف (سقف خُفض دون معلّقات
                            // قائمة) يُعرض صادقاً بلسان التسليم أولاً.
                            if (_custodyCap > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                _custodyCap > _custodyUsed
                                    ? S.vouchersCustodyCeiling(
                                        formatMinorAmount(_custodyCap),
                                        formatMinorAmount(
                                            _custodyCap - _custodyUsed))
                                    : S.vouchersCustodyOverCeiling(
                                        formatMinorAmount(_custodyUsed),
                                        formatMinorAmount(_custodyCap)),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  // س104: المعلّق زره الوحيد «حفظ وإرسال للاعتماد» — لا زر
                  // ترحيل أصلاً (بوابة لا تفشل بل لا تُعرض)، وغيره كما كان.
                  if (_holdsForApproval)
                    FilledButton(
                      onPressed: () => _save(post: false),
                      child: Text(S.vouchersSaveForApproval),
                    )
                  else
                    FilledButton(
                      onPressed: () => _save(post: true),
                      child: Text(S.vouchersSaveAndPost),
                    ),
                ],
              ),
      ),
    );
  }
}

/// نموذج تحويل بين صندوقين (س-91/س-16): قيد سطرين بلا وسيط (D-087
/// معتمد) والعملة واحدة على الطرفين — وحاجز القاعدة يمنع سالب المرسل
/// (منع السالب الموحد 05 §7-2) برسالته العربية.
class TransferEditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const TransferEditScreen({super.key, required this.db});

  @override
  State<TransferEditScreen> createState() => _TransferEditScreenState();
}

class _TransferEditScreenState extends State<TransferEditScreen> {
  int? _fromBoxId;
  int? _toBoxId;

  final TextEditingController _date = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _narration = TextEditingController();

  /// لقطة صرف التحويل لغير الأساسية — الصندوقان بعملتهما الواحدة
  /// (D-087 معتمد) واللقطة لحظة العملية (F-122/D-082).
  final TextEditingController _fx = TextEditingController();

  List<CashBoxReportRow> _boxes = [];
  List<CurrencyRow> _currencies = [];
  List<String>? _errors;
  bool _busy = false;

  /// بوابة التحميل — نمط initialValue الموثق.
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    // س-111 (D-108): التاريخ الافتراضي — نموذج التحويل.
    _date.text = todayIsoDate();
    _load();
  }

  Future<void> _load() async {
    final boxes =
        (await widget.db.cashBoxesReport()).where((b) => b.isActive).toList();
    final currencies = await widget.db.currenciesOf();
    if (!mounted) return;
    setState(() {
      _boxes = boxes;
      _currencies = currencies;
      _fromBoxId = _boxes.isEmpty ? null : _boxes.first.boxId;
      _toBoxId = _boxes.length < 2 ? null : _boxes[1].boxId;
      _loaded = true;
    });
    // د7/س316 (D-280): لقطة النقاوة عقب التحميل — الصندوقان المبدلان
    // والتاريخ والمبلغ والبيان وصرف العملة، فما تغير عنها حرسٌ عند
    // المغادرة بلا نافذة القرار.
    _capturePristineFormState();
  }

  /// د7/س316: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — الصندوقان والتاريخ
  /// والمبلغ والبيان وصرف العملة.
  String _serializeFormState() => [
        '$_fromBoxId|$_toBoxId',
        _date.text,
        _amount.text,
        _narration.text,
        _fx.text,
      ].join('¶');

  void _capturePristineFormState() => _pristineSnapshot = _serializeFormState();

  /// د7/س316: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  CashBoxReportRow? get _fromBox {
    for (final b in _boxes) {
      if (b.boxId == _fromBoxId) return b;
    }
    return null;
  }

  CashBoxReportRow? get _toBox {
    for (final b in _boxes) {
      if (b.boxId == _toBoxId) return b;
    }
    return null;
  }

  CurrencyRow _currencyOf(CashBoxReportRow box) {
    for (final c in _currencies) {
      if (c.code == box.currencyCode) return c;
    }
    return _currencies.first;
  }

  @override
  void dispose() {
    _date.dispose();
    _amount.dispose();
    _narration.dispose();
    _fx.dispose();
    super.dispose();
  }

  CashTransferDraft _buildDraft() {
    final from = _fromBox;
    return CashTransferDraft(
      dateText: _date.text.trim(),
      fromBoxId: _fromBoxId ?? 0,
      toBoxId: _toBoxId ?? 0,
      // العملة الواحدة على الطرفين من عملة صندوق «من» — والتحويل بين
      // عملتين مؤجل (D-087 معتمد) فيمسكه المدقق برسالته.
      currencyId: from == null ? 1 : _currencyOf(from).id,
      fxRate: from == null
          ? baseCurrencyFxRate
          : (_currencyOf(from).isBase
              ? baseCurrencyFxRate
              : parseGroupedInt(_fx.text.trim())),
      amountDocMinor: parseGroupedInt(_amount.text.trim()),
      narration: _narration.text.trim().isEmpty ? null : _narration.text.trim(),
    );
  }

  /// ن-78 (م10): لسان عملة الأساس لرسائل مدقق التحويل — رصيد
  /// المرسل ومبلغ التحويل بالأساسية.
  MessageCurrency? get _baseMessageCurrency {
    for (final c in _currencies) {
      if (c.isBase) {
        return MessageCurrency(code: c.code, minorUnits: c.minorUnits);
      }
    }
    return null;
  }

  Future<void> _save() async {
    if (_busy) return;
    final draft = _buildDraft();
    final structure = validateCashTransferStructure(draft);
    if (structure.isNotEmpty) {
      setState(() => _errors = [
            for (final e in structure)
              describeCashTransferValidationError(e,
                  base: _baseMessageCurrency)
          ]);
      return;
    }
    setState(() {
      _busy = true;
      _errors = null;
    });
    try {
      final id = await widget.db.createCashTransferDraft(draft);
      await widget.db.postCashTransfer(id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CashTransferValidationException catch (e) {
      await dqLog(widget.db, e, context: 'box.transfer');
      if (!mounted) return;
      // ن-78 (م10): مبالغ الرسائل بلسان عملة الأساس.
      setState(() {
        _errors = [
          for (final err in e.errors)
            describeCashTransferValidationError(err,
                base: _baseMessageCurrency)
        ];
        _busy = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'box.transfer');
      if (!mounted) return;
      setState(() {
        _errors = ['$e${dqTag(e)}'];
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(S.vouchersTransferTitle)),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    // د7/س316 (D-280): حماية الفقدان — بوابة المغادرة بنافذة القرار
    // والحفظ الناجح يغلق بمساره المباشر فلا يمر بها.
    return PopScope<Object?>(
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
        appBar: AppBar(title: Text(S.vouchersTransferTitle)),
        body: _busy
            ? const Center(child: CircularProgressIndicator())
            // م06 التكيفي لويندوز (س205): العريض يتوسّط بعرضه الأقصى
            // والضيّق بهامشه الأساسي كما كان حرفاً — بنماذج السندات الثلاثة.
            : ListView(
                padding: EdgeInsets.symmetric(
                    horizontal: diqqahAdaptiveHorizontalMargin(context),
                    vertical: 12),
                children: [
                  if (_errors != null)
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final e in _errors!)
                              Text(e,
                                  style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onErrorContainer)),
                          ],
                        ),
                      ),
                    ),
                  DropdownButtonFormField<int>(
                    initialValue: _fromBoxId,
                    decoration:
                        InputDecoration(labelText: S.vouchersFromCashboxSender),
                    items: [
                      for (final b in _boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId,
                            child: Text('${b.name} (${b.currencyCode})')),
                    ],
                    onChanged: (value) => setState(() => _fromBoxId = value),
                  ),
                  if (_fromBox != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        // س-122 (D-117): رصيد الصندوقين قبل التحويل —
                        // إضافة المستشار المعتمدة ببوابة دفعة (9).
                        S.vouchersBalanceNow(
                            formatMinorAmount(_fromBox!.balanceBaseMinor),
                            kBaseCurrencySymbol),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  DropdownButtonFormField<int>(
                    initialValue: _toBoxId,
                    decoration:
                        InputDecoration(labelText: S.vouchersToCashboxReceiver),
                    items: [
                      for (final b in _boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId,
                            child: Text('${b.name} (${b.currencyCode})')),
                    ],
                    onChanged: (value) => setState(() => _toBoxId = value),
                  ),
                  if (_toBox != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        // س-122 (D-117): رصيد المستلم قبل التحويل —
                        // موازن سطر المرسل أعلاه.
                        S.vouchersBalanceNow(
                            formatMinorAmount(_toBox!.balanceBaseMinor),
                            kBaseCurrencySymbol),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  TextField(
                    controller: _date,
                    keyboardType: TextInputType.datetime,
                    decoration: InputDecoration(
                        labelText: S.currenciesDateHint,
                        suffixIcon: calendarPickerSuffix(context, _date)),
                  ),
                  TextField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandsSeparatorInputFormatter()],
                    decoration:
                        InputDecoration(labelText: S.vouchersAmountMinor),
                  ),
                  if (_fromBox != null && !_currencyOf(_fromBox!).isBase)
                    TextField(
                      controller: _fx,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter()],
                      decoration: InputDecoration(
                          labelText: S.vouchersRateSnapshotHint),
                    ),
                  TextField(
                    controller: _narration,
                    decoration:
                        InputDecoration(labelText: S.vouchersNoteOptional),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _save,
                    child: Text(S.vouchersSaveAndPost),
                  ),
                ],
              ),
      ),
    );
  }
}

/// نموذج تسوية صندوق (س-92/س-17): عجزاً أو زيادةً على 57 (الحساب
/// الواحد — س8) بسبب نصي إلزامي — والفراغ يرفضه المدقق برسالته ذاتها
/// (درس س2: الحكم بالنص الحرفي لرسالة المدقق).
class AdjustmentEditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const AdjustmentEditScreen({super.key, required this.db});

  @override
  State<AdjustmentEditScreen> createState() => _AdjustmentEditScreenState();
}

class _AdjustmentEditScreenState extends State<AdjustmentEditScreen> {
  int? _boxId;
  CashAdjustmentDirection _direction = CashAdjustmentDirection.shortage;

  final TextEditingController _date = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _reason = TextEditingController();

  List<CashBoxReportRow> _boxes = [];
  List<String>? _errors;
  bool _busy = false;

  /// بوابة التحميل — نمط initialValue الموثق.
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    // س-111 (D-108): التاريخ الافتراضي — نموذج التسوية.
    _date.text = todayIsoDate();
    _load();
  }

  Future<void> _load() async {
    final boxes =
        (await widget.db.cashBoxesReport()).where((b) => b.isActive).toList();
    if (!mounted) return;
    setState(() {
      _boxes = boxes;
      _boxId = _boxes.isEmpty ? null : _boxes.first.boxId;
      _loaded = true;
    });
    // د7/س316 (D-280): لقطة النقاوة عقب التحميل — الصندوق والاتجاه
    // والتاريخ والمبلغ والسبب.
    _capturePristineFormState();
  }

  /// د7/س316: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — الصندوق والاتجاه والتاريخ
  /// والمبلغ والسبب.
  String _serializeFormState() => [
        '$_boxId|$_direction',
        _date.text,
        _amount.text,
        _reason.text,
      ].join('¶');

  void _capturePristineFormState() => _pristineSnapshot = _serializeFormState();

  /// د7/س316: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  @override
  void dispose() {
    _date.dispose();
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  CashAdjustmentDraft _buildDraft() {
    return CashAdjustmentDraft(
      dateText: _date.text.trim(),
      cashBoxId: _boxId ?? 0,
      direction: _direction,
      amountDocMinor: parseGroupedInt(_amount.text.trim()),
      reason: _reason.text,
    );
  }

  Future<void> _save() async {
    if (_busy) return;
    final draft = _buildDraft();
    final structure = validateCashAdjustmentStructure(draft);
    if (structure.isNotEmpty) {
      setState(() => _errors = [
            for (final e in structure) describeCashAdjustmentValidationError(e)
          ]);
      return;
    }
    setState(() {
      _busy = true;
      _errors = null;
    });
    try {
      final id = await widget.db.createCashAdjustmentDraft(draft);
      await widget.db.postCashAdjustment(id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on CashAdjustmentValidationException catch (e) {
      await dqLog(widget.db, e, context: 'cash.adjust');
      if (!mounted) return;
      setState(() {
        _errors = [
          for (final err in e.errors) describeCashAdjustmentValidationError(err)
        ];
        _busy = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'cash.adjust');
      if (!mounted) return;
      setState(() {
        _errors = ['$e${dqTag(e)}'];
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(S.vouchersAdjustmentTitle)),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    // د7/س316 (D-280): حماية الفقدان — بوابة المغادرة بنافذة القرار
    // والحفظ الناجح يغلق بمساره المباشر فلا يمر بها.
    return PopScope<Object?>(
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
        appBar: AppBar(title: Text(S.vouchersAdjustmentTitle)),
        body: _busy
            ? const Center(child: CircularProgressIndicator())
            // م06 التكيفي لويندوز (س205): العريض يتوسّط بعرضه الأقصى
            // والضيّق بهامشه الأساسي كما كان حرفاً — بنماذج السندات الثلاثة.
            : ListView(
                padding: EdgeInsets.symmetric(
                    horizontal: diqqahAdaptiveHorizontalMargin(context),
                    vertical: 12),
                children: [
                  if (_errors != null)
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final e in _errors!)
                              Text(e,
                                  style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onErrorContainer)),
                          ],
                        ),
                      ),
                    ),
                  DropdownButtonFormField<int>(
                    initialValue: _boxId,
                    decoration:
                        InputDecoration(labelText: S.vouchersCashboxLabel),
                    items: [
                      for (final b in _boxes)
                        DropdownMenuItem<int>(
                            value: b.boxId,
                            child: Text('${b.name} (${b.currencyCode})')),
                    ],
                    onChanged: (value) => setState(() => _boxId = value),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _direction.storageValue,
                    decoration: InputDecoration(
                        labelText: S.vouchersDifferenceDirection),
                    items: [
                      for (final d in CashAdjustmentDirection.values)
                        DropdownMenuItem<String>(
                            value: d.storageValue,
                            child: Text(
                                cashAdjustmentDirectionLabelOf(
                                    d.storageValue))),
                    ],
                    onChanged: (value) => setState(() {
                      _direction = CashAdjustmentDirection.values
                          .firstWhere((d) => d.storageValue == value);
                    }),
                  ),
                  TextField(
                    controller: _date,
                    keyboardType: TextInputType.datetime,
                    decoration: InputDecoration(
                        labelText: S.currenciesDateHint,
                        suffixIcon: calendarPickerSuffix(context, _date)),
                  ),
                  TextField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandsSeparatorInputFormatter()],
                    decoration:
                        InputDecoration(labelText: S.vouchersDifferenceMinor),
                  ),
                  TextField(
                    controller: _reason,
                    maxLines: 2,
                    decoration:
                        InputDecoration(labelText: S.vouchersDifferenceReason),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _save,
                    child: Text(S.vouchersSaveAndPost),
                  ),
                ],
              ),
      ),
    );
  }
}
