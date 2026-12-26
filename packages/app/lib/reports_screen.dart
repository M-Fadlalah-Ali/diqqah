import 'dart:async' show Timer;
import 'dart:io' show File;
import 'dart:typed_data' show Uint8List;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'aging_prefs.dart';
import 'app_theme.dart' show diqqahLanesOf;
import 'item_images.dart';
import 'print_image_prefs.dart';
import 'periods_screen.dart';
import 'print_service.dart';
import 'dq_log.dart';
import 'date_picker.dart';
import 'drilldown.dart'
    show AccountStatementScreen, showItemSheet, showPartySheet;
import 'module_gate.dart'
    show pushGatedSubGateScreen;
import 'adaptive.dart';
import 'report_table.dart';
import 'share_flow.dart';
import 'l10n/app_strings.dart';

/// م09 تنظيم التقارير (س205 — الدفعة الثالثة من فحص الواجهات وفق M3
/// بأمر المالك «تابع في م06 التكيفي ثم بقية الرابعة»): القائمة كانت
/// سطراً واحداً طويلاً نما بنهايته حتى ثلاثة عشر بنداً فغابت الخريطة
/// الذهنية — فصارت خمسة أقسام دلالية بترويساتها (القوائم المالية
/// والدفاتر والمطابقة والصناديق والذمم والمخزون والحركة والإدارة)
/// وبنودها بلسانها وأيقوناتها وأهدافها كما كانت حرفاً.
/// **وإعادة الترتيب هي مهمة الدفعة بحدودها**: لا بند محذوف ولا
/// شاشة جديدة ولا لسان متغيّر — ترويسةُ قسمٍ فوق بنوده لا غير.
Widget _reportsSectionHeader(BuildContext context, String title) =>
    Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );

/// تنسيق عرض المبلغ بوحداته الصغرى كما تُخزن — فواصل آلاف للقراءة فقط
/// (عرضاً حصراً: أرقام السيناريوهات المعروفة تُرى كما هي لا محوَّلة —
/// D-092 معروض).
String formatMinorAmount(int amount) {
  final sign = amount < 0 ? '-' : '';
  final digits = amount.abs().toString();
  final grouped = digits.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  return sign + grouped;
}

/// شاشة التقارير اليومية — دفعة م1 (6-ب): واجهات الدفعة السادسة
/// (س-79..س-85). التقارير الست قراءات لحظية من المرحّل حصراً — لا جداول
/// تجميع ولا أرقام مخزنة (D-089)، والفترات والإقفال شاشة قائمة بذاتها
/// منها (س-85) بصلاحية الإقفال إفصاحاً بطبقة الواجهة (D-090).
class ReportsScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const ReportsScreen({super.key, required this.db});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  /// س227 (المرحلة صفر د4 من خارطة طريق التقرير الاستشاري — بأمر
  /// المالك «ابدأ التنفيذ»): صلاحية القوائم المالية لصاحب الجلسة —
  /// قراءة لحظية واحدة عند الفتح بنمط شاشة المستخدمين (لا تدفق حي
  /// ولا مؤقتات — درس CI)، وفراغها «قيد التحميل» فالبنان مخفيان حتى
  /// يجيب الدور (الفشل المغلق: لا كشف قبل صلاحية).
  RolePermissions? _perms;

  /// س367 (الموجة المجمّعة دفعة الأمان 2): علم اكتمال القراءة — يفرّق
  /// بين «التحميل جارٍ» (فشل مغلق: لا كشف قبل أن يجيب الدور — عرف
  /// س227) وبين «لا جلسة أصلاً» (الجهاز الواحد بيد من يمسكه فالعرض
  /// يمر — عرف س332)؛ كان العرفان يتوهمان في فراغ واحد فكانت القوائم
  /// تخفى بلا جلسة دون سند.
  bool _permsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    // س368 (تصويب): القراءة بالنمط القياسي sessionPermissions() (س332) —
    // يتبع الجلسة المخزنة حصراً ويعيد null بلا جلسة فلا ارتداد ولا
    // استثناء يُعلّق العلم (كان مسار currentUser()+roleOf القديم يعلّق
    // الفشل المغلق بلا مستخدمين فتختفي الأقسام بلا سند).
    final perms = await widget.db.sessionPermissions();
    if (!mounted) return;
    setState(() {
      _perms = perms;
      _permsLoaded = true;
    });
  }

  /// حارسا المجال معاً (التقارير + البوابة الفرعية) — أمين المستودع
  /// الافتراضي بلاها («بلا نقود باتاً» — تقارير المخزون والحركة
  /// حصراً)، وما سواه يراها، والنجمة تشملها — وبلا جلسة تمر (س367).
  bool get _canSeeFinancials {
    if (!_permsLoaded) return false;
    if (_perms == null) return true;
    return roleCanSeeFinancialReports(_perms!);
  }

  void _open(BuildContext context, Widget target) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => target),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.dailyReportsTitle)),
      // م06 التكيفي لويندوز (س205): المحتوى يتوسّط بعرضه الأقصى على
      // العريض والضيّق بهامشه الأساسي كما كان حرفاً.
      body: ListView(
        padding: EdgeInsets.symmetric(
            horizontal: diqqahAdaptiveHorizontalMargin(context)),
        children: [
          // س367 (الموجة المجمّعة دفعة الأمان 2 — بأمر المالك «تابع
          // التنفيذ في نقطة الأمان 2 و4»): قسم القوائم المالية كله خلف
          // البوابة — ميزان المراجعة انضم إلى القائمتين (الدخل والميزانية
          // العمومية — الدفعة 33/F-096) بحكم توسيع الباب، فمن لا يملك
          // البوابة لا يرى للقسم أثراً بأوجهه الثلاثة (أمين المستودع
          // الافتراضي: «بلا نقود باتاً» — تقارير المخزون والحركة حصراً).
          if (_canSeeFinancials) ...[
            _reportsSectionHeader(context, S.financialStatementsTitle),
            ListTile(
              leading: const Icon(Icons.balance_outlined),
              title:  Text(S.trialBalanceTitle),
              subtitle:  Text(
                  S.trialBalanceDesc),
              onTap: () => _open(context, _TrialBalanceView(db: widget.db)),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title:  Text(S.incomeStatementTitle),
              subtitle:  Text(
                  S.incomeStatementDesc),
              onTap: () =>
                  _open(context, IncomeStatementView(db: widget.db)),
            ),
            ListTile(
              leading: const Icon(Icons.balance_outlined),
              title:  Text(S.balanceSheetTitle),
              subtitle:  Text(
                  S.balanceSheetDesc),
              onTap: () =>
                  _open(context, BalanceSheetView(db: widget.db)),
            ),
          ],
          // س387 (الدفعة الآلية للصلاحيات 4/4 — RS-1): قسم «الدفاتر
          // والمطابقة» كله خلف البوابة المالية — دفتر اليومية ومطابقة
          // دفتر المخزون بنص البند (ميزان المراجعة يعطي مجاميع
          // الإيرادات والمصروفات حساباً حساباً فكان الفصل يتجاوز بنقرة)،
          // وكشف الضريبة بامتداد مبدأ س367 «كل ما فيه نقود»: كشفه
          // يجمع قواعد الضريبة ومجاميعها ورصيد مركزها (215) بالدفتر.
          // فمن لا يملك reports.financials لا يرى للقسم أثراً أصلاً.
          if (_canSeeFinancials) ...[
            _reportsSectionHeader(context, S.booksMatchingTitle),
            // س-152/D-150 (دفعة 15): دفتر اليومية — قيود المرحّل
            // بترتيب الزمن بأسطرها بفلاتر المدى والدفتر.
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title:  Text(S.journalBookTitle),
              subtitle:  Text(
                  S.journalBookDesc),
              onTap: () => _open(context, _JournalBookView(db: widget.db)),
            ),
            // الدفعة 31 (ثامنة م2): ربط المخزون بالدفتر بصرياً — ثابت
            // المطابقة D-067/F-178 معروض بالأرقام لا كلاماً (07 §3.1).
            ListTile(
              leading: const Icon(Icons.rule_outlined),
              title:  Text(S.stockLedgerMatchTitle),
              subtitle:  Text(
                  S.stockLedgerMatchDesc),
              onTap: () =>
                  _open(context, LedgerReconView(db: widget.db)),
            ),
            // س304 (الموجة 6 الدفعة 3/ب — D-314): كشف الضريبة — تفصيل
            // النسب بأنواع المستندات ومركز الحساب الرئيسي الواحد
            // «الضريبة المستحقة» (215) مطابقاً رصيد الدفتر.
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title:  Text(S.taxStatementTitle),
              subtitle:  Text(S.taxStatementDesc),
              onTap: () => _open(context, _TaxStatementView(db: widget.db)),
            ),
          ],
          // س367: قسم الصناديق والذمم كله خلف البوابة ذاتها — فيه
          // النقود كلها (أرصدة الصناديق والذمم وأعمارها ومراكز العملات)
          // فلا يدخل من لا يملك «التقارير المالية».
          if (_canSeeFinancials) ...[
            _reportsSectionHeader(context, S.boxesAndReceivablesTitle),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title:  Text(S.boxesReportTitle),
              subtitle:  Text(
                  S.boxesReportDesc),
              onTap: () => _open(context, _CashBoxesView(db: widget.db)),
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title:  Text(S.receivablesPayablesTitle),
              subtitle:  Text(S.receivablesPayablesDesc),
              onTap: () => _open(context, _ReceivablesPayablesView(db: widget.db)),
            ),
            // س-151/D-149 (دفعة 15): أعمار الذمم — قراءة خالصة فوق
            // الفواتير المفتوحة والمصالحة المنجزة سلفاً بفوهج قابلة للتهيئة.
            ListTile(
              leading: const Icon(Icons.hourglass_bottom),
              title:  Text(S.agingTitle),
              subtitle:  Text(
                  S.agingDesc),
              onTap: () => _open(context, _AgingView(db: widget.db)),
            ),
            // الدفعة 34 (F-124، D-194): مراكز العملات — كل عملة حية
            // بصناديقها وفواتيرها المفتوحة ومكافئها الأساسي المخزن.
            ListTile(
              leading: const Icon(Icons.currency_exchange),
              title:  Text(S.currencyCentersTitle),
              subtitle:  Text(
                  S.currencyCentersDesc),
              onTap: () => _open(context, _CurrencyPositionsView(db: widget.db)),
            ),
          ],
          _reportsSectionHeader(context, S.stockAndMovementTitle),
          ListTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title:  Text(S.stockReportTitle),
            subtitle:  Text(
                S.stockReportDesc),
            onTap: () => _open(context, InventoryView(db: widget.db)),
          ),
          ListTile(
            leading: const Icon(Icons.trending_up),
            title:  Text(S.itemSalesMovementTitle),
            subtitle:  Text(S.itemSalesMovementDesc),
            onTap: () =>
                _open(context, MovementView(db: widget.db, sales: true)),
          ),
          ListTile(
            leading: const Icon(Icons.shopping_cart_outlined),
            title:  Text(S.purchasesReportTitle),
            subtitle:  Text(
                S.purchasesReportDesc),
            onTap: () =>
                _open(context, MovementView(db: widget.db, sales: false)),
          ),
          _reportsSectionHeader(context, S.managementTitle),
          ListTile(
            leading: const Icon(Icons.lock_clock_outlined),
            title:  Text(S.periodsClosingTitle),
            subtitle:  Text(
                S.periodsClosingDesc),
            // س387 (الدفعة الآلية للصلاحيات 4/4 — RS-2أ): بلاطة الفترات
            // والإقفال كانت تفتح شاشتها بلا فحص من أي داخل لشاشة
            // التقارير — فصارت ببوابة وحدة وجهتها التي حكمت مسار
            // المتابعات قبله (س384/FU-A).
            // س408 (ج-1 — PE-1 بقرار المالك «باب مستقل»): صار فتحُها
            // ببابه المستقل حارسَين معاً — وحدة التقارير وبوابة
            // «الفترات والإقفال» (kPeriodsGateKey) فالمحاسب يرى
            // التقارير بلا إقفال فترة.
            onTap: () => pushGatedSubGateScreen(context,
                db: widget.db,
                moduleKey: 'reports',
                subGateKey: kPeriodsGateKey,
                builder: (_) => PeriodsScreen(db: widget.db)),
          ),
        ],
      ),
    );
  }
}

/// عرض الحالة الجارية للقراءة — مؤشر انتظار بلا وعد مبكر (نمط الشاشات).
Widget _reportWait() => const Center(child: CircularProgressIndicator());

/// شريط «لا شيء بعد» الموحد — رسالة لا صمت (F-162 روحاً).
Widget _reportEmpty(String message) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );

/// قراءة بايتات صورة صنف للمطبوع — الغائب/الفاسد null فالنائب مكانه
/// (س-125) ولا يكسر الطباعة أبداً.
Future<Uint8List?> loadReportImageBytes(String? relativePath) async {
  final abs = ItemImagesStore.resolve(relativePath);
  if (abs == null || !File(abs).existsSync()) return null;
  try {
    return await File(abs).readAsBytes();
  } catch (_) {
    return null;
  }
}

/// مشاركة التقرير بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب —
/// D-311/D-313 بكلمتي المالك «التصدير كلاهما» و«الخيارات الثلاثة
/// pdf و csv واكسل»): طباعة التقارير (D-016) وتصدير CSV (F-166)
/// دخلا مسار المشاركة — الصيغ الثلاث دائماً (PDF القائم لا يُحذف
/// بنص القرار حرفاً وCSV وأكسل XLSX) فوجهة التنزيل/الحفظ (D-258)
/// — والثلاث صورٌ واحدة لعرضٍ واحد بعرف F-166: العنوان ففراغ فترويسة
/// فصفوف فتذييل، والفشل رسالة عربية لا صمت بمسار المشاركة ذاته.
///
/// **ونطاق التقارير بصدقها — القرار الهندسي الفرعي المعروض مع
/// الدفعة (عرف وثيقة 17 §6-4)**: هذا المساعد للتقرير بلا مدى ولا
/// فلتر — مستندٌ واحد نطاقُه ذاته فلا خطوة نطاق (لا خيارات كاذبة
/// على ما لا نطاق فيه — عرف المستند الواحد بس301)؛ وللتقارير ذات
/// المدى/الفلتر (اليومية والدخل والميزانية والحركة والذمم والأعمار)
/// خطوة نطاقها باثنتيهما الصادقتين في مواضعها — (ج) كل السجلات من
/// البداية ف(ب) نتيجة الفلاتر والمدى الحالية — وأما (أ) «المعروض
/// حالياً» فجداول التقارير (م07) تعرض نتيجتها كاملة بلا تدريج عرض
/// (كقائمة الأرشيف بس301) فهي عين (ب) بلا فرق قاطعاً — فسقطت عن
/// التقارير بصدق لا صمتاً (الخيارات الكاذبة محظورة).
Future<void> _shareReportDoc(
  BuildContext context, {
  required DiqqahDatabase db,
  required String title,
  required List<String> columns,
  required List<List<String>> rows,
  // ن-45 (س322): مواضع الأعمدة النصية الحرة — تعطيل بادئات المعادلات
  // في CSV حصراً (أسماء الحسابات والأطراف والصناديق والصنوف حرة).
  List<bool>? textColumns,
  List<(String, String)> footer = const [],
  List<(String, String)> headerPairs = const [],

  /// ن-91 (م10): عمود العملة المستقل بتصدير CSV وأكسل عند طلبه —
  /// كود الأساسية بصف أخير والأرقام أرقام الشاشة حرفاً (F-166)
  /// فلا يُنقض القرار: الحل المأمور بالسجل المؤقت بعينه — والمطبوع
  /// والمعروض كما كانا بلا عمود زائد.
  bool withCurrencyColumn = false,

  /// وسائط PDF المتأخرة (س-128/D-123): تُقرأ حصراً حين يُختار PDF
  /// — لا قبله بلا سبب — وتُقرأ حصراً بمفتاح مفعّل (الافتراضي معطل
  /// فلا قراءة ملفات أبداً) — عين كسل الطباعة القائم حرفاً.
  Future<(List<Uint8List?>?, List<String>?)> Function()? pdfRowMedia,
}) {
  return showDiqqahShareFlow(
    context,
    db: db,
    pdfName: '$title.pdf',
    csvName: '$title.csv',
    excelName: '$title.xlsx',
    logContext: 'report.share',
    buildPdf: (_) async {
      List<Uint8List?>? rowImages;
      List<String>? rowLetters;
      if (pdfRowMedia != null) {
        (rowImages, rowLetters) = await pdfRowMedia();
      }
      return buildDocumentPdf(
        db: db,
        title: title,
        headerPairs: headerPairs,
        columns: columns,
        rows: rows,
        footerPairs: footer,
        rowLeadingImages: rowImages,
        rowPlaceholderLetters: rowLetters,
        format: resolvePageFormat(docKind: 'report'),
      );
    },
    buildCsv: (_, csvSeparator) => Future(() async {
      // ن-91 (م10): الفاصل المختار من الإعدادات — وبطلبه عمودُ العملة
      // المستقل (كود الأساسية) والأرقام أرقام الشاشة حرفاً (F-166).
      if (!withCurrencyColumn) {
        return buildCsvSnapshot(
          title: title,
          columns: columns,
          textColumns: textColumns,
          rows: rows,
          footer: footer,
          separator: csvSeparator,
        );
      }
      final baseCode = await db.baseCurrencyCode();
      return buildCsvSnapshot(
        title: title,
        columns: [...columns, S.currencyColumnLabel],
        textColumns:
            textColumns == null || textColumns.length != columns.length
                ? textColumns
                : [...textColumns, false],
        rows: [for (final row in rows) [...row, baseCode ?? '—']],
        footer: footer,
        separator: csvSeparator,
      );
    }),
    buildExcel: (_) => Future(() async {
      // ن-91 (م10): أكسل بصورة الملف ذاته — عمود العملة معه عند طلبه.
      if (!withCurrencyColumn) {
        return buildXlsxSnapshot(
          title: title,
          columns: columns,
          rows: rows,
          footer: footer,
        );
      }
      final baseCode = await db.baseCurrencyCode();
      return buildXlsxSnapshot(
        title: title,
        columns: [...columns, S.currencyColumnLabel],
        rows: [for (final row in rows) [...row, baseCode ?? '—']],
        footer: footer,
      );
    }),
  );
}

/// زر مشاركة التقرير الواحد (الموجة 6 الدفعة 2/ب — D-257/D-258/D-313):
/// الصيغ الثلاث خلف أيقونة واحدة بالطرف البصري للتقرير — فالزران
/// المستقلان (طباعة/PDF وتصدير CSV) دخلا مسار المشاركة كما دخلا
/// بأرشيف الفواتير بس244/س301 (أيقونة لا نص — والبطاقة بلا أعمدة
/// دائمة) — وظهر دائماً لا يختفي بالتمرير (بقاء عرف الدفعة 20).
class _ReportShareButton extends StatelessWidget {
  final VoidCallback onShare;

  const _ReportShareButton({required this.onShare});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: IconButton(
            tooltip: S.shareAction,
            icon: const Icon(Icons.ios_share),
            onPressed: onShare,
          ),
        ),
      );
}

/// ميزان المراجعة (س-71/س-80): المجمعان يُعرضان كما هما فلا يُطمَر خلل
/// ولو كان مستحيلاً — والرصيد باتجاهه الطبيعي والعكسي يظهر كما هو.
///
/// س-146 (D-137، دفعة 13): النقر على الحساب يفتح كشف حسابه — «دفتر
/// الأستاذ» بقيوده بترتيب الزمن ورصيده التراكمي، ومجموعه يطابق صف
/// الميزان حصراً — بمبدأ س-143 «كل اسم يصير مدخلاً».
class _TrialBalanceView extends StatelessWidget {
  final DiqqahDatabase db;

  const _TrialBalanceView({required this.db});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.trialBalanceTitle)),
      body: FutureBuilder<TrialBalanceReport>(
        future: db.trialBalanceReport(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final report = snapshot.data!;
          // أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 — الدفعة
          // 20): تجميع واحد فلا انحراف بين ما يُرى وما يُطبع وما يُصدَّر.
          final  docColumns = [S.accountLabel, S.debitLabel, S.creditLabel, S.balanceLabel];
          final docRows = [
            for (final row in report.rows)
              [
                // R-3 (م10): صف «حسابات مجهولة» بلسانه المسمّى بعدده —
                // لا تخطياً صامتاً — والميزان يصدّق بمجاميعه كاملة.
                row.isUnknownAccounts
                    ? S.trialBalanceUnknownAccounts(
                        row.unknownAccountsCount)
                    : '${row.account!.code} ${row.account!.name}',
                formatMinorAmount(row.debitSumMinor),
                formatMinorAmount(row.creditSumMinor),
                formatMinorAmount(row.balanceMinor),
              ],
          ];
          final docFooter = <(String, String)>[
            (S.totalDebit, formatMinorAmount(report.totalDebitMinor)),
            (S.totalCredit, formatMinorAmount(report.totalCreditMinor)),
            (
              S.statusLabel,
              report.isBalanced
                  ? S.trialBalanced
                  : S.trialNotBalanced,
            ),
          ];
          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        S.totalsDebitCredit(formatMinorAmount(report.totalDebitMinor), formatMinorAmount(report.totalCreditMinor)),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report.isBalanced
                            ? S.trialBalancedFull
                            : S.trialNotBalanced,
                        style: TextStyle(
                          color: report.isBalanced
                              ? diqqahLanesOf(context).positive.fg
                              : Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    _ReportShareButton(
                      onShare: () => _shareReportDoc(
                        context,
                        db: db,
                        title: S.trialBalanceTitle,
                        columns: docColumns,
                        rows: docRows,
                        // ن-45 (س322): الحساب (0) نص حر.
                        textColumns: const [true, false, false, false],
                        footer: docFooter,
                        // ن-91 (م10): عمود العملة المستقل بتصدير CSV.
                        withCurrencyColumn: true,
                      ),
                    ),
                    // م07 جداول التقارير (س205): صفوف الميزان أعمدةً
                    // بترويسة منسجمة — وخلاياها سلاسل صفوف المستند ذاتها
                    // (عرف F-166) ونقر الصف بعرفه القائم (س-146).
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          DiqqahReportTable(
                            columns: docColumns,
                            rows: docRows,
                            numericColumns: const {1, 2, 3},
                            onRowTap: (index) {
                              final row = report.rows[index];
                              // R-3 (م10): المجهولة بلا كشف حساب — إفصاح
                              // لا سكوتاً ولا طريق مسدوداً.
                              if (row.isUnknownAccounts) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text(S.trialBalanceUnknownNoStatement),
                                  ),
                                );
                                return;
                              }
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AccountStatementScreen(
                                      db: db, accountId: row.account!.id),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// تقرير الصناديق (س-72/س-81): الصندوق المعطل بشارة «معطل» ولا يُخفى —
/// الصدق أولاً.
class _CashBoxesView extends StatelessWidget {
  final DiqqahDatabase db;

  const _CashBoxesView({required this.db});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.boxesReportTitle)),
      body: FutureBuilder<List<CashBoxReportRow>>(
        future: db.cashBoxesReport(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final rows = snapshot.data!;
          if (rows.isEmpty) {
            return _reportEmpty(S.noBoxesYet);
          }
          // أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 — الدفعة 20).
          final  docColumns = [
            S.boxLabel, S.accountLabel, S.currencyLabel, S.statusLabel, S.balanceLabel
          ];
          final docRows = [
            for (final box in rows)
              [
                box.name,
                box.accountCode,
                box.currencyCode,
                box.isActive ? S.activeLabel : S.inactiveLabel,
                formatMinorAmount(box.balanceBaseMinor),
              ],
          ];
          return Column(
            children: [
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: db,
                  title: S.boxesReportTitle,
                  columns: docColumns,
                  rows: docRows,
                  // ن-45 (س322): اسم الصندوق (0) نص حر.
                  textColumns: const [true, false, false, false, false],
                  // ن-91 (م10): عمود العملة المستقل بتصدير CSV.
                  withCurrencyColumn: true,
                ),
              ),
              // م07 (س205): صفوف الصناديق أعمدةً — وخلاياها سلاسل
              // صفوف المستند ذاتها (عرف F-166) فالحالة ظاهرة بعمودها.
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    DiqqahReportTable(
                      columns: docColumns,
                      rows: docRows,
                      numericColumns: const {4},
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// تقرير الذمم (س-73/س-81): الاتجاهان كما يفهمهما صاحب المنشأة — والصفر
/// لا ذمة فلا صف.
///
/// س-136 (D-130، دفعة 11): خيار «حسب النوع» أعلى التقرير بلفظ المالك
/// «في التقارير التي فيها أكثر من نوع يجب أن يوجد خيار: حسب النوع،
/// مثال على ذلك تقرير الذمم المدينة والدائنة، فأنا أريد المدينة ثم
/// الدائنة» — الكل بترتيب المدينة ثم الدائنة، والفلتر عرضٌ فوق القراءة
/// القائمة ذاتها فلا تغيير في القراءة ولا أرقامها. والقاعدة العامة
/// الموثقة: **كل تقرير فيه أكثر من نوع له خيار «حسب النوع»**.
class _ReceivablesPayablesView extends StatefulWidget {
  final DiqqahDatabase db;

  const _ReceivablesPayablesView({required this.db});

  @override
  State<_ReceivablesPayablesView> createState() =>
      _ReceivablesPayablesViewState();
}

class _ReceivablesPayablesViewState extends State<_ReceivablesPayablesView> {
  /// س375 (دفعة الصقل 8): القراءة قابلة للتجديد — عودة التفرّع من
  /// صفوفها (تعديل بطاقة الطرف) تجددها فلا تبقى الأسماء القديمة
  /// ثابتة (إظهار الواقع F-016).
  late Future<List<ReceivablesPayablesRow>> _data;

  @override
  void initState() {
    super.initState();
    _data = _read();
  }

  Future<List<ReceivablesPayablesRow>> _read() => dqLogged(
      widget.db, 'report.receivables',
      () => widget.db.receivablesPayablesReport());

  Future<void> _reload() async =>
      // جسم الكتلة يعيد فراغاً — سهم يعيد المستقبل يرمي تأكيد
      // setState (درس س375) فيبتلعه التقاط الورقة بصمتاً.
      setState(() {
        _data = _read();
      });

  /// قيمة الفلتر: null = الكل، true = مدينة (هم يدينون لنا)،
  /// false = دائنة (نحن مدينون لهم).
  bool? _kind;

  /// مشاركة الذمم بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب —
  /// D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين لهذا السطح ذي الفلتر: (ج) كل السجلات من البداية —
  /// الكل بلا فلتر النوع بترتيب المدينة ثم الدائنة (عين ترتيب «الكل»
  /// القائم) — ف(ب) نتيجة الفلاتر الحالية — عين الصفوف المعروضة
  /// (فلتر النوع الجاري) — والاسم على قاعدة السطح والفعنوان داخل
  /// المستند بلسان نطاقه (الملف يُسمّى قبل اختيار النطاق بطبيعة
  /// المسار فاسم السطح أصدق ثابت).
  Future<void> _share(List<ReceivablesPayablesRow> all) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${S.receivablesPayablesTitle}.pdf',
      csvName: '${S.receivablesPayablesTitle}.csv',
      excelName: '${S.receivablesPayablesTitle}.xlsx',
      logContext: 'report.receivables_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) => buildDocumentPdf(
        db: widget.db,
        title: _scopedTitle(scope),
        headerPairs: const [],
        columns: _docColumns,
        rows: _scopedDocRows(scope, all),
        footerPairs: const [],
        format: resolvePageFormat(docKind: 'report'),
      ),
      buildCsv: (scope, csvSeparator) => Future(() async {
        // ن-91 (م10): الفاصل من الإعدادات + عمود العملة المستقل
        // (كود الأساسية) — والأرقام أرقام الشاشة حرفاً (F-166).
        final baseCode = await widget.db.baseCurrencyCode();
        return buildCsvSnapshot(
          title: _scopedTitle(scope),
          columns: [..._docColumns, S.currencyColumnLabel],
          // ن-45 (س322): الطرف (0) عمود اسم حر — والعملة (3) نص.
          textColumns: const [true, false, false, false],
          rows: [
            for (final row in _scopedDocRows(scope, all))
              [...row, baseCode ?? '—'],
          ],
          separator: csvSeparator,
        );
      }),
      buildExcel: (scope) => Future(() async {
        // ن-91 (م10): أكسل بصورة الملف ذاتها — عمود العملة معه.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildXlsxSnapshot(
          title: _scopedTitle(scope),
          columns: [..._docColumns, S.currencyColumnLabel],
          rows: [
            for (final row in _scopedDocRows(scope, all))
              [...row, baseCode ?? '—'],
          ],
        );
      }),
    );
  }

  /// أعمدة المستند الموحدة للنطاقين — عين أعمدة العرض القائمة.
  static List<String> get _docColumns => [
    S.partyLabel,
    S.directionLabel,
    S.amountLabel,
  ];

  /// عنوان المستند بلسان نطاقه — (ج) عنوان التقرير الكامل ف(ب) لسان
  /// الفلتر الجاري (عين لسان الطباعة القائم حرفاً).
  String _scopedTitle(DiqqahShareScope scope) =>
      scope == DiqqahShareScope.allRecords
          ? S.receivablesPayablesTitle
          : (_kind == null
              ? S.receivablesPayablesTitle
              : (_kind! ? S.receivablesSide : S.payablesSide));

  /// صفوف المستند بالنطاق — (ج) الكل بترتيب المدينة ثم الدائنة ف(ب)
  /// الصفوف المعروضة القائمة حرفاً (عرف F-166: صورة العرض ذاتها —
  /// والفلتر الغائب («الكل») يعرض الكل المرتّب عين الترتيب القائم).
  List<List<String>> _scopedDocRows(
      DiqqahShareScope scope, List<ReceivablesPayablesRow> all) {
    final scoped = scope == DiqqahShareScope.allRecords || _kind == null
        ? [
            ...all.where((r) =>
                r.direction == PartyBalanceDirection.theyOweUs),
            ...all.where((r) =>
                r.direction != PartyBalanceDirection.theyOweUs),
          ]
        : [
            for (final r in all)
              if ((r.direction == PartyBalanceDirection.theyOweUs) ==
                  _kind)
                r,
          ];
    return [
      for (final row in scoped)
        [
          row.partyName,
          row.direction == PartyBalanceDirection.theyOweUs
              ? S.theyOweUs
              : S.weOweThem,
          formatMinorAmount(row.amountMinor),
        ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.receivablesPayablesTitle)),
      body: FutureBuilder<List<ReceivablesPayablesRow>>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
            return Center(
                child: Text(dqLoadErrorText(
                    snapshot.error!, S.receivablesPayablesTitle)));
          }
          if (!snapshot.hasData) return _reportWait();
          final all = snapshot.data!;
          if (all.isEmpty) {
            return _reportEmpty(S.noReceivables);
          }
          // الترتيب الافتراضي بلفظ المالك: المدينة ثم الدائنة — وكل
          // مجموعة بأسمائها.
          List<ReceivablesPayablesRow> rows;
          if (_kind == null) {
            rows = [
              ...all.where((r) =>
                  r.direction == PartyBalanceDirection.theyOweUs),
              ...all.where((r) =>
                  r.direction != PartyBalanceDirection.theyOweUs),
            ];
          } else {
            rows = [
              for (final r in all)
                if ((r.direction == PartyBalanceDirection.theyOweUs) ==
                    _kind)
                  r,
            ];
          }
          // أجزاء المستند مشتركة بين العرض والمشاركة (F-166 — الدفعة
          // 20): صفوف الفلتر المعروضة ذاتها لا إعادة قراءة ولا حساب —
          // ولسان الفلتر بنطاقه لمستند المشاركة من _scopedTitle.
          final  docColumns = [S.partyLabel, S.directionLabel, S.amountLabel];
          final docRows = [
            for (final row in rows)
              [
                row.partyName,
                row.direction == PartyBalanceDirection.theyOweUs
                    ? S.theyOweUs
                    : S.weOweThem,
                formatMinorAmount(row.amountMinor),
              ],
          ];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<bool>(
                        initialValue: _kind,
                        decoration:
                             InputDecoration(labelText: S.byTypeLabel),
                        items:  [
                          DropdownMenuItem<bool>(
                              value: null, child: Text(S.allLabel)),
                          DropdownMenuItem<bool>(
                              value: true,
                              child: Text(S.receivableTypeSide)),
                          DropdownMenuItem<bool>(
                              value: false,
                              child: Text(S.payableTypeSide)),
                        ],
                        onChanged: (value) =>
                            setState(() => _kind = value),
                      ),
                    ),
                  ],
                ),
              ),
              // الموجة 6 الدفعة 2/ب: شريط الزر الواحد سطرٌ مستقل
              // أسفل الفلاتر — أيقونة المشاركة لا تضيق القائمة المنسدلة
              // تحت حدّها الأدنى (بقاء درس جولة 182 بقانونه).
              _ReportShareButton(
                onShare: () => _share(all),
              ),
              Expanded(
                child: rows.isEmpty
                    ? _reportEmpty(S.noReceivablesOfType)
                    // م07 (س205): صفوف الذمم أعمدةً — الطرف والاتجاه
                    // والمبلغ بعمودها، ونقر الصف بعرفه القائم (س-147).
                    : ListView(
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          DiqqahReportTable(
                            columns: docColumns,
                            rows: docRows,
                            numericColumns: const {2},
                            onRowTap: (index) => showPartySheet(
                                context,
                                widget.db,
                                rows[index].partyId,
                                rows[index].partyName,
                                // س375: العودة من الورقة تجدد القراءة.
                                onEdited: _reload),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// تقرير أعمار الذمم (س-151/D-149 — دفعة 15): كل طرف بمبلغه المفتوح
/// موزعاً على فهرات التأخر — قراءة خالصة فوق محرك المصالحة المنجز
/// (D-140 روحاً من س46) بلا ترحيلة ولا حساب جديد.
///
/// الفوهج إعدادات لا كود (قرار الدراسة): قوائم جاهزة بقائمة منسدلة
/// محفوظة بمخزن الخيارات (نمط D-123)، والافتراض 30/60/90/120.
/// والفلتر «حسب النوع» بقاعدة D-130 الموثقة: الكل بترتيب المدينة ثم
/// الدائنة — وكل اسم يصير مدخلاً (D-135): النقر على الطرف يعرض
/// فواتيره المفتوحة بأيام تأخرها.
class _AgingView extends StatefulWidget {
  final DiqqahDatabase db;

  const _AgingView({required this.db});

  @override
  State<_AgingView> createState() => _AgingViewState();
}

class _AgingViewState extends State<_AgingView> {
  /// فلتر النوع بقاعدة D-130 — null الكل، sale مدينة، purchase دائنة.
  String? _kind;

  Future<AgingReport>? _future;

  static final  Map<String, String> _kindLabels = {
    'sale': S.receivableFromSales,
    'purchase': S.payableFromPurchases,
  };

  @override
  void initState() {
    super.initState();
    agingPresetIndex.addListener(_onPrefs);
    _reload();
  }

  @override
  void dispose() {
    agingPresetIndex.removeListener(_onPrefs);
    super.dispose();
  }

  /// تغيّر مخزن الفوهج يعيد القراءة بالقائمة الجديدة (درس السرد
  /// الكسول: المستقبل يُنشأ بأمر صريح هنا لا في build).
  void _onPrefs() {
    if (!mounted) return;
    _reload();
  }

  void _reload() {
    setState(() {
      _future = dqLogged(
          widget.db,
          'report.aging',
          () => widget.db.agingReport(
                thresholds: agingThresholds,
                kindStorageValue: _kind,
              ));
    });
  }

  String get _kindLabel => _kind == null
      ? S.agingTitle
      : S.agingOf(_kindLabels[_kind]!);

  /// لسان صف الطرف — الفوهج غير الصفرية حصراً فلا صمت ولا ضجيج.
  /// (س205: حُذف بتحويل صفوف الأعمار للجدول الموحد م07 — خلايا الجدول
  /// سلاسل صفوف المستند ذاتها فلا لساناً ملموماً بالعرض.)

  /// أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 — الدفعة 20):
  /// تجميع واحد لصفوف العرض فما يُصدَّر هو المعروض حرفاً لا إعادة حساب.
  List<String> _agingColumns(AgingReport report) => [
        S.partyLabel,
        S.directionLabel,
        ...report.bucketLabels,
        S.totalLabel,
      ];

  List<List<String>> _agingRows(AgingReport report) => [
        for (final party in report.parties)
          [
            party.partyName,
            party.theyOweUs ? S.theyOweUs : S.weOweThem,
            for (final amount in party.bucketMinor)
              amount == 0 ? '—' : formatMinorAmount(amount),
            formatMinorAmount(party.totalMinor),
          ],
      ];

  List<(String, String)> _agingFooter(AgingReport report) => [
        for (var i = 0; i < report.bucketLabels.length; i++)
          if (report.bucketTotalsMinor[i] > 0)
            (
              report.bucketLabels[i],
              formatMinorAmount(report.bucketTotalsMinor[i]),
            ),
        (S.totalLabel, formatMinorAmount(report.totalMinor)),
      ];

  /// مشاركة الأعمار بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب —
  /// D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين: (ج) كل السجلات من البداية — قراءة جديدة بلا فلتر
  /// النوع (أعمار البيع والشراء معاً) — ف(ب) نتيجة الفلتر الحالي —
  /// عين التقرير المعروض حرفاً — وفوهج الأعمار إعداداتٌ بنيوية التقرير
  /// لا فلترٌ فتبقى بالنطاقين (قرار الدراسة الموثق: الفوهج إعدادات
  /// لا كود) — وفترات الأعمار تُلحق تذييل CSV وأكسل كي لا يضيع سياق
  /// القياس عن المستورد (بقاء عرف F-166 القائم).
  Future<void> _share(AgingReport report) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${S.agingTitle}.pdf',
      csvName: '${S.agingTitle}.csv',
      excelName: '${S.agingTitle}.xlsx',
      logContext: 'report.aging_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) async {
        final scoped = await _scopedReport(scope, report);
        return buildDocumentPdf(
          db: widget.db,
          title: _scopedTitle(scope),
          headerPairs: [
            (S.agingPeriods, agingPresetLabel(scoped.thresholds)),
          ],
          columns: _agingColumns(scoped),
          rows: _agingRows(scoped),
          footerPairs: _agingFooter(scoped),
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _scopedReport(scope, report);
        // ن-91 (م10): الفاصل من الإعدادات + عمود العملة المستقل.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildCsvSnapshot(
          title: _scopedTitle(scope),
          columns: [..._agingColumns(scoped), S.currencyColumnLabel],
          // ن-45 (س322): الطرف (0) حر والبقية اتجاه وفوهج ومجاميع.
          textColumns: [
            true,
            false,
            ...List<bool>.filled(scoped.thresholds.length + 2, false),
          ],
          rows: [
            for (final row in _agingRows(scoped)) [...row, baseCode ?? '—'],
          ],
          footer: [
            (S.agingPeriods, agingPresetLabel(scoped.thresholds)),
            ..._agingFooter(scoped),
          ],
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _scopedReport(scope, report);
        return buildXlsxSnapshot(
          title: _scopedTitle(scope),
          columns: _agingColumns(scoped),
          rows: _agingRows(scoped),
          footer: [
            (S.agingPeriods, agingPresetLabel(scoped.thresholds)),
            ..._agingFooter(scoped),
          ],
        );
      },
    );
  }

  /// تقرير الأعمار بالنطاق — (ج) قراءة جديدة بلا فلتر النوع ف(ب) عين
  /// التقرير المعروض القائم حرفاً (عرف F-166: صورة العرض ذاتها).
  Future<AgingReport> _scopedReport(
      DiqqahShareScope scope, AgingReport current) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return widget.db.agingReport(
          thresholds: agingThresholds,
          kindStorageValue: null,
        );
      case DiqqahShareScope.filtered:
      case DiqqahShareScope.displayed:
        return current;
    }
  }

  /// عنوان المستند بلسان نطاقه — (ج) عنوان التقرير الكامل ف(ب) لسان
  /// الفلتر الجاري (عين لسان الطباعة القائم حرفاً).
  String _scopedTitle(DiqqahShareScope scope) =>
      scope == DiqqahShareScope.allRecords ? S.agingTitle : _kindLabel;

  /// س-135/D-135: اسم الطرف مدخل — الورقة تعرض فواتيره المفتوحة
  /// بأيام تأخرها فتُعرف الذمة تفصيلاً لا إجمالاً فقط.
  void _showPartyInvoices(AgingPartyRow party) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(party.partyName),
              subtitle: Text(party.theyOweUs
                  ? S.theyOweUsOpen
                  : S.weOweThemOpen),
            ),
            for (final inv in party.invoices)
              ListTile(
                title: Text(S.invoiceNumber(inv.number)),
                subtitle: Text(
                    S.dueDateWith(inv.dueDate ?? inv.invoiceDate, inv.daysOver < 0
                        ? S.notDue
                        : inv.daysOver == 0
                            ? S.dueToday
                            : S.overdueDays(inv.daysOver))),
                trailing: Text(formatMinorAmount(inv.remainingBaseMinor)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.agingTitle)),
      body: FutureBuilder<AgingReport>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
            return Center(
                child: Text(dqLoadErrorText(snapshot.error!, S.agingTitle)));
          }
          if (!snapshot.hasData) return _reportWait();
          final report = snapshot.data!;
          if (report.parties.isEmpty) {
            return _reportEmpty(S.noOpenReceivables);
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _kind,
                        decoration:
                             InputDecoration(labelText: S.byTypeLabel),
                        items:  [
                          DropdownMenuItem<String>(
                              value: null, child: Text(S.allLabel)),
                          DropdownMenuItem<String>(
                              value: 'sale', child: Text(S.receivableLabel)),
                          DropdownMenuItem<String>(
                              value: 'purchase', child: Text(S.payableLabel)),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _kind = value;
                            _reload();
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: agingPresetIndex.value,
                        decoration:  InputDecoration(
                            labelText: S.agingPeriods),
                        items: [
                          for (var i = 0;
                              i < kAgingBucketPresets.length;
                              i++)
                            DropdownMenuItem<int>(
                                value: i,
                                child: Text(
                                    agingPresetLabel(kAgingBucketPresets[i]))),
                        ],
                        // الفوهج إعدادات لا كود (قرار الدراسة) —
                        // الاختيار يُحفظ فيبقى لعجله، والمستمع
                        // يعيد القراءة بالقائمة الجديدة.
                        onChanged: (value) {
                          if (value == null) return;
                          saveAgingPreset(value);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              // F-166 (الدفعة 20) ثم الموجة 6 الدفعة 2/ب: زر المشاركة
              // الواحد سطرٌ مستقل أسفل الفلاتر — لا يضيق قائمتي الفلتر
              // تحت حدّهما الأدنى (بقاء درس جولة 182 بقانونه).
              _ReportShareButton(
                onShare: () => _share(report),
              ),
              Card(
                margin: const EdgeInsets.all(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    S.totalOf(formatMinorAmount(report.totalMinor)),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              // م07 (س205): صفوف الأعمار جدولاً بفوهجه كاملةً كما
              // تُطبع وتُصدَّر (عرف F-166) والصفر بشرطته «—»، ونقر
              // الصف بعرفه القائم (D-135).
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    DiqqahReportTable(
                      columns: _agingColumns(report),
                      rows: _agingRows(report),
                      numericColumns: {
                        for (var i = 2;
                            i < _agingColumns(report).length;
                            i++)
                          i,
                      },
                      onRowTap: (index) =>
                          _showPartyInvoices(report.parties[index]),
                      // س225 (الإجماليات بخط مزدوج المحاسبي داخل الجدول):
                      // فوهد الأعمار المجمعة أسفل الجدول — البيانات نفسها
                      // المطبوعة بالفقرة الزائفة (F-166) لا حساب جديد،
                      // والصفر بشرطته «—» بعرف الصفوف، والبطاقة العلوية
                      // بمجموعها البسيط باقية كما هي فلا موضع مختبر يزحزح.
                      footerRows: [
                        [
                          S.invoicesGroupTotal,
                          '',
                          for (var i = 0;
                              i < report.bucketLabels.length;
                              i++)
                            report.bucketTotalsMinor[i] == 0
                                ? '—'
                                : formatMinorAmount(
                                    report.bucketTotalsMinor[i]),
                          formatMinorAmount(report.totalMinor),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// دفتر اليومية (س-152/D-150 — دفعة 15): قيود المرحّل بترتيب الزمن
/// بأسطرها — قراءة خالصة نمط كشف الحساب (D-137) بفلاتر المدى والدفتر
/// ومجموعا الجانبين ضابط توازنهما روح F-068.
class _JournalBookView extends StatefulWidget {
  final DiqqahDatabase db;

  const _JournalBookView({required this.db});

  @override
  State<_JournalBookView> createState() => _JournalBookViewState();
}

class _JournalBookViewState extends State<_JournalBookView> {
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();

  /// فلتر الدفتر — null الكل، وإلا أحد الأنواع الخمسة (D-076).
  String? _journalKind;

  Future<JournalBookReport>? _future;

  static final  Map<String, String> _journalKindLabels = {
    'sales': S.salesLabel,
    'purchase': S.purchasesLabel,
    'cash': S.boxLabel,
    'stock': S.stockLabel,
    'general': S.generalEntry,
  };

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = dqLogged(
          widget.db,
          'report.journal',
          () => widget.db.journalBookReport(
                fromText: _from.text.trim(),
                toText: _to.text.trim(),
                journalKind: _journalKind,
              ));
    });
  }

  /// أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 — الدفعة 20).
  static List<String> get _journalColumns => [
    S.dateLabel,
    S.entryLabel,
    S.bookLabel,
    S.accountLabel,
    S.partyLabel,
    S.debitLabel,
    S.creditLabel,
  ];

  List<List<String>> _journalRows(JournalBookReport report) => [
        for (final entry in report.entries)
          for (final line in entry.lines)
            [
              entry.moveDate,
              entry.moveNumber,
              entry.journalName,
              '${line.accountCode} ${line.accountName}',
              line.partyName ?? '—',
              formatMinorAmount(line.debitMinor),
              formatMinorAmount(line.creditMinor),
            ],
      ];

  List<(String, String)> _journalFooter(JournalBookReport report) => [
        (S.totalDebit, formatMinorAmount(report.totalDebitMinor)),
        (S.totalCredit, formatMinorAmount(report.totalCreditMinor)),
        (
          S.statusLabel,
          report.isBalanced
              ? S.bothTotalsBalanced
              : S.notBalanced,
        ),
      ];

  /// مشاركة دفتر اليومية بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب
  /// — D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين: (ج) كل السجلات من البداية — قراءة جديدة بلا مدى ولا
  /// فلتر دفتر (القراءة الخالصة تقبل الوسيطين فارغين فالقيد كله من
  /// أول الزمن) — ف(ب) نتيجة المدى والفلتر الحالية — عين التقرير
  /// المعروض حرفاً — والاسم على قاعدة السطح والفعنوان للمستند
  /// واحدٌ للنطاقين (عنوان الدفتر واحد).
  Future<void> _share(JournalBookReport report) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${S.journalBookTitle}.pdf',
      csvName: '${S.journalBookTitle}.csv',
      excelName: '${S.journalBookTitle}.xlsx',
      logContext: 'report.journal_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) async {
        final scoped = await _scopedReport(scope, report);
        return buildDocumentPdf(
          db: widget.db,
          title: S.journalBookTitle,
          headerPairs: const [],
          columns: _journalColumns,
          rows: _journalRows(scoped),
          footerPairs: _journalFooter(scoped),
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _scopedReport(scope, report);
        // ن-91 (م10): الفاصل من الإعدادات + عمود العملة المستقل.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildCsvSnapshot(
          title: S.journalBookTitle,
          columns: [..._journalColumns, S.currencyColumnLabel],
          // ن-45 (س322): الدفتر (2) والحساب (3) والطرف (4) أسماء.
          textColumns: const [
            false, false, true, true, true, false, false, false,
          ],
          rows: [
            for (final row in _journalRows(scoped)) [...row, baseCode ?? '—'],
          ],
          footer: _journalFooter(scoped),
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _scopedReport(scope, report);
        return buildXlsxSnapshot(
          title: S.journalBookTitle,
          columns: _journalColumns,
          rows: _journalRows(scoped),
          footer: _journalFooter(scoped),
        );
      },
    );
  }

  /// تقرير الدفتر بالنطاق — (ج) قراءة جديدة بلا مدى ولا فلتر دفتر ف(ب)
  /// عين التقرير المعروض القائم حرفاً (عرف F-166: صورة العرض ذاتها).
  Future<JournalBookReport> _scopedReport(
      DiqqahShareScope scope, JournalBookReport current) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return widget.db.journalBookReport();
      case DiqqahShareScope.filtered:
      case DiqqahShareScope.displayed:
        return current;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.journalBookTitle)),
      body: FutureBuilder<JournalBookReport>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // المدى الفاسد يُعرض بلسان المدقق من الـFutureBuilder —
            // لا صمت ولا انهيار (D-077: المدقق حرس أول).
            // س374: ورسالة المدقق برمزها الآن (عرف س107)، وكل خطأ آخر
            // رسالة ودية برمزها — والخام للسجل بالتغليف من قبلُ.
            final e = snapshot.error!;
            return Center(
              child: Text(
                e is ReportValidationException
                    ? '${e.errors.map(describeReportValidationError).join(S.semicolonSpace)}'
                      '${dqTag(e)}'
                    : dqLoadErrorText(e, S.journalBookTitle),
              ),
            );
          }
          if (!snapshot.hasData) return _reportWait();
          final report = snapshot.data!;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Column(
                  children: [
                    // س235 (توحيد النمط بكلمة المالك): النوع منسدلة
                    // مستقلة — والمدى بشريطه الفوري الموحد أدناه.
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _journalKind,
                            decoration:
                                 InputDecoration(labelText: S.bookLabel),
                            items: [
                               DropdownMenuItem<String>(
                                  value: null, child: Text(S.allLabel)),
                              for (final e in _journalKindLabels.entries)
                                DropdownMenuItem<String>(
                                    value: e.key, child: Text(e.value)),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _journalKind = value;
                                _reload();
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // س235: شريط المدى الفوري الموحد — الخمسة وحقلا
                    // من/إلى بلا زر عرض (التطبيق الفوري بديبونس قصير).
                    DiqqahInstantRangeBar(
                        from: _from, to: _to, onReload: _reload),
                  ],
                ),
              ),
              Card(
                margin: const EdgeInsets.all(12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        S.totalsDebitCredit(formatMinorAmount(report.totalDebitMinor), formatMinorAmount(report.totalCreditMinor)),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      // الموجة 6 الدفعة 2/ب (D-257/D-258/D-313): الزران
                      // المستقلان داخل بطاقة المجاميع دخلا مسار المشاركة
                      // — أيقونة واحدة بطرف البطاقة (لا أعمدة دائمة).
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: IconButton(
                          tooltip: S.shareAction,
                          icon: const Icon(Icons.ios_share),
                          onPressed: () => _share(report),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: report.entries.isEmpty
                    ? _reportEmpty(S.noEntriesInRange)
                    : ListView(
                        // م06 (س205): الهامش التكيفي — العريض يتوسّط.
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          for (final entry in report.entries)
                            Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              child: Column(
                                children: [
                                  ListTile(
                                    title: Text(
                                        S.withEntryAndDesc(entry.moveDate, entry.moveNumber, entry.journalName)),
                                    subtitle: entry.narration == null ||
                                            entry.narration!.isEmpty
                                        ? null
                                        : Text(entry.narration!),
                                    dense: true,
                                  ),
                                  for (final line in entry.lines)
                                    ListTile(
                                      dense: true,
                                      title: Text(
                                          '${line.accountCode} ${line.accountName}'),
                                      subtitle: line.partyName == null
                                          ? null
                                          : Text(S.partyOf(line.partyName)),
                                      trailing: Text(
                                          S.debitCreditOf(formatMinorAmount(line.debitMinor), formatMinorAmount(line.creditMinor))),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// تقرير المخزون (س-74/س-82): الكمية والقيمة من السجل والمتوسط عرضاً
/// حصراً بالرسة المعتمدة.
///
/// س-128 (دفعة 10/D-118): عمود صورة في الشاشة والمطبوع — بمفتاحه
/// المستقل من الإعدادات (D-123، افتراضه معطل) والنائب البصري لمن بلا
/// صورة (س-125/D-122).
/// س-144/س-145 (دفعة 13/D-136): اسم الصنف في أي صف مدخلاً — النقر
/// يفتح ورقة الصنف — والعزل على الصنف الواحد (رصيده) عرضٌ مفلتر لا
/// حساب جديد.
/// درس السرد الموثق (علّة CI 2026-10-29 س23) بوجهه المستقبلي: المستقبل
/// يُنشأ مرة واحدة لعمر الحالة لا في build — إنشاؤه في build يعيد
/// FutureBuilder الانتظار عند كل إطار فيحلّق الجلب والتحديث بلا نهاية
/// ويحرق pumpAndSettle بمهلته الكاملة.
/// مطابقة دفتر المخزون (الدفعة 31 — ثامنة م2): ثابت المطابقة D-067/F-178
/// معروض للمالك كما هو — «متطابقة ✓» ليرى الربط عيناً، و«ميل» بأرقامه
/// إن ظهر مستحيلاً بنياً (نمط شارة الميزان F-068: الصدق لا الطمْر).
/// الصفوف بترتيب الكود والإجماليان أسفلها — والتصدير والطباعة بصفوف
/// العرض ذاتها (F-166: لا تقرير بلا زر CSV).
class LedgerReconView extends StatelessWidget {
  final DiqqahDatabase db;

  const LedgerReconView({super.key, required this.db});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.stockLedgerMatchTitle)),
      body: FutureBuilder<InventoryReconciliationReport>(
        future: db.inventoryLedgerReconciliation(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final report = snapshot.data!;
          if (report.rows.isEmpty) {
            return _reportEmpty(S.noStockMovesYet);
          }
          final  docColumns = [S.itemLabel, S.byLedgerEntries, S.byMovements, S.varianceLabel];
          final docRows = [
            for (final row in report.rows)
              [
                '${row.sku} ${row.name}',
                formatMinorAmount(row.ledgerValueMinor),
                formatMinorAmount(row.stockValueMinor),
                row.driftMinor == 0
                    ? S.matchedLabel
                    : formatMinorAmount(row.driftMinor),
              ],
          ];
          final footer = <(String, String)>[
            (S.totalByEntries, formatMinorAmount(report.ledgerTotalMinor)),
            (S.totalByMovements, formatMinorAmount(report.stockTotalMinor)),
            (S.varianceLabel, report.isMatched
                ? S.zeroLabel
                : formatMinorAmount(report.driftMinor)),
          ];
          return Column(
            children: [
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: db,
                  title: S.stockLedgerMatchTitle,
                  columns: docColumns,
                  rows: docRows,
                  // ن-45 (س322): الصنف (0) نص حر.
                  textColumns: const [true, false, false, false],
                  footer: footer,
                ),
              ),
              Card(
                margin: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                color: report.isMatched
                    // س182 (م05): حالات المطابقة من أدوار الثيم لا من
                    // أخضر/برتقالي خام — فتنصلح بالوضعين معاً.
                    ? diqqahLanesOf(context).positive.bg
                    : null,
                child: ListTile(
                  textColor: report.isMatched
                      ? diqqahLanesOf(context).positive.fg
                      : null,
                  leading: Icon(
                    report.isMatched
                        ? Icons.check_circle_outline
                        : Icons.warning_amber_outlined,
                    color: report.isMatched
                        ? diqqahLanesOf(context).positive.fg
                        : Theme.of(context).colorScheme.error,
                  ),
                  title: Text(report.isMatched
                      ? S.matchCorrect
                      : S.bookVarianceAlert),
                  subtitle: Text(
                      S.entriesVsStock(formatMinorAmount(report.ledgerTotalMinor), formatMinorAmount(report.stockTotalMinor))),
                ),
              ),
              // م07 (س205): صفوف المطابقة أعمدةً — وحالة الصف بلونها
              // الدلالي القائم (عرف م05: أدوار الثيم لا ألوان خام).
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    DiqqahReportTable(
                      columns: docColumns,
                      rows: [
                        for (final row in report.rows)
                          [
                            '${row.sku} ${row.name}',
                            formatMinorAmount(row.ledgerValueMinor),
                            formatMinorAmount(row.stockValueMinor),
                            row.driftMinor == 0
                                ? S.matchedCheck
                                : S.varianceOf(formatMinorAmount(row.driftMinor)),
                          ],
                      ],
                      numericColumns: const {1, 2, 3},
                      rowTextColors: [
                        for (final row in report.rows)
                          row.isMatched
                              ? diqqahLanesOf(context).positive.fg
                              : Theme.of(context).colorScheme.error,
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// قائمة الدخل (الدفعة 33 — عاشرة م2/F-096): إيرادات ومصروفات وصافي
/// بمدى تاريخ مدقَّق قبل القاعدة (D-077)، والمدى الافتراضي سنة البذور
/// كاملة — والأرقام بوحداتها الصغرى كما تُخزن (D-092) والتصدير
/// والطباعة بصفوف العرض ذاتها (F-166).
class IncomeStatementView extends StatefulWidget {
  final DiqqahDatabase db;

  const IncomeStatementView({super.key, required this.db});

  @override
  State<IncomeStatementView> createState() => _IncomeStatementViewState();
}

class _IncomeStatementViewState extends State<IncomeStatementView> {
  late Future<IncomeStatement> _future;
  late final TextEditingController _from;
  late final TextEditingController _to;
  String? _rangeError;

  @override
  void initState() {
    super.initState();
    final year = DateTime.now().year;
    _from = TextEditingController(text: '$year-01-01');
    _to = TextEditingController(text: todayIsoDate());
    _future = widget.db.incomeStatementReport(
        fromText: _from.text, toText: _to.text);
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _reload() {
    final errors = validateReportRange(_from.text.trim(), _to.text.trim());
    setState(() {
      _rangeError = errors.isEmpty
          ? null
          : errors.map(describeReportValidationError).join(S.semicolonSpace);
      if (errors.isEmpty) {
        _future = widget.db.incomeStatementReport(
            fromText: _from.text.trim(), toText: _to.text.trim());
      }
    });
  }

  /// مشاركة قائمة الدخل بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب
  /// — D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين: (ج) كل السجلات من البداية — بحدّين حارسين صيغةً صالحين
  /// لا قيمتين معروضتين (0000-01-01 و9999-12-31 يمرّان مدقق المدى
  /// فيصيران عدم حدٍّ حقيقياً — التاريخ كله من أول الزمن) — ف(ب)
  /// نتيجة المدى الحالي — عين التقرير المعروض حرفاً — والاسم على قاعدة
  /// السطح للنطاقين (عنوان القائمة واحد).
  Future<void> _share(IncomeStatement statement) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${S.incomeStatementTitle}.pdf',
      csvName: '${S.incomeStatementTitle}.csv',
      excelName: '${S.incomeStatementTitle}.xlsx',
      logContext: 'report.income_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) async {
        final scoped = await _scopedReport(scope, statement);
        return buildDocumentPdf(
          db: widget.db,
          title: S.incomeStatementTitle,
          headerPairs: const [],
          columns: _docColumns,
          rows: _scopedDocRows(scoped),
          footerPairs: _scopedFooter(scoped),
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _scopedReport(scope, statement);
        // ن-91 (م10): الفاصل من الإعدادات + عمود العملة المستقل.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildCsvSnapshot(
          title: S.incomeStatementTitle,
          columns: [..._docColumns, S.currencyColumnLabel],
          // ن-45 (س322): اسم الحساب (1) نص.
          textColumns: const [false, true, false, false],
          rows: [
            for (final row in _scopedDocRows(scoped))
              [...row, baseCode ?? '—'],
          ],
          footer: _scopedFooter(scoped),
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _scopedReport(scope, statement);
        // ن-91 (م10): أكسل بصورة الملف ذاتها — عمود العملة معه.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildXlsxSnapshot(
          title: S.incomeStatementTitle,
          columns: [..._docColumns, S.currencyColumnLabel],
          rows: [
            for (final row in _scopedDocRows(scoped))
              [...row, baseCode ?? '—'],
          ],
          footer: _scopedFooter(scoped),
        );
      },
    );
  }

  /// قائمة الدخل بالنطاق — (ج) قراءة بلا حدود الزمن ف(ب) عين التقرير
  /// المعروض القائم حرفاً (عرف F-166: صورة العرض ذاتها).
  Future<IncomeStatement> _scopedReport(
      DiqqahShareScope scope, IncomeStatement current) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return widget.db.incomeStatementReport(
            fromText: '0000-01-01', toText: '9999-12-31');
      case DiqqahShareScope.filtered:
      case DiqqahShareScope.displayed:
        return current;
    }
  }

  /// أعمدة المستند — عين أعمدة العرض القائمة.
  static List<String> get _docColumns => [
    S.accountLabel,
    S.descriptionLabel,
    S.amountLabel,
  ];

  /// صفوف المستند للتقرير بالنطاق — عين صياغة العرض القائمة حرفاً.
  List<List<String>> _scopedDocRows(IncomeStatement statement) => [
        for (final r in statement.revenueRows)
          [r.code, r.name, formatMinorAmount(r.amountMinor)],
        for (final r in statement.expenseRows)
          [
            r.code,
            r.name,
            formatMinorAmount(-r.amountMinor),
          ],
      ];

  /// تذييل المستند للتقرير بالنطاق — عين صياغة العرض القائمة حرفاً.
  List<(String, String)> _scopedFooter(IncomeStatement statement) => [
        (S.totalRevenues, formatMinorAmount(statement.totalRevenueMinor)),
        (S.totalExpenses, formatMinorAmount(statement.totalExpenseMinor)),
        (
          S.netResult,
          statement.netResultMinor >= 0
              ? S.profitOf(formatMinorAmount(statement.netResultMinor))
              : S.lossOf(formatMinorAmount(-statement.netResultMinor))
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.incomeStatementTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Column(
              children: [
                // س235: شريط المدى الفوري الموحد — الخمسة وحقلا
                // من/إلى بلا زر عرض (التطبيق الفوري بديبونس قصير).
                DiqqahInstantRangeBar(
                    from: _from, to: _to, onReload: _reload),
              ],
            ),
          ),
          if (_rangeError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(_rangeError!,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error)),
            ),
          Expanded(
            child: FutureBuilder<IncomeStatement>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return _reportWait();
                final statement = snapshot.data!;
                // أجزاء المستند بمسار المشاركة من بناتيه (النطاق بج/ب)
                // — والعرض بقائمته القائمة كما كان (لا مساس بالعرض).
                return Column(
                  children: [
                    _ReportShareButton(
                      onShare: () => _share(statement),
                    ),
                    Expanded(
                      child: ListView(
                        // م06 (س205): الهامش التكيفي — العريض يتوسّط.
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          for (final r in statement.revenueRows)
                            ListTile(
                              title: Text('${r.code} ${r.name}'),
                              trailing: Text(
                                  formatMinorAmount(r.amountMinor)),
                            ),
                          for (final r in statement.expenseRows)
                            ListTile(
                              title: Text('${r.code} ${r.name}'),
                              trailing: Text(
                                  '(${formatMinorAmount(r.amountMinor)})'),
                            ),
                          const Divider(),
                          for (final (label, value) in _scopedFooter(statement))
                            ListTile(
                              title: Text(label,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              trailing: Text(value,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// مراكز العملات (الدفعة 34 — F-124، D-194 + ن-37 س324): كل عملة حية
/// بصناديقها بعددها ومجموع أرصدتها بالأساسية من الدفتر، وفواتيرها
/// المفتوحة المرحّلة مفكّكة باتجاه الذمة — **ثلاثة أرقام صادقة: النقد
/// والمستحق لك والمستحق عليك** لا «مكافئاً إجمالياً» واحداً يجمع النقد
/// مع المدين والدائن معاً — القيم المخزنة حصراً لا حساب صرف جديد، وآخر
/// سعر مسجل بتاريخه. والتصدير والطباعة بصفوف العرض ذاتها (F-166: لا
/// تقرير بلا زر CSV).
class _CurrencyPositionsView extends StatelessWidget {
  final DiqqahDatabase db;

  const _CurrencyPositionsView({required this.db});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.currencyCentersTitle)),
      body: FutureBuilder<List<CurrencyPositionInput>>(
        future: db.currencyPositions(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final rows = currencyPositionsCompute(snapshot.data!);
          final  docColumns = [
            S.currencyLabel,
            S.boxesTitle,
            S.boxesBalanceBase,
            S.openInvoices,
            S.receivableDueCurrency,
            S.receivableDueBase,
            S.payableDueCurrency,
            S.payableDueBase,
            S.lastRateRecorded,
            S.itsDate,
          ];
          final docRows = [
            for (final r in rows)
              [
                '${r.code}${r.isBase ? S.baseSuffix : ''}',
                '${r.boxesCount}',
                formatMinorAmount(r.boxesBaseMinor),
                '${r.openInvoicesCount}',
                formatMinorAmount(r.openReceivableDocMinor),
                formatMinorAmount(r.openReceivableBaseMinor),
                formatMinorAmount(r.openPayableDocMinor),
                formatMinorAmount(r.openPayableBaseMinor),
                r.latestRateToBase == null
                    ? '—'
                    : displayRateToBase(r.latestRateToBase),
                r.latestRateDate ?? '—',
              ],
          ];
          return Column(
            children: [
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: db,
                  title: S.currencyCentersTitle,
                  columns: docColumns,
                  rows: docRows,
                ),
              ),
              // م07 (س205) + ن-37 (س324): مراكز العملات أعمدةً بعشرة
              // أعمدتها الصادقة — النقد والمستحق لك والمستحق عليك كلٌّ
              // بوجهيه (عملة الفاتورة والأساس) كما تُطبع وتُصدَّر (عرف
              // F-166) — والعملة بلسانها الكامل بعمودها الأول.
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    DiqqahReportTable(
                      columns: docColumns,
                      rows: [
                        for (final r in rows)
                          [
                            '${r.code} — ${r.name}'
                                '${r.isBase ? S.baseSuffix : ''}',
                            '${r.boxesCount}',
                            formatMinorAmount(r.boxesBaseMinor),
                            '${r.openInvoicesCount}',
                            formatMinorAmount(r.openReceivableDocMinor),
                            formatMinorAmount(r.openReceivableBaseMinor),
                            formatMinorAmount(r.openPayableDocMinor),
                            formatMinorAmount(r.openPayableBaseMinor),
                            r.latestRateToBase == null
                                ? '—'
                                : displayRateToBase(r.latestRateToBase),
                            r.latestRateDate ?? '—',
                          ],
                      ],
                      numericColumns: const {1, 2, 3, 4, 5, 6, 7},
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// الميزانية العمومية إلى تاريخ (الدفعة 33 — عاشرة م2/F-096): أصول
/// وخصوم وحقوق ملكية بنتيجتها الجارية، والمعادلة بشارتها الظاهرة
/// (الصمتُ كذب — D-092 والصدقُ أولاً)، والتصدير والطباعة بصفوف
/// العرض ذاتها (F-166).
class BalanceSheetView extends StatefulWidget {
  final DiqqahDatabase db;

  const BalanceSheetView({super.key, required this.db});

  @override
  State<BalanceSheetView> createState() => _BalanceSheetViewState();
}

class _BalanceSheetViewState extends State<BalanceSheetView> {
  late Future<BalanceSheet> _future;
  late final TextEditingController _asOf;
  String? _rangeError;

  /// س235: ديبونس التطبيق الفوري للتاريخ الأحادي.
  Timer? _reloadDebounce;

  @override
  void initState() {
    super.initState();
    _asOf = TextEditingController(text: todayIsoDate());
    _future =
        widget.db.balanceSheetReport(asOfText: _asOf.text);
    _asOf.addListener(_onAsOfTyped);
  }

  @override
  void dispose() {
    _reloadDebounce?.cancel();
    _asOf.dispose();
    super.dispose();
  }

  /// س235: الكتابة تُطبَّق بتأخير قصير — والناقص أو الفاسد انتظار
  /// كتابة لا تطبيق ولا وميض أخطاء بكل حرف (عرف D-077 بثوب الفوري).
  void _onAsOfTyped() {
    _reloadDebounce?.cancel();
    _reloadDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final text = _asOf.text.trim();
      if (text.isEmpty || !isValidIsoDate(text)) return;
      _reload();
    });
  }

  void _reload() {
    final text = _asOf.text.trim();
    final valid = isValidIsoDate(text);
    setState(() {
      _rangeError = valid
          ? null
          : describeReportValidationError(ReportRangeInvalidDate(text));
      if (valid) {
        _future = widget.db.balanceSheetReport(asOfText: text);
      }
    });
  }

  /// مشاركة الميزانية بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب —
  /// D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين: (ج) كل السجلات من البداية — الميزانية إلى اليوم (أوسع
  /// نقطة زمنية تُحتوي السجلات كلها: لا ما قبلها من زمن ولا ما بعدها
  /// من قيدٍ بعد اليوم) — ف(ب) إلى التاريخ الجاري — عين التقرير
  /// المعروض حرفاً — والاسم على قاعدة السطح للنطاقين (عنوان
  /// الميزانية واحد).
  Future<void> _share(BalanceSheet sheet) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '${S.balanceSheetTitle}.pdf',
      csvName: '${S.balanceSheetTitle}.csv',
      excelName: '${S.balanceSheetTitle}.xlsx',
      logContext: 'report.balance_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) async {
        final scoped = await _scopedReport(scope, sheet);
        return buildDocumentPdf(
          db: widget.db,
          title: S.balanceSheetTitle,
          headerPairs: const [],
          columns: _docColumns,
          rows: _scopedDocRows(scoped),
          footerPairs: _scopedFooter(scoped),
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _scopedReport(scope, sheet);
        // ن-91 (م10): الفاصل من الإعدادات + عمود العملة المستقل.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildCsvSnapshot(
          title: S.balanceSheetTitle,
          columns: [..._docColumns, S.currencyColumnLabel],
          // ن-45 (س322): اسم الحساب (1) نص.
          textColumns: const [false, true, false, false, false],
          rows: [
            for (final row in _scopedDocRows(scoped))
              [...row, baseCode ?? '—'],
          ],
          footer: _scopedFooter(scoped),
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _scopedReport(scope, sheet);
        // ن-91 (م10): أكسل بصورة الملف ذاتها — عمود العملة معه.
        final baseCode = await widget.db.baseCurrencyCode();
        return buildXlsxSnapshot(
          title: S.balanceSheetTitle,
          columns: [..._docColumns, S.currencyColumnLabel],
          rows: [
            for (final row in _scopedDocRows(scoped))
              [...row, baseCode ?? '—'],
          ],
          footer: _scopedFooter(scoped),
        );
      },
    );
  }

  /// الميزانية بالنطاق — (ج) إلى اليوم ف(ب) عين التقرير المعروض
  /// القائم حرفاً (عرف F-166: صورة العرض ذاتها).
  Future<BalanceSheet> _scopedReport(
      DiqqahShareScope scope, BalanceSheet current) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return widget.db.balanceSheetReport(asOfText: todayIsoDate());
      case DiqqahShareScope.filtered:
      case DiqqahShareScope.displayed:
        return current;
    }
  }

  /// أعمدة المستند — عين أعمدة العرض القائمة.
  static List<String> get _docColumns => [
    S.accountLabel,
    S.descriptionLabel,
    S.sideLabel,
    S.amountLabel,
  ];

  /// صفوف المستند للتقرير بالنطاق — عين صياغة العرض القائمة حرفاً.
  List<List<String>> _scopedDocRows(BalanceSheet sheet) => [
        for (final r in sheet.assetRows)
          [
            r.code,
            r.name,
            r.isDebitSide ? S.debitLabel : S.creditLabel,
            formatMinorAmount(r.magnitudeMinor),
          ],
        for (final r in sheet.liabilityRows)
          [
            r.code,
            r.name,
            r.isDebitSide ? S.debitLabel : S.creditLabel,
            formatMinorAmount(r.magnitudeMinor),
          ],
        for (final r in sheet.equityRows)
          [
            r.code,
            r.name,
            r.isDebitSide ? S.debitLabel : S.creditLabel,
            formatMinorAmount(r.magnitudeMinor),
          ],
      ];

  /// تذييل المستند للتقرير بالنطاق — عين صياغة العرض القائمة حرفاً.
  List<(String, String)> _scopedFooter(BalanceSheet sheet) => [
        (S.totalAssets, formatMinorAmount(sheet.totalAssetsMinor)),
        (S.totalLiabilities, formatMinorAmount(sheet.totalLiabilitiesMinor)),
        (
          S.totalEquity,
          formatMinorAmount(sheet.totalEquityMinor),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:  Text(S.balanceSheetTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(children: [
              // س235: التاريخ الأحادي بتطبيق فوري (ديبونس قصير) بلا
              // زر عرض — وليس مدى فلا أزرار الخمسة (تفسير محدود
              // موثق: التوحيد للفورية لا لفرض المدى على حقل واحد).
              Expanded(
                child: TextField(
                  controller: _asOf,
                  decoration: InputDecoration(
                      labelText: S.toDateWithFormat,
                      suffixIcon: calendarPickerSuffix(context, _asOf)),
                ),
              ),
            ]),
          ),
          if (_rangeError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(_rangeError!,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error)),
            ),
          Expanded(
            child: FutureBuilder<BalanceSheet>(
              future: _future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return _reportWait();
                final sheet = snapshot.data!;
                // أجزاء المستند بمسار المشاركة من بناتيه (النطاق بج/ب)
                // — والعرض بقائمته القائمة كما كان (لا مساس بالعرض).
                return Column(
                  children: [
                    _ReportShareButton(
                      onShare: () => _share(sheet),
                    ),
                    Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      // س182 (م05): حالة توازن المعادلة من أدوار الثيم
                      // لا من أخضر/أحمر خام — فتنصلح بالوضعين معاً.
                      color: sheet.isBalanced
                          ? diqqahLanesOf(context).positive.bg
                          : Theme.of(context).colorScheme.errorContainer,
                      child: ListTile(
                        textColor: sheet.isBalanced
                            ? diqqahLanesOf(context).positive.fg
                            : null,
                        leading: Icon(
                          sheet.isBalanced
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_outlined,
                          color: sheet.isBalanced
                              ? diqqahLanesOf(context).positive.fg
                              : Theme.of(context).colorScheme.error,
                        ),
                        title: Text(sheet.isBalanced
                            ? S.equationBalanced
                            : S.equationNotBalanced),
                        subtitle: Text(
                            S.assetsLiabilitiesEquity(formatMinorAmount(sheet.totalAssetsMinor), formatMinorAmount(sheet.totalLiabilitiesMinor), formatMinorAmount(sheet.totalEquityMinor))),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        // م06 (س205): الهامش التكيفي — العريض يتوسّط.
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          for (final r in sheet.assetRows)
                            ListTile(
                              title: Text('${r.code} ${r.name}'),
                              subtitle:  Text(S.assetsLabel),
                              trailing: Text(
                                  formatMinorAmount(r.magnitudeMinor)),
                            ),
                          for (final r in sheet.liabilityRows)
                            ListTile(
                              title: Text('${r.code} ${r.name}'),
                              subtitle:  Text(S.liabilitiesLabel),
                              trailing: Text(
                                  formatMinorAmount(r.magnitudeMinor)),
                            ),
                          for (final r in sheet.equityRows)
                            ListTile(
                              title: Text('${r.code} ${r.name}'),
                              subtitle:  Text(S.equityLabel),
                              trailing: Text(
                                  formatMinorAmount(r.magnitudeMinor)),
                            ),
                          if (sheet.currentResultMinor != 0)
                            ListTile(
                              title:  Text(S.currentPeriodResult),
                              subtitle:
                                   Text(S.fromResultAccountsToDate),
                              trailing: Text(
                                  formatMinorAmount(
                                      sheet.currentResultMinor)),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class InventoryView extends StatefulWidget {
  final DiqqahDatabase db;

  /// س-145/D-136: العزل على الصنف الواحد — null يعني التقرير كاملاً.
  final int? isolatedItemId;
  final String? isolatedItemName;

  const InventoryView({
    super.key,
    required this.db,
    this.isolatedItemId,
    this.isolatedItemName,
  });

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  /// س375 (دفعة الصقل 8): القراءة قابلة للتجديد — كانت مرة واحدة
  /// لعمر الحالة فلا تسمع العودة من التفرّع (مثال المراجعة: عدّل
  /// بطاقة الصنف من التقرير وارجع تجد الأرقام القديمة حتى تعيد فتحه)
  /// — فالآن عودة التفرّع تجددها (إظهار الواقع F-016).
  late Future<List<dynamic>> _data;

  @override
  void initState() {
    super.initState();
    _data = _read();
  }

  /// صفوف التقرير مع الأصناف لمسارات صورها.
  Future<List<dynamic>> _read() => Future.wait([
    widget.db.inventoryReport(),
    widget.db.select(widget.db.items).get(),
    // س367 (استدراك F6 من مراجعة QA): صلاحية الجلسة مع القراءة —
    // المخزون بيانات صنف وتقرير معاً فحارساه بدائل (الأصناف أو
    // التقارير) والجلسة الخالية تمر (عرف س332).
    widget.db.sessionPermissions(),
  ]);

  Future<void> _reload() async =>
      // جسم الكتلة يعيد فراغاً — سهم يعيد المستقبل يرمي تأكيد
      // setState (درس س375) فيبتلعه التقاط الورقة بصمتاً.
      setState(() {
        _data = _read();
      });

  @override
  Widget build(BuildContext context) {
    final isolated = widget.isolatedItemId;
    return Scaffold(
      appBar: AppBar(
          title: Text(isolated == null
              ? S.stockReportTitle
              : S.balanceInStock(widget.isolatedItemName ?? ''))),
      body: FutureBuilder<List<dynamic>>(
        future: _data,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final rows = snapshot.data![0] as List<InventoryReportRow>;
          final items = snapshot.data![1] as List<Item>;
          // س367: حارس الجسم — من لا يملك الأصناف ولا التقارير يرى
          // رسالة لا صمت (الشاشة مدخلها الوحيد الورقة والقائمة).
          final perms = snapshot.data![2] as RolePermissions?;
          if (perms != null &&
              !perms.allows('items') &&
              !perms.allows('reports')) {
            return _reportEmpty(S.drillTileDenied(isolated == null
                ? S.stockReportTitle
                : S.balanceInStock(widget.isolatedItemName ?? '')));
          }
          final itemById = {for (final it in items) it.id: it};
          final withImages = printImageInventory.value;
          // س-145/D-136: العزل عرضٌ مفلتر فوق القراءة ذاتها — لا حساب جديد.
          final visibleRows = isolated == null
              ? rows
              : [
                  for (final row in rows)
                    if (row.itemId == isolated) row,
                ];
          if (visibleRows.isEmpty) {
            return _reportEmpty(S.noStockYet);
          }
          // أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 — الدفعة 20).
          final  docColumns = [
            S.itemLabel, S.warehouseLabel, S.quantityLabel, S.valueLabel, S.averageLabel
          ];
          final docRows = [
            for (final row in visibleRows)
              [
                '${row.sku} ${row.name}',
                row.warehouseName ?? S.unspecifiedLabel,
                '${row.qtyBase}',
                formatMinorAmount(row.totalValueMinor),
                row.avgCostBaseMinor == null
                    ? '—'
                    : formatMinorAmount(row.avgCostBaseMinor!),
              ],
          ];
          return Column(
            children: [
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: widget.db,
                  title: isolated == null
                      ? S.stockReportTitle
                      : S.balanceInStock(widget.isolatedItemName ?? ''),
                  columns: docColumns,
                  rows: docRows,
                  // ن-91 (م10): عمود العملة المستقل بتصدير CSV —
                  // القيم بالتكلفة أساسية والمطبوع كما كان.
                  withCurrencyColumn: true,
                  // ن-45 (س322): الصنف (0) والمستودع (1) نصان حران.
                  textColumns: const [true, true, false, false, false],
                  // س-128/D-123: الصور تُقرأ حصراً حين يُختار PDF
                  // وبمفتاح مفعّل — والافتراضي معطل فلا قراءة ملفات
                  // بلا سبب (عين كسل الطباعة القائم حرفاً).
                  pdfRowMedia: withImages
                      ? () async {
                          final rowImages = [
                            for (final row in visibleRows)
                              await loadReportImageBytes(
                                  itemById[row.itemId]?.imageFile),
                          ];
                          final rowLetters = [
                            for (final row in visibleRows)
                              itemById[row.itemId]?.name ?? S.itemSingular,
                          ];
                          return (rowImages, rowLetters);
                        }
                      : null,
                ),
              ),
              Expanded(
                child: ListView(
                  // م06 (س205): الهامش التكيفي — العريض يتوسّط، وصور
                  // الصفوف القائمة باقية بعرفها (D-123) فلا جدولاً هنا.
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    for (final row in visibleRows)
                      ListTile(
                        leading: withImages
                            ? ItemImageBox(
                                imagePath: itemById[row.itemId]?.imageThumb,
                                itemName: row.name,
                                size: 44,
                              )
                            : null,
                        title: Text('${row.sku} ${row.name}'),
                        subtitle: Text(
                            S.warehouseAndAverage(row.warehouseName ?? S.unspecifiedLabel, row.avgCostBaseMinor == null ? '—' : formatMinorAmount(row.avgCostBaseMinor!))),
                        trailing: Text(
                            '${row.qtyBase} × ${formatMinorAmount(row.totalValueMinor)}'),
                        // س-144/D-136: اسم الصنف مدخلاً — النقر يفتح ورقته.
                        // س375: العودة من الورقة تجدد القراءة.
                        onTap: () => showItemSheet(context, widget.db,
                            row.itemId, '${row.sku} ${row.name}',
                            onEdited: _reload),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// صورة عرض موحدة لحركة صنف — تُبنى من صفوف البيع أو الشراء فتُقرأ
/// الدفعتان بلسان واحد. س-128: الصورة ترويسة تأكيد أعلى الكشف —
/// تنظر إلى وجه الصنف قبل أرقامه، بمفتاحها المستقل (D-123).
class _MovementDisplay {
  final String title;
  final String subtitle;
  final String trailing;
  final int itemId;
  final String name;

  const _MovementDisplay(
    this.title,
    this.subtitle,
    this.trailing, {
    required this.itemId,
    required this.name,
  });
}

/// شاشة الحركة بمدى تاريخ (س-75/س-83 للمبيعات وس-84 للمشتريات): المدى
/// يُدقق قبل لمس القاعدة أصلاً، والمدى الغائب يعطي رسالة لا صمت.
///
/// س-144/س-145 (دفعة 13/D-136): اسم الصنف في أي صف مدخلاً — النقر
/// يفتح ورقة الصنف — والعزل على الصنف الواحد (مبيعاته/مشترياته)
/// بمدى D-113 الافتراضي القابل للتعديل — عرضٌ مفلتر لا حساب جديد.
class MovementView extends StatefulWidget {
  final DiqqahDatabase db;

  /// صحيح: مبيعات وحركة الأصناف — كاذب: تقرير المشتريات المستقل.
  final bool sales;

  /// س-145/D-136: العزل على الصنف الواحد — null يعني التقرير كاملاً.
  final int? isolatedItemId;
  final String? isolatedItemName;

  const MovementView({
    super.key,
    required this.db,
    required this.sales,
    this.isolatedItemId,
    this.isolatedItemName,
  });

  @override
  State<MovementView> createState() => _MovementViewState();
}

class _MovementViewState extends State<MovementView> {
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();
  String? _error;
  List<_MovementDisplay>? _rows;

  /// س367 (استدراك F6 من مراجعة QA): صلاحية الجلسة لوجه الحركة —
  /// null أثناء التحميل فلا حكم، وبعد الإجابة يحكم العرض، والجلسة
  /// الخالية تمر (عرف س332).
  RolePermissions? _perms;
  bool _permsLoaded = false;

  /// ن-20 (س322): أجزاء المستند مشتركة بين الطباعة والتصدير (F-166 —
  /// الدفعة 20) — getter حي لا حقل مأسور: يتبدل مع تبديل اللغة زمن
  /// التشغيل (س238) بدل البقاء بلغة الإقلاع.
  static List<String> get _movementColumns =>
      [S.itemLabel, S.detailLabel, S.netLabel];

  /// صفوف العرض ذاتها للمشاركة — تجميع واحد فلا انحراف (عرف F-166).
  List<List<String>> _movementDocRows(List<_MovementDisplay> rows) => [
        for (final row in rows) [row.title, row.subtitle, row.trailing],
      ];

  /// خريطة الأصناف لمسارات صورها (س-128) — تُحمّل مع كل عرض.
  Map<int, Item> _itemById = {};

  String? _thumbPathOf(int itemId) => _itemById[itemId]?.imageThumb;

  String? _filePathOf(int itemId) => _itemById[itemId]?.imageFile;

  @override
  void initState() {
    super.initState();
    _fillDefaultRange();
    _loadPerms();
  }

  Future<void> _loadPerms() async {
    final perms = await widget.db.sessionPermissions();
    if (!mounted) return;
    setState(() {
      _perms = perms;
      _permsLoaded = true;
    });
  }

  /// س-118 (D-113): افتراضيات المدى بلفظ المالك «اجعل "من" تاريخ أول
  /// العام الحالي أو تاريخ أول المدة المحدد إن لم يكن هو بداية العام،
  /// واجعل "إلى" تاريخ اليوم الحالي» — «من» أول السنة أو أول مستند
  /// مرحّل أيهما أحدث (earliestDocumentDate قراءة خالصة نمط D-088)،
  /// و«إلى» اليوم — وكلاهما قابل للتعديل اليدوي.
  Future<void> _fillDefaultRange() async {
    final earliest = await widget.db.earliestDocumentDate();
    if (!mounted) return;
    final jan1 = '${DateTime.now().year}-01-01';
    final from =
        (earliest != null && earliest.compareTo(jan1) > 0) ? earliest : jan1;
    setState(() {
      _from.text = from;
      _to.text = todayIsoDate();
    });
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    setState(() {
      _error = null;
      _rows = null;
    });
    try {
      final out = await _readMovement(_from.text.trim(), _to.text.trim());
      if (!mounted) return;
      // س-145/D-136: العزل داخل القراءة ذاتها (لا حساب جديد).
      setState(() => _rows = out);
    } on ReportValidationException catch (e) {
      await dqLog(widget.db, e, context: 'report.run');
      if (!mounted) return;
      setState(() => _error =
          '${e.errors.map(describeReportValidationError).join(S.semicolonSpace)}'
          '${dqTag(e)}');
    }
  }

  /// قراءة الحركة بمدى وبناء صورة عرضها الموحدة — عين مسار _run
  /// القائم حرفاً (بذر خريطة الأصناف لصورها وعرضها المشترك) يخدم
  /// الجاري والنطاق الأوسع ج معاً — والعزل على الصنف هوية الشاشة
  /// (عنوانها للمستند المعزول) فيطبق في القراءتين جميعاً (س-145/D-136:
  /// عرضٌ مفلتر لا حساب جديد).
  Future<List<_MovementDisplay>> _readMovement(
      String fromText, String toText) async {
    final items = await widget.db.select(widget.db.items).get();
    final itemById = {for (final it in items) it.id: it};
    _itemById = itemById;
    final List<_MovementDisplay> out;
    if (widget.sales) {
      final rows = await widget.db.salesMovementReport(
        fromText: fromText,
        toText: toText,
      );
      out = [
        for (final r in rows)
          _MovementDisplay(
            '${r.sku} ${r.name}',
            S.salesReturnsDetail(r.qtySoldBase, formatMinorAmount(r.salesValueBaseMinor), r.qtyReturnedBase, formatMinorAmount(r.returnsValueBaseMinor)),
            S.netOf(r.netQtyBase, formatMinorAmount(r.netValueBaseMinor)),
            itemId: r.itemId,
            name: itemById[r.itemId]?.name ?? r.name,
          ),
      ];
    } else {
      final rows = await widget.db.purchasesMovementReport(
        fromText: fromText,
        toText: toText,
      );
      out = [
        for (final r in rows)
          _MovementDisplay(
            '${r.sku} ${r.name}',
            S.purchasesReturnsDetail(r.qtyPurchasedBase, formatMinorAmount(r.purchasesValueBaseMinor), r.qtyReturnedBase, formatMinorAmount(r.returnsValueBaseMinor)),
            S.netOf(r.netQtyBase, formatMinorAmount(r.netValueBaseMinor)),
            itemId: r.itemId,
            name: itemById[r.itemId]?.name ?? r.name,
          ),
      ];
    }
    final isolated = widget.isolatedItemId;
    return isolated == null
        ? out
        : [
            for (final row in out)
              if (row.itemId == isolated) row,
          ];
  }

  /// مشاركة الحركة بمسار المشاركة الموحد (الموجة 6 الدفعة 2/ب —
  /// D-311/D-313): الصيغ الثلاث دائماً — وخطوة النطاق باثنتيهما
  /// الصادقتين: (ج) كل السجلات من البداية — بحدّين حارسين صيغةً صالحين
  /// لا قيمتين معروضتين (0000-01-01 و9999-12-31) فالحركة كلها من
  /// أول الزمن — ف(ب) نتيجة المدى الحالي — عين الصفوف المعروضة
  /// حرفاً — والعزل هوية الشاشة لا فلترها فيبقى بالنطاقين — وصور
  /// الحركة بمفتاحها المستقل تُقرأ حصراً حين يُختار PDF (س-128/D-123).
  Future<void> _share(String title) {
    return showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: '$title.pdf',
      csvName: '$title.csv',
      excelName: '$title.xlsx',
      logContext: 'report.movement_share',
      scopes: const [
        DiqqahShareScope.allRecords,
        DiqqahShareScope.filtered,
      ],
      buildPdf: (scope) async {
        final scoped = await _scopedRows(scope);
        List<Uint8List?>? rowImages;
        List<String>? rowLetters;
        if (printImageMovement.value) {
          rowImages = [
            for (final row in scoped)
              await loadReportImageBytes(_filePathOf(row.itemId)),
          ];
          rowLetters = [
            for (final row in scoped) row.name,
          ];
        }
        return buildDocumentPdf(
          db: widget.db,
          title: title,
          headerPairs: const [],
          columns: _movementColumns,
          rows: _movementDocRows(scoped),
          footerPairs: const [],
          rowLeadingImages: rowImages,
          rowPlaceholderLetters: rowLetters,
          format: resolvePageFormat(docKind: 'report'),
        );
      },
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _scopedRows(scope);
        // ن-91 (م10): الفاصل من الإعدادات — الكميات لا عملة لها فلا
        // عمود عملة بحركة الصنف.
        return buildCsvSnapshot(
          title: title,
          columns: _movementColumns,
          // ن-45 (س322): عنوان الصف (الصنف) وتفصيله نصان حران.
          textColumns: const [true, true, false],
          rows: _movementDocRows(scoped),
          separator: csvSeparator,
        );
      },
      buildExcel: (scope) async {
        final scoped = await _scopedRows(scope);
        return buildXlsxSnapshot(
          title: title,
          columns: _movementColumns,
          rows: _movementDocRows(scoped),
        );
      },
    );
  }

  /// صفوف الحركة بالنطاق — (ج) قراءة بلا حدود الزمن ف(ب) عين الصفوف
  /// المعروضة القائمة حرفاً (عرف F-166: صورة العرض ذاتها).
  Future<List<_MovementDisplay>> _scopedRows(DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return _readMovement('0000-01-01', '9999-12-31');
      case DiqqahShareScope.filtered:
      case DiqqahShareScope.displayed:
        return _rows ?? const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isolatedItemId == null
        ? (widget.sales ? S.itemSalesMovementTitle : S.purchasesReportTitle)
        : (widget.sales
            ? S.salesOf(widget.isolatedItemName ?? '')
            : S.purchasesOf(widget.isolatedItemName ?? ''));
    // س367: حارس الجسم — وجه الحركة محتواه تقارير (مستندات وأطراف
    // ومبالغ) فمن لا يملك وحدة التقارير يرى رسالة لا صمت، والمدخلان
    // (البلاطة والقائمة) يحرسانه من قبلُ ف هذا حرس النفس الثالث.
    if (_permsLoaded && _perms != null && !_perms!.allows('reports')) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: _reportEmpty(S.drillTileDenied(title)),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                // س235: شريط المدى الفوري الموحد — الخمسة وحقلا
                // من/إلى بلا زر عرض (التطبيق الفوري بديبونس قصير).
                DiqqahInstantRangeBar(
                    from: _from, to: _to, onReload: _run),
                if (_rows != null)
                  _ReportShareButton(
                    onShare: () => _share(title),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _rows == null
                ?  Center(child: Text(S.enterRangeThenView))
                : _rows!.isEmpty
                    ? _reportEmpty(S.noMovementInRange)
                    : ListView(
                        // م06 (س205): الهامش التكيفي — العريض يتوسّط،
                        // وصور الصفوف القائمة باقية بعرفها (D-123).
                        padding: EdgeInsets.symmetric(
                            horizontal:
                                diqqahAdaptiveHorizontalMargin(context)),
                        children: [
                          for (final row in _rows!)
                            ListTile(
                              leading: printImageMovement.value
                                  ? ItemImageBox(
                                      imagePath: _thumbPathOf(row.itemId),
                                      itemName: row.name,
                                      size: 44,
                                    )
                                  : null,
                              title: Text(row.title),
                              subtitle: Text(row.subtitle),
                              trailing: Text(row.trailing),
                              // س-144/D-136: اسم الصنف مدخلاً — النقر
                              // يفتح ورقة الصنف من مواضعها الخمسة.
                              // س375: العودة من الورقة تجدد القراءة.
                              onTap: () => showItemSheet(
                                  context, widget.db, row.itemId, row.name,
                                  onEdited: _run),
                            ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

/// س304 (الموجة 6 الدفعة 3/ب — D-314 بكلمة المالك «وحساب الضريبة
/// رئيسي واحد... وتفصيلها بالكشوف»): كشف الضريبة — أسطر الفواتير
/// المرحّلة مجمّعةً (النوع، النسبة) بأساسها الخاضع وضريبته (بالوحدة
/// الصغرى الأساسية) — وبطاقة المركز: صافي ما تجتمع فيه النسب كلها
/// ورصيد الحساب الرئيسي الواحد «الضريبة المستحقة» (215) بالدفتر
/// (كاتباه واحد فالتطابق بنيوي لا حساب جديد) — والمستند بلا خطوة
/// نطاق (تقرير الحالة الراهنة الكاملة لا مدى ولا فلتر — عرف س302:
/// من لا مدى له فلا خطوة نطاق).
class _TaxStatementView extends StatelessWidget {
  final DiqqahDatabase db;

  const _TaxStatementView({required this.db});

  /// س304: لسان نوع المستند بلغة العرض — الأربعة الأعضاء.
  String _kindLabel(String storage) => switch (storage) {
        'sale' => S.taxKindSale,
        'purchase' => S.taxKindPurchase,
        'sale_return' => S.taxKindSaleReturn,
        'purchase_return' => S.taxKindPurchaseReturn,
        _ => storage,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.taxStatementTitle)),
      body: FutureBuilder<TaxStatementReport>(
        future: db.taxStatementReport(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return _reportWait();
          final report = snapshot.data!;
          if (report.rows.isEmpty) {
            return _reportEmpty(S.taxStatementEmpty);
          }
          final docColumns = [
            S.taxStatementKindLabel,
            S.taxStatementRateLabel,
            S.taxStatementBaseLabel,
            S.taxStatementTaxLabel,
            S.taxStatementCountLabel,
          ];
          final docRows = [
            for (final row in report.rows)
              [
                _kindLabel(row.kindStorage),
                '${formatPercentRate(row.rate100)}%',
                formatMinorAmount(row.baseMinor),
                formatMinorAmount(row.taxMinor),
                '${row.invoiceCount}',
              ],
          ];
          // المركز الصافي (دائن موجب = مستحقة صافية) — ورصيد الدفتر
          // مطابقه بنيوياً (لا حساب جديد — الكاتب واحد).
          final netPosition = report.rows
                  .where((r) =>
                      r.kindStorage == 'sale' || r.kindStorage == 'purchase_return')
                  .fold<int>(0, (s, r) => s + r.taxMinor) -
              report.rows
                  .where((r) =>
                      r.kindStorage == 'purchase' || r.kindStorage == 'sale_return')
                  .fold<int>(0, (s, r) => s + r.taxMinor);
          final footer = <(String, String)>[
            (S.taxStatementNetLabel, formatMinorAmount(netPosition)),
            (S.taxStatementLedgerLabel,
                formatMinorAmount(report.ledgerBalanceMinor)),
          ];
          return Column(
            children: [
              _ReportShareButton(
                onShare: () => _shareReportDoc(
                  context,
                  db: db,
                  title: S.taxStatementTitle,
                  columns: docColumns,
                  rows: docRows,
                  // ن-91 (م10): عمود العملة المستقل بتصدير CSV.
                  withCurrencyColumn: true,
                  footer: footer,
                ),
              ),
              // بطاقة المركز — الموجب مستحقة صافية والسالب مدخلات
              // متقدمة (رصيد الدائن بجهة طبيته فالسالب مدين).
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: Icon(
                    netPosition >= 0
                        ? Icons.account_balance_outlined
                        : Icons.inventory_2_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(S.taxStatementNetLabel),
                  subtitle: Text(
                      '${S.taxStatementLedgerLabel}: ${formatMinorAmount(report.ledgerBalanceMinor)}'),
                  trailing: Text(
                    formatMinorAmount(netPosition),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              // م07 (س205): صفوف الكشف أعمدةً.
              Expanded(
                child: ListView(
                  padding: EdgeInsets.symmetric(
                      horizontal: diqqahAdaptiveHorizontalMargin(context)),
                  children: [
                    DiqqahReportTable(
                      columns: docColumns,
                      rows: docRows,
                      numericColumns: const {1, 2, 3, 4},
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
