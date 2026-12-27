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
Future<void> shareVoucherDoc(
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
    clientDocument: true,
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

/// س404 (ب-3): كشف السلسلة للطباعة — سلسلة سند ما بوسمها المشترك
/// (حقل chain_uuid بترحيلة v51) بمسار المشاركة الموحد (D-258/D-313):
/// الصيغ الثلاث (PDF وCSV وأكسل بجدول بياناته — F-166) وبلا خطوة نطاق
/// (نطاق الكشف سلسلته ذاتها — لا خيارات كاذبة) — أرقام أسطرها بترتيبها
/// وأطرافها ومبالغها وبيانها، وعددها ومجموعها بالخلاصة.
Future<void> shareVoucherChain(
  BuildContext context, {
  required DiqqahDatabase db,
  required VoucherListRow row,
}) async {
  final chain = await db.voucherChainListReport(row.id);
  if (!context.mounted) return;
  await showDiqqahShareFlow(
    context,
    db: db,
    pdfName: '${S.chainLogTitle}.pdf',
    csvName: '${S.chainLogTitle}.csv',
    excelName: '${S.chainLogTitle}.xlsx',
    logContext: 'voucher.chain_share',
    buildPdf: (scope) => buildDocumentPdf(
      db: db,
      title: S.chainLogTitle,
      headerPairs: [
        (S.vouchersTypeLabel, voucherKindLabel(row.kind)),
        (S.vouchersCashboxLabel, row.boxName),
        (S.dateLabel, chain.isEmpty ? '' : chain.first.voucherDate),
      ],
      columns: [
        S.numberLabel,
        S.dateLabel,
        S.vouchersPartyLabel,
        S.printAmountCol,
        S.vouchersDescriptionLabel,
      ],
      rows: [
        for (final r in chain)
          [
            r.number,
            displayDate(r.voucherDate),
            voucherRowCounterpartLabel(r),
            '${formatMinorAmount(r.amountDocMinor)} ${r.currencyCode}',
            r.narration ?? '',
          ],
      ],
      footerPairs: [
        (S.chainLogCount, '${chain.length}'),
        (S.chainLogTotal,
            '${formatMinorAmount(_chainTotalDocMinor(chain))} ${row.currencyCode}'),
      ],
      format: resolvePageFormat(docKind: 'report'),
    ),
    buildCsv: (scope, csvSeparator) async => buildCsvSnapshot(
      title: S.chainLogTitle,
      columns: [
        S.numberLabel,
        S.dateLabel,
        S.vouchersPartyLabel,
        S.printAmountCol,
        S.vouchersDescriptionLabel,
      ],
      // ن-45 (س322): الطرف والبيان نصوص حرة (2 و4) — والباقي أرقام.
      textColumns: const [false, false, true, false, true],
      rows: [
        for (final r in chain)
          [
            r.number,
            displayDate(r.voucherDate),
            voucherRowCounterpartLabel(r),
            '${formatMinorAmount(r.amountDocMinor)} ${r.currencyCode}',
            r.narration ?? '',
          ],
      ],
      footer: [
        (S.chainLogCount, '${chain.length}'),
        (S.chainLogTotal,
            '${formatMinorAmount(_chainTotalDocMinor(chain))} ${row.currencyCode}'),
      ],
      separator: csvSeparator,
    ),
    buildExcel: (scope) async => buildXlsxSnapshot(
      title: S.chainLogTitle,
      columns: [
        S.numberLabel,
        S.dateLabel,
        S.vouchersPartyLabel,
        S.printAmountCol,
        S.vouchersDescriptionLabel,
      ],
      rows: [
        for (final r in chain)
          [
            r.number,
            displayDate(r.voucherDate),
            voucherRowCounterpartLabel(r),
            '${formatMinorAmount(r.amountDocMinor)} ${r.currencyCode}',
            r.narration ?? '',
          ],
      ],
      footer: [
        (S.chainLogCount, '${chain.length}'),
        (S.chainLogTotal,
            '${formatMinorAmount(_chainTotalDocMinor(chain))} ${row.currencyCode}'),
      ],
    ),
  );
}

/// مجموع أسطر السلسلة بوحدة صغرى من عملة الصندوق الواحدة (س404 ب-3) —
/// أسطر السلسلة عملتها واحدة (مشترك السلسلة القائم).
int _chainTotalDocMinor(List<VoucherListRow> chain) {
  var total = 0;
  for (final r in chain) {
    total += r.amountDocMinor;
  }
  return total;
}

/// س404 (ب-3): كشف سلسلة التحويلات — بعرف كشف سلسلة السندات نفسه:
/// أسطرها بترتيبها وأرقامها وصندوقيها ومبالغها، وعددها ومجموعها
/// بالخلاصة — بمسار المشاركة الموحد وصيغه الثلاث.
Future<void> shareTransferChain(
  BuildContext context, {
  required DiqqahDatabase db,
  required BoxTransferListRow row,
}) async {
  final chain = await db.transferChainListReport(row.id);
  if (!context.mounted) return;
  final columns = [
    S.numberLabel,
    S.dateLabel,
    S.vouchersFromCashbox,
    S.vouchersToCashbox,
    S.amountLabel,
  ];
  final rows = [
    for (final r in chain)
      [
        r.number,
        displayDate(r.transferDate),
        r.fromBoxName,
        r.toBoxName,
        '${formatMinorAmount(r.amountDocMinor)} ${r.currencyCode}',
      ],
  ];
  var total = 0;
  for (final r in chain) {
    total += r.amountDocMinor;
  }
  final footerPairs = [
    (S.transfersChainLogCount, '${chain.length}'),
    (S.chainLogTotal, '${formatMinorAmount(total)} ${row.currencyCode}'),
  ];
  await showDiqqahShareFlow(
    context,
    db: db,
    pdfName: '${S.transfersChainLogTitle}.pdf',
    csvName: '${S.transfersChainLogTitle}.csv',
    excelName: '${S.transfersChainLogTitle}.xlsx',
    logContext: 'voucher.transfer_chain_share',
    buildPdf: (scope) => buildDocumentPdf(
      db: db,
      title: S.transfersChainLogTitle,
      headerPairs: [
        (S.vouchersFromCashbox, row.fromBoxName),
        (S.dateLabel, chain.isEmpty ? '' : chain.first.transferDate),
      ],
      columns: columns,
      rows: rows,
      footerPairs: footerPairs,
      format: resolvePageFormat(docKind: 'report'),
    ),
    buildCsv: (scope, csvSeparator) async => buildCsvSnapshot(
      title: S.transfersChainLogTitle,
      columns: columns,
      // ن-45 (س322): الصندوقان نصوص حرة (2 و3).
      textColumns: const [false, false, true, true, false],
      rows: rows,
      footer: footerPairs,
      separator: csvSeparator,
    ),
    buildExcel: (scope) async => buildXlsxSnapshot(
      title: S.transfersChainLogTitle,
      columns: columns,
      rows: rows,
      footer: footerPairs,
    ),
  );
}

/// زر مشاركة صف السند — بجوار المبلغ في نفس السطر (د6: أيقونة المشاركة
/// الواحدة عرف D-257 — زر الطباعة القديم دخل مسار المشاركة فصار خيار
/// صيغته الأولى).
Widget voucherShareTrailing({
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
Future<void> shareVoucherArchive<T>({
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

/// تبويب السندات (قبض/دفع — س-12..س-15، D-105) — القائمة الطرفية وغير الطرفية
/// معاً والمميزان بحقليهما.
class _VouchersTab extends StatefulWidget {
  final DiqqahDatabase db;

  /// س400 (ب-1): نطاق القائمة — الأرشيف كل السندات، والمقبوضات كل
  /// القبض، والمدفوعات دفع بطرف جهة، والمصاريف دفع بحساب مباشر
  /// (تصفية عرض فوق القراءة لا مرشحات محركية — سابقة س202).
  final VouchersScope scope;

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
    this.scope = VouchersScope.archive,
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
        selectedPreset: matchingRangePreset(_from, _to),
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
  /// عرض فوقها بهوية آخر تقديم (voucherIdsSubmittedBy) فلا مسار موازٍ
  /// — وس400 (ب-1): نطاق الشاشة كذلك طبقة عرض فوق القراءة من قاعدة
  /// «الطرف أو الحساب المباشر» القائمة (المقبوضات كل القبض والمدفوعات
  /// دفع بطرف جهة والمصاريف دفع بحساب مباشر) — لا مرشحات محركية
  /// جديدة (قرار الجولة الرابعة س393).
  Future<List<VoucherListRow>> _loadRows() async {
    final rows = await widget.db.vouchersListReport(
      fromText: _from.text.trim(),
      toText: _to.text.trim(),
      // س104: فلتر الحالة يمر للقاعدة مع البقية.
      stateFilter: _state,
    );
    final scoped = _applyScope(rows);
    if (!_mineOnly) return scoped;
    final ids = await widget.db.voucherIdsSubmittedBy(_session?.user.id ?? 0);
    return [
      for (final r in scoped)
        if (ids.contains(r.id)) r
    ];
  }

  /// س400 (ب-1): فراغ القائمة بلسان بابها — لسان الأرشيف القائم
  /// للأرشيف، وألسنة الأبواب بأزرارها الصادقة (F-162 روحاً: الفراغ
  /// رسالة إرشاد بلسان صاحبه).
  String get _scopeEmptyHint => switch (widget.scope) {
        VouchersScope.archive => S.vouchersEmptyHint,
        VouchersScope.receipts => S.vouchersReceiptsEmptyHint,
        VouchersScope.payments => S.vouchersPaymentsEmptyHint,
        VouchersScope.expenses => S.vouchersExpensesEmptyHint,
      };

  /// س400 (ب-1): عنوان التحميل لرسائل الفشل الودية بلسان النطاق.
  String get _scopeLoadTitle => switch (widget.scope) {
        VouchersScope.archive => S.homeVouchersNav,
        VouchersScope.receipts => S.homeReceiptsNav,
        VouchersScope.payments => S.homePaymentsNav,
        VouchersScope.expenses => S.homeExpensesNav,
      };

  /// س400 (ب-1): عنوان سجل المشاركة بلسان النطاق.
  String get _scopeLogTitle => switch (widget.scope) {
        VouchersScope.archive => S.vouchersLog,
        VouchersScope.receipts => S.vouchersReceiptsLog,
        VouchersScope.payments => S.vouchersPaymentsLog,
        VouchersScope.expenses => S.vouchersExpensesLog,
      };

  /// س400 (ب-1): تصفية النطاق — عرض فوق القراءة حصراً.
  List<VoucherListRow> _applyScope(List<VoucherListRow> rows) => [
        for (final r in rows)
          if (switch (widget.scope) {
            VouchersScope.archive => true,
            // كل القبض: طرفي وغير طرفي معاً.
            VouchersScope.receipts =>
              r.kind == VoucherKind.receipt.storageValue,
            // دفع بطرف جهة حصراً.
            VouchersScope.payments =>
              r.kind == VoucherKind.payment.storageValue &&
                  r.partyName != null,
            // دفع بحساب مباشر حصراً (الصرف دفع تخزيناً نوعاً واحداً).
            VouchersScope.expenses =>
              r.kind == VoucherKind.payment.storageValue &&
                  r.directAccountCode != null,
          })
            r
      ];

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
    await shareVoucherArchive<VoucherListRow>(
      context: context,
      db: widget.db,
      logTitle: _scopeLogTitle,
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
        // تحت السقف (نمط القلب: التخزين يقرأ واللسان هنا) — وس400
        // (ب-1): العهدة تحصيلات معلقة (قبض) فمكانها الأرشيف وباب
        // المقبوضات دون أبواب الدفع والصرف.
        if (_canApprove &&
            (widget.scope == VouchersScope.archive ||
                widget.scope == VouchersScope.receipts))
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
              return tabList<VoucherListRow>(
                context,
                snapshot,
                _scopeEmptyHint,
                loadTitle: _scopeLoadTitle,
                (row) {
                  // س208: النمط الموحد — بطاقة بقائمة سياق س207 بفعاليات
                  // المضيف القائمة حصراً (المشاركة د6 — د6/س315) ونسخ
                  // المعرّف، وأيقونة الاتجاه قبض/دفع وسطر معلومات مقصوص.
                  final onShare = () => shareVoucherDoc(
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
                            voucherShareTrailing(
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
        onShare: () => shareVoucherDoc(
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
          // س404 (ب-3): كشف السلسلة للطباعة — سند بوسم سلسلته يفتح كشفها
          // (سلسلة السندات وسم تعقب: كل سند مستقل يُعدَّل ويُلغى وحده
          // ولا تحرير جماعي — والكشف للعرض والطباعة حصراً).
          if (row.chainUuid != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                key: const ValueKey('voucher_chain_statement'),
                onPressed: () => shareVoucherChain(
                  context,
                  db: db,
                  row: row,
                ),
                icon: const Icon(Icons.print_outlined),
                label: Text(S.chainStatementAction),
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
        onShare: () => shareVoucherDoc(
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
          // س404 (ب-3): كشف سلسلة التحويلات — تحويل بوسم سلسلته يفتح
          // كشفها للطباعة (بعرف سلسلة السندات — كشف بالعرض والطباعة).
          if (row.chainUuid != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                key: const ValueKey('transfer_chain_statement'),
                onPressed: () => shareTransferChain(
                  context,
                  db: db,
                  row: row,
                ),
                icon: const Icon(Icons.print_outlined),
                label: Text(S.chainStatementAction),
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
        onShare: () => shareVoucherDoc(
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

  /// س400 (ب-1): تعبئة النوع من باب الشاشة — المقبوضات تفتح القبض
  /// والمدفوعات دفعاً بطرف جهة والمصاريف دفعاً بحساب مباشر (خريطة
  /// الأزرار المعتمدة س393) — والغائب نموذج حر كما كان (الأرشيف
  /// «سند جديد» ببابه العام القائم).
  final VoucherKind? initialKind;

  /// س400 (ب-1): تعبئة نمط الطرف (جهة أو حساب مباشر) من باب الشاشة.
  final bool? initialPartyVoucher;

  /// س405 (ب-4 — قوالب السندات): تعبئة الصندوق من القالب (نصف الجاهز
  /// — سند نصف معبأ يفتح من قالب بابه) — والغائب أول الصناديط
  /// النشطة القائم.
  final int? initialBoxId;

  /// س405 (ب-4): تعبئة الحساب المباشر من قالب الصرف (إن وجد بالقائمة).
  final int? initialDirectAccountId;

  /// س405 (ب-4): تعبئة الملاحظة من القالب.
  final String? initialNarration;

  /// س405 (ب-4): تعبئة المبلغ من القالب — لا يُعبأ إلا إن خُزن بخياره
  /// الصريح [قرر] (NULL = بلا تخزين).
  final int? initialAmountMinor;

  const VoucherEditScreen({
    super.key,
    required this.db,
    this.initialPartyId,
    this.initialKind,
    this.initialPartyVoucher,
    this.initialBoxId,
    this.initialDirectAccountId,
    this.initialNarration,
    this.initialAmountMinor,
  });

  @override
  State<VoucherEditScreen> createState() => _VoucherEditScreenState();
}

class _VoucherEditScreenState extends State<VoucherEditScreen> {
  // س400 (ب-1): النمط المعبأ من باب الشاشة — والغائب حر كما كان.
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
      // س400 (ب-1): تعبئة النوع والنمط من باب الشاشة قبل أي تعبئة طرف.
      final presetKind = widget.initialKind;
      if (presetKind != null) {
        _kind = presetKind;
      }
      final presetPartyVoucher = widget.initialPartyVoucher;
      if (presetPartyVoucher != null) {
        _partyVoucher = presetPartyVoucher;
      }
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
      // س405 (ب-4 — قوالب السندات): تعبئة نصف الجاهز بعد تعبئة الباب
      // والطرف — الصندوق والحساب المباشر والملاحظة والمبلغ إن خُزن
      // بخياره الصريح [قرر] — والغائب أو الساقط من قوائمه النشطة
      // يسقط صامتاً بعرف س203 (لا قيمة فانتقائية بالقائمة ولا انكسار).
      final presetBox = widget.initialBoxId;
      if (presetBox != null && _boxes.any((b) => b.boxId == presetBox)) {
        _boxId = presetBox;
      }
      final presetDirect = widget.initialDirectAccountId;
      if (presetDirect != null &&
          _accounts.any((a) => a.id == presetDirect)) {
        _directAccountId = presetDirect;
      }
      final presetNarration = widget.initialNarration;
      if (presetNarration != null && presetNarration.trim().isNotEmpty) {
        _narration.text = presetNarration.trim();
      }
      final presetAmount = widget.initialAmountMinor;
      if (presetAmount != null) {
        _amount.text = groupDigits(presetAmount);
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
  ///
  /// س418 (الدولرة — معالجة الثغرات): الإدخال إنساني عشري (15000 أو
  /// 15000.5) كشاشة العملات ذاتها — المقياس ×10⁶ يبقى تخزيناً خالصاً
  /// والكتابة والقراءة بلسان الإنسان (parseMoneyMinor بست خانات
  /// والمعبأ displayRateToBase) — فلا ثغرتي إدخال مكبَّر بصيغتين.
  int get _fxValue {
    final box = _box;
    if (box == null) return baseCurrencyFxRate;
    return _currencyOf(box).isBase
        ? baseCurrencyFxRate
        : (parseMoneyMinor(_fx.text.trim(), fxRateMinorDigits));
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
    // س418: المعَبأ بلسان الإنسان (15000) لا المكبَّر (15000000).
    setState(() => _fx.text = displayRateToBase(rate.rateToBase));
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
                      // س418: إدخال إنساني عشري بست خانات (15000.5)
                      // كشاشة العملات — لا المكبَّر بفواصل.
                      inputFormatters: [
                        MoneyInputFormatter(minorUnits: fxRateMinorDigits)
                      ],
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

  /// س405 (ب-4 — قوالب السندات): تعبئة صندوق المصدر من قالب التحويل —
  /// والغائب أول الصناديق النشطة القائم.
  final int? initialFromBoxId;

  /// س405 (ب-4): تعبئة صندوق الاستقبال من القالب.
  final int? initialToBoxId;

  /// س405 (ب-4): تعبئة الملاحظة من القالب.
  final String? initialNarration;

  /// س405 (ب-4): تعبئة المبلغ من القالب — لا يُعبأ إلا إن خُزن بخياره
  /// الصريح [قرر] (NULL = بلا تخزين).
  final int? initialAmountMinor;

  const TransferEditScreen({
    super.key,
    required this.db,
    this.initialFromBoxId,
    this.initialToBoxId,
    this.initialNarration,
    this.initialAmountMinor,
  });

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
      // س405 (ب-4 — قوالب السندات): نصف الجاهز من قالب التحويل —
      // المصدر والاستقبال والملاحظة والمبلغ إن خُزن بخياره الصريح
      // [قرر] — والغائب أو الساقط من قوائمه النشطة يسقط صامتاً بعرف
      // س203 (لا قيمة فانتقائية بالقائمة ولا انكسار).
      final presetFrom = widget.initialFromBoxId;
      if (presetFrom != null && _boxes.any((b) => b.boxId == presetFrom)) {
        _fromBoxId = presetFrom;
      }
      final presetTo = widget.initialToBoxId;
      if (presetTo != null && _boxes.any((b) => b.boxId == presetTo)) {
        _toBoxId = presetTo;
      }
      final presetNarration = widget.initialNarration;
      if (presetNarration != null && presetNarration.trim().isNotEmpty) {
        _narration.text = presetNarration.trim();
      }
      final presetAmount = widget.initialAmountMinor;
      if (presetAmount != null) {
        _amount.text = groupDigits(presetAmount);
      }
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
              : parseMoneyMinor(_fx.text.trim(), fxRateMinorDigits)),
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
                      // س418: إدخال إنساني عشري كشاشة العملات ذاتها.
                      inputFormatters: [
                        MoneyInputFormatter(minorUnits: fxRateMinorDigits)
                      ],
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
