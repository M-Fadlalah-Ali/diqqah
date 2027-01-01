import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'drilldown.dart' show showPartySheet;
import 'doc_labels.dart' show stockMoveDocLabel;
import 'hijri_display.dart';
import 'pdf_progress.dart';
import 'print_service.dart';
import 'dq_log.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'l10n/app_strings.dart';
import 'session_guard.dart';

// ═══════════════════════════════════════════════════════════════════
// س330 — مسار التجربة الموحد الدفعة الرابعة (بكلمة المالك «تابع إلى
// الدفعة 4»): أجسام الكشوف القائمة هنا بيتاً واحداً — «بطاقة الحساب»
// و«كشف الحساب» خياران أعلى بطاقة الطرف (تصوره المعتمد: «لا داعي
// لإعداد خاص بالافتراضية — الكلفة نقرة») و«حركة الصنف» كذلك أعلى
// بطاقة الصنف، فاللوحة العريض وشاشة الجوال كلاهما يبدّل وجه البطاقة
// إلى الكشف القائم بعينه — لا نسخة موازية (عرف F-166: مصدر واحد).
//
// النقل حرفي بلا سلوك جديد: DrilldownActionsBar وprintDrilldownDoc
// نقلا من drilldown.dart كما هما (وdrilldown يعيد تصديرهما فمستوردوه
// القائمون لا ينكسرون)، وجسم كشف الطرف وجسم حركة المادة استُخرجا من
// شاشتيهما القائمتين حرفاً — الشاشتان غلافا Scaffold بذاتهما حول
// الجسمين فالفتح القديم والجديد مصدر واحد.
//
// س339 (بأمر المالك «لننه خطوة الذمم وأعمارها»): جسم أعمار ذمة
// الطرف هنا ثالث أجسام البيت — تعرضه لوحة شل تبويب الأعمار حصراً
// (قراءة فوق صف التقرير حصراً — لا قارئة جديدة) بوجه الفواتير القائم
// بورقة التقارير ذاته (عرف F-166: مصدر واحد).
// ═══════════════════════════════════════════════════════════════════

/// شريط زر الطباعة الموحد لشاشات الدفعة — ظاهر دائماً لا يختفي
/// بالتمرير، والفشل رسالة لا صمت.
class DrilldownActionsBar extends StatelessWidget {
  final VoidCallback onPrint;

  const DrilldownActionsBar({super.key, required this.onPrint});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton.icon(
              onPressed: onPrint,
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(S.vouchersPrintOrPdf),
            ),
          ],
        ),
      );
}

/// طباعة تقرير روابط بنمط التقارير (A4 عرضي) — نقطة إخراج واحدة
/// لشاشات هذه الوحدة، والفشل رسالة لا صمت.
///
/// س418 (جولة العلاج الثانية): الكشف الكبير لا يُبنى صامتاً — عتبة
/// [kStatementWarnRows] فما فوق تعرض تحذيره (تقسيم أجزاءً أو ملف واحد
/// أو إلغاء) وكل بناءٍ خلف حوار تقدم قابل للإلغاء — والبناء نفسه
/// بعزل خلفي داخل [buildDocumentPdf] (س418) فلا يجمد الواجهة ولا
/// يضغطها ضغط الذاكرة (بُعد الحجم من PD-1 — س417 بند 6).
Future<void> printDrilldownDoc(
  BuildContext context, {
  DiqqahDatabase? db,
  required String title,
  required List<String> columns,
  required List<List<String>> rows,
  List<(String, String)> footer = const [],
}) async {
  final messenger = ScaffoldMessenger.of(context);
  // س418: عتبة التحذير — الكشف الكبير يُستأنف بإذن صاحبه أو يقسم.
  if (rows.length > kStatementWarnRows) {
    final choice = await confirmBigStatement(context, rows.length);
    if (choice == BigStatementChoice.cancel || !context.mounted) return;
    if (choice == BigStatementChoice.split) {
      return _printStatementParts(
        context,
        db: db,
        title: title,
        columns: columns,
        rows: rows,
        footer: footer,
        messenger: messenger,
      );
    }
  }
  try {
    final bytes = await runPdfBuildWithProgress(
      context,
      rowCount: rows.length,
      build: () => buildDocumentPdf(
        db: db,
        title: title,
        headerPairs: const [],
        columns: columns,
        rows: rows,
        footerPairs: footer,
        format: resolvePageFormat(docKind: 'report'),
      ),
    );
    // الإلغاء رسالته أُظهرت بحواره — لا إخراج ولا صمت.
    if (bytes == null) return;
    await sharePdfBytes(bytes, '$title.pdf');
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text(S.printGenFailed(e, dqTag(e)))),
    );
  }
}

/// س418: إخراج الكشف الكبير أجزاءً — كل جزء [kStatementPartRows] سطرًا
/// بعنوانه «الجزء i من k» وخاتمة الإغلاق بالأخير حصراً (خاتمة الكشف
/// كل الكشف — إثباتها بغير موضعها خداع)، ويُبنى كل جزء خلف حوار تقدم
/// قابل للإلغاء، ثم تُشارك الأجزاء دفعة واحدة برسالة نتيجة.
Future<void> _printStatementParts(
  BuildContext context, {
  DiqqahDatabase? db,
  required String title,
  required List<String> columns,
  required List<List<String>> rows,
  required List<(String, String)> footer,
  required ScaffoldMessengerState messenger,
}) async {
  final parts = partitionStatementRows(rows, kStatementPartRows);
  final files = <XFile>[];
  final dir = await getTemporaryDirectory();
  for (var i = 0; i < parts.length; i++) {
    if (!context.mounted) return;
    final partLabel = S.printPartOf(i + 1, parts.length);
    final bytes = await runPdfBuildWithProgress(
      context,
      rowCount: parts[i].length,
      partLabel: partLabel,
      build: () => buildDocumentPdf(
        db: db,
        title: '$title — $partLabel',
        headerPairs: const [],
        columns: columns,
        rows: parts[i],
        // الخاتمة (رصيد الإغلاق) جزء الأخير حصراً — كل جزء بعنوانه.
        footerPairs: i == parts.length - 1 ? footer : const [],
        format: resolvePageFormat(docKind: 'report'),
      ),
    );
    if (bytes == null) return; // أُلغي — رسالته أُظهرت بالحوار.
    final file = File(p.join(
        dir.path, safeFileName('$title-${i + 1}-of-${parts.length}.pdf')));
    await file.writeAsBytes(bytes, flush: true);
    files.add(XFile(file.path, mimeType: 'application/pdf'));
  }
  await SessionIdleGuard.instance.suspendWhile(() => Share.shareXFiles(files, subject: title, text: S.printDocumentFrom));
  messenger.showSnackBar(
      SnackBar(content: Text(S.printPartsDone(parts.length))));
}

// ─── جسم كشف حساب الطرف (س-147 — النقل من شاشته حرفاً) ───

/// جسم كشف حساب الطرف — كل قيود أرجل طرفه بترتيب الزمن وصافيه
/// التراكمي، وصافيه النهائي يطابق صف الطرف في تقرير الذمم حصراً.
///
/// جسم بلا Scaffold: تعرضه شاشته الكاملة (PartyStatementScreen) كما
/// كانت حرفاً، ويعرضه وجه «كشف الحساب» أعلى بطاقة الطرف باللوحة
/// العريضة وشاشة الجوال كلاهما (س330) — مصدر واحد لا نسختين.
class PartyStatementBody extends StatefulWidget {
  final DiqqahDatabase db;
  final int partyId;
  final String partyName;

  const PartyStatementBody({
    super.key,
    required this.db,
    required this.partyId,
    required this.partyName,
  });

  @override
  State<PartyStatementBody> createState() => _PartyStatementBodyState();
}

class _PartyStatementBodyState extends State<PartyStatementBody> {
  /// الكشف مع صف الطرف وصلاحيات الجلسة معاً — صف الطرف يحمل سقف
  /// الائتمان (F-023) الذي تنبئ به لافتة F-164 عند فتح الكشف («رسالة
  /// لا صمت» F-162)، والصلاحيات تحكم العرض نفسه (س366).
  late final Future<(PartyStatementReport, Party?, RolePermissions?)> _data =
      // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل برمزه وسياقه
      // بالسجل ثم يُعرض ودّياً (الخام للسجل لا لسان المستخدم).
      dqLogged(widget.db, 'statement.party', () async {
    final perms = await widget.db.sessionPermissions();
    final report = await widget.db.partyStatementReport(widget.partyId);
    // س373 (دفعة الصقل 6 — استعلام الثِّقال): صف الطرف الواحد يُقرأ
    // بمفتاحه لا بجدول الأطراف كاملاً — كان الجدول كله يُحمَّل
    // لانتقاء صف واحد فثقل كل فتح على بيانات كبيرة.
    final party = await widget.db.partyById(widget.partyId);
    return (report, party, perms);
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(PartyStatementReport, Party?, RolePermissions?)>(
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
        final (report, party, perms) = snapshot.data!;
        // س366 (الموجة المجمّعة دفعة الأمان 1): الكشف ببابه — وحدة
        // الأطراف وبوابته الفرعية معاً، والتنفيذ في الجسم نفسه فكل
        // مواضعه (شاشته الكاملة ووجه بطاقة الطرف وصفحة الذمم) تتبعه
        // — والمنع رسالة لا صمت (F-016).
        if (perms != null && !roleCanViewPartyStatement(perms)) {
          return Center(
              child: Text(S.drillTileDenied(S.drillHisStatement)));
        }
        final limit = party?.creditLimitBaseMinor;
        final overLimit =
            limit != null && report.closingNetDebitMinor > limit;
        return Column(
          children: [
            Card(
              margin: const EdgeInsets.all(12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Text(widget.partyName,
                        style:
                            Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      S.drillNetFinalNote(formatMinorAmount(report.closingNetDebitMinor)),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            // F-164: تنبيه حد الائتمان عند فتح كشف الطرف — «البائع
            // يرى ويقرر» (رسالة لا منع)، فلا يفتح الكشف صامتاً عن
            // تجاوز يعرفه المالك وحده.
            if (overLimit)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        S.drillCreditLimitExceeded,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context)
                              .colorScheme
                              .onErrorContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        S.drillNetOverLimit(formatMinorAmount(report.closingNetDebitMinor), formatMinorAmount(limit), formatMinorAmount(report.closingNetDebitMinor - limit)),
                        style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onErrorContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            DrilldownActionsBar(
              onPrint: () => printDrilldownDoc(
                db: widget.db,
                context,
                title: S.drillPartyStatementOf(widget.partyName),
                columns: [
                  S.dateLabel,
                  S.drillEntryLabel,
                  S.drillAccountLabel,
                  S.drillDebitLabel,
                  S.drillCreditLabel,
                  S.drillNetLabel
                ],
                rows: [
                  for (final e in report.entries)
                    [
                      e.moveDate,
                      e.moveNumber,
                      e.accountCode,
                      formatMinorAmount(e.debitMinor),
                      formatMinorAmount(e.creditMinor),
                      formatMinorAmount(e.runningNetDebitMinor),
                    ],
                ],
                footer: [
                  (
                    S.drillNetFinalFormula,
                    formatMinorAmount(report.closingNetDebitMinor),
                  ),
                ],
              ),
            ),
            Expanded(
              // س418: بناء السطر عند طلبه (ListView.builder) — الكشف
              // الطويل بذاكرة أسطره المرئية لا قائمة كاملة محمولة.
              child: report.entries.isEmpty
                  ? Center(child: Text(S.drillNoEntriesParty))
                  : ListView.builder(
                      itemCount: report.entries.length,
                      itemBuilder: (context, i) {
                        final e = report.entries[i];
                        return ListTile(
                          dense: true,
                          title: Text(S.drillRowSummary(
                              e.moveDate, e.moveNumber, e.accountCode)),
                          subtitle: Text(S.periodsDebitCreditLine(
                              formatMinorAmount(e.debitMinor),
                              formatMinorAmount(e.creditMinor))),
                          trailing: Text(S.drillNetOf(
                              formatMinorAmount(e.runningNetDebitMinor))),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

// ─── جسم حركة المادة (س-145/D-136 — النقل من شاشته حرفاً) ───

/// جسم حركة الصنف الواحد — لقطات مخزونه من سجل الحركات بفاتورتها
/// وتاريخها ومستودعها، بترتيب الورود (لقطات لا تعدل — F-140).
///
/// جسم بلا Scaffold: تعرضه شاشته الكاملة (ItemStockMovesScreen) كما
/// كانت حرفاً، ويعرضه وجه «حركة الصنف» أعلى بطاقة الصنف (س330).
class ItemStockMovesBody extends StatefulWidget {
  final DiqqahDatabase db;
  final int itemId;
  final String itemLabel;

  const ItemStockMovesBody({
    super.key,
    required this.db,
    required this.itemId,
    required this.itemLabel,
  });

  @override
  State<ItemStockMovesBody> createState() => _ItemStockMovesBodyState();
}

class _ItemStockMovesBodyState extends State<ItemStockMovesBody> {
  /// س375 (دفعة الصقل 8): القراءة قابلة للتجديد — عودة التفرّع من
  /// سطورها (تعديل بطاقة الطرف من سطر حركته) تجددها (F-016).
  late Future<(List<ItemStockMoveRow>, RolePermissions?)> _data;

  @override
  void initState() {
    super.initState();
    _data = _read();
  }

  Future<(List<ItemStockMoveRow>, RolePermissions?)> _read() =>
      // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
      dqLogged(widget.db, 'statement.item_moves', () async {
    final perms = await widget.db.sessionPermissions();
    final rows = await widget.db.itemStockMovesReport(widget.itemId);
    return (rows, perms);
  });

  Future<void> _reload() async =>
      // جسم الكتلة يعيد فراغاً — سهم يعيد المستقبل يرمي تأكيد
      // setState (درس س375) فيبتلعه التقاط الورقة بصمتاً.
      setState(() {
        _data = _read();
      });

  /// س366: اسم الطرف المعروض بسطر الحركة — الاسم الحقيقي لمن يملك رؤية
  /// الأطراف، وسطر بديل لمن لا يملكها (السطر يبقى فالمجاميع لا تتشوه
  /// — إظهار الواقع F-016)، والفراغ للمستندات المخزنية بلا طرف أصلاً.
  String _partyCell(ItemStockMoveRow r, bool canSeeParty) {
    if (r.partyName == null) return '—';
    return canSeeParty ? r.partyName! : S.drillPartyHidden;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(List<ItemStockMoveRow>, RolePermissions?)>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
          return Center(
              child: Text(
                  dqLoadErrorText(snapshot.error!, S.drillItemMovement)));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final (rows, perms) = snapshot.data!;
        // س366: الحركة ببابها — وحدة الأصناف وبوابتها الفرعية معاً،
        // والتنفيذ في الجسم فكل مواضعه (شاشته ووجه بطاقة الصنف) تتبعه
        // — والمنع رسالة لا صمت (F-016).
        if (perms != null && !roleCanViewItemMoves(perms)) {
          return Center(
              child: Text(S.drillTileDenied(S.drillItemMovement)));
        }
        final canSeeParty = perms?.allows('parties') ?? true;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(widget.itemLabel,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            DrilldownActionsBar(
              onPrint: () => printDrilldownDoc(
                db: widget.db,
                context,
                title: S.drillItemMovementOf(widget.itemLabel),
                columns: [
                  S.dateLabel,
                  S.drillDocumentLabel,
                  S.partyLabel,
                  S.vouchersTypeLabel,
                  S.printQtyCol,
                  S.stockCountWarehouseLabel,
                  S.drillValueLabel
                ],
                rows: [
                  for (final r in rows)
                    [
                      // الدفعة 23 (F-167/D-183): الهجري بجانب
                      // الميلادي حين يُفعَّل الخيار — عرض لا إدخال.
                      displayDate(r.dateText),
                      stockMoveDocLabel(r.docKind, r.docNumber),
                      _partyCell(r, canSeeParty),
                      r.isIn ? S.drillInbound : S.drillOutbound,
                      '${r.qtyBase}',
                      r.warehouseName ?? '—',
                      formatMinorAmount(r.valueBaseMinor),
                    ],
                ],
              ),
            ),
            Expanded(
              // س418: بناء السطر عند طلبه (ListView.builder) — بنمط
              // كشف الصندوق والطرف ذاته (بُعد الذاكرة الشاشي).
              child: rows.isEmpty
                  ? Center(child: Text(S.drillNoMovementItem))
                  : ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (context, i) {
                        final r = rows[i];
                        return ListTile(
                          dense: true,
                          // س366: عمود الطرف في السطر — الاسم الأهم
                          // (كلمة المالك)، ومحجوب لمن لا يملك رؤيته
                          // بلا حذف السطر.
                          title: Text('${displayDate(r.dateText)}'
                              ' · ${stockMoveDocLabel(r.docKind, r.docNumber)}'
                              ' · ${_partyCell(r, canSeeParty)}'),
                          subtitle: Text(
                              '${r.isIn ? S.drillInbound : S.drillOutbound} ${r.qtyBase}'
                              ' · ${r.warehouseName ?? '—'}'),
                          trailing: Text(
                              formatMinorAmount(r.valueBaseMinor)),
                          // س-143/D-135: كل اسم طرف يُقرأ مدخلاً إلى
                          // بطاقته — والاسم المحجوب ليس اسماً فلا
                          // يُنقر (س366).
                          onTap: canSeeParty && r.partyName != null
                              ? () => showPartySheet(
                                  context,
                                  widget.db,
                                  r.partyId!,
                                  r.partyName!,
                                  // س375: العودة من الورقة تجدد
                                  // القراءة — اسم الطرف بسطورها
                                  // قد تغيّر بيد الورقة.
                                  onEdited: _reload)
                              : null,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

// ─── جسم أعمار ذمة الطرف (س339 — لوحة شل تبويب الأعمار) ───

/// جسم أعمار ذمة الطرف — توزيعها على فوهج التقرير بلسانه وفواتيرها
/// المفتوحة بيوم استحقاقها وتأخرها (قراءة فوق صف التقرير حصراً —
/// لا قارئة جديدة: [AgingPartyRow] يحمل فواتيره أصلاً).
///
/// جسم بلا Scaffold: تعرضه لوحة شل تبويب الأعمار حصراً (س339) — لا
/// شاشة كاملة له فعند الحد وأدنه لا نقرة أصلاً كما كان (لا موضع
/// مختبر قائم يتحرك) — ووجه الفواتير بالصيغة القائمة بورقة التقارير
/// ذاتها (س-135/D-135 — عرف F-166: مصدر واحد).
class AgingPartyDetailBody extends StatelessWidget {
  final AgingPartyRow party;

  /// لسان الفوهج من التقرير المختار منه الطرف — يمر معه فلا تُبنى
  /// الفوهج من مصدر ثانٍ (عقد D-149: القيمة تطابق بالهوية).
  final List<String> bucketLabels;

  const AgingPartyDetailBody({
    super.key,
    required this.party,
    required this.bucketLabels,
  });

  /// حالة استحقاق الفاتورة — الصيغة القائمة بورقة التقارير حرفاً:
  /// سالب غير مستحق، وصفر استحقاق اليوم، وما عدادهما متأخر بأيامه.
  String _dueState(AgingInvoiceRow inv) => inv.daysOver < 0
      ? S.notDue
      : inv.daysOver == 0
          ? S.dueToday
          : S.overdueDays(inv.daysOver);

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        Card(
          margin: const EdgeInsets.all(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(party.partyName,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(party.theyOweUs
                    ? S.theyOweUsOpen
                    : S.weOweThemOpen),
                const SizedBox(height: 4),
                Text(
                  S.agingDetailTotalOf(
                      formatMinorAmount(party.totalMinor)),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        ListTile(
          dense: true,
          title: Text(S.agingDetailBucketsLabel,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        // الفوهج بطول الصف القائم بعينه (طول الفوهج + 2 دائماً) —
        // والتسمية من لسان التقرير المار مع الاختيار.
        for (var i = 0;
            i < party.bucketMinor.length && i < bucketLabels.length;
            i++)
          ListTile(
            dense: true,
            key: ValueKey('aging_detail_bucket_$i'),
            title: Text(bucketLabels[i]),
            trailing: Text(
              formatMinorAmount(party.bucketMinor[i]),
              style: TextStyle(
                fontWeight: party.bucketMinor[i] > 0
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),
        const Divider(height: 1),
        ListTile(
          dense: true,
          title: Text(S.agingDetailInvoicesLabel,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        for (final inv in party.invoices)
          ListTile(
            dense: true,
            key: ValueKey('aging_detail_invoice_${inv.invoiceId}'),
            title: Text(S.invoiceNumber(inv.number)),
            subtitle: Text(S.dueDateWith(
                inv.dueDate ?? inv.invoiceDate, _dueState(inv))),
            trailing: Text(formatMinorAmount(inv.remainingBaseMinor)),
          ),
      ],
    );
  }
}
