import 'package:flutter/material.dart';

import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
// س223: الحد المتدرج الموحد لقوائم المستندات (المتبقي من د5).
import 'list_display.dart';
// س328: نافذة تفصيل التحويل المرحّل — المصدر الموحد بسجل المستودعات.
import 'stock_doc_details.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'dq_log.dart';
import 'date_picker.dart';
import 'form_guard.dart';
import 'l10n/app_strings.dart';

/// شاشة التحويل بين مستودعين — س-18/F-045 (الدفعة 24 أولى م2).
///
/// النموذج: من مستودع نشط إلى مستودع نشط + أسطر أصناف بكمياتها
/// بالوحدة الأساسية (وحدات التعبئة دفعة تالية من م2) + التاريخ
/// افتراضه اليوم قابلاً للتعديل (س-111/D-108). زر «حفظ وترحيل»
/// يرحّل مباشرة — بلا مسودة (س-18: الرفض قبل الكتابة حصراً) — ورسالة
/// المدقق بأول خطأ صادقة (نمط س-36 «رسالة واحدة أول خطأ») من سجل
/// الوصاف الواحد لا صياغة واجهة موازية. والسجل أعلى القائمة يعرض
/// آخر التحويلات بالأرقام الموحدة.
class TransfersScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const TransfersScreen({super.key, required this.db});

  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
  List<WarehouseRow> _warehouses = [];
  List<Item> _items = [];
  List<StockTransferListRow> _transfers = [];

  /// س223 — الحد المتدرج لمعاينة آخر التحويلات (المتبقي من د5 بنمط
  /// list_display.dart): كان السقف الصلب take(10) يحجب الأقدم نهائياً
  /// والقراءة كاملة (الأحدث أولاً) فالحد بناء واجهة حصراً والوجود
  /// كله متاح بالتوسع المتكرر.
  int _displayLimit = kListDisplayPageSize;
  Map<int, int> _availByItem = {};
  int? _fromId;
  int? _toId;
  int? _pickerItemId;
  late final TextEditingController _date;
  final TextEditingController _qty = TextEditingController();
  // س113: مستوى التعبئة للصنف المختار — نمط الإذنين والفواتير.
  List<UnitGroupLevel> _pickedLevels = [];
  int? _pickedLevelId;
  final List<TransferLineDraft> _lines = [];
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _date = TextEditingController(
        text: DateTime.now().toIso8601String().substring(0, 10));
    _reload();
  }

  @override
  void dispose() {
    _date.dispose();
    _qty.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final warehouses =
        (await widget.db.warehousesOf()).where((w) => w.isActive).toList();
    final items = (await widget.db.select(widget.db.items).get())
        .where((i) => i.isActive && i.kind == 'good')
        .toList();
    final transfers = await widget.db.stockTransfersOf();
    if (!mounted) return;
    setState(() {
      _warehouses = warehouses;
      _items = items;
      _transfers = transfers;
      // س223: إعادة تحميل فالحد المتدرج يصفر — البدء من الأحدث.
      _displayLimit = kListDisplayPageSize;
      _fromId ??= warehouses.isEmpty ? null : warehouses.first.id;
      _toId ??= warehouses.length > 1 ? warehouses[1].id : null;
      _error = null;
    });
    await _reloadAvail();
    // د7/س316 (D-280 — نموذج «ترحّل وابق»): اللقطة عقب كل تحميل —
    // الفتح وعقب كل ترحيل ناجح (يُفرغ الأسطر طوعاً فإعادة اللقطة بعده
    // صادقة: ما بقي اختيارات راحة لا محتوى غير محفوظ).
    _capturePristineFormState();
  }

  /// د7/س316: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — المستودعان والصنف
  /// المنتقى ومستواه وكميته والأسطر المجموعة والتاريخ (بحث الصنف
  /// عابر فلا يدخل الصورة — الأسطر وحدها هي المحتوى).
  String _serializeFormState() => [
        '$_fromId|$_toId|$_pickerItemId|$_pickedLevelId',
        _date.text,
        _qty.text,
        for (final l in _lines)
          '${l.itemId}:${l.qtyBase}:${l.unitLevelId}:${l.qtyDoc}',
      ].join('¶');

  void _capturePristineFormState() => _pristineSnapshot = _serializeFormState();

  /// د7/س316: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  /// المتاح لكل صنف من المستودع المصدر المختار (نمط D-106 قراءة خالصة).
  Future<void> _reloadAvail() async {
    final from = _fromId;
    if (from == null) return;
    final avail = await widget.db.stockQuantitiesByItem(warehouseId: from);
    if (!mounted) return;
    setState(() => _availByItem = avail);
  }

  /// س113: مستويات مجموعة الصنف المختار — والاختيار يعود للأساسية.
  Future<void> _loadPickedLevels() async {
    final itemId = _pickerItemId;
    if (itemId == null) {
      if (mounted) {
        setState(() {
          _pickedLevels = [];
          _pickedLevelId = null;
        });
      }
      return;
    }
    final item = _items.firstWhere((i) => i.id == itemId);
    final gid = item.unitGroupId;
    final levels =
        gid == null ? <UnitGroupLevel>[] : await widget.db.levelsOfGroup(gid);
    if (!mounted) return;
    setState(() {
      _pickedLevels = levels;
      _pickedLevelId = null;
    });
  }

  void _addLine() {
    final itemId = _pickerItemId;
    if (itemId == null) return;
    final item = _items.firstWhere((i) => i.id == itemId);
    final qty = int.tryParse(_qty.text.trim()) ?? 0;
    if (item.kind != 'good') {
      setState(() => _error = S.transfersServiceRejected);
      return;
    }
    if (_lines.any((l) => l.itemId == item.id)) {
      setState(() => _error = S.stockDocsItemDuplicated);
      return;
    }
    if (qty <= 0) {
      setState(() => _error = S.transfersQtyPositive);
      return;
    }
    if (_fromId == _toId && _fromId != null) {
      setState(() => _error = S.transfersSameWarehouse);
      return;
    }
    int qtyBase = qty;
    int? levelId;
    int? factorAtEntry;
    if (_pickedLevelId != null) {
      final level = _pickedLevels.firstWhere((l) => l.id == _pickedLevelId);
      levelId = level.id;
      factorAtEntry = level.factor;
      qtyBase = qty * level.factor;
    }
    setState(() {
      _lines.add(TransferLineDraft(
        itemId: item.id,
        qtyBase: qtyBase,
        unitLevelId: levelId,
        qtyDoc: levelId == null ? null : qty,
        factorAtEntry: factorAtEntry,
      ));
      _qty.clear();
      _error = null;
    });
  }

  Future<void> _post() async {
    final from = _fromId;
    final to = _toId;
    if (from == null || to == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final draft = StockTransferDraft(
      dateText: _date.text.trim(),
      fromWarehouseId: from,
      toWarehouseId: to,
      lines: List<TransferLineDraft>.unmodifiable(_lines),
    );
    try {
      final id = await widget.db.stockTransferPost(draft);
      final head = (await widget.db.customSelect(
        'SELECT number FROM stock_transfers WHERE id = ?',
        variables: [Variable.withInt(id)],
      ).getSingle())
          .data['number'] as String;
      if (!mounted) return;
      setState(() {
        _lines.clear();
        _qty.clear();
        _error = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 5),
          content: Text(S.transfersPostedDone(head)),
        ));
      }
      await _reload();
    } on StockTransferValidationException catch (e) {
      await dqLog(widget.db, e, context: 'transfer.post');
      if (!mounted) return;
      setState(
          () => _error = '${firstStockTransferError(e.errors)}${dqTag(e)}');
    } catch (e) {
      await dqLog(widget.db, e, context: 'transfer.post');
      if (!mounted) return;
      setState(() => _error = '$e${dqTag(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPost =
        _fromId != null && _toId != null && _fromId != _toId && !_busy;
    // د7/س316 (D-280): حماية الفقدان — الترحيل الناجح يُفرغ طوعاً
    // فلا يمر بالبوابة، ومغادرة نموذجٍ جمع أسطره دون ترحيل تُوقف على
    // نافذة القرار («متابعة التحرير» أو «تجاهل والمغادرة»).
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
        appBar: AppBar(title: Text(S.transfersTitle)),
        body: ListView(
          padding: EdgeInsets.fromLTRB(diqqahAdaptiveHorizontalMargin(context),
              12, diqqahAdaptiveHorizontalMargin(context), 12),
          children: [
            if (_error != null)
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(_error!,
                      style: TextStyle(
                          color:
                              Theme.of(context).colorScheme.onErrorContainer)),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _fromId,
                    decoration:
                        InputDecoration(labelText: S.stockDocsFromWarehouse),
                    items: [
                      for (final w in _warehouses)
                        DropdownMenuItem<int>(value: w.id, child: Text(w.name)),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _fromId = value;
                        _error = null;
                      });
                      _reloadAvail();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_back),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _toId,
                    decoration:
                        InputDecoration(labelText: S.stockDocsToWarehouse),
                    items: [
                      for (final w in _warehouses)
                        DropdownMenuItem<int>(value: w.id, child: Text(w.name)),
                    ],
                    onChanged: (value) => setState(() {
                      _toId = value;
                      _error = null;
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _date,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                  labelText: S.currenciesDateHint,
                  suffixIcon: calendarPickerSuffix(context, _date)),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _pickerItemId,
              decoration: InputDecoration(labelText: S.printItemCol),
              items: [
                for (final item in _items)
                  DropdownMenuItem<int>(
                      value: item.id,
                      child: Text(itemDisplayLabel(item.name, item.sku))),
              ],
              onChanged: (itemId) async {
                setState(() => _pickerItemId = itemId);
                await _loadPickedLevels();
              },
            ),
            const SizedBox(height: 8),
            // س113: قائمة مستوى التعبئة لصنف مجموعة — والأساسية افتراضاً.
            if (_pickedLevels.isNotEmpty) ...[
              DropdownButtonFormField<int?>(
                initialValue: _pickedLevelId,
                decoration: InputDecoration(labelText: S.stockDocsUnitCol),
                items: [
                  DropdownMenuItem<int?>(
                      value: null, child: Text(S.stockCountBaseUnit)),
                  for (final l in _pickedLevels)
                    DropdownMenuItem<int?>(
                        value: l.id, child: Text('${l.name} ×${l.factor}')),
                ],
                onChanged: (v) => setState(() => _pickedLevelId = v),
              ),
              if (_pickedLevelId != null && _qty.text.trim().isNotEmpty)
                Text(S.stockCountBaseEquivalent(
                    (int.tryParse(_qty.text.trim()) ?? 0) *
                        _pickedLevels
                            .firstWhere((l) => l.id == _pickedLevelId)
                            .factor)),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _qty,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: S.printQtyCol),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _pickerItemId == null ? null : _addLine,
                  icon: const Icon(Icons.add),
                  label: Text(S.stockDocsAddLine),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_lines.isNotEmpty) ...[
              for (var i = 0; i < _lines.length; i++)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                        '${_itemLabel(_lines[i].itemId)} × ${_lines[i].qtyBase}'),
                    subtitle: Text(S.transfersAvailableOf(
                        _availByItem[_lines[i].itemId] ?? 0)),
                    trailing: IconButton(
                      tooltip: S.stockDocsRemoveLine,
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () => setState(() => _lines.removeAt(i)),
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 4),
            FilledButton.icon(
              onPressed: canPost && _lines.isNotEmpty ? _post : null,
              icon: const Icon(Icons.check),
              label: Text(S.vouchersSaveAndPost),
            ),
            const Divider(height: 24),
            Text(S.transfersRecentList,
                style: Theme.of(context).textTheme.titleMedium),
            // س223 (المتبقي من د5): الحد المتدرج الموحد بدل السقف الصلب
            // take(10) — القراءة كاملة والحد بناء واجهة حصراً فالأقدم
            // متاح بالتوسع بدل حجبه نهائياً.
            // س328 (سؤال المالك «كيف سأستعرضها؟»): قائمة «آخر
            // التحويلات» بنمذج التحويل تلتحق بنقرة التفاصيل — النافذة
            // ذاتها التي بسجل المستودعات (مصدر موحد لا نسخة ثانية).
            for (final transfer
                in listDisplayPage(_transfers, limit: _displayLimit))
              ListTile(
                key: ValueKey('stock_transfer_row_${transfer.id}'),
                dense: true,
                leading: const Icon(Icons.swap_horiz),
                title: Text(
                    '${transfer.number} — ${transfer.fromName ?? S.stockCountQuestionAlone} ← '
                    '${transfer.toName ?? S.stockCountQuestionAlone}'),
                subtitle: Text(S.transfersRowSummary(
                    transfer.transferDate,
                    transfer.lineCount,
                    formatMinorAmount(transfer.totalValueMinor))),
                onTap: () => showStockTransferDetails(
                    context, widget.db, transfer, onChanged: _reload),
              ),
            if (_transfers.length > _displayLimit)
              listDisplayExpandButton(
                context: context,
                remaining: _transfers.length - _displayLimit,
                onExpand: () =>
                    setState(() => _displayLimit += kListDisplayPageSize),
              ),
          ],
        ),
      ),
    );
  }

  String _itemLabel(int itemId) {
    for (final item in _items) {
      if (item.id == itemId) return itemDisplayLabel(item.name, item.sku);
    }
    return S.stockDocsItemNumber(itemId);
  }
}
