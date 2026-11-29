import 'package:flutter/material.dart';

import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'invoices_screen.dart' show InvoiceDetailScreen;
import 'print_service.dart';
import 'delivery_summary.dart';
import 'dq_log.dart';
import 'l10n/app_strings.dart';

/// شاشة «متابعة التسليم» — س-139/D-133 (دفعة 12) بلفظ المالك «٣. في
/// الهيكلية» وحسمه لسؤال النافذة: شاشة قائمة دائمة لا حوار عابر.
///
/// القائمة: كل سطر بيع غير مستلم — الصنف والكمية، الفاتورة وتاريخها
/// والطرف، المورد المسؤول — الأقدم أولاً. الأفعال: فلتر بالمورد وبحث
/// بالصنف والطرف، زر «سُلِّم» بضغطة واحدة يحفظ فوراً، والنقر على السطر
/// يفتح فاتورته، وطباعة PDF للتقرير المعروض.
///
/// والصلاحية: وحدة مستقلة «delivery» افتراضها بيد المدير حصراً وقابلة
/// للتفويض (D-133 نمط D-049) — والفرض بيد الهيكلية ككل الوحدات.
/// وعلم العمل لا محاسبة: «سُلِّم» تحديث علم السطر حصراً لا قيد ولا
/// حركة مخزون ولا ذمة (D-131).
class DeliveryScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const DeliveryScreen({super.key, required this.db});

  @override
  State<DeliveryScreen> createState() => _DeliveryScreenState();
}

class _DeliveryScreenState extends State<DeliveryScreen> {
  Future<List<UndeliveredLineRow>>? _rows;

  /// فلتر المورد — null الكل، ومعرفه فلترة القائمة المعروضة حصراً.
  int? _supplierFilter;

  /// بحث بالصنف والطرف — نص حر يطابق الاسمين والكود.
  final TextEditingController _search = TextEditingController();

  /// س-148/D-138 (دفعة 14): أساس العدّاد — الافتراضي «مجموع الكميات
  /// بالواحدة» بقائمة منسدلة بخيارَيها في نفس السطر بقرار المالك.
  DeliveryBasis _basis = DeliveryBasis.quantities;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _rows = widget.db.undeliveredSaleLinesReport();
    });
  }

  /// س-139: زر «سُلِّم» بضغطة واحدة — يحفظ علم السطر فوراً (D-131)
  /// فتغيب من القائمة، والفشل رسالة لا صمت.
  Future<void> _markDelivered(UndeliveredLineRow row) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.db.setInvoiceLineDelivered(row.lineId, delivered: true);
      _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'delivery.deliver');
      messenger.showSnackBar(
        SnackBar(content: Text(S.deliveryFlagFailed(e, dqTag(e)))),
      );
    }
  }

  /// س-153/D-151 (دفعة 15): تحرير خانة «ملاحظة التسليم» القصيرة على
  /// السطر غير المستلم — المواصفات الخاصة أو وعد التسليم، والفراغ
  /// يمحو الملاحظة، والفشل رسالة لا صمت.
  Future<void> _editNote(UndeliveredLineRow row) async {
    final controller = TextEditingController(text: row.deliveryNote ?? '');
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.deliveryNoteTitle(row.itemName)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration:       InputDecoration(
            labelText: S.deliveryNoteHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child:       Text(S.stockCountCancelShort),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text),
            child:       Text(S.itemsSaveAction),
          ),
        ],
      ),
    );
    if (!mounted || saved == null) return; // إلغاء بلا مساس
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.db
          .setInvoiceLineDeliveryNote(row.lineId, note: saved);
      _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'delivery.note');
      messenger.showSnackBar(
        SnackBar(content: Text(S.deliverySaveFailed(e, dqTag(e)))),
      );
    }
  }

  /// النقر على السطر يفتح فاتورته (س-139) — والعودة تُحدّث القائمة
  /// إن علّم المالك مربعاً هناك.
  Future<void> _openInvoice(UndeliveredLineRow row) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InvoiceDetailScreen(
            db: widget.db, invoiceId: row.invoiceId),
      ),
    );
    _reload();
  }

  /// طباعة PDF للقائمة المعروضة بفلترها وبحثها الحاليين — قسيمة A4
  /// عرضية بنمط التقارير، والفشل رسالة لا صمت.
  Future<void> _print(List<UndeliveredLineRow> rows) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await buildDocumentPdf(
        db: widget.db,
        title: S.deliveryTitle,
        headerPairs: const [],
        columns:       [
          S.printItemCol,
          S.printQtyCol,
          S.deliveryInvoiceCol,
          S.vouchersDateLabel,
          S.ordersPartyLabel,
          S.deliverySupplierCol,
          S.deliveryNoteCol,
        ],
        rows: [
          for (final row in rows)
            [
              '${row.itemSku} ${row.itemName}',
              '${row.qtyBase}',
              row.invoiceNumber,
              row.invoiceDate,
              row.partyName ?? '—',
              row.supplierName ?? S.deliveryNoSupplier,
              // س-153/D-151: الملاحظة بصف المتابعة المطبوع.
              row.deliveryNote ?? '—',
            ],
        ],
        footerPairs: [
          // س-148/D-138: المطبوع بأساس العد المعروض — الكميات
          // بوحداتها أو الأسطر بعددها.
          if (_basis == DeliveryBasis.quantities)
            (
              S.deliveryUndeliveredQtyTotal,
              groupedQuantitiesText(quantitiesByUnit(
                  [for (final r in rows) (r.qtyBase, r.unitName)])),
            )
          else
            (S.deliveryUndeliveredLinesCount, '${rows.length}'),
        ],
        format: resolvePageFormat(docKind: 'report'),
      );
      await sharePdfBytes(bytes, S.deliveryPdfName);
    } catch (e) {
      await dqLog(widget.db, e, context: 'delivery.print');
      messenger.showSnackBar(
        SnackBar(content: Text(S.printGenFailed(e, dqTag(e)))),
      );
    }
  }

  /// تطبيق الفلتر والبحث على الصفوف — عرضٌ فوق القراءة لا حساب جديد.
  List<UndeliveredLineRow> _applyFilters(List<UndeliveredLineRow> all) {
    final query = _search.text.trim().toLowerCase();
    return [
      for (final row in all)
        if (_supplierFilter == null ||
            row.supplierPartyId == _supplierFilter)
          if (query.isEmpty ||
              row.itemName.toLowerCase().contains(query) ||
              row.itemSku.toLowerCase().contains(query) ||
              (row.partyName ?? '').toLowerCase().contains(query))
            row,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title:       Text(S.deliveryTitleShort)),
      body: DiqqahAdaptiveCenter(child: FutureBuilder<List<UndeliveredLineRow>>(
        future: _rows,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data!;
          final rows = _applyFilters(all);
          final suppliers = <int, String>{
            for (final row in all)
              if (row.supplierPartyId != null)
                row.supplierPartyId!: row.supplierName ?? '',
          };
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        decoration:       InputDecoration(
                          labelText: S.deliverySearchHint,
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _supplierFilter,
                        decoration:
                                  InputDecoration(labelText: S.deliveryBySupplier),
                        items: [
                                DropdownMenuItem<int>(
                              value: null, child: Text(S.deliveryAllSuppliers)),
                          for (final entry in suppliers.entries)
                            DropdownMenuItem<int>(
                                value: entry.key,
                                child: Text(entry.value)),
                        ],
                        onChanged: (value) =>
                            setState(() => _supplierFilter = value),
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    // س-148/D-138: العدّاد بقائمة التبديل بخيارَيها
                    // في نفس السطر — الكميات بالواحدة افتراضاً.
                    child: Row(
                      children: [
                        Text(
                          S.deliveryUndeliveredOf(deliveryHeaderCount(basis: _basis, filteredLines: rows.length, allLines: all.length, filteredQtyByUnit: quantitiesByUnit([for (final r in rows) (r.qtyBase, r.unitName)]))),
                        ),
                        DropdownButton<DeliveryBasis>(
                          value: _basis,
                          underline: const SizedBox.shrink(),
                          items: [
                            for (final b in deliveryBasisChoices)
                              DropdownMenuItem(
                                  value: b,
                                  child:
                                      Text(S.deliveryByOf(deliveryBasisLabel(b)))),
                          ],
                          onChanged: (b) {
                            if (b != null) setState(() => _basis = b);
                          },
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed:
                            rows.isEmpty ? null : () => _print(rows),
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label:       Text(S.vouchersPrintOrPdf),
                      ),
                    ],
                  ),
                ],
              ),
              Expanded(
                child: rows.isEmpty
                    ?       Center(
                        child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                            S.deliveryAllDelivered,
                            textAlign: TextAlign.center),
                      ))
                    : ListView(
                        children: [
                          for (final row in rows)
                            ListTile(
                              title: Text(
                                  '${row.itemSku} ${row.itemName} × ${row.qtyBase} ${row.unitName}'),
                              subtitle: Text(
                                  S.deliveryRowSummary(row.invoiceNumber, row.invoiceDate, row.partyName ?? S.deliveryNoParty, row.supplierName ?? S.deliveryNoSupplier, row.deliveryNote == null || row.deliveryNote!.isEmpty ? '' : S.deliveryNoteSuffix(row.deliveryNote))),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // س-153/D-151: تحرير خانة الملاحظة
                                  // القصيرة على السطر غير المستلم.
                                  IconButton(
                                    tooltip: S.deliveryNoteAction,
                                    icon: const Icon(Icons.edit_note),
                                    onPressed: () => _editNote(row),
                                  ),
                                  FilledButton.tonal(
                                    onPressed: () => _markDelivered(row),
                                    child:       Text(S.deliveryDeliveredBadge),
                                  ),
                                ],
                              ),
                              onTap: () => _openInvoice(row),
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
