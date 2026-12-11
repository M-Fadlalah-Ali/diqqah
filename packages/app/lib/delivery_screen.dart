import 'dart:typed_data' show Uint8List;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
import 'invoices_screen.dart' show InvoiceDetailScreen;
import 'print_service.dart';
import 'delivery_summary.dart';
import 'dq_log.dart';
import 'empty_state.dart';
import 'list_display.dart';
import 'share_flow.dart';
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

  /// د6 (س315): الصفوف المفلترة — تُلتقط من باني القائمة بلا setState
  /// (عرف س301) لخدمة مشاركة الأرشيف ونطاقَيها (ب) و(أ).
  List<UndeliveredLineRow> _filteredRows = const [];

  /// د6 (س315 — التقسيم المتدرج للشاشات الناقصة): الحد المتدرج بنمط
  /// list_display.dart (س221/س223) — شحنة [kListDisplayPageSize] صفّاً
  /// ثم توسيع بضغطة ويصفر مع كل قراءة جديدة فالفلتر المنعش يبدأ
  /// من أعلى القائمة — والقراءة كاملة كما هي والحد بناء واجهة حصراً.
  int _displayLimit = kListDisplayPageSize;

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
      // د6 (س315): قراءة جديدة فالحد المتدرج يصفر — البدء من أعلى
      // القائمة (عقد س223).
      _displayLimit = kListDisplayPageSize;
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
        SnackBar(content: Text(S.deliveryFlagUpdateFailed(e, dqTag(e)))),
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

  /// د6 (س315 — تعميم المشاركة الثنائية للتسليم): مشاركة القائمة
  /// بمسار المشاركة الموحد (D-258/D-313) — الصيغ الثلاث دائماً (PDF
  /// المطبوع القائم لا يُحذف وCSV وأكسل بالبنية ذاتها — F-166: الثلاث
  /// صورٌ واحدة لعرضٍ واحد) فالنطاقات الثلاثة بصدقها فالوجهة —
  /// (ج) كل الأسطر غير المستلمة من البداية بلا فلتر ولا بحث،
  /// و(ب) نتيجة الفلتر والبحث الجاريين كاملة،
  /// و(أ) صفح العرض المعروضة بتدريجها (س223) — والقوائم والذيل عين
  /// المطبوع القائم حرفاً بأساس عدّه الجاري.
  Future<List<UndeliveredLineRow>> _shareScopeRows(
      DiqqahShareScope scope) async {
    switch (scope) {
      case DiqqahShareScope.allRecords:
        return await widget.db.undeliveredSaleLinesReport();
      case DiqqahShareScope.filtered:
        return _filteredRows;
      case DiqqahShareScope.displayed:
        return listDisplayPage(_filteredRows, limit: _displayLimit);
    }
  }

  Future<void> _share() async {
    final rows = _filteredRows;
    if (rows.isEmpty) return;
    if (!mounted) return;
    await showDiqqahShareFlow(
      context,
      db: widget.db,
      pdfName: S.deliveryPdfName,
      csvName: S.deliveryCsvName,
      excelName: S.deliveryXlsxName,
      logContext: 'delivery.share',
      scopes: DiqqahShareScope.values,
      buildPdf: (scope) async {
        final scoped = await _shareScopeRows(scope);
        return _buildDeliveryPdf(scoped);
      },
      buildCsv: (scope) async {
        final scoped = await _shareScopeRows(scope);
        return buildCsvSnapshot(
          title: S.deliveryTitle,
          columns: _deliveryShareColumns,
          rows: _deliveryShareRows(scoped),
          footer: _deliveryShareFooter(scoped),
        );
      },
      buildExcel: (scope) async {
        final scoped = await _shareScopeRows(scope);
        return buildXlsxSnapshot(
          title: S.deliveryTitle,
          columns: _deliveryShareColumns,
          rows: _deliveryShareRows(scoped),
          footer: _deliveryShareFooter(scoped),
        );
      },
    );
  }

  /// د6 (س315): قسيمة المطبوع القائم (دفعة 12) — تُبنى لكل نطاق
  /// بأساس عدّه الجاري (الفشل رسالة عربية داخل مسار المشاركة الذي
  /// يحرس فشله) — وزر الطباعة القديم دخل المسار فصار خيار صيغته
  /// الأولى (عرف س302).
  Future<Uint8List> _buildDeliveryPdf(
      List<UndeliveredLineRow> rows) async {
    return buildDocumentPdf(
      db: widget.db,
      title: S.deliveryTitle,
      headerPairs: const [],
      columns: _deliveryShareColumns,
      rows: _deliveryShareRows(rows),
      footerPairs: _deliveryShareFooter(rows),
      format: resolvePageFormat(docKind: 'report'),
    );
  }

  /// د6 (س315): أعمدة المشاركة وصفوفها وذيلها — عين أعمدة المطبوع
  /// القائم حرفاً (عرف F-166: الثلاث صورٌ واحدة لعرضٍ واحد).
  static final List<String> _deliveryShareColumns = [
    S.printItemCol,
    S.printQtyCol,
    S.deliveryInvoiceCol,
    S.dateLabel,
    S.partyLabel,
    S.deliverySupplierCol,
    S.deliveryNoteCol,
  ];

  static List<List<String>> _deliveryShareRows(
          List<UndeliveredLineRow> rows) =>
      [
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
      ];

  /// د6 (س315): ذيل المشاركة — بأساس العدّ الجاري (س-148/D-138: الكميات
  /// بوحداتها أو الأسطر بعددها) — طريقة حالة لا ثابتة لأن الأساس
  /// حقل الشاشة الجاري.
  List<(String, String)> _deliveryShareFooter(
          List<UndeliveredLineRow> rows) =>
      [
        if (_basis == DeliveryBasis.quantities)
          (
            S.deliveryUndeliveredQtyTotal,
            groupedQuantitiesText(quantitiesByUnit(
                [for (final r in rows) (r.qtyBase, r.unitName)])),
          )
        else
          (S.deliveryUndeliveredLinesCount, '${rows.length}'),
      ];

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
          // د6 (س315): الالتقاط بلا setState عرف س301 — لخدمة مشاركة
          // الأرشيف ونطاقَيها (ب) و(أ).
          _filteredRows = rows;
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
                      // د6 (س315 — تعميم المشاركة الثنائية للتسليم):
                      // مشاركة القائمة بمسار المشاركة الموحد — أيقونة
                      // واحدة (D-257) تفتح الصيغ الثلاث فالنطاقات الثلاثة
                      // فالوجهة — وتعطيلها بلا صفوف فلا زر ميت (عرف زر
                      // تسليم الكل) — وزر الطباعة القديم دخل المسار فصار
                      // خيار صيغته الأولى.
                      IconButton(
                        tooltip: S.shareAction,
                        icon: const Icon(Icons.ios_share),
                        onPressed:
                            rows.isEmpty ? null : () => _share(),
                      ),
                    ],
                  ),
                ],
              ),
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        // د6 (س315 — حالة الفراغ للشاشات الناقصة): القرص
                        // الهويّي بدل النص العائم (س225) — واللسان
                        // القائم حرفاً فلا لسان يُبتدع.
                        child: DiqqahEmptyState(
                          icon: Icons.local_shipping_outlined,
                          message: S.deliveryAllDelivered,
                        ),
                      )
                    : Builder(
                        builder: (context) {
                          // د6 (س315 — التقسيم المتدرج): شحنة
                          // [kListDisplayPageSize] صفّاً ثم زر التوسيع
                          // بعدّاد الباقي (س221/س223) — القراءة كاملة
                          // والحد بناء واجهة حصراً.
                          final shown = listDisplayPage(rows,
                              limit: _displayLimit);
                          final remaining = rows.length - shown.length;
                          return ListView(
                            children: [
                              for (final row in shown)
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
                              if (remaining > 0)
                                listDisplayExpandButton(
                                  context: context,
                                  remaining: remaining,
                                  onExpand: () => setState(() =>
                                      _displayLimit +=
                                          kListDisplayPageSize),
                                ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      )),
    );
  }
}
