import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'empty_state.dart';
import 'input_formatters.dart';
import 'dq_log.dart';
import 'l10n/app_strings.dart';
import 'reports_screen.dart' show formatMinorAmount;

// س405 (ب-4 — قوالب السندات، بأمر المالك «انتقل إلى تنفيذ ب-4 و ب5
// معاً»): سند نصف جاهز محفوظ باسمه (س392): قالب «إيجار المحل» يفتح سند
// الصرف معبأً فيكتب اسم الشهر ويحفظ سنداً واحداً — والفرق عن السلسلة:
// السلسلة عدة حركات بجلسة واحدة (ب-2/ب-3)، والقالب حركة واحدة تتكرر
// عبر الزمن — وهما متكاملان ويلتقيان لاحقاً بقالب متعدد الأسطر بكلمته
// حصراً (خارج ب-4).
//
// أجزاء الوحدة الثلاثة:
// - ورقة اختيار قالب الباب (من زر «من قالب» أسفل سجل كل نوع): صفوف
//   قوالب بابه وزر «إدارة القوالب» (إنشاء وتعديل وحذف وتسمية — س392).
// - شاشة إدارة القوالب: القوالب مجتمعة بفلتر النوع — وتُفتح من الجامع
//   أيضاً بعرف س202 (كل شيء يوجد بابه وفي الجامع).
// - نموذج القالب: بابه وصندوقه وجهته (أو حسابه المباشر أو صندوق
//   استقباله) وملاحظته — والمبلغ بلا تخزين افتراضاً بخيار صريح [قرر]
//   يخلو معه (NULL) حتّى يُعلَّم.

/// لسان باب القالب بلغة العرض (س393 المعتمدة: المقبوضات والمدفوعات
/// والمصاريف والتحويلات).
String templateDoorLabel(VoucherTemplateDoor door) => switch (door) {
      VoucherTemplateDoor.receipts => S.templateDoorReceipts,
      VoucherTemplateDoor.payments => S.templateDoorPayments,
      VoucherTemplateDoor.expenses => S.templateDoorExpenses,
      VoucherTemplateDoor.transfers => S.templateDoorTransfers,
    };

/// أخطاء مدقق القالب بلسان الشل (س369 — المحرك مسودات مهيكلة والشل
/// يفسرها بمفاتيحه الثنائية).
String describeVoucherTemplateError(VoucherTemplateValidationError e) =>
    switch (e) {
      VoucherTemplateNameEmpty() => S.tplErrNameEmpty,
      VoucherTemplateBoxMissing() => S.tplErrBoxMissing,
      VoucherTemplatePartyMissing() => S.tplErrPartyMissing,
      VoucherTemplateAccountMissing() => S.tplErrAccountMissing,
      VoucherTemplateDestBoxMissing() => S.tplErrDestBoxMissing,
      VoucherTemplateSameBox() => S.tplErrSameBox,
      VoucherTemplateAmountInvalid() => S.tplErrAmountInvalid,
    };

/// بيانات القوالب المساعدة — الصناديق والأطراف والحسابات بأسمائها
/// (قراءة واحدة قبل ورقة الاختيار فلا استعلام لكل صف).
class _TemplateLookups {
  final Map<int, String> boxes = {};
  final Map<int, String> parties = {};
  final Map<int, String> accounts = {};

  Future<void> load(DiqqahDatabase db) async {
    final boxRows = (await db.cashBoxesReport()).where((b) => b.isActive);
    for (final b in boxRows) {
      boxes[b.boxId] = b.name;
    }
    final partyRows = await db.select(db.parties).get();
    for (final p in partyRows.where((p) => p.isActive)) {
      parties[p.id] = p.name;
    }
    final accountRows = await db.allLedgerAccounts();
    for (final a in accountRows.where((a) => a.isActive && a.isLeaf)) {
      accounts[a.id] = a.displayLabel;
    }
  }

  /// ملخص صف القالب — الصندوق والجهة (أو الحساب أو صندوق الاستقبال)
  /// والملاحظة والمبلغ إن خُزن صريحاً (سهم الاستقبال للتحويل).
  String summaryOf(VoucherTemplateRow row) {
    final parts = <String?>[];
    if (row.cashBoxId != null) {
      parts.add(boxes[row.cashBoxId!]);
    }
    switch (row.door) {
      case VoucherTemplateDoor.receipts:
      case VoucherTemplateDoor.payments:
        if (row.partyId != null) {
          parts.add(parties[row.partyId!]);
        }
      case VoucherTemplateDoor.expenses:
        if (row.directAccountId != null) {
          parts.add(accounts[row.directAccountId!]);
        }
      case VoucherTemplateDoor.transfers:
        if (row.destBoxId != null) {
          final dest = boxes[row.destBoxId!];
          if (dest != null) parts.add('→ $dest');
        }
    }
    if (row.narration != null && row.narration!.trim().isNotEmpty) {
      parts.add(row.narration!.trim());
    }
    if (row.amountDocMinor != null) {
      parts.add(formatMinorAmount(row.amountDocMinor!));
    }
    return parts.whereType<String>().where((s) => s.isNotEmpty).join(' · ');
  }
}

/// س405 (ب-4): ورقة اختيار قالب الباب — تفتح من زر «من قالب» أسفل سجل
/// كل نوع: صفوف قوالب بابه (تعبئ النموذج المفرد بنصف الجاهز) وزر
/// «إدارة القوالب» (س392) — والفراغ رسالة إرشاد بباب الإدارة.
Future<VoucherTemplateRow?> showVoucherTemplatePicker(
    BuildContext context, DiqqahDatabase db, VoucherTemplateDoor door) async {
  final rows = await db.voucherTemplatesOf(door: door);
  final lookups = _TemplateLookups();
  await lookups.load(db);
  if (!context.mounted) return null;
  return showModalBottomSheet<VoucherTemplateRow>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(S.templatesPickTitle),
          ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(S.templatesPickEmpty,
                  textAlign: TextAlign.center),
            )
          else
            for (final row in rows)
              ListTile(
                key: ValueKey('template_pick_${row.id}'),
                title: Text(row.name),
                subtitle: Text(
                    '${templateDoorLabel(row.door)} · ${lookups.summaryOf(row)}'),
                onTap: () => Navigator.of(sheetContext).pop(row),
              ),
          const Divider(),
          ListTile(
            key: const ValueKey('template_picker_manage'),
            leading: const Icon(Icons.tune_outlined),
            title: Text(S.templatesManageTitle),
            onTap: () {
              Navigator.of(sheetContext).pop();
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => VoucherTemplatesScreen(db: db),
              ));
            },
          ),
        ],
      ),
    ),
  );
}

/// س405 (ب-4): شاشة إدارة القوالب — القوالب مجتمعة بفلتر النوع (عرف
/// س202: كل شيء يوجد بابه وفي الجامع): الإنشاء بزرها والتعديل بلمس
/// الصف والحذف بتأكيد — وبابه الأربعة كلها هنا معاً.
class VoucherTemplatesScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const VoucherTemplatesScreen({super.key, required this.db});

  @override
  State<VoucherTemplatesScreen> createState() =>
      _VoucherTemplatesScreenState();
}

class _VoucherTemplatesScreenState extends State<VoucherTemplatesScreen> {
  final _key = GlobalKey<_TemplatesListState>();
  VoucherTemplateDoor? _filter;

  Future<void> _openCreate() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => VoucherTemplateEditScreen.create(db: widget.db),
    ));
    _key.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.templatesManageTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add_circle_outline),
        label: Text(S.templatesNewTemplate),
      ),
      body: Column(
        children: [
          // فلتر النوع — عرف س202: الجامع يجمع الأبواب كلها بفلترها.
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final entry in [
                    (null, S.allLabel),
                    (VoucherTemplateDoor.receipts,
                        S.templateDoorReceipts),
                    (VoucherTemplateDoor.payments, S.templateDoorPayments),
                    (VoucherTemplateDoor.expenses, S.templateDoorExpenses),
                    (VoucherTemplateDoor.transfers,
                        S.templateDoorTransfers),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(entry.$2),
                        selected: _filter == entry.$1,
                        onSelected: (_) =>
                            setState(() => _filter = entry.$1),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _TemplatesList(
              key: _key,
              db: widget.db,
              filter: _filter,
            ),
          ),
        ],
      ),
    );
  }
}

class _TemplatesList extends StatefulWidget {
  final DiqqahDatabase db;
  final VoucherTemplateDoor? filter;

  const _TemplatesList({super.key, required this.db, this.filter});

  @override
  State<_TemplatesList> createState() => _TemplatesListState();
}

class _TemplatesListState extends State<_TemplatesList> {
  List<VoucherTemplateRow>? _rows;
  _TemplateLookups _lookups = _TemplateLookups();

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final rows = await widget.db
        .voucherTemplatesOf(door: widget.filter);
    final lookups = _TemplateLookups();
    await lookups.load(widget.db);
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _lookups = lookups;
    });
  }

  Future<void> _edit(VoucherTemplateRow row) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => VoucherTemplateEditScreen.edit(row, db: widget.db),
    ));
    reload();
  }

  Future<void> _delete(VoucherTemplateRow row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.templateDeleteConfirm(row.name)),
        content: Text(S.templateDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.cancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.templateDeleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.db.deleteVoucherTemplate(row.id);
    } catch (e) {
      await dqLog(widget.db, e, context: 'voucher_template.delete');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e is VoucherTemplateNotFoundException
              ? S.tplErrNotFound
              : '$e${dqTag(e)}')));
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(S.templateDeletedMsg)));
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    if (rows == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (rows.isEmpty) {
      return DiqqahEmptyState(
        icon: Icons.file_copy_outlined,
        message: S.templatesEmptyHint,
      );
    }
    return RefreshIndicator(
      onRefresh: reload,
      child: ListView.builder(
        itemCount: rows.length,
        itemBuilder: (context, i) {
          final row = rows[i];
          return ListTile(
            key: ValueKey('template_row_${row.id}'),
            title: Text(row.name),
            subtitle: Text(
                '${templateDoorLabel(row.door)} · ${_lookups.summaryOf(row)}'),
            trailing: IconButton(
              key: ValueKey('template_delete_${row.id}'),
              tooltip: S.templateDeleteAction,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(row),
            ),
            onTap: () => _edit(row),
          );
        },
      ),
    );
  }
}

/// س405 (ب-4): نموذج القالب — الإنشاء والتعديل بوجه واحد: الباب
/// (اختيار عند الإنشاء وثابت عند التعديل) وحقول بابه (الصندوق لكل
/// أبوابه — مصدر التحويل — والجهة للقبض والدفع والحساب المباشر للصرف
/// وصندوق الاستقبال للتحويل) والملاحظة — والمبلغ خيار صريح [قرر]:
/// خانة اختيار غير معلمة افتراضاً فالمحرك يخزن NULL (بلا تخزين
/// افتراضاً) ولا يخزن الرقم إلا بخيارها.
class VoucherTemplateEditScreen extends StatefulWidget {
  final DiqqahDatabase db;

  /// الصف المُحرَّر — والغائب إنشاء جديد ببابه المختار.
  final VoucherTemplateRow? editing;

  const VoucherTemplateEditScreen({super.key, required this.db,
      this.editing});

  const VoucherTemplateEditScreen.create({super.key, required this.db})
      : editing = null;

  const VoucherTemplateEditScreen.edit(VoucherTemplateRow row,
      {super.key, required this.db})
      : editing = row;

  @override
  State<VoucherTemplateEditScreen> createState() =>
      _VoucherTemplateEditScreenState();
}

class _VoucherTemplateEditScreenState
    extends State<VoucherTemplateEditScreen> {
  VoucherTemplateDoor _door = VoucherTemplateDoor.receipts;
  final _name = TextEditingController();
  final _note = TextEditingController();
  final _amount = TextEditingController();
  bool _saveAmount = false;
  int? _boxId;
  int? _destBoxId;
  int? _partyId;
  int? _accountId;
  List<CashBoxReportRow> _boxes = [];
  List<Party> _parties = [];
  List<AccountInfo> _accounts = [];
  List<String>? _errors;
  bool _busy = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _door = editing.door;
      _name.text = editing.name;
      _boxId = editing.cashBoxId;
      _destBoxId = editing.destBoxId;
      _partyId = editing.partyId;
      _accountId = editing.directAccountId;
      final note = editing.narration;
      if (note != null && note.trim().isNotEmpty) {
        _note.text = note.trim();
      }
      final amount = editing.amountDocMinor;
      if (amount != null) {
        _saveAmount = true;
        _amount.text = groupDigits(amount);
      }
    }
    _load();
  }

  Future<void> _load() async {
    final boxes =
        (await widget.db.cashBoxesReport()).where((b) => b.isActive).toList();
    final parties = await widget.db.select(widget.db.parties).get();
    final accounts = await widget.db.allLedgerAccounts();
    if (!mounted) return;
    setState(() {
      _boxes = boxes;
      _parties = parties.where((p) => p.isActive).toList();
      _accounts = accounts.where((a) => a.isActive && a.isLeaf).toList();
      _boxId ??= _boxes.isEmpty ? null : _boxes.first.boxId;
      _destBoxId ??= _boxes.length < 2 ? null : _boxes[1].boxId;
      _loaded = true;
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errors = null;
    });
    final door = _door;
    final draft = VoucherTemplateDraft(
      door: door,
      name: _name.text,
      cashBoxId: _boxId,
      partyId:
          door == VoucherTemplateDoor.receipts || door == VoucherTemplateDoor.payments
              ? _partyId
              : null,
      directAccountId:
          door == VoucherTemplateDoor.expenses ? _accountId : null,
      destBoxId: door == VoucherTemplateDoor.transfers ? _destBoxId : null,
      narration: _note.text.trim().isEmpty ? null : _note.text.trim(),
      amountDocMinor:
          _saveAmount ? parseGroupedInt(_amount.text.trim()) : null,
    );
    try {
      if (widget.editing == null) {
        await widget.db.createVoucherTemplate(draft);
      } else {
        await widget.db.updateVoucherTemplate(widget.editing!.id, draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on VoucherTemplateException catch (e) {
      if (!mounted) return;
      setState(() {
        _errors = [for (final err in e.errors) describeVoucherTemplateError(err)];
        _busy = false;
      });
    } on VoucherTemplateNotFoundException {
      if (!mounted) return;
      setState(() {
        _errors = [S.tplErrNotFound];
        _busy = false;
      });
    } catch (e) {
      await dqLog(widget.db, e, context: 'voucher_template.save');
      if (!mounted) return;
      setState(() {
        _errors = ['$e${dqTag(e)}'];
        _busy = false;
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(S.templateEditTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final creating = widget.editing == null;
    return Scaffold(
      appBar: AppBar(title: Text(creating
          ? S.templatesNewTemplate
          : S.templateEditTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_errors != null && _errors!.isNotEmpty)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in _errors!)
                      Text(e,
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer)),
                  ],
                ),
              ),
            ),
          TextField(
            key: const ValueKey('template_name_field'),
            controller: _name,
            decoration: InputDecoration(labelText: S.templateNameLabel),
          ),
          const SizedBox(height: 12),
          if (creating)
            DropdownButtonFormField<VoucherTemplateDoor>(
              key: const ValueKey('template_door_field'),
              initialValue: _door,
              decoration:
                  InputDecoration(labelText: S.templateDoorLabel),
              items: [
                for (final d in VoucherTemplateDoor.values)
                  DropdownMenuItem<VoucherTemplateDoor>(
                      value: d, child: Text(templateDoorLabel(d))),
              ],
              onChanged: (value) => setState(() {
                _door = value ?? _door;
                // حقول الباب السابق تسقط صامتة — لكل باب حقوله.
                _partyId = null;
                _accountId = null;
                _destBoxId = null;
                _errors = null;
              }),
            )
          else
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(templateDoorLabel(_door)),
              subtitle: Text(S.templateDoorLabel),
            ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            key: const ValueKey('template_box_field'),
            initialValue: _boxId,
            decoration: InputDecoration(
                labelText: _door == VoucherTemplateDoor.transfers
                    ? S.templateSourceBoxLabel
                    : S.templateBoxLabel),
            items: [
              for (final b in _boxes)
                DropdownMenuItem<int>(value: b.boxId, child: Text(b.name)),
            ],
            onChanged: (value) => setState(() {
              _boxId = value;
              _errors = null;
            }),
          ),
          if (_door == VoucherTemplateDoor.receipts ||
              _door == VoucherTemplateDoor.payments) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: const ValueKey('template_party_field'),
              initialValue: _partyId,
              decoration: InputDecoration(labelText: S.templatePartyLabel),
              items: [
                for (final p in _parties)
                  DropdownMenuItem<int>(value: p.id, child: Text(p.name)),
              ],
              onChanged: (value) => setState(() {
                _partyId = value;
                _errors = null;
              }),
            ),
          ],
          if (_door == VoucherTemplateDoor.expenses) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: const ValueKey('template_account_field'),
              initialValue: _accountId,
              decoration:
                  InputDecoration(labelText: S.templateAccountLabel),
              items: [
                for (final a in _accounts)
                  DropdownMenuItem<int>(
                      value: a.id, child: Text(a.displayLabel)),
              ],
              onChanged: (value) => setState(() {
                _accountId = value;
                _errors = null;
              }),
            ),
          ],
          if (_door == VoucherTemplateDoor.transfers) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: const ValueKey('template_dest_box_field'),
              initialValue: _destBoxId,
              decoration:
                  InputDecoration(labelText: S.templateDestBoxLabel),
              items: [
                for (final b in _boxes)
                  DropdownMenuItem<int>(value: b.boxId, child: Text(b.name)),
              ],
              onChanged: (value) => setState(() {
                _destBoxId = value;
                _errors = null;
              }),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('template_note_field'),
            controller: _note,
            decoration: InputDecoration(labelText: S.templateNoteLabel),
          ),
          // خيار حفظ المبلغ الصريح — خلوّ غير معلم افتراضاً (بلا تخزين
          // افتراضاً [قرر]) فالمحرك يخزن NULL ما لم يُعلَّم.
          CheckboxListTile(
            key: const ValueKey('template_save_amount'),
            value: _saveAmount,
            onChanged: (value) =>
                setState(() => _saveAmount = value ?? false),
            title: Text(S.templateSaveAmount),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
          if (_saveAmount)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TextField(
                key: const ValueKey('template_amount_field'),
                controller: _amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: false),
                decoration:
                    InputDecoration(labelText: S.templateAmountLabel),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(S.templateSaveBtn),
          ),
        ],
      ),
    );
  }
}
