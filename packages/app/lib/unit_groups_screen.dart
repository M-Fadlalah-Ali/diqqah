import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'adaptive.dart';
import 'dq_log.dart';
import 'form_guard.dart';
import 'l10n/app_strings.dart';

/// شاشة مجموعات التعبئة — F-032/F-033 (الدفعة 27، D-026).
///
/// - قوالب مقترحة غير حصرية (D-026): الإنشاء يفتح بصفوف «علبة ×12»
///   و«كرتونة ×144» قابلة للتعديل والإزالة قبل الحفظ — والمستخدم
///   يعرّف وحداته ومستوياته الأعلى كما يشاء.
/// - المرجع إضافة وتسمية حصراً: لا حذف ولا تعطيل فالصنف قد يحيل
///   (نمط المراجع 03 §6-3).
/// - العامل يتجمد بعد الحركات (F-033): خانة العامل تُعطّل في شاشة
///   التعديل بفحص التجمد، وفحص التخزين حرس ثانوي — والمسار الوحيد
///   وحدة جديدة.
class UnitGroupsScreen extends StatefulWidget {
  final DiqqahDatabase db;

  const UnitGroupsScreen({super.key, required this.db});

  @override
  State<UnitGroupsScreen> createState() => _UnitGroupsScreenState();
}

class _UnitGroupsScreenState extends State<UnitGroupsScreen> {
  List<UnitGroup> _groups = const [];
  Map<int, List<UnitGroupLevel>> _levelsByGroup = const {};

  /// تجمد العوامل لكل مجموعة — يُفحص عند التحميل ليعطَّل خانة العامل
  /// سلفاً بدل رفض بعد الكتابة (F-033).
  Set<int> _frozenGroupIds = const {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final groups = await widget.db.allUnitGroups();
    final levels = await widget.db.allUnitGroupLevels();
    final frozen = <int>{};
    for (final g in groups) {
      if (await widget.db.unitGroupHasMovements(g.id)) frozen.add(g.id);
    }
    if (!mounted) return;
    setState(() {
      _groups = groups;
      _levelsByGroup = levels;
      _frozenGroupIds = frozen;
      _loaded = true;
    });
  }

  Future<void> _openEditor(UnitGroup? existing) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _UnitGroupEditScreen(db: widget.db, existing: existing),
      ),
    );
    if (saved == true) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.unitGroupsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(null),
        icon: const Icon(Icons.add),
        label: Text(S.unitGroupsAddGroup),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : _groups.isEmpty
              ? Center(child: Text(S.unitGroupsEmptyHint))
              : ListView(
                  padding: EdgeInsets.fromLTRB(
                      diqqahAdaptiveHorizontalMargin(context),
                      12,
                      diqqahAdaptiveHorizontalMargin(context),
                      12),
                  children: [
                    for (final group in _groups)
                      ListTile(
                        leading: const Icon(Icons.layers_outlined),
                        title: Text(group.name),
                        subtitle: Text(
                          _levelsSummary(group.id) +
                              (_frozenGroupIds.contains(group.id)
                                  ? S.unitGroupsFactorsFrozenSuffix
                                  : ''),
                        ),
                        onTap: () => _openEditor(group),
                      ),
                  ],
                ),
    );
  }

  String _levelsSummary(int groupId) {
    final levels = _levelsByGroup[groupId] ?? const <UnitGroupLevel>[];
    if (levels.isEmpty) return S.unitGroupsNoLevels;
    return levels.map((l) => '${l.name} ×${l.factor}').join(' · ');
  }
}

/// شاشة إنشاء/تعديل مجموعة — الاسم والمستويات بأسمائها وعواملها،
/// والتحقق بمحرك المجال (validateUnitGroupSpec) والكتابة بمسار
/// التخزين الواحد.
class _UnitGroupEditScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final UnitGroup? existing;

  const _UnitGroupEditScreen({required this.db, this.existing});

  @override
  State<_UnitGroupEditScreen> createState() => _UnitGroupEditScreenState();
}

class _LevelRow {
  /// معرّف المستوى القائم — null لصف جديد (وضع الإضافة أو القالب).
  final int? levelId;
  final TextEditingController name;
  final TextEditingController factor;

  _LevelRow({this.levelId, String name = '', String factor = ''})
      : name = TextEditingController(text: name),
        factor = TextEditingController(text: factor);

  void dispose() {
    name.dispose();
    factor.dispose();
  }

  bool get isEmpty => name.text.trim().isEmpty && factor.text.trim().isEmpty;
}

class _UnitGroupEditScreenState extends State<_UnitGroupEditScreen> {
  late final TextEditingController _name;
  List<_LevelRow> _rows = [];
  bool _saving = false;

  /// F-033: تجمد العوامل في وضع التعديل — تُفحص مرة عند الفتح فتُعطَّل
  /// الخانة سلفاً (والتخزين حرس ثانوي للمسار المباشر).
  bool _frozen = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    if (_isEdit) {
      _loadExisting();
    } else {
      // قوالب مقترحة غير حصرية (D-026) — قابلة للتعديل والإزالة قبل الحفظ.
      _rows = [
        _LevelRow(name: S.unitGroupsBoxLevel, factor: '12'),
        _LevelRow(name: S.unitGroupsCartonLevel, factor: '144'),
      ];
      // د7/س316 (D-280): القوالب جزء الولادة فاللقطة بعدها — تعديلها
      // بعدها محتوى غير محفوظ يُحرس.
      _capturePristineFormState();
    }
  }

  /// د7/س316 (D-280): لقطة النقاوة — صورة محتوى النموذج القابل
  /// للتحرير.
  String? _pristineSnapshot;

  /// د7/س316: صورة المحتوى القابل للتحرير — اسم المجموعة ومستوياتها
  /// (كل مستوى باسمه وعامله — والمعرف للثبات عند إعادة الترتيب).
  String _serializeFormState() => [
        _name.text,
        for (final r in _rows) '${r.levelId}:${r.name.text}:${r.factor.text}',
      ].join('¶');

  void _capturePristineFormState() => _pristineSnapshot = _serializeFormState();

  /// د7/س316: هل في النموذج محتوى غير محفوظ؟ — ما تغير عن اللقطة.
  bool get _hasUnsavedEdits {
    final pristine = _pristineSnapshot;
    return pristine != null && _serializeFormState() != pristine;
  }

  Future<void> _loadExisting() async {
    final levels = await widget.db.levelsOfGroup(widget.existing!.id);
    final frozen = await widget.db.unitGroupHasMovements(widget.existing!.id);
    if (!mounted) return;
    setState(() {
      _rows = [
        for (final l in levels)
          _LevelRow(levelId: l.id, name: l.name, factor: '${l.factor}'),
      ];
      _frozen = frozen;
    });
    // د7/س316 (D-280): لقطة وضع التعديل عقب اكتمال التحميل.
    _capturePristineFormState();
  }

  @override
  void dispose() {
    _name.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  /// تجميع المواصفة من الصفوف — الصف الفارغ تماماً يتجاهل (القالب
  /// يُزال بتفريغه)، وصف منصف يُرفض برسالة موضعية.
  (UnitGroupSpec?, String?) _collectSpec() {
    final specs = <UnitGroupLevelSpec>[];
    for (var i = 0; i < _rows.length; i++) {
      final row = _rows[i];
      if (row.isEmpty) continue;
      final factor = parseUnitGroupFactor(row.factor.text);
      if (factor == null) {
        return (null, S.unitGroupsFactorInvalid(i + 1, row.factor.text.trim()));
      }
      specs.add(UnitGroupLevelSpec(name: row.name.text, factor: factor));
    }
    return (
      UnitGroupSpec(name: _name.text, levels: specs),
      null,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final groups = await widget.db.allUnitGroups();
      final existingNames = {
        for (final g in groups)
          if (!_isEdit || g.id != widget.existing!.id) g.name.trim(),
      };
      final (spec, rowError) = _collectSpec();
      if (rowError != null) {
        if (!mounted) return;
        _showError(rowError);
        return;
      }
      final errors = validateUnitGroupSpec(
        spec!,
        existingGroupNames: existingNames,
      );
      if (errors.isNotEmpty) {
        if (!mounted) return;
        _showError(unitGroupErrorText(errors.first));
        return;
      }
      if (_isEdit) {
        if (_name.text.trim() != widget.existing!.name) {
          await widget.db
              .renameUnitGroup(widget.existing!.id, name: _name.text);
        }
        for (var i = 0; i < _rows.length; i++) {
          final row = _rows[i];
          if (row.isEmpty) continue;
          final factor = parseUnitGroupFactor(row.factor.text)!;
          if (row.levelId != null) {
            await widget.db.updateUnitGroupLevel(
              row.levelId!,
              name: row.name.text,
              // F-033: المجمد لا يُرسل له عامل أصلاً — والخانة معطلة.
              factor: _frozen ? null : factor,
            );
          } else {
            await widget.db.insertUnitGroupLevel(
                groupId: widget.existing!.id,
                name: row.name.text,
                factor: factor);
          }
        }
      } else {
        await widget.db.insertUnitGroup(
          name: _name.text,
          levels: [
            for (final l in spec.levels) (name: l.name, factor: l.factor),
          ],
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on UnitGroupFactorFrozenException catch (e) {
      await dqLog(widget.db, e, context: 'unit_group.save');
      if (!mounted) return;
      _showError('${e.toString()}${dqTag(e)}');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(message), duration: const Duration(seconds: 4)));
  }

  @override
  Widget build(BuildContext context) {
    // د7/س316 (D-280): حماية الفقدان — مغادرة المجموعة بمحتوى غير
    // محفوظ تُوقف على نافذة القرار — والحفظ الناجح يغلق بمساره
    // المباشر (pop) فلا يمر بالبوابة.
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
        appBar: AppBar(
          title: Text(_isEdit ? S.unitGroupsCardTitle : S.unitGroupsNewTitle),
          actions: [
            TextButton(
              onPressed: _saving ? null : _save,
              child: Text(S.itemsSaveAction),
            ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
              diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
              16,
              diqqahAdaptiveHorizontalMargin(context, baseMargin: 16),
              16),
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: S.unitGroupsNameField,
              ),
            ),
            const SizedBox(height: 16),
            Text(S.unitGroupsLevelsNote,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              S.unitGroupsTemplatesNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (_frozen)
              Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(S.unitGroupsFrozenNote),
                ),
              ),
            for (var i = 0; i < _rows.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _rows[i].name,
                        decoration: InputDecoration(
                          labelText: S.unitGroupsLevelNameField(i + 1),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _rows[i].factor,
                        enabled: !_frozen,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: S.unitGroupsFactorCol,
                          // د2 (س309): قيد المعامل (≥2) بيانات لا شرحاً —
                          // خانة البيانات suffixText لا خانة الشرح helperText.
                          suffixText: '≥2',
                          isDense: true,
                        ),
                      ),
                    ),
                    // الإزالة قبل الحفظ حصراً (القالب) — القائم لا يُحذف
                    // (نمط المراجع: لا حذف).
                    if (!_isEdit)
                      IconButton(
                        tooltip: S.unitGroupsRemoveRow,
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => setState(() {
                          _rows[i].dispose();
                          _rows.removeAt(i);
                        }),
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),
            OutlinedButton.icon(
              onPressed: () => setState(() => _rows.add(_LevelRow())),
              icon: const Icon(Icons.add),
              label: Text(S.unitGroupsAddLevel),
            ),
          ],
        ),
      ),
    );
  }
}

/// صياغة رسائل رفض مجموعة التعبئة المعروضة — أنواع المجال المحمولة
/// بصيغها العربية (نمط itemErrorText).
String unitGroupErrorText(UnitGroupValidationError error) {
  return switch (error) {
    UnitGroupNameRequired() => S.unitGroupsNameRequired,
    UnitGroupNameTaken(:final existingName) =>
      S.unitGroupsNameMatchesExisting(existingName),
    UnitGroupLevelsMissing() => S.unitGroupsNeedsLevel,
    UnitGroupLevelNameRequired(:final index) =>
      S.unitGroupsLevelNameRequired(index + 1),
    UnitGroupLevelNameDuplicate(:final name) =>
      S.unitGroupsNameDuplicated(name),
    UnitGroupFactorInvalid(:final raw, :final index) =>
      S.unitGroupsFactorInvalid(index + 1, raw),
    UnitGroupFactorDuplicate(:final factor) =>
      S.unitGroupsFactorDuplicated(factor),
  };
}
