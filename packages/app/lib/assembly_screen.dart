import 'package:flutter/material.dart';

import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'form_feedback.dart' show confirmImmediatePost;
import 'adaptive.dart';
import 'reports_screen.dart' show formatMinorAmount;
// س330: نافذة تفاصيل التجميع الموحدة — نقرة صف «آخر التجميعات»
// تفتحها بنمط أخواتها (موافقة المالك السابقة).
import 'stock_doc_details.dart' show showAssemblyDetails;
import 'dq_log.dart';
import 'date_picker.dart';
import 'l10n/app_strings.dart';

/// شاشة مستند التجميع (F-211 — الدفعة 29 سادسة م2، س88).
///
/// مكونات من رصيد المستودع ← وحدات جاهزة بالوصفة بكمياتها؛ تكلفة
/// الناتج مجموع كلف المكونات المسحوبة؛ **بلا قيد محاسبي** — نقل قيمة
/// بين أصناف داخل 113 (الثابت F-178 محفوظ) بروح النقل بين المستودعات.
/// بلا مسودة (نمط س-18: الرفض قبل الكتابة حصراً)، والمعاينة الحية
/// بأسطر المكونات المطلوبة والمتاح والقيمة التقديرية تتجدد لحظة
/// الكتابة (نمط D-106/درس س79: الفرق الحي بonChanged) فالمعاينة هي
/// التنفيذ (D-183)، ورسالة المدقق بأول خطأ صادقة من سجل الوصاف الواحد
/// (نمط س-36)، والمكوّن الخدمي ظاهر بعِلمه بلا طلب ولا قيمة
/// (F-212/F-211 — الحد الصادق: قيمته من صميم البيع لا البناء).
class AssemblyScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const AssemblyScreen({super.key, required this.db});

  @override
  State<AssemblyScreen> createState() => _AssemblyScreenState();
}

class _AssemblyScreenState extends State<AssemblyScreen> {
  List<WarehouseRow> _warehouses = [];
  List<Item> _bundles = [];
  List<AssemblyListRow> _docs = [];
  AssemblyPreviewResult? _preview;
  int? _warehouseId;
  int? _bundleItemId;
  late final TextEditingController _date;
  final TextEditingController _qty = TextEditingController();

  /// س115: مستويات مجموعة التجميعي واختيار وحدة الناتج (نمط الفواتير
  /// س89 والإذنين والتحويل س113) — والفراغ إدخال بالأساسية كما اعتاد.
  List<UnitGroupLevel> _bundleLevels = [];
  int? _bundleLevelId;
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
    final warehouses = (await widget.db.warehousesOf())
        .where((w) => w.isActive)
        .toList();
    final bundles = (await widget.db.select(widget.db.items).get())
        .where((i) => i.isActive && i.kind == 'bundle')
        .toList();
    final docs = await widget.db.assembliesOf();
    if (!mounted) return;
    setState(() {
      _warehouses = warehouses;
      _bundles = bundles;
      _docs = docs;
      _warehouseId ??= warehouses.isEmpty ? null : warehouses.first.id;
      _error = null;
    });
    await _reloadPreview();
  }

  /// مستويات مجموعة التجميعي المختار — والاختيار يعود للأساسية مع كل
  /// صنف جديد (س115، نمط الإذنين والتحويل س113).
  Future<void> _loadBundleLevels() async {
    final bundleId = _bundleItemId;
    if (bundleId == null) {
      if (mounted) setState(() { _bundleLevels = []; _bundleLevelId = null; });
      return;
    }
    final item = _bundles.firstWhere((i) => i.id == bundleId);
    final gid = item.unitGroupId;
    final levels = gid == null
        ? <UnitGroupLevel>[]
        : await widget.db.levelsOfGroup(gid);
    if (!mounted) return;
    setState(() {
      _bundleLevels = levels;
      _bundleLevelId = null;
    });
  }

  /// العدد المدخل بوحدة الاختيار والمخزونية المشتقة (س115).
  int get _qtyDocEntered => int.tryParse(_qty.text.trim()) ?? 0;

  int get _qtyBundlesBase {
    final qty = _qtyDocEntered;
    if (_bundleLevelId == null) return qty;
    for (final l in _bundleLevels) {
      if (l.id == _bundleLevelId) return qty * l.factor;
    }
    return qty;
  }

  /// المعاينة الحية — تتجدد لحظة الكتابة (درس س79: الفرق الحي ب
  /// onChanged لا بالبناء وحده) — قراءة خالصة فما يُرى هو ما سينفذ.
  Future<void> _reloadPreview() async {
    final bundle = _bundleItemId;
    final qtyBase = _qtyBundlesBase;
    if (bundle == null || qtyBase <= 0 || _warehouseId == null) {
      if (!mounted) return;
      setState(() => _preview = null);
      return;
    }
    final preview = await widget.db.assemblyPreview(
      dateText: _date.text.trim(),
      warehouseId: _warehouseId!,
      bundleItemId: bundle,
      qtyBundles: qtyBase,
      unitLevelId: _bundleLevelId,
      qtyDoc: _bundleLevelId == null ? null : _qtyDocEntered,
      factorAtEntry: _bundleLevelId == null
          ? null
          : _bundleLevels
              .firstWhere((l) => l.id == _bundleLevelId)
              .factor,
    );
    if (!mounted) return;
    setState(() => _preview = preview);
  }

  Future<void> _post() async {
    // س482 (DC-2): تأكيد قبل الترحيل الفوري — التجميع يمس المخزون.
    if (!await confirmImmediatePost(context, S.assemblyTitle)) {
      return;
    }

    if (_busy ||
        _warehouseId == null ||
        _bundleItemId == null ||
        _preview == null ||
        _preview!.errors.isNotEmpty) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final docId = await widget.db.assemblyPost(AssemblyDraft(
        dateText: _date.text.trim(),
        warehouseId: _warehouseId!,
        bundleItemId: _bundleItemId!,
        qtyBundles: _qtyBundlesBase,
        unitLevelId: _bundleLevelId,
        qtyDoc: _bundleLevelId == null ? null : _qtyDocEntered,
        factorAtEntry: _bundleLevelId == null
            ? null
            : _bundleLevels
                .firstWhere((l) => l.id == _bundleLevelId)
                .factor,
      ));
      final number = (await widget.db.customSelect(
        'SELECT number FROM assemblies WHERE id = ?',
        variables: [Variable.withInt(docId)],
      ).getSingle()).data['number'] as String;
      if (!mounted) return;
      setState(() {
        _qty.clear();
        _preview = null;
        _error = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 5),
          content: Text(S.assemblyPostedDone(number)),
        ));
      }
      await _reload();
    } on AssemblyValidationException catch (e) {
      await dqLog(widget.db, e, context: 'assembly.post');
      if (!mounted) return;
      setState(() =>
          _error = '${firstAssemblyError(e.errors)}${dqTag(e)}');
    } catch (e) {
      await dqLog(widget.db, e, context: 'assembly.post');
      if (!mounted) return;
      setState(() => _error = '$e${dqTag(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final canPost = preview != null &&
        preview.errors.isEmpty &&
        !_busy &&
        _bundleItemId != null &&
        _warehouseId != null;
    return Scaffold(
      appBar: AppBar(title:       Text(S.assemblyTitle)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
            diqqahAdaptiveHorizontalMargin(context),
            12,
            diqqahAdaptiveHorizontalMargin(context),
            12),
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
            decoration:       InputDecoration(labelText: S.stockDocsFromWarehouse),
            items: [
              for (final w in _warehouses)
                DropdownMenuItem<int>(value: w.id, child: Text(w.name)),
            ],
            onChanged: (value) {
              setState(() {
                _warehouseId = value;
                _error = null;
              });
              _reloadPreview();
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
          DropdownButtonFormField<int>(
            initialValue: _bundleItemId,
            decoration:       InputDecoration(
                labelText: S.assemblyCompositeItem),
            items: [
              for (final item in _bundles)
                DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(itemDisplayLabel(item.name, item.sku))),
            ],
            onChanged: (value) {
              setState(() {
                _bundleItemId = value;
                _error = null;
              });
              _loadBundleLevels();
              _reloadPreview();
            },
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _qty,
            keyboardType: TextInputType.number,
            decoration:       InputDecoration(
              labelText: S.assemblyUnitsProduced,
            ),
            onChanged: (_) => _reloadPreview(),
          ),
          const SizedBox(height: 8),
          // س115: وحدة الناتج بالتعبئة — والأساسية افتراضاً والمكافئ
          // بالأساسية لحظة الكتابة (درس س79) — والوصفة بالأساسية نص
          // F-211 ثابت لا مساس بها.
          if (_bundleLevels.isNotEmpty) ...[
            DropdownButtonFormField<int?>(
              initialValue: _bundleLevelId,
              decoration:       InputDecoration(
                  labelText: S.assemblyOutputUnit),
              items: [
                      DropdownMenuItem<int?>(
                    value: null, child: Text(S.stockCountBaseUnit)),
                for (final l in _bundleLevels)
                  DropdownMenuItem<int?>(
                      value: l.id, child: Text('${l.name} ×${l.factor}')),
              ],
              onChanged: (v) {
                setState(() => _bundleLevelId = v);
                _reloadPreview();
              },
            ),
            if (_bundleLevelId != null && _qty.text.trim().isNotEmpty)
              Text(S.stockCountBaseEquivalent(_qtyBundlesBase)),
          ],
          const SizedBox(height: 12),
          if (preview != null) ...[
            Text(S.assemblyPreviewTitle,
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            for (final line in preview.lines)
              ListTile(
                dense: true,
                leading: Icon(line.isService
                    ? Icons.handyman_outlined
                    : Icons.inventory_2_outlined),
                title: Text(line.isService
                    ? S.assemblyServiceComponent(line.label)
                    : '${line.label} × ${line.qtyNeeded}'),
                subtitle: Text(line.isService
                    ? S.assemblyNoMovement
                    : S.assemblyAvailableLine(line.qtyAvailable, formatMinorAmount(line.valueMinor))),
              ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.inventory_outlined),
              title: Text(
                  S.assemblyOutputLine(preview.bundleLabel ?? S.stockCountQuestionAlone, _bundleLevelId == null
                      ? '${int.tryParse(_qty.text.trim()) ?? 0}'
                      : S.assemblyLevelEq(_qtyDocEntered, _qtyBundlesBase))),
              subtitle: Text(
                  S.assemblyEntryValue(formatMinorAmount(preview.totalValueMinor))),
            ),
            for (final e in preview.errors)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(describeAssemblyValidationError(e),
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error)),
              ),
          ],
          const SizedBox(height: 4),
          FilledButton.icon(
            onPressed: canPost ? _post : null,
            icon: const Icon(Icons.precision_manufacturing_outlined),
            label:       Text(S.assemblyPostAction),
          ),
          const Divider(height: 24),
          Text(S.assemblyRecentList,
              style: Theme.of(context).textTheme.titleMedium),
          for (final doc in _docs.take(10))
            ListTile(
              // س330: مفتاح الصف الموحد بنمط قوائم المستندات المهاجرة
              // (assembly_row_ — عرف س328) والنقرة تفتح تفاصيله.
              key: ValueKey('assembly_row_${doc.id}'),
              dense: true,
              leading: const Icon(Icons.precision_manufacturing_outlined),
              // س115: لقطة الناتج بالتعبئة ظاهرة بالسجل (نمط س113) —
              // ون-75 (س358): صف العكس مرآة سالبة فيُوسَم بلسانه
              // ومقاديره بالمطلق فلا يُلتبس فكٌ بتجميع.
              title: Text(doc.qtyBase < 0
                  ? '${doc.number} — ${S.assemblyReversalRowMark(doc.bundleName != null ? itemDisplayLabel(doc.bundleName!, doc.bundleSku ?? '') : S.stockCountQuestionAlone)} × ${doc.qtyBase.abs()}'
                  : '${doc.number} — '
                      '${doc.bundleName != null ? itemDisplayLabel(doc.bundleName!, doc.bundleSku ?? '') : S.stockCountQuestionAlone}'
                      '${doc.unitLevelId == null ? ' × ${doc.qtyBase}' : S.assemblyLevelEqSuffix(doc.qtyDoc, doc.qtyBase)}'),
              subtitle: Text(S.assemblyRowSummary(doc.assemblyDate, doc.warehouseName ?? S.stockCountQuestionAlone, doc.lineCount, formatMinorAmount(doc.totalValueMinor))),
              // س330 (موافقة المالك السابقة): كل تجميع مرحّل ينقر حيث
              // يُرى — فتُفتح تفاصيله بأسطره بنمط أخواته (س328) —
              // ون-75: العكس من موقعه ذاته (فتصحيح خطأ العكس طريقه).
              onTap: () => showAssemblyDetails(context, widget.db, doc,
                  onChanged: _reload),
            ),
        ],
      ),
    );
  }
}
