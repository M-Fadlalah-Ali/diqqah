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

// الأجزاء الستة أدناه تكمل هذه المكتبة (نقل حرفي بس429 — الخطوة 8-ب/3):
// كل جزء وحدة عرض متماسكة، والفصل تنظيمي فقط فالخصوصية والمفاتيح كما هي.
part 'reports_income.part.dart';
part 'reports_inventory.part.dart';
part 'reports_journal.part.dart';
part 'reports_receivables.part.dart';
part 'reports_tax.part.dart';
part 'reports_trial.part.dart';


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

/// تنسيق عرض المبلغ بلسان الإنسان ببيت المال (س464 — بأمر المالك
/// «توحيد العروض مع شاشات الأصناف فقم به ونفذه الآن»): القيمة بوحدتها
/// الصغرى كما تُخزَّن تُعرض بمقدارها البشري بكسور عملتها — عين ما
/// هاجرت إليه الفواتير بس459 (ف «25,000» وحدة صغرى صارت «250.00»).
///
/// الدورات كلها هنا بالعملة الأساسية (خاناتها الصغرى اثنتان عرف الليرة
/// — والمال بعملة أخرى عند حامله يمرر وحدتها بنفسه). الحد الصادق
/// الموثق: عرضٌ بوحداتٍ افتراضية اثنتين — فعملة بثلاث خانات صغرى
/// تعرض وحدتها على أنها ثلاث؟ لا: تُعرض بخانتين حتى يمرر حاملها
/// وحدته — دَين موثق يُسدّ بموجة العملات القادمة.
String formatMinorAmount(int amount, {int minorUnits = 2}) =>
    formatMoneyMinor(amount, minorUnits);

/// س488 (RS-7): بذرة مدى التقرير الافتراضي الموحدة — من أقدم وثيقة
/// بسنة اليوم (أو أول السنة إن كانت أقدم) إلى اليوم — كانت منسوخة في
/// الدخل والحركة ودفتر اليومية بكل واحدة.
Future<(String, String)> defaultReportRange(DiqqahDatabase db) async {
  final earliest = await db.earliestDocumentDate();
  final jan1 = '${DateTime.now().year}-01-01';
  final from =
      (earliest != null && earliest.compareTo(jan1) > 0) ? earliest : jan1;
  return (from, todayIsoDate());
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

  /// س488 (RS-7): تعذر القراءة — الفشل يبقى مغلقاً (لا كشف قبل صلاحية)
  /// لكن بتفسير معلن لا صمت.
  bool _permsError = false;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    // القراءة بالنمط القياسي sessionPermissions() — يتبع الجلسة المخزنة
    // حصراً ويعيد null بلا جلسة فلا ارتداد ولا استثناء يُعلّق العلم (مسار
    // currentUser()+roleOf القديم كان يعلّق الفشل المغلق بلا مستخدمين
    // فتختفي الأقسام بلا سند). (س368 تصويب/س332.)
    // س488 (RS-7): والاستثناء نفسه صار مسموعاً — الفشل المغلق باق لكنه
    // بلا صمت (سطر تفسير تحت الترويسة).
    try {
      final perms = await widget.db.sessionPermissions();
      if (!mounted) return;
      setState(() {
        _perms = perms;
        _permsLoaded = true;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'reports.perms');
      if (!mounted) return;
      setState(() => _permsError = true);
    }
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
          // س488 (RS-7): تعذر قراءة الصلاحيات — سطر تفسير صادق (الفشل
          // المغلق باق: لا كشف قبل صلاحية — لكن بلا صمت).
          if (_permsError)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(S.reportsPermsLoadError,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12)),
            ),
          // قسم القوائم المالية كله خلف البوابة المالية (الميزان مع الدخل
          // والميزانية) — فمن لا يملكها لا يرى للقسم أثراً بأوجهه الثلاثة
          // (أمين المستودع: مخزون وحركة حصراً). (س367.)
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
          // قسم «الدفاتر والمطابقة» كله خلف البوابة المالية — وكشف
          // الضريبة بامتداد «كل ما فيه نقود»: فمن لا يملك reports.financials
          // لا يرى للقسم أثراً. (س367/س387/RS-1.)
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
            // كشف الضريبة: تفصيل النسب بأنواع المستندات ومركز الحساب الرئيسي
            // الواحد «الضريبة المستحقة» (215) مطابقاً رصيد الدفتر.
            // (س304/D-314.)
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title:  Text(S.taxStatementTitle),
              subtitle:  Text(S.taxStatementDesc),
              onTap: () => _open(context, _TaxStatementView(db: widget.db)),
            ),
          ],
          // قسم الصناديق والذمم كله خلف البوابة ذاتها — فيه النقود كلها
          // (أرصدة الصناديق والذمم وأعمارها ومراكز العملات) فلا يدخل من لا
          // يملك «التقارير المالية». (س367.)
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
            // بلاطة الفترات والإقفال: تفتح ببوابتها المستقلة «الفترات
            // والإقفال» (kPeriodsGateKey) فوق وحدة التقارير — فالمحاسب يرى
            // التقارير بلا إقفال فترة. (س387/س408/PE-1.)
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
/// س452 (توسيع العرض الاسترشادي بأمر المالك — الجواب 8 القائم):
/// تنويه مشترك لكل تقرير يعرض أرصمة بالأساس محملة بعملات أجنبية —
/// الميزان والميزانية والذمم — يظهر بوجود مراكز عملة أجنبية حقيقية
/// (صندوق أجنبي أو ذمم مفتوحة بفاتورة أجنبية) لا دائماً: صدق لا
/// ضجيجاً. أعمار الذمم بعملة مستندها فلا يلزمها — علة صدق موثقة.
/// (بدايته بس444 بالميزان وحده — وهاهي التوسعة المعتمدة.)
class _FxIndicativeNote extends StatelessWidget {
  final DiqqahDatabase db;

  const _FxIndicativeNote({required this.db});

  Future<bool> _hasFxPositions() async {
    final reports = await db.fxRevaluationPreview();
    return reports
        .any((r) => r.boxLines.isNotEmpty || r.partyLines.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _hasFxPositions(),
      builder: (context, snapshot) {
        if (snapshot.data != true) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            S.fxBalancesIndicativeNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        );
      },
    );
  }
}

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
