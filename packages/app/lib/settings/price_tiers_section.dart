/// قسم الشرائح السعرية بالإعدادات (الموجة 6 — الدفعة 3/ج: الشرائح
/// السعرية — D-308 بجولات المالك س279/س281): بطاقة الشرائح المسماة
/// (إضافة وتعديل وتفعيل/تعطيل — بلا بذر ولا افتراضات: القائمة تبدأ
/// فارغة عين عرف D-306) والشريحة الافتراضية (D-308: «وتحديد الافتراضي
/// من الإعدادات») — والتعديل يسري على الجديد فحسب: أسطر الفواتير
/// أسعارها لقطاتها (مرجع يُعرَّف لا يجمَّد).
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import '../input_formatters.dart';
import '../l10n/app_strings.dart';

/// س305: لسان شريحة للعرض — «جملة 90%» و«خاص 110%» (فوق المئة
/// جائز — عرف السوق).
String priceTierLineLabel(String name, int rate100) =>
    '$name ${formatPercentRate(rate100)}%';

/// قسم الشرائح السعرية — الشرائح إدارةً والشريحة الافتراضية اختياراً.
class PriceTiersSection extends StatefulWidget {
  final DiqqahDatabase db;

  const PriceTiersSection({super.key, required this.db});

  @override
  State<PriceTiersSection> createState() => _PriceTiersSectionState();
}

class _PriceTiersSectionState extends State<PriceTiersSection> {
  List<PriceTierRow> _tiers = const [];
  int? _defaultId;
  bool _busy = false;
  String? _resultLine;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final tiers = await widget.db.tiersOf();
    final def = await widget.db.priceTierDefaultId();
    if (!mounted) return;
    setState(() {
      _tiers = tiers;
      _defaultId = def;
      _resultLine = null;
    });
  }

  /// D-308: ضبط/رفع الشريحة الافتراضية — null يرفعه فلا شيء يُبنى على
  /// افتراض غائب (الصدق الأول — والحرس بيد التخزين يرفض غير الحي).
  Future<void> _setDefault(int? id) async {
    try {
      await widget.db.setPriceTierDefaultId(id);
    } catch (e) {
      if (!mounted) return;
      setState(() => _resultLine = '$e');
      return;
    }
    await _load();
  }

  Future<void> _setActive(PriceTierRow row, bool active) async {
    setState(() => _busy = true);
    try {
      await widget.db.tiersSetActive(tierId: row.id, active: active);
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

  /// نافذة الإضافة/التعديل — الاسم والنسبة (نص عشري كنمط الضريبة:
  /// 90 تعني 90% و110 تعني 110% فوق المئة جائز) والمدقق الحارس
  /// (الاسم إلزام والنسبة فوق الصفر — الصفر ليس تسعيراً).
  Future<void> _openTierDialog({PriceTierRow? editing}) async {
    final name = TextEditingController(text: editing?.name ?? '');
    final rate = TextEditingController(
        text: editing == null ? '' : formatPercentRate(editing.rate100));
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
            editing == null ? S.priceTierAddButton : S.priceTierEditTooltip),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: S.priceTierNameLabel),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: rate,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [const PercentDecimalInputFormatter()],
              decoration: InputDecoration(
                labelText: S.priceTierRateLabel,
                hintText: '90',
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
        await widget.db.tiersAdd(name: name.text, rate100: rate100);
      } else {
        await widget.db.tiersUpdate(
            tierId: editing.id, name: name.text, rate100: rate100);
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
    final active = _tiers.where((t) => t.isActive).toList();
    final inactive = _tiers.where((t) => !t.isActive).toList();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── س305 (الموجة 6 الدفعة 3/ج — D-308): بطاقة الشرائح — القائمة
        // تبدأ فارغة حرفاً (بلا بذر ولا افتراضات) فما يُبنى ما يعرّفه
        // المالك بيده. ──
        Card(
          key: const ValueKey('price_tiers_card'),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(S.priceTiersCardTitle,
                          style: theme.textTheme.titleMedium),
                    ),
                    IconButton(
                      tooltip: S.priceTierAddButton,
                      icon: const Icon(Icons.add),
                      onPressed: () => _openTierDialog(),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(S.priceTiersCardBody, style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                // D-308: الشريحة الافتراضية — بلا افتراض أول الصدق فلا
                // شيء يُبنى حتى يختار — والاختيار من الحي المفعّل حصراً.
                DropdownButtonFormField<int?>(
                  key: const ValueKey('price_tier_default'),
                  initialValue: _defaultId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: S.priceTierDefaultLabel,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(S.priceTierNoDefault),
                    ),
                    for (final t in active)
                      DropdownMenuItem<int?>(
                        value: t.id,
                        child: Text(priceTierLineLabel(t.name, t.rate100)),
                      ),
                  ],
                  onChanged:
                      _busy ? null : (v) => _setDefault(v),
                ),
                if (_resultLine != null) ...[
                  const SizedBox(height: 4),
                  Text(_resultLine!,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.error),
                      maxLines: 3),
                ],
                const SizedBox(height: 8),
                if (_tiers.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      S.priceTiersEmpty,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline),
                    ),
                  ),
                for (final t in [...active, ...inactive])
                  ListTile(
                    key: ValueKey('price_tier_${t.id}'),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      priceTierLineLabel(t.name, t.rate100),
                      style: !t.isActive
                          ? theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.outline)
                          : null,
                    ),
                    subtitle: t.id == _defaultId
                        ? Text(S.priceTierDefaultLabel,
                            style: theme.textTheme.bodySmall)
                        : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: S.priceTierEditTooltip,
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openTierDialog(editing: t),
                        ),
                        IconButton(
                          tooltip: t.isActive
                              ? S.priceTierDeactivateTooltip
                              : S.priceTierActivateTooltip,
                          icon: Icon(t.isActive
                              ? Icons.toggle_off_outlined
                              : Icons.toggle_on_outlined),
                          onPressed: () => _setActive(t, !t.isActive),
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
