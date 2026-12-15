import 'package:flutter/material.dart';

import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'adaptive.dart';
// س223: الحد المتدرج الموحد لقوائم المستندات (المتبقي من د5).
import 'list_display.dart';
import 'empty_state.dart';
// س328: نافذة تفصيل الإذن المرحّل — القراءة الخالصة لأسطره القائمة.
import 'stock_doc_details.dart';
import 'reports_screen.dart' show formatMinorAmount;
import 'dq_log.dart';
import 'date_picker.dart';
import 'form_guard.dart';
import 'l10n/app_strings.dart';

/// شاشة إذني المخزون — إدخال وإخراج (F-209/F-210، الدفعة 26 أولى م2
/// س85/D-189).
///
/// الشاشتان شكل واحد باتجاهين (نمط الإذنين التوأمين بالميثاق 03 §4):
/// - **الإدخال**: زيادة رصيد صنف بسبب نصي إلزامي، والمقابل افتراضه
///   43 «إيرادات أخرى» قابل التغيير من الحسابات المفعلة.
/// - **الإخراج**: نقصان رصيد صنف بسبب نصي إلزامي، والمقابل افتراضه
///   596 «خسائر التلف والأضرار» قابل التغيير، بحماية السالب F-042.
///
/// بلا مسودة (نمط س-18: الرفض قبل الكتابة حصراً) وزر «حفظ وترحيل»
/// يرحّل مباشرة، ورسالة المدقق بأول خطأ صادقة من سجل الوصاف الواحد
/// (نمط س-36)، والقيم بلا إدخال يدوي: الزيادة بتقييم زيادة الجرد
/// المقرر (D-186) والخروج بالمتوسط الحاكم بالامتصاص (F-047/D-067) —
/// فلا خانة تكلفة تعرض شبهة تسعير يدوي لا يملكه الإذن.
enum StockDocDirection { receipt, issue }

/// شاشة الإذن الواحد باتجاهه.
class StockDocScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final StockDocDirection direction;

  const StockDocScreen({
    super.key,
    required this.db,
    required this.direction,
  });

  @override
  State<StockDocScreen> createState() => _StockDocScreenState();
}

class _StockDocScreenState extends State<StockDocScreen> {
  List<WarehouseRow> _warehouses = [];
  List<Item> _items = [];
  List<AccountInfo> _accounts = [];
  List<StockDocListRow> _docs = [];

  /// س223 — الحد المتدرج لمعاينة آخر الإذون (المتبقي من د5 بنمط
  /// list_display.dart): كان السقف الصلب take(10) يحجب الأقدم نهائياً
  /// والقراءة كاملة (الأحدث أولاً) فالحد بناء واجهة حصراً والوجود
  /// كله متاح بالتوسع المتكرر.
  int _displayLimit = kListDisplayPageSize;
  Map<int, int> _availByItem = {};
  int? _warehouseId;
  int? _counterAccountId;
  int? _pickerItemId;
  late final TextEditingController _date;
  late final TextEditingController _reason;
  final TextEditingController _qty = TextEditingController();
  // س113: مستوى التعبئة للصنف المختار — والقائمة عُدّلت من مجموعته.
  List<UnitGroupLevel> _pickedLevels = [];
  int? _pickedLevelId;
  final List<StockDocLineDraft> _lines = [];
  String? _error;
  bool _busy = false;

  bool get _isReceipt => widget.direction == StockDocDirection.receipt;

  String get _title => _isReceipt ? S.stockDocsInPermit : S.stockDocsOutPermit;

  /// حساب المقابل الافتراضي بالكود المعتمد (03 §4): 43 للإدخال
  /// و596 للإخراج — قابل التغيير من الحسابات المفعلة حصراً.
  String get _defaultAccountCode => _isReceipt ? '43' : '596';

  @override
  void initState() {
    super.initState();
    _date = TextEditingController(
        text: DateTime.now().toIso8601String().substring(0, 10));
    _reason = TextEditingController();
    _reload();
  }

  @override
  void dispose() {
    _date.dispose();
    _reason.dispose();
    _qty.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final warehouses =
        (await widget.db.warehousesOf()).where((w) => w.isActive).toList();
    final items = (await widget.db.select(widget.db.items).get())
        .where((i) => i.isActive && i.kind == 'good')
        .toList();
    final accounts = (await widget.db.allLedgerAccounts())
        .where((a) => a.isActive && a.isLeaf)
        .toList();
    final docs = _isReceipt
        ? await widget.db.stockReceiptsOf()
        : await widget.db.stockIssuesOf();
    if (!mounted) return;
    setState(() {
      _warehouses = warehouses;
      _items = items;
      _accounts = accounts;
      _docs = docs;
      // س223: إعادة تحميل فالحد المتدرج يصفر — البدء من الأحدث.
      _displayLimit = kListDisplayPageSize;
      _warehouseId ??= warehouses.isEmpty ? null : warehouses.first.id;
      _counterAccountId ??= _defaultAccountId(accounts);
      _error = null;
    });
    await _reloadAvail();
    // د7/س316 (D-280 — نموذج «ترحّل وابق»): اللقطة عقب كل تحميل —
    // الفتح وعقب كل ترحيل ناجح (يُفرغ الأسطر والسبب طوعاً فإعادة اللقطة
    // بعده صادقة).
    _capturePristineFormState();
  }

  /// د7/س316: لقطة النقاوة — صورة محتوى النموذج القابل للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — المستودع والحساب المقابل
  /// والصنف المنتقى ومستواه وكميته والأسطر والسبب والتاريخ (البحث
  /// عابر فلا يدخل الصورة — الأسطر والسبب هي المحتوى).
  String _serializeFormState() => [
        '$_warehouseId|$_counterAccountId|$_pickerItemId|$_pickedLevelId',
        _date.text,
        _reason.text,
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

  /// المعرف الافتراضي للمقابل بالكود المعتمد — الغياب أول حساب مفعّل.
  int? _defaultAccountId(List<AccountInfo> accounts) {
    for (final a in accounts) {
      if (a.code == _defaultAccountCode) return a.id;
    }
    return accounts.isEmpty ? null : accounts.first.id;
  }

  /// المتاح لكل صنف بالمستودع المختار (نمط D-106 قراءة خالصة) —
  /// يعرض بالإخراج حمايةً ولاعلم المالك قبل الرفض لا بعده.
  Future<void> _reloadAvail() async {
    final w = _warehouseId;
    if (w == null) return;
    final avail = await widget.db.stockQuantitiesByItem(warehouseId: w);
    if (!mounted) return;
    setState(() => _availByItem = avail);
  }

  /// س113: مستويات مجموعة الصنف المختار — والاختيار يعود للأساسية
  /// مع كل صنف جديد (نمط الفواتير س89).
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
      setState(() => _error = S.stockDocsServiceRejected);
      return;
    }
    if (_lines.any((l) => l.itemId == item.id)) {
      setState(() => _error = S.stockDocsItemDuplicated);
      return;
    }
    if (qty <= 0) {
      setState(() => _error = S.stockDocsQtyPositive);
      return;
    }
    // س113: الإدخال بالتعبئة — الكمية المدخلة بوحدة المستوى والأساسية
    // بعاملها (نمط الفواتير)، والأساسية هي المخزونية دائماً.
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
      _lines.add(StockDocLineDraft(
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
    if (_busy || _warehouseId == null || _counterAccountId == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      late final int docId;
      if (_isReceipt) {
        docId = await widget.db.stockReceiptPost(StockReceiptDraft(
          dateText: _date.text.trim(),
          warehouseId: _warehouseId!,
          reason: _reason.text,
          counterAccountId: _counterAccountId!,
          lines: List<StockDocLineDraft>.unmodifiable(_lines),
        ));
      } else {
        docId = await widget.db.stockIssuePost(StockIssueDraft(
          dateText: _date.text.trim(),
          warehouseId: _warehouseId!,
          reason: _reason.text,
          counterAccountId: _counterAccountId!,
          lines: List<StockDocLineDraft>.unmodifiable(_lines),
        ));
      }
      final table = _isReceipt ? 'stock_receipts' : 'stock_issues';
      final head = (await widget.db.customSelect(
        'SELECT number FROM $table WHERE id = ?',
        variables: [Variable.withInt(docId)],
      ).getSingle())
          .data['number'] as String;
      if (!mounted) return;
      setState(() {
        _lines.clear();
        _qty.clear();
        _reason.clear();
        _error = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 5),
          content: Text(_isReceipt
              ? S.stockDocsPostedIn(_title, head)
              : S.stockDocsPostedOut(_title, head)),
        ));
      }
      await _reload();
    } on StockDocValidationException catch (e) {
      await dqLog(widget.db, e, context: 'stock_doc.post');
      if (!mounted) return;
      setState(() => _error = '${firstStockDocError(e.errors)}${dqTag(e)}');
    } catch (e) {
      await dqLog(widget.db, e, context: 'stock_doc.post');
      if (!mounted) return;
      setState(() => _error = '$e${dqTag(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPost = _warehouseId != null && _counterAccountId != null && !_busy;
    // د7/س316 (D-280): حماية الفقدان — الترحيل الناجح يُفرغ طوعاً فلا
    // يمر بالبوابة، ومغادرة نموذجٍ جمع أسطره وسببه دون ترحيل تُوقف
    // على نافذة القرار («متابعة التحرير» أو «تجاهل والمغادرة»).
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
        appBar: AppBar(title: Text(_title)),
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
            DropdownButtonFormField<int>(
              initialValue: _warehouseId,
              decoration: InputDecoration(
                  labelText: _isReceipt
                      ? S.stockDocsToWarehouse
                      : S.stockDocsFromWarehouse),
              items: [
                for (final w in _warehouses)
                  DropdownMenuItem<int>(value: w.id, child: Text(w.name)),
              ],
              onChanged: (value) {
                setState(() {
                  _warehouseId = value;
                  _error = null;
                });
                _reloadAvail();
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _date,
              keyboardType: TextInputType.datetime,
              decoration: InputDecoration(
                  labelText: S.currenciesDateHint,
                  suffixIcon: calendarPickerSuffix(context, _date)),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reason,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: S.stockDocsReasonField,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: _counterAccountId,
              decoration: InputDecoration(
                labelText: _isReceipt
                    ? S.stockDocsInCounterAccount
                    : S.stockDocsOutCounterAccount,
              ),
              items: [
                for (final a in _accounts)
                  DropdownMenuItem<int>(
                      value: a.id, child: Text(a.displayLabel)),
              ],
              onChanged: (value) => setState(() {
                _counterAccountId = value;
                _error = null;
              }),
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
            // س113: قائمة مستوى التعبئة لصنف مجموعة — والأساسية افتراضاً
            // والمكافئ بالأساسية يظهر لحظة الكتابة (درس س79).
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
                    title: Text(_lines[i].unitLevelId == null
                        ? '${_itemLabel(_lines[i].itemId)} × ${_lines[i].qtyBase}'
                        : S.stockDocsLevelMath(_itemLabel(_lines[i].itemId),
                            _lines[i].qtyDoc, _lines[i].qtyBase)),
                    subtitle: Text(S.stockDocsAvailableOf(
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
            Text(
                _isReceipt
                    ? S.stockDocsLastInPermits
                    : S.stockDocsLastOutPermits,
                style: Theme.of(context).textTheme.titleMedium),
            // س225 (خ6): الفراغ بحالته الحية بدل صمت قائمة خاوية،
            // ولسان جديد صادق بلا اختبار يعلق عليه.
            if (_docs.isEmpty)
              DiqqahEmptyState(
                icon: _isReceipt
                    ? Icons.archive_outlined
                    : Icons.unarchive_outlined,
                message: S.stockDocsNoPermits,
              ),
            // س223 (المتبقي من د5): الحد المتدرج الموحد بدل السقف الصلب
            // take(10) — القراءة كاملة والحد بناء واجهة حصراً فالأقدم
            // متاح بالتوسع بدل حجبه نهائياً.
            // س328 (سؤال المالك «كيف سأستعرضها؟» — الخيار المؤجل بس27
            // يفتح بكلمته): نقرة صف الإذن المرحّل تفتح تفاصيله بأسطره
            // (عقد D-246: الافتراضي نقر البطاقة عرض التفاصيل — نمط
            // نافذتي التحويل والجلسة القائمتين).
            for (final doc in listDisplayPage(_docs, limit: _displayLimit))
              ListTile(
                key: ValueKey('stock_doc_row_${doc.id}'),
                dense: true,
                leading: Icon(_isReceipt
                    ? Icons.archive_outlined
                    : Icons.unarchive_outlined),
                title: Text(
                    '${doc.number} — ${doc.warehouseName ?? S.stockCountQuestionAlone}'),
                subtitle: Text(S.stockDocsPermitSummary(
                    doc.dateText,
                    doc.lineCount,
                    doc.totalQtyBase,
                    formatMinorAmount(doc.totalValueMinor),
                    doc.reason)),
                onTap: () => showStockPermitDetails(context, widget.db,
                    isReceipt: _isReceipt, doc: doc),
              ),
            if (_docs.length > _displayLimit)
              listDisplayExpandButton(
                context: context,
                remaining: _docs.length - _displayLimit,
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
