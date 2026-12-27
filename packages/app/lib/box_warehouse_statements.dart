import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'dq_log.dart';
import 'empty_state.dart';
import 'hijri_display.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'statement_views.dart' show DrilldownActionsBar, printDrilldownDoc;
import 'l10n/app_strings.dart';

// ═══════════════════════════════════════════════════════════════════
// س331 — كشفا الصندوق والمستودع (بقرار المالك بس330 «يمكن إفراده بدفعة
// لاحقة» وأمره «إن كان بإمكانك تنفيذ كشف الصندوق والمستودع وم7 قبل
// المزامنة دون تعارضات مع بناء النسخة 0.314 فافعل»): كلتا الشاشتين
// جسمٌ بلا Scaffold تعرضه لوحة الشل فوق الحد (embedded فبلا رجوع —
// الشل يملك التنقل) وشاشته الكاملة تحته وعنده وأدنه — بنمط بيت
// الأجسام الموحد statement_views نفسه (عرف F-166: جسم واحد للفتحين
// فلا نسختين) — وبيت مستقل هنا ليبقى كل ملف تحت حد م6.
//
// جسمان خالصان: قراءة فوق ما رُحّل حصراً بلا جلب جديد ولا حساب —
// والرصيد الجاري بجانب كل سطر (س7) — والطباعة بمسار القوائم
// الموحد printDrilldownDoc (س302).
// ═══════════════════════════════════════════════════════════════════

/// تسمية مستند سطر كشف الصندوق — من نوعه ورقمه بالمفاتيح ودوال
/// المجال القائمة (لا نص مخزن — عقد D-089): السند بنوعه والفاتورة
/// بنوعها والبقية بقالبها.
String _boxDocLabel(BoxStatementEntry e) {
  switch (e.docType) {
    case 'voucher':
      return '${VoucherKind.fromStorage(e.docKind ?? '').label}'
          ' ${e.docNumber ?? '—'}';
    case 'invoice':
      return '${InvoiceKind.fromStorage(e.docKind ?? '').label}'
          ' ${e.docNumber ?? '—'}';
    case 'box_transfer':
      return S.warehousesTransferOf(e.docNumber ?? '—');
    case 'cash_adjustment':
      return '${S.vouchersAdjustmentTitle} ${e.docNumber ?? '—'}';
    case 'bank_reconciliation':
      return '${S.bankReconTitle} ${e.docNumber ?? '—'}';
    case 'opening':
      return '${S.boxStatementOpeningDoc}'
          '${(e.docNumber ?? '').isEmpty ? '' : ' ${e.docNumber}'}';
    default:
      return S.boxStatementOrphanDoc;
  }
}

/// جسم كشف الصندوق — حركاته بترتيب الزمن بالرصيد الجاري بعد كل حركة،
/// وخاتمته رصيد الصندوق بعينه (ضابط القارئة).
class BoxStatementBody extends StatefulWidget {
  final DiqqahDatabase db;
  final int boxId;
  final String boxName;

  const BoxStatementBody({
    super.key,
    required this.db,
    required this.boxId,
    required this.boxName,
  });

  @override
  State<BoxStatementBody> createState() => _BoxStatementBodyState();
}

class _BoxStatementBodyState extends State<BoxStatementBody> {
  /// المستقبل مرة واحدة لعمر الحالة — درس السرد الكسول الموثق.
  /// س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل برمزه وسياقه بالسجل
  /// ثم يُعرض ودّياً (الخام للسجل لا لسان المستخدم).
  late final Future<BoxStatementReport> _data = dqLogged(
      widget.db, 'statement.box',
      () => widget.db.boxStatementReport(widget.boxId));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<BoxStatementReport>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
          return Center(
              child: Text(dqLoadErrorText(
                  snapshot.error!, S.boxStatementOf(widget.boxName))));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final report = snapshot.data!;
        return Column(
          children: [
            Card(
              margin: const EdgeInsets.all(12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Text(widget.boxName,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(S.boxStatementTotalsLine(
                        formatMinorAmount(report.totalInMinor),
                        formatMinorAmount(report.totalOutMinor))),
                    const SizedBox(height: 4),
                    Text(
                      '${S.boxStatementOpeningBalanceLabel}: '
                      '${formatMinorAmount(report.openingBalanceBaseMinor)}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${S.boxStatementClosingLabel}: '
                      '${formatMinorAmount(report.closingBalanceMinor)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            DrilldownActionsBar(
              onPrint: () => printDrilldownDoc(
                db: widget.db,
                context,
                title: S.boxStatementOf(widget.boxName),
                columns: [
                  S.dateLabel,
                  S.drillDocumentLabel,
                  S.drillInbound,
                  S.drillOutbound,
                  S.drillBalanceLabel,
                ],
                rows: [
                  for (final e in report.entries)
                    [
                      displayDate(e.dateText),
                      _boxDocLabel(e),
                      e.isIn ? formatMinorAmount(e.amountBaseMinor) : '—',
                      e.isIn ? '—' : formatMinorAmount(e.amountBaseMinor),
                      formatMinorAmount(e.runningBalanceMinor),
                    ],
                ],
                footer: [
                  (
                    S.boxStatementClosingLabel,
                    formatMinorAmount(report.closingBalanceMinor),
                  ),
                ],
              ),
            ),
            Expanded(
              // س418: بناء السطر عند طلبه (ListView.builder) — كشف
              // الصندوق الطويل بذاكرة أسطره المرئية لا قائمة كاملة
              // (بُعد الذاكرة الشاشي من س417 بند 6).
              child: report.entries.isEmpty
                  ? Center(child: Text(S.boxStatementNoEntries))
                  : ListView.builder(
                      itemCount: report.entries.length,
                      itemBuilder: (context, i) {
                        final e = report.entries[i];
                        return ListTile(
                          dense: true,
                          key: ValueKey('box_statement_row_${e.dateText}_'
                              '${e.docNumber ?? e.docType}_${e.amountBaseMinor}'),
                          title: Text(
                              '${displayDate(e.dateText)} · ${_boxDocLabel(e)}'),
                          subtitle: Text(
                              '${e.isIn ? S.drillInbound : S.drillOutbound} '
                              '${formatMinorAmount(e.amountBaseMinor)}'),
                          trailing: Text(S.drillBalanceOf(
                              formatMinorAmount(e.runningBalanceMinor))),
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

/// شاشة كشف الصندوق — غلاف Scaffold حول جسمه (عرف F-166: الفتحان
/// مصدر واحد). س331: المضمّنة بلوحة الشل بلا رجوع والكاملة برجوعها.
class BoxStatementPage extends StatelessWidget {
  final DiqqahDatabase db;
  final int boxId;
  final String boxName;
  final bool embedded;

  const BoxStatementPage({
    super.key,
    required this.db,
    required this.boxId,
    required this.boxName,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !embedded,
        title: Text(S.boxStatementOf(boxName)),
      ),
      body: DiqqahAdaptiveCenter(
        child: BoxStatementBody(db: db, boxId: boxId, boxName: boxName),
      ),
    );
  }
}

/// تسمية مستند سطر كشف المستودع — من نوعه ورقمه بالمفاتيح القائمة
/// (إذنا الإدخال والإخراج والتحويل بنمط نوافذ س328 والجرد والتجميع
/// بقالبيهما والفاتورة بنوعها من المجال).
String _warehouseDocLabel(WarehouseStatementEntry e) {
  switch (e.docType) {
    case 'invoice':
      return '${InvoiceKind.fromStorage(e.docKind ?? '').label}'
          ' ${e.docNumber ?? '—'}';
    case 'stock_receipt':
      return S.stockDocsInPermitOf(e.docNumber ?? '—');
    case 'stock_issue':
      return S.stockDocsOutPermitOf(e.docNumber ?? '—');
    case 'stock_transfer':
      return S.warehousesTransferOf(e.docNumber ?? '—');
    case 'stock_count':
      return S.warehouseStatementCountDoc(e.docNumber ?? '—');
    case 'assembly':
      return S.warehouseStatementAssemblyDoc(e.docNumber ?? '—');
    default:
      return S.boxStatementOrphanDoc;
  }
}

/// جسم كشف المستودع — حركاته بترتيب مستندها بكمياتها وقيمها المخزنة
/// وقت الترحيل، والقيمة الجارية بعدها، وخاتمته قيمة مخزونه بعينها.
class WarehouseStatementBody extends StatefulWidget {
  final DiqqahDatabase db;
  final int warehouseId;
  final String warehouseName;

  const WarehouseStatementBody({
    super.key,
    required this.db,
    required this.warehouseId,
    required this.warehouseName,
  });

  @override
  State<WarehouseStatementBody> createState() => _WarehouseStatementBodyState();
}

class _WarehouseStatementBodyState extends State<WarehouseStatementBody> {
  /// المستقبل مرة واحدة لعمر الحالة — درس السرد الكسول الموثق.
  /// س374: القراءة مغلّفة بالتسجيل (ككشف الصندوق بعينه).
  late final Future<WarehouseStatementReport> _data = dqLogged(
      widget.db, 'statement.warehouse',
      () => widget.db.warehouseStatementReport(widget.warehouseId));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WarehouseStatementReport>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
          return Center(
              child: Text(dqLoadErrorText(
                  snapshot.error!,
                  S.warehouseStatementOf(widget.warehouseName))));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final report = snapshot.data!;
        return Column(
          children: [
            Card(
              margin: const EdgeInsets.all(12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Text(widget.warehouseName,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(S.boxStatementTotalsLine(
                        formatMinorAmount(report.totalInValueMinor),
                        formatMinorAmount(report.totalOutValueMinor))),
                    const SizedBox(height: 4),
                    Text(S.warehouseStatementItemsWithStock(
                        report.itemsWithStock)),
                    const SizedBox(height: 4),
                    Text(
                      '${S.warehouseStatementStockValue}: '
                      '${formatMinorAmount(report.closingValueMinor)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            DrilldownActionsBar(
              onPrint: () => printDrilldownDoc(
                db: widget.db,
                context,
                title: S.warehouseStatementOf(widget.warehouseName),
                columns: [
                  S.dateLabel,
                  S.drillDocumentLabel,
                  S.itemLabel,
                  S.vouchersTypeLabel,
                  S.printQtyCol,
                  S.drillValueLabel,
                  S.drillBalanceLabel,
                ],
                rows: [
                  for (final e in report.entries)
                    [
                      displayDate(e.dateText),
                      _warehouseDocLabel(e),
                      e.itemLabel,
                      e.isIn ? S.drillInbound : S.drillOutbound,
                      '${e.qtyBase}',
                      formatMinorAmount(e.valueBaseMinor),
                      formatMinorAmount(e.runningValueMinor),
                    ],
                ],
                footer: [
                  (
                    S.warehouseStatementStockValue,
                    formatMinorAmount(report.closingValueMinor),
                  ),
                ],
              ),
            ),
            Expanded(
              // س418: بناء السطر عند طلبه (ListView.builder) — بنمط
              // كشف الصندوق ذاته (بُعد الذاكرة الشاشي).
              child: report.entries.isEmpty
                  ? Center(child: Text(S.warehouseStatementNoEntries))
                  : ListView.builder(
                      itemCount: report.entries.length,
                      itemBuilder: (context, i) {
                        final e = report.entries[i];
                        return ListTile(
                          dense: true,
                          key: ValueKey('warehouse_statement_row_'
                              '${e.dateText}_${e.docNumber ?? e.docType}_'
                              '${e.qtyBase}'),
                          title: Text(
                              '${displayDate(e.dateText)} · ${_warehouseDocLabel(e)}'),
                          subtitle: Text(
                              '${e.itemLabel} · '
                              '${e.isIn ? S.drillInbound : S.drillOutbound} '
                              '${e.qtyBase}'),
                          trailing: Text(S.drillBalanceOf(
                              formatMinorAmount(e.runningValueMinor))),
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

/// شاشة كشف المستودع — غلاف Scaffold حول جسمها (عرف F-166).
class WarehouseStatementPage extends StatelessWidget {
  final DiqqahDatabase db;
  final int warehouseId;
  final String warehouseName;
  final bool embedded;

  const WarehouseStatementPage({
    super.key,
    required this.db,
    required this.warehouseId,
    required this.warehouseName,
    this.embedded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !embedded,
        title: Text(S.warehouseStatementOf(warehouseName)),
      ),
      body: DiqqahAdaptiveCenter(
        child: WarehouseStatementBody(
            db: db, warehouseId: warehouseId, warehouseName: warehouseName),
      ),
    );
  }
}

/// بديل فراغ لوحة شل الصناديق قبل أول اختيار — لسان بيت الشل القائم.
Widget boxStatementPanelPlaceholder() => DiqqahEmptyState(
      icon: Icons.account_balance_wallet_outlined,
      message: S.desktopShellPickBox,
    );

/// بديل فراغ لوحة شل المستودعات قبل أول اختيار.
Widget warehouseStatementPanelPlaceholder() => DiqqahEmptyState(
      icon: Icons.warehouse_outlined,
      message: S.desktopShellPickWarehouse,
    );
