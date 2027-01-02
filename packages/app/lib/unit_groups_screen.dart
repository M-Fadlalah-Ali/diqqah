import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'adaptive.dart';
// س330 (مسار التجربة الموحد — الدفعة الرابعة): سجل مجموعات التعبئة
// ثاني جدولَي الجداول الصغيرة التحاقاً بشل العمودين بنمط س329 حرفاً:
// بطاقة السجل **نموذج تعديل** فاللوحة تضمّن البطاقة القائمة بعينها —
// الاختيار يفتح بطاقة المختار، والإنشاء يفتح الفارغة بقالبها، والحفظ
// المضمّن يبقى باللوحة ويعيد المحفوظ نقياً فيُركّب بمفتاح جديد.
import 'desktop_shell.dart';
import 'empty_state.dart';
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

  // ── س330 (مسار التجربة الموحد — الدفعة الرابعة): لوحة الشل ──
  // نمط س329 حرفاً: كل تركيب بطاقة بمفتاح جديد فلا بطاقة تُورّث
  // حقول سابقتها، ومغادرة المتسخة قرار صريح (د7/س316 بروحها
  // المضمّنة)، والحفظ المضمّن يعيد المحفوظ نقياً من الجدول.
  UnitGroup? _panelGroup;

  /// بطاقة جديدة باللوحة — البطاقة الفارغة لاحقاً للإنشاء.
  bool _panelNew = false;

  /// مفتاح بطاقة اللوحة الحية — به يسأل السجل عن محتواها المتسخ.
  GlobalKey<UnitGroupEditScreenState>? _panelFormKey;

  bool get _panelDirty =>
      _panelFormKey?.currentState?.hasUnsavedEdits ?? false;

  Future<bool> _confirmPanelLeave() async {
    if (!_panelDirty) return true;
    return confirmDiscardDraftFormChoice(context);
  }

  /// الحفظ المضمّن: يُعاد المحفوظ نقياً فيركّب بطاقةً قائمة (لا
  /// فارغة تفقد أثر ما حُفظ) وتنعش القائمة من مصدرها الواحد.
  void _onPanelSaved(UnitGroup saved) {
    setState(() {
      _panelGroup = saved;
      _panelNew = false;
      _panelFormKey = GlobalKey<UnitGroupEditScreenState>();
    });
    _refresh();
  }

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
    // س330: فوق الحد البطاقة باللوحة لا بشاشة منبثقة (نمط س329) —
    // وعنده وأدنه الدفع بشاشة كاملة كما كان حرفاً.
    if (diqqahDesktopShellActive(context)) {
      if (existing == null) {
        if (_panelNew) return;
      } else {
        if (!_panelNew && _panelGroup?.id == existing.id) return;
      }
      if (!await _confirmPanelLeave()) return;
      setState(() {
        _panelGroup = existing;
        _panelNew = existing == null;
        _panelFormKey = GlobalKey<UnitGroupEditScreenState>();
      });
      return;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => UnitGroupEditScreen(db: widget.db, existing: existing),
      ),
    );
    if (saved == true) await _refresh();
  }

  /// س330: جسم لوحة الشل — بديل الفراغ بلسانه قبل أول اختيار، فبطاقة
  /// جديدة فوق أمر الإنشاء، فبطاقة المختار القائمة (تضمين لا تعديل).
  Widget _desktopPanelBody() {
    if (_panelGroup != null) {
      return UnitGroupEditScreen(
        key: _panelFormKey,
        db: widget.db,
        existing: _panelGroup,
        embedded: true,
        onEmbeddedSaved: _onPanelSaved,
      );
    }
    if (_panelNew) {
      return UnitGroupEditScreen(
        key: _panelFormKey,
        db: widget.db,
        embedded: true,
        onEmbeddedSaved: _onPanelSaved,
      );
    }
    return DiqqahEmptyState(
      icon: Icons.layers_outlined,
      message: S.desktopShellPickUnitGroup,
    );
  }

  @override
  Widget build(BuildContext context) {
    // س330: فوق حد م06 يسكن السجل شلَّ العمودين — القائمة عموداً
    // أول وبطاقة المجموعة المختارة لوحة ثانية — وعنده وأدنه البنية
    // القائمة كما هي حرفاً فلا موضع مختبر قائم يتحرك.
    final desktopShell = diqqahDesktopShellActive(context);
    final listBody = !_loaded
        ? const Center(child: CircularProgressIndicator())
        : _groups.isEmpty
            ? Center(child: Text(S.unitGroupsEmptyHint))
            : ListView(
                // س330 (عقد الشل القائم): القائمة تسكن عمودها بهامشها
                // الأساسي — التوسيط سقط بالهجرة لأن العرض الواسع
                // يُستثمر عمودين (docs/20 §5 بنمط الفواتير) — وعنده
                // وأدنه هامش م06 التكيفي القائم حرفاً.
                padding: EdgeInsets.fromLTRB(
                    desktopShell
                        ? kDiqqahAdaptiveBaseMargin
                        : diqqahAdaptiveHorizontalMargin(context),
                    12,
                    desktopShell
                        ? kDiqqahAdaptiveBaseMargin
                        : diqqahAdaptiveHorizontalMargin(context),
                    12),
                children: [
                  for (final group in _groups)
                    ListTile(
                      // س330: مفتاح الصف الموحد بنمط السجلات المهاجرة
                      // (unit_group_row_ — عرف س326..س329).
                      key: ValueKey('unit_group_row_${group.id}'),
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
              );
    return Scaffold(
      appBar: AppBar(title: Text(S.unitGroupsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(null),
        icon: const Icon(Icons.add),
        label: Text(S.unitGroupsAddGroup),
      ),
      // س326/س329 (عقد الشل): على العريض زر الإنشاء جهة البداية فوق
      // عمود القائمة — وعلى الضيّق موضعه القائم حرفاً.
      floatingActionButtonLocation:
          desktopShell ? FloatingActionButtonLocation.startFloat : null,
      body: desktopShell
          ? DiqqahDesktopShell(
              master: listBody,
              detail: _desktopPanelBody(),
            )
          : DiqqahAdaptiveCenter(child: listBody),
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
class UnitGroupEditScreen extends StatefulWidget {
  final DiqqahDatabase db;
  final UnitGroup? existing;

  /// س330 (لوحة الشل): البطاقة مضمّنة بلوحة العمودين فوق الحد — لا
  /// رجوع بشريطها (الشل يملك التنقل) وحفظها يبقى باللوحة (لا pop)
  /// بل يُعاد المحفوظ نقياً لسجلها فيركّبه — نمط س329 حرفاً.
  final bool embedded;

  /// الحفظ المضمّن يعيد المجموعة المحفوظة نقياً من الجدول — فبعد
  /// الإنشاء تُركّب بطاقة المحفوظ القائمة (لا فارغة تفقد أثر ما
  /// حُفظ للتو) وبعد التعديل تنعش بطاقتها والقائمة.
  final void Function(UnitGroup saved)? onEmbeddedSaved;

  const UnitGroupEditScreen({
    super.key,
    required this.db,
    this.existing,
    this.embedded = false,
    this.onEmbeddedSaved,
  });

  @override
  State<UnitGroupEditScreen> createState() => UnitGroupEditScreenState();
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

class UnitGroupEditScreenState extends State<UnitGroupEditScreen> {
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

  /// س330: الوجه العام للسؤال — به يسأل سجل الشل بطاقة لوحته عن
  /// محتواها المتسخ قبل مغادرتها (نمط س329 حرفاً).
  bool get hasUnsavedEdits => _hasUnsavedEdits;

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

  /// س330 (لوحة الشل): إعادة قراءة المجموعة المحفوظة نقياً من
  /// الجدول — المصدر الواحد للقائمة واللوحة.
  Future<UnitGroup> _reloadGroup(int groupId) async {
    final groups = await widget.db.allUnitGroups();
    return groups.firstWhere((g) => g.id == groupId);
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
        // س330: الإنشاء يعيد معرفه — فالحفظ المضمّن يعيد المحفوظ
        // نقياً فيركّبه السجل بطاقته القائمة.
        final groupId = await widget.db.insertUnitGroup(
          name: _name.text,
          levels: [
            for (final l in spec.levels) (name: l.name, factor: l.factor),
          ],
        );
        if (!mounted) return;
        if (widget.embedded) {
          final saved = await _reloadGroup(groupId);
          if (!mounted) return;
          widget.onEmbeddedSaved?.call(saved);
          return;
        }
        Navigator.of(context).pop(true);
        return;
      }
      if (!mounted) return;
      // س330 (لوحة الشل): كذلك تعديل القائم — لا رجوع بل المحفوظ
      // نقياً (نمط س329 حرفاً).
      if (widget.embedded) {
        final saved = await _reloadGroup(widget.existing!.id);
        if (!mounted) return;
        widget.onEmbeddedSaved?.call(saved);
        return;
      }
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
          // س330 (لوحة الشل): المضمّنة بلا رجوع (الشل يملك التنقل —
          // القائمة بجوار اللوحة أبداً لا تختفي) والكاملة برجوعها.
          automaticallyImplyLeading: !widget.embedded,
          title: Text(_isEdit ? S.unitGroupsCardTitle : S.unitGroupsNewTitle),
          actions: [
            // س500 (PR-8 بتوحيد D-271): الفعل الرئيسي Filled — الرئيسي
            // من الأفعال حاشيةً حواراتِه.
            FilledButton(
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
