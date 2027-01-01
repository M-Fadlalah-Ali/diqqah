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
// س318 (د8 — D-321): ورقة الفلاتر الموحدة والقُمع.
import 'filter_sheet.dart';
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

  /// س318 (د8 — D-321): عدسة البحث مفتوحة أم لا — بالشريط العلوي.
  bool _searchOpen = false;

  /// س318 (د8 — D-321): موردو الصفوف — تُلتقط من باني القائمة بلا
  /// setState (عرف س301) لخدمة ورقة القُمع وقسم الموردين الرقائق.
  Map<int, String> _suppliers = const {};

  /// س318 (د8): متانة الصفوف المفلترة قبل البناء — انقلابها يستدعي
  /// إعادة بناء الشاشة بإطار تالٍ مرة واحدة (درس س301: زر المشاركة
  /// بالشريط خارج بناء FutureBuilder فلا يتجدد إلا بإعادة بناء الأم).
  bool _filteredEmptyBeforeBuild = true;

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

  /// س318 (د8 — D-321): عدّاد الفلاتر النشطة — المورد حصره (البحث ليس
  /// فلتر قُمع — عرف D-273).
  int get activeFilterCount => _supplierFilter != null ? 1 : 0;

  /// س318 (د8): ورقة قمع الشاشة — بلا شريط مدى (قائمة تشغيلية بلا
  /// تاريخ — D-321: الغائب لا يُحشى شريطاً كاذباً) وقسم الموردين رقائق
  /// من الصفوف المحمولة والتطبيق فوري و«مسح الفلاتر» يمسح ويغلق.
  Future<void> _openFilters() {
    return showDiqqahFilterSheet(
      context: context,
      title: Text(S.filtersAction),
      sectionsBuilder: () => [
        DiqqahFilterSection(
          keyName: 'supplier',
          label: S.deliveryBySupplier,
          selected: _supplierFilter,
          choices: [
            DiqqahFilterChoice(
              value: null,
              label: S.deliveryAllSuppliers,
              icon: Icons.all_inclusive_outlined,
              keyName: 'all',
            ),
            for (final e in _suppliers.entries)
              DiqqahFilterChoice(
                value: e.key,
                label: e.value,
                icon: Icons.local_shipping_outlined,
                keyName: 'supplier_${e.key}',
              ),
          ],
          onSelected: (v) {
            setState(() {
              _supplierFilter = v as int?;
              // د6 (س315): فلتر جديد فالحد المتدرج يصفر (عقد س223).
              _displayLimit = kListDisplayPageSize;
            });
          },
        ),
      ],
      onClear: () {
        setState(() => _supplierFilter = null);
      },
    );
  }

  /// س318 (د8): إغلاق عدسة البحث — يمسح الكلمة فلا يبقى شرط تصفية
  /// خفي بعد إخفاء الحقل (عرف D-273 بسجل الفواتير ذاته).
  void _closeSearch() {
    _search.clear();
    setState(() => _searchOpen = false);
  }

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
      // س374: القراءة مغلّفة بالتسجيل — فشلها يُسجّل ثم يُعرض ودّياً.
      _rows = dqLogged(
          widget.db,
          'delivery.lines',
          () => widget.db.undeliveredSaleLinesReport());
    });
  }

  /// س-139: زر «سُلِّم» — يحفظ علم السطر (D-131) فتغيب من القائمة،
  /// والفشل رسالة لا صمت.
  /// س486 (DV-1): بتأكيد صريح يسمّي السطر — كان بنقرة واحدة تسبق
  /// النظر، والحدث بهوية صاحبه مسجل بالمحرك (HP-2).
  Future<void> _markDelivered(UndeliveredLineRow row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.deliveryConfirmTitle),
        content: Text(S.deliveryConfirmBody(
            '${row.itemSku} ${row.itemName}', '${row.qtyBase} ${row.unitName}')),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(S.stockCountCancelShort)),
          FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(S.deliveryConfirmAction)),
        ],
      ),
    );
    if (confirmed != true) return;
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
    // س-153/D-151: تحرير خانة «ملاحظة التسليم» — والفراغ يمحو الملاحظة.
    // س486 (DV-1): الحوار يملك متحكمه (يُنشأ مع حالته ويُتلَف معها فلا
    // تسريب ولا سباق مع خروجه من الشجرة).
    final saved = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => _DeliveryNoteDialog(
        title: S.deliveryNoteTitle(row.itemName),
        initial: row.deliveryNote ?? '',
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
      buildCsv: (scope, csvSeparator) async {
        final scoped = await _shareScopeRows(scope);
        // ن-91 (م10): الفاصل من الإعدادات — قسيمة التسليم كميات.
        return buildCsvSnapshot(
          title: S.deliveryTitle,
          separator: csvSeparator,
          columns: _deliveryShareColumns,
          // ن-45 (س322): الصنف (0) والطرف (4) والمورد (5) والملاحظة (6)
          // نصوص حرة.
          textColumns:
              const [true, false, false, false, true, true, true],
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
  static List<String> get _deliveryShareColumns => [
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
            // س486 (DV-1): الكمية بوحدتها — عين لسان الملخص (كانت خاماً
            // بلا وحدة فتقرأ وحدةً على غير موجبها).
            '${row.qtyBase} ${row.unitName}',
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
      appBar: AppBar(
        // س318 (د8 — D-321): العدسة تفتح البحث مكان العنوان (الإغلاق
        // يمسح الكلمة فلا يبقى شرط تصفية خفي) والقُمع يفتح ورقة فلاتر
        // الموردين — والمشاركة رحلت من الجسم إلى الشريط (عقد D-273:
        // الجسم للقائمة وحده لا سطر قبله).
        title: _searchOpen
            ? TextField(
                key: const ValueKey('delivery_search_field'),
                controller: _search,
                autofocus: true,
                onChanged: (_) => setState(() {
                  // عقد س223: البحث المنعش يبدأ من أعلى القائمة.
                  _displayLimit = kListDisplayPageSize;
                }),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: S.deliverySearchHint,
                  isDense: true,
                  border: InputBorder.none,
                ),
              )
            : Text(S.deliveryTitleShort),
        actions: [
          // س318: العدسة والإغلاق وجهان لعملة واحدة (عرف D-273).
          if (_searchOpen)
            IconButton(
              key: const ValueKey('delivery_search_close'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.close),
              onPressed: _closeSearch,
            )
          else
            IconButton(
              key: const ValueKey('delivery_search_open'),
              tooltip: S.searchAction,
              icon: const Icon(Icons.search),
              onPressed: () => setState(() => _searchOpen = true),
            ),
          // س318 (د8): القُمع وعلى كتفه عدّاد الفلاتر النشطة — المورد.
          DiqqahFilterFunnelButton(
            activeCount: activeFilterCount,
            onPressed: _openFilters,
          ),
          // د6 (س315): مشاركة القائمة بمسار المشاركة الموحد — رحلت من
          // سطر الجسم إلى الشريط العلوي (عقد D-273 بس318) — والتمكين
          // بمتانة الصفوف المفلترة فلا زر ميت (عرف زر تسليم الكل).
          IconButton(
            tooltip: S.shareAction,
            icon: const Icon(Icons.ios_share),
            onPressed:
                _filteredEmptyBeforeBuild ? null : _share,
          ),
        ],
      ),
      body: DiqqahAdaptiveCenter(child: FutureBuilder<List<UndeliveredLineRow>>(
        future: _rows,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // س374: رسالة ودية برمزها (عرف س107) — والخام للسجل.
            return Center(
                child:
                    Text(dqLoadErrorText(snapshot.error!, S.deliveryTitle)));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data!;
          final rows = _applyFilters(all);
          // د6 (س315): الالتقاط بلا setState عرف س301 — لخدمة مشاركة
          // الأرشيف ونطاقَيها (ب) و(أ).
          _filteredRows = rows;
          // س318 (د8): موردو الصفوف بلا setState عرف س301 — لخدمة قسم
          // الموردين برقائق ورقة القُمع (المصدر باني القائمة ذاته).
          _suppliers = {
            for (final row in all)
              if (row.supplierPartyId != null)
                row.supplierPartyId!: row.supplierName ?? '',
          };
          // س318 (د8): متانة الصفوف المفلطة قبل البناء — انقلابها
          // يستدعي إعادة بناء الأم بإطار تالٍ مرة واحدة (درس س301:
          // زر المشاركة بالشريط يقيّم خارج باني FutureBuilder).
          final nowEmpty = !snapshot.hasData || rows.isEmpty;
          if (_filteredEmptyBeforeBuild != nowEmpty) {
            _filteredEmptyBeforeBuild = nowEmpty;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() {});
            });
          }
          return Column(
            children: [
              // س318 (د8 — D-321): البحث وفلتر المورد رحلا من الجسم إلى
              // الشريط العلوي (عدسة + ورقة قُمع — عقد D-273) فبقي الجسم
              // عدّاده وقائمته.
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
                ],
              ),
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        // س318 (د8): فراغ بلسانين صادقين — كل مسلَّم
                        // (اللسان القائم حرفاً) والمفلتر/المبحوث بلسان
                        // سجلات المستندات القائم بأيقونة البحث.
                        child: DiqqahEmptyState(
                          icon: all.isEmpty
                              ? Icons.local_shipping_outlined
                              : Icons.search_off,
                          message: all.isEmpty
                              ? S.deliveryAllDelivered
                              : S.noSearchResults,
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


/// س486 (DV-1): حوار ملاحظة التسليم — يملك متحكمه فيُنشأ مع حالته
/// ويُتلَف معها (كان يُسرَّب بكل فتح).
class _DeliveryNoteDialog extends StatefulWidget {
  final String title;
  final String initial;

  const _DeliveryNoteDialog({required this.title, required this.initial});

  @override
  State<_DeliveryNoteDialog> createState() => _DeliveryNoteDialogState();
}

class _DeliveryNoteDialogState extends State<_DeliveryNoteDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        decoration: InputDecoration(
          labelText: S.deliveryNoteHint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(S.stockCountCancelShort),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(S.itemsSaveAction),
        ),
      ],
    );
  }
}
