import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:drift/drift.dart' show Variable;

import 'app_theme.dart' show diqqahLanesOf;
import 'reports_screen.dart' show formatMinorAmount;
// س328: نافذة تفصيل التحويل المرحّل — مصدرها الموحد هنا لا نسخة
// خاصة بعد أن انضمت إليها قائمة «آخر التحويلات» بنموذج التحويل.
import 'stock_doc_details.dart';
import 'adaptive.dart';
import 'context_menu.dart';
import 'assembly_screen.dart';
import 'stock_counts_screen.dart';
import 'stock_docs_screen.dart';
import 'transfers_screen.dart';
import 'dq_log.dart';
import 'user_rows.dart' show fetchUserListRows;
import 'l10n/app_strings.dart';

// س331 (قرار المالك بس330 «يمكن إفراد كشف الصندوق والمستودع بدفعة
// لاحقة»): كشف المستودع يولد ومعه لوحة الشل — النقرة تفتح الكشف لوحةً
// فوق الحد وشاشةً كاملة عنده وأدنه.
import 'box_warehouse_statements.dart';
import 'desktop_shell.dart';

/// شاشة المستودعات — أولى م2 «تعدد المستودعات والتحويل بينها» (دفعة 24
/// س77/D-185): القائمة من warehousesOf لحظياً والإدارة بها (إضافة وإعادة
/// تسمية وتفعيل/تعطيل) — **بلا حذف أبداً** فالمرجع المحاسبي المرتبط
/// بحركات لا يُحذف — ورسالة المحرك برسالتها لا صياغة واجهة موازية
/// (نمط الصناديق). ومدخل التحويل زر ظاهر أعلى الشاشة لا مدفون (درس
/// D-098: الزر المدفون لا يلمحه المالك)، وسجل التحويلات أسفلها.
class WarehousesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const WarehousesScreen({super.key, required this.db});

  @override
  State<WarehousesScreen> createState() => _WarehousesScreenState();
}

class _WarehousesScreenState extends State<WarehousesScreen> {
  List<WarehouseRow>? _warehouses;
  List<StockTransferListRow>? _transfers;
  String? _notice;
  String? _error;

  // س331: المستودع المختار — كشفه لوحة الشل فوق الحد (كالسجلات
  // القائمة: النقر تركيب باللوحة لا دفع مسار).
  WarehouseRow? _panelWarehouse;

  /// س331: فوق الحد نقر المستودع يركّب كشفه باللوحة — وعنده وأدنه
  /// الدفع بشاشة كاملة (بنية الضيّق القائمة حرفاً).
  void _openStatement(WarehouseRow row) {
    if (diqqahDesktopShellActive(context)) {
      if (_panelWarehouse?.id == row.id) return;
      setState(() => _panelWarehouse = row);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WarehouseStatementPage(
          db: widget.db,
          warehouseId: row.id,
          warehouseName: row.name,
        ),
      ),
    );
  }

  /// س331: جسم لوحة الشل — بديل الفراغ بلسانه قبل أول اختيار فكشف
  /// المختار مضمّناً (بلا رجوع — الشل يملك التنقل).
  Widget _desktopPanelBody() {
    final warehouse = _panelWarehouse;
    if (warehouse != null) {
      return WarehouseStatementPage(
        db: widget.db,
        warehouseId: warehouse.id,
        warehouseName: warehouse.name,
        embedded: true,
      );
    }
    return warehouseStatementPanelPlaceholder();
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final warehouses = await widget.db.warehousesOf();
    final transfers = await widget.db.stockTransfersOf();
    if (!mounted) return;
    setState(() {
      _warehouses = warehouses;
      _transfers = transfers;
      _error = null;
      // _notice لا تُمسح هنا — نمط الصناديق: بطاقة النجاح تبقى حتى
      // الإجراء التالي، وإلا ومضت وأفلتت قبل أن يراها المالك.
    });
  }

  Future<void> _openNew() async {
    // س486 (WH-1): الحوار يملك متحكمه — يُنشأ ويُتلَف مع حالته فلا
    // تسريب ولا سباق مع خروجه من الشجرة.
    final name = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => _WarehouseNameDialog(
        title: S.warehousesNewTitle,
        label: S.warehousesNameField,
        action: S.warehousesCreateAction,
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      await widget.db.warehouseCreate(name: name);
      if (!mounted) return;
      setState(() => _notice = S.warehousesCreatedDone(name.trim()));
      _reload();
    } catch (e) {
      if (!mounted) return;
      await dqLog(widget.db, e, context: 'warehouse.add');
      // رسالة المحرك برسالتها: «مستخدم سلفاً...»
      setState(() => _error = '$e${dqTag(e)}');
    }
  }

  /// س410 (ج-3 — كتالوق §11-7 بقراره س2): نطاق من يرى المستودع —
  /// حوار بمناسيب المستخدمين (المحدَّدون حصراً يرونه — والفراغ: الجميع)
  /// وذات الفاعل مخفٍ من القائمة (لا أحد يضبط نطاقه بيده — قاعدة س6
  /// الأولى) — والضبط بيد حامل وحدة الأدوار (المحرك يحرسها).
  Future<void> _scopeDialog(WarehouseRow warehouse) async {
    final db = widget.db;
    try {
      final users = await fetchUserListRows(db);
      final selfId = (await db.sessionUser())?.id;
      final scoped = (await db.userWarehouseScope(warehouse.id)).toSet();
      if (!mounted) return;
      final selected = <int>{...scoped};
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: Text(S.scopeUsersTitle),
            content: SizedBox(
              width: 360,
              child: ListView(
                shrinkWrap: true,
                children: [
                  Text(S.scopeUsersIntro,
                      style: Theme.of(dialogContext).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  for (final user in users)
                    if (user.id != selfId)
                      CheckboxListTile(
                        dense: true,
                        key: ValueKey('scope_user_${user.id}'),
                        value: selected.contains(user.id),
                        title: Text(user.name),
                        onChanged: (v) => setDialogState(() =>
                            v == true
                                ? selected.add(user.id)
                                : selected.remove(user.id)),
                      ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(S.stockCountCancelShort),
              ),
              FilledButton(
                key: const ValueKey('scope_save'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(S.scopeSaveAction),
              ),
            ],
          ),
        ),
      );
      if (saved != true) return;
      await db.setUserWarehouseScope(warehouse.id, selected);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.scopeSaved)));
    } catch (e) {
      await dqLog(db, e, context: 'warehouses.scope');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.scopeLoadFailed)));
    }
  }

  Future<void> _rename(WarehouseRow warehouse) async {
    // س486 (WH-1): عين درس الإنشاء — الحوار يملك متحكمه.
    final name = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => _WarehouseNameDialog(
        title: S.warehousesRenameTitle(warehouse.name),
        label: S.warehousesNewNameField,
        action: S.itemsSaveAction,
        initial: warehouse.name,
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      await widget.db.warehouseRename(id: warehouse.id, name: name);
      if (!mounted) return;
      setState(() => _notice = S.warehousesRenamedDone(name.trim()));
      _reload();
    } catch (e) {
      await dqLog(widget.db, e, context: 'warehouse.rename');
      if (!mounted) return;
      setState(() => _error = '$e${dqTag(e)}');
    }
  }

  Future<void> _setActive(WarehouseRow warehouse, bool active) async {
    if (!active) {
      // س486 (WH-1): جلسات الجرد الجارية تُقال بالتأكيد — والمحرك يرفض
      // تعطيل مستودع عليه جلسة (تحبسه بلا طريق).
      final openSessions = (await widget.db.customSelect(
        "SELECT COUNT(*) AS c FROM stock_counts "
        "WHERE warehouse_id = ? AND state = 'open' AND is_deleted = 0",
        variables: [Variable.withInt(warehouse.id)],
      ).getSingle()).data['c'] as int;
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(S.warehousesDisableTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.warehousesDisableBody(warehouse.name)),
              if (openSessions > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    S.warehousesDisableOpenCounts(warehouse.name, openSessions),
                    style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child:       Text(S.storageBackOut)),
            FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child:       Text(S.warehousesDisableAction)),
          ],
        ),
      );
      if (confirmed != true) {
        _reload();
        return;
      }
    }
    try {
      await widget.db.warehouseSetActive(id: warehouse.id, active: active);
      if (!mounted) return;
      setState(() => _notice = active
          ? S.warehousesEnabledDone(warehouse.name)
          : S.warehousesDisabledDone(warehouse.name));
      _reload();
    } catch (e) {
      if (!mounted) return;
      await dqLog(widget.db, e, context: 'warehouse.toggle');
      // رسالة المحرك برسالتها: «آخر مستودع نشط...» أو «برصيد قائم...»
      // — والرفض لا يبدل القائمة فلا إعادة تحميل تمسح الرسالة.
      setState(() => _error = '$e${dqTag(e)}');
    }
  }

  // س328: تفاصيل التحويل المرحّل انتقلت لمصدرها الموحد
  // stock_doc_details.dart — القارئ والنافذة واحدة لسجل المستودعات
  // وقائمة «آخر التحويلات» معاً.

  @override
  Widget build(BuildContext context) {
    // س331: فوق حد م06 قائمة المستودعات (بأزرارها وسجل تحويلاتها)
    // عموداً أولاً وكشف المختار لوحة ثانية — وعنده وأدنه البنية
    // القائمة حرفاً (خيارات المخزون الخمسة وسجل التحويلات بالعمود
    // الأول كما كانت فلا موضع مختبر قائم يتحرك).
    final desktopShell = diqqahDesktopShellActive(context);
    return Scaffold(
      appBar: AppBar(
        title:       Text(S.warehousesTitle),
        // درس CI (س36): زر الإنشاء في AppBar لا FAB
        actions: [
          TextButton.icon(
            onPressed: _openNew,
            icon: const Icon(Icons.add),
            label:       Text(S.warehousesNewTitle),
          ),
        ],
      ),
      body: _warehouses == null || _transfers == null
          ? const Center(child: CircularProgressIndicator())
          : desktopShell
              ? DiqqahDesktopShell(
                  // س330 (درس الهامش): القائمة تسكن عمودها بهامشها
                  // الأساسي فالهامش التكيفي داخل العمود يسحقه.
                  master: _listBody(_warehouses!, _transfers!,
                      baseMargin: true),
                  detail: _desktopPanelBody(),
                )
              : _listBody(_warehouses!, _transfers!, baseMargin: false),
    );
  }

  /// جسم القائمة — س331 فصل بنية القائمة عن غلاف الشل فلا تتكرر.
  Widget _listBody(List<WarehouseRow> warehouses,
      List<StockTransferListRow> transfers,
      {required bool baseMargin}) {
    final horizontal =
        baseMargin ? kDiqqahAdaptiveBaseMargin : diqqahAdaptiveHorizontalMargin(context);
    return ListView(
              // س208 (الدفعة 2 — الاتساق): الهامش الأفقي التكيفي م06 —
              // العريض يتوسّط والضيّق هامشه الأساسي حرفاً (وس331 داخل
              // الشل: الهامش الأساسي — درس س330).
              padding: EdgeInsets.fromLTRB(
                  horizontal, 12,
                  horizontal, 12),
              children: [
                if (_notice != null)
                  Card(
                    color: diqqahLanesOf(context).positive.bg,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_notice!),
                    ),
                  ),
                if (_error != null)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer)),
                    ),
                  ),
                // مدخل التحويل ظاهر لا مدفون (درس D-098) — ومدخل الجرد
                // إلى جانبه (الدفعة 25 س-19/F-046) — وإذنا المخزون
                // الدفعة 26 (F-209/F-210): بطاقة المخزون أزرارها
                // إدخال وإخراج ونقل وجرد — والتجميع خامساً الدفعة 29
                // (F-211 آخر م2 — س88).
                FilledButton.icon(
                  onPressed: () => Navigator.of(context)
                      .push<void>(MaterialPageRoute<void>(
                          builder: (_) => StockDocScreen(
                              db: widget.db,
                              direction: StockDocDirection.receipt)))
                    .then((_) => _reload()),
                  icon: const Icon(Icons.archive_outlined),
                  label:       Text(S.warehousesStockInPermit),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context)
                      .push<void>(MaterialPageRoute<void>(
                          builder: (_) => StockDocScreen(
                              db: widget.db,
                              direction: StockDocDirection.issue)))
                    .then((_) => _reload()),
                  icon: const Icon(Icons.unarchive_outlined),
                  label:       Text(S.warehousesStockOutPermit),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context)
                      .push<void>(MaterialPageRoute<void>(
                          builder: (_) =>
                              TransfersScreen(db: widget.db)))
                    .then((_) => _reload()),
                  icon: const Icon(Icons.swap_horiz),
                  label:       Text(S.transfersTitle),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context)
                      .push<void>(MaterialPageRoute<void>(
                          builder: (_) =>
                              StockCountsScreen(db: widget.db)))
                    .then((_) => _reload()),
                  icon: const Icon(Icons.fact_check_outlined),
                  label:       Text(S.warehousesStockCount),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context)
                      .push<void>(MaterialPageRoute<void>(
                          builder: (_) => AssemblyScreen(db: widget.db)))
                    .then((_) => _reload()),
                  icon: const Icon(Icons.precision_manufacturing_outlined),
                  label:       Text(S.warehousesConsolidate),
                ),
                const SizedBox(height: 12),
                ...[
                  for (final warehouse in warehouses)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      // س208: قائمة سياق س207 على سجل المستودع — فعاليات
                      // المضيف القائمة حصراً (إعادة التسمية) ونسخ المعرّف،
                      // ومفتاح التفعيل القائم ترِد كما هي.
                      child: RecordContextMenu(
                        actions: [
                          RecordContextAction(
                            label: S.warehousesRenameAction,
                            icon: Icons.edit_outlined,
                            onSelected: () => _rename(warehouse),
                          ),
                          // س410 (ج-3 — §11-7 بقراره س2): نطاق من يرى
                          // المستودع — حوار المستخدمين (جلستك مخفاة).
                          RecordContextAction(
                            label: S.scopeUsersTitle,
                            icon: Icons.visibility_outlined,
                            onSelected: () => _scopeDialog(warehouse),
                          ),
                          copyIdAction(context, warehouse.id),
                        ],
                        child: ListTile(
                          // س331: نقرة المستودع تفتح كشفه (لوحة فوق الحد
                          // وشاشة كاملة أدناه — عقد D-246).
                          key: ValueKey('warehouse_row_${warehouse.id}'),
                          onTap: () => _openStatement(warehouse),
                          leading: Icon(
                            warehouse.isActive
                                ? Icons.warehouse_outlined
                                : Icons.inventory_2_outlined,
                          ),
                          title: Text(warehouse.name),
                          subtitle: Text(warehouse.isActive
                              ? S.warehousesActiveNote
                              : S.warehousesDisabledNote,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: S.warehousesRenameAction,
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _rename(warehouse),
                              ),
                              Switch(
                                value: warehouse.isActive,
                                onChanged: (value) =>
                                    _setActive(warehouse, value),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
                const Divider(height: 24),
                Text(S.warehousesTransfersLog,
                    style: Theme.of(context).textTheme.titleMedium),
                if (transfers.isEmpty)
                  // س208: الحالة الفارغة بلسان فعل — زر التحويل فوقها ظاهر.
                        Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                        S.warehousesNoTransfers),
                  ),
                ...[
                  for (final transfer in transfers)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      // س208: قائمة سياق س207 — فعاليات المضيف القائمة
                      // حصراً (تفاصيل التحويل) ونسخ المعرّف.
                      child: RecordContextMenu(
                        actions: [
                          RecordContextAction(
                            label: S.warehousesTransferDetails,
                            icon: Icons.description_outlined,
                            onSelected: () =>
                                showStockTransferDetails(
                                    context, widget.db, transfer,
                                    onChanged: _reload),
                          ),
                          copyIdAction(context, transfer.id),
                        ],
                        child: ListTile(
                          onTap: () =>
                              showStockTransferDetails(
                                  context, widget.db, transfer,
                                  onChanged: _reload),
                          leading: const Icon(Icons.swap_horiz),
                          title: Text(
                              '${transfer.number} — '
                              '${transfer.fromName ?? S.stockCountQuestionAlone} ← '
                              '${transfer.toName ?? S.stockCountQuestionAlone}'),
                          subtitle: Text(
                              S.warehousesTransferSummary(transfer.transferDate, transfer.lineCount, transfer.totalQtyBase, formatMinorAmount(transfer.totalValueMinor)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ),
                ],
              ],
      );
  }
}


/// س486 (WH-1): حوار اسم المستودع — إنشاءً كان أم إعادة تسمية — يملك
/// متحكمه فيُنشأ مع حالته ويُتلَف معها، وخطأ الاسم يُقال داخل الحوار
/// بنصه تحت حقه (لا إخطار تحت الحاجب).
class _WarehouseNameDialog extends StatefulWidget {
  final String title;
  final String label;
  final String action;
  final String? initial;

  const _WarehouseNameDialog({
    required this.title,
    required this.label,
    required this.action,
    this.initial,
  });

  @override
  State<_WarehouseNameDialog> createState() => _WarehouseNameDialogState();
}

class _WarehouseNameDialogState extends State<_WarehouseNameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial ?? '');
  String? _error;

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
        decoration: InputDecoration(
            labelText: widget.label, errorText: _error),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(S.storageBackOut)),
        FilledButton(
          onPressed: () {
            final err = warehouseNameError(_controller.text);
            if (err != null) {
              setState(() => _error = err);
              return;
            }
            Navigator.of(context).pop(_controller.text);
          },
          child: Text(widget.action),
        ),
      ],
    );
  }
}
