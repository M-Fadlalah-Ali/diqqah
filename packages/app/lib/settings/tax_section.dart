/// قسم الضريبة بالإعدادات (الموجة 6 — الدفعة 3/ب: الضريبة بحسابها
/// الرئيسي الواحد — D-304..D-307/D-314 بجولات المالك س279/س281):
/// بطاقة النسب (إضافة وتعديل وتفعيل/تعطيل — D-306: بلا افتراضات
/// مسبقة فالقائمة تبدأ فارغة) وافتراض المنشأة (D-305 — وتخصيص الصنف
/// من بطاقته يتجاوزه) — والتعديل يسري على الجديد فحسب: لقطات الأسطر
/// المرحّلة لا تمسها إدارة النسب (مرجع يُعرَّف لا يجمَّد).
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import '../input_formatters.dart';
import '../l10n/app_strings.dart';

/// س304: لسان نسبة للعرض — «ضريبة عامة 11%» و«معفى 0%».
String taxRateLineLabel(String name, int rate100) =>
    '$name ${formatPercentRate(rate100)}%';

/// قسم الضريبة — النسب إدارةً وافتراض المنشأة اختياراً — ود4 (س312):
/// زر «إدراج البذور الشائعة» فعلُ مالكٍ اختياري يدرج الناقص من بذور
/// النسب الشائعة حصراً (لا مساس بالموجود ولا بولادة الجدول الفارغ
/// — عرف D-306 باقٍ حرفاً).
class TaxSection extends StatefulWidget {
  final DiqqahDatabase db;

  const TaxSection({super.key, required this.db});

  @override
  State<TaxSection> createState() => _TaxSectionState();
}

class _TaxSectionState extends State<TaxSection> {
  List<TaxRateRow> _rates = const [];
  int? _defaultId;
  bool _busy = false;
  String? _resultLine;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rates = await widget.db.taxesOf();
    final def = await widget.db.taxDefaultRateId();
    if (!mounted) return;
    setState(() {
      _rates = rates;
      _defaultId = def;
      _resultLine = null;
    });
  }

  /// D-305: ضبط/رفع افتراض المنشأة — null يرفعه فلا شيء يُبنى على
  /// افتراض غائب (الصدق الأول — والحرس بيد التخزين يرفض غير الحي).
  Future<void> _setDefault(int? id) async {
    try {
      await widget.db.setTaxDefaultRateId(id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _resultLine = '$e');
      return;
    }
    await _load();
  }

  Future<void> _setActive(TaxRateRow row, bool active) async {
    setState(() => _busy = true);
    try {
      await widget.db.taxesSetActive(taxId: row.id, active: active);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        // الحرزان يُريان لسانهما (الافتراض الجاري لا يُعطَّل — والتخزين
        // يرفض غير الحي المفعل) — رسالة الاستثناء لسان الصدق.
        _resultLine = '$e';
      });
      return;
    }
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  /// د4 (س312): إدراج بذور النسب الشائعة — الناقص حصراً داخل معاملة
  /// واحدة (الموجود باسمه الحي لا يُمس) — والجدول يولد فارغاً كما
  /// ولد (D-306 باقٍ) — ولا يلمس افتراض المنشأة الجاري.
  Future<void> _insertCommonSeeds() async {
    setState(() => _busy = true);
    try {
      await widget.db.taxesInsertCommonSeeds();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _resultLine = '$e';
      });
      return;
    }
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  /// نافذة الإضافة/التعديل — الاسم والنسبة (نص عشري كنمط الخصم:
  /// 3.5 تعني 3.5%) والمدقق الحارس (D-306: الاسم إلزام والنسبة
  /// 0..100 — والصفر جائز «معفى»).
  Future<void> _openRateDialog({TaxRateRow? editing}) async {
    final name = TextEditingController(text: editing?.name ?? '');
    final rate = TextEditingController(
        text: editing == null ? '' : formatPercentRate(editing.rate100));
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
            editing == null ? S.taxAddRateButton : S.taxEditRateTooltip),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: S.taxRateNameLabel),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: rate,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [const PercentDecimalInputFormatter()],
              decoration: InputDecoration(
                labelText: S.taxRateValueLabel,
                hintText: '3.5',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.cancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.saveAction),
          ),
        ],
      ),
    );
    if (saved != true) return;
    final rate100 = parsePercentRate100(rate.text);
    try {
      if (editing == null) {
        await widget.db.taxesAdd(
            name: name.text, rate100: rate100);
      } else {
        await widget.db.taxesUpdate(
            taxId: editing.id, name: name.text, rate100: rate100);
      }
    } catch (e) {
      if (!mounted) return;
      // لسان الخطأ بلسان التخزين ذاته (رسائل الحراس عربية بلسان
      // المحرك — عرف رسائل المدقق المعروضة كما هي فسبب الرفض يُرى).
      setState(() => _resultLine = '$e');
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final active = _rates.where((r) => r.isActive).toList();
    final inactive = _rates.where((r) => !r.isActive).toList();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── س304 (الموجة 6 الدفعة 3/ب — D-306): بطاقة النسب — القائمة
        // تبدأ فارغة حرفاً (بلا بذر ولا افتراضات) فما يُبنى ما يعرّفه
        // المالك بيده. ──
        Card(
          key: const ValueKey('tax_rates_card'),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(S.taxRatesCardTitle,
                          style: theme.textTheme.titleMedium),
                    ),
                    // د4 (س312): بذور النسب الشائعة — زر أيقونة (عرف
                    // الأزرار العملية) — الناقص حصراً بلا مساس بالموجود.
                    IconButton(
                      key: const ValueKey('tax_rate_seeds'),
                      tooltip: S.insertCommonSeedsButton,
                      icon: const Icon(Icons.playlist_add),
                      onPressed: _busy ? null : _insertCommonSeeds,
                    ),
                    IconButton(
                      tooltip: S.taxAddRateButton,
                      icon: const Icon(Icons.add),
                      onPressed: () => _openRateDialog(),
                    ),
                  ],
                ),
                // د2 (س309): الشرح الثابت حُذف — لا شرح داخل الواجهة.
                const SizedBox(height: 8),
                // D-305: افتراض المنشأة — بلا افتراض أول الصدق (D-306)
                // فلا شيء يُبنى حتى يختار — والاختيار من الحي المفعل حصراً.
                DropdownButtonFormField<int?>(
                  key: const ValueKey('tax_default_rate'),
                  initialValue: _defaultId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: S.taxDefaultRateLabel,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(S.taxNoDefault),
                    ),
                    for (final r in active)
                      DropdownMenuItem<int?>(
                        value: r.id,
                        child: Text(
                            taxRateLineLabel(r.name, r.rate100)),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) => _setDefault(v),
                ),
                if (_resultLine != null) ...[
                  const SizedBox(height: 4),
                  Text(_resultLine!,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.error),
                      maxLines: 3),
                ],
                const SizedBox(height: 8),
                if (_rates.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      S.taxRatesEmpty,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline),
                    ),
                  ),
                for (final r in [...active, ...inactive])
                  ListTile(
                    key: ValueKey('tax_rate_${r.id}'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      taxRateLineLabel(r.name, r.rate100),
                      style: !r.isActive
                          ? theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.outline)
                          : null,
                    ),
                    subtitle: r.id == _defaultId
                        ? Text(S.taxDefaultRateLabel,
                            style: theme.textTheme.bodySmall)
                        : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: S.taxEditRateTooltip,
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openRateDialog(editing: r),
                        ),
                        IconButton(
                          tooltip: r.isActive
                              ? S.taxDeactivateRateTooltip
                              : S.taxActivateRateTooltip,
                          icon: Icon(r.isActive
                              ? Icons.toggle_off_outlined
                              : Icons.toggle_on_outlined),
                          onPressed: () => _setActive(r, !r.isActive),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
