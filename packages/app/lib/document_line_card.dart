/// م-0-2 — بطاقة سطر المحرر المشتركة بين الأوامر والعروض.
///
/// الجذر: بطاقة السطر كانت مكررة بين المحررين بتكرار 87% (جرد س379) —
/// فكل إصلاح مستقبلي يُدفع مرتين، والفواتير القادمة على النواة (بعد
/// مرحلة المال بكلمة المالك «بعد المال») كانت ستزيد النسخة الثالثة.
/// هذه البطاقة الواحدة تخدم الجميع: المحرر يمرر بياناتها ونظراتها
/// وأفعاله، والبطاقة تملك البنية والحقول والألسنة.
///
/// ملكية الحساب بين الطرفين (لا لبس فيه):
/// - البطاقة تملك: البنية والحقول (الكمية بالمنسّق الصحيح والسعر
///   بالمنسّق الموحد بخانات عملته) وحساب قيمة السطر (كمية × سعر
///   بوحدات صغرى) وعرض المكافئ الأساسي — لأنها مطابقة حرفياً بين
///   المحررين.
/// - المحرر يملك: المكافئ الأساسي للسطر (qtyBase — لأن محرر الأوامر
///   يحسبه لغير موضع البطاقة أيضاً فيبقى بيته عنده) واسم الوحدة
///   الأساسية وكل نظرات البيانات (الصنف ومستوياته وأسماء وحداته).
///
/// الفروق السلوكية بين المحررين محفوظة: تعبئة السعر المرجعي عند
/// اختيار الوحدة يبقى فعلاً من المحرر (onUnitLevelChanged) لأن
/// منطقها (بيع/شراء) اتجاهي يخص كل مستند.
library;

import 'package:flutter/material.dart';

import 'package:diqqah_domain/diqqah_domain.dart'
    show
        SearchResultOrder,
        formatMoneyMinor,
        groupMinorDigits,
        parseMoneyMinor;

import 'package:diqqah_storage/diqqah_storage.dart'
    show
        Item,
        UnitGroupLevel;

import 'form_feedback.dart' show requiredLabel;
import 'input_formatters.dart' show ThousandsSeparatorInputFormatter, parseGroupedInt;
import 'item_search_field.dart' show ItemSearchField, ItemSearchIndex;
import 'l10n/app_strings.dart';
import 'money_field.dart' show MoneyInputFormatter;

/// واجهة سطر المحرر — تُحققها نموذجات الشاشات (الأوامر والعروض اليوم)
/// بحقولها العامة عينها فلا نسخ شيفرة بين المحررات. الحقول القابلة
/// للكتابة (المتحكمات) قراءة حصراً من البطاقة — الكتابة بيد المستخدم
/// عبر الحقول نفسها.
abstract interface class DocumentLineEditLine {
  int? get itemId;
  set itemId(int? value);
  int? get unitLevelId;
  set unitLevelId(int? value);
  String? get priceSource;
  TextEditingController get qty;
  TextEditingController get price;
  TextEditingController get itemQuery;
  FocusNode get qtyFocus;
}

/// بطاقة سطر المستند الواحدة — البنية والحقول والألسنة، والبيانات
/// والأفعال من المحرر المستدعي.
class DocumentLineCard extends StatelessWidget {
  final DocumentLineEditLine line;

  // ═══ نظرات البيانات (من المحرر) ═══

  /// أصناف البحث — قائمة الأصناف المحملة بالمحرر.
  final List<Item> items;

  /// باركودات الأصناف (فهرس القراءة ذاته بالمحرر).
  final Map<int, List<String>> barcodesByItem;

  /// ترتيب نتائج البحث الموحد (D-283).
  final SearchResultOrder searchOrder;

  /// فهرس البحث المطبَّع (س345) — لاغئه يعني البحث بالمسار القائم.
  final ItemSearchIndex? searchIndex;

  /// لسان الصنف الثانوي بنتائج البحث.
  final String Function(Item item) itemSubtitleOf;

  /// صف الصنف بمعرفه — لاغئه يعني لا صف (لم يعد موجوداً).
  final Item? Function(int? itemId) itemOf;

  /// مستويات تعبئة الصنف (فارغتها تعني صنفاً بلا مستويات).
  final List<UnitGroupLevel> Function(int? itemId) levelsOfItem;

  /// معرف الوحدة الأساسية للصنف.
  final int? Function(int? itemId) baseUnitIdOf;

  /// اسم الوحدة بمعرفها.
  final String Function(int unitId) unitNameOf;

  // ═══ قيم المحرر (ملكه — انظر توزيع الملكية برأس المكوّن) ═══

  /// المكافئ الأساسي لكمية السطر — يحسبه المحرر (بيته عنده لغير
  /// مواضع البطاقة أيضاً).
  final int qtyBase;

  /// اسم الوحدة الأساسية للسطر (فارغ يعني لا صنف).
  final String baseUnitName;

  /// كود عملة المستند (فارغ يعني رقم السطر بلا كود).
  final String currencyCode;

  /// خانات عملة المستند الصغرى — بها يُقرأ سعر السطر.
  final int currencyMinorUnits;

  // ═══ الأفعال (من المحرر) ═══

  /// اختيار صنف واحد — يبذر السطر ببيانات الصنف (اتجاهياً بالمحرر).
  final ValueChanged<Item> onItemPicked;

  /// اختيار أصناف متعددة — إضافة أسطر جديدة.
  final ValueChanged<List<int>> onItemsPicked;

  /// الإنشاء الفوري لصنف مكتوب غير موجود.
  final Future<int?> Function(String typedName) onQuickCreate;

  /// تغيير مستوى التعبئة — بعد ضبط القيمة تُستدعى لتعبئة السعر
  /// المرجعي (منطق الاتجاه بيع/شراء يخص المستند).
  final VoidCallback onUnitLevelChanged;

  /// إخطار إعادة البناء (setState المحرر) بكل كتابة.
  final VoidCallback onChanged;

  /// نافذية الحذف — زائفة مع السطر الوحيد.
  final bool canRemove;

  /// حذف السطر.
  final VoidCallback onRemove;

  const DocumentLineCard({
    super.key,
    required this.line,
    required this.items,
    required this.barcodesByItem,
    required this.searchOrder,
    required this.searchIndex,
    required this.itemSubtitleOf,
    required this.itemOf,
    required this.levelsOfItem,
    required this.baseUnitIdOf,
    required this.unitNameOf,
    required this.qtyBase,
    required this.baseUnitName,
    required this.currencyCode,
    required this.currencyMinorUnits,
    required this.onItemPicked,
    required this.onItemsPicked,
    required this.onQuickCreate,
    required this.onUnitLevelChanged,
    required this.onChanged,
    required this.canRemove,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final baseUnitId = baseUnitIdOf(line.itemId);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          // D-284 (س272): حقل الصنف الموحد — نفس المكوّن بالفواتير
          // والطلبات والعروض حرفاً (وفاء توحيد D-257).
          if (line.itemId == null)
            ItemSearchField(
              controller: line.itemQuery,
              items: items,
              barcodesByItem: barcodesByItem,
              order: searchOrder,
              searchIndex: searchIndex,
              subtitleOf: itemSubtitleOf,
              onSelected: (it, _) => onItemPicked(it),
              onMultiSelected: onItemsPicked,
              onQueryChanged: onChanged,
              onQuickCreate: onQuickCreate,
            )
          else
            InputDecorator(
              decoration: InputDecoration(
                labelText: S.printItemCol,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: S.changeItemTooltip,
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    onChanged();
                    line.itemId = null;
                    line.unitLevelId = null;
                    line.itemQuery.clear();
                  },
                ),
              ),
              child: Text(
                  '${itemOf(line.itemId)!.sku} ${itemOf(line.itemId)!.name}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ),
          if (line.itemId != null && levelsOfItem(line.itemId).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: DropdownButtonFormField<int?>(
                initialValue: line.unitLevelId,
                isExpanded: true,
                decoration:
                    InputDecoration(labelText: S.stockDocsUnitCol),
                items: [
                  DropdownMenuItem<int?>(
                    value: null,
                    child: Text(S.ordersWithBaseUnit(
                        baseUnitId == null || unitNameOf(baseUnitId).isEmpty
                            ? S.stockCountBaseUnit
                            : unitNameOf(baseUnitId))),
                  ),
                  for (final lv in levelsOfItem(line.itemId))
                    DropdownMenuItem<int?>(
                      value: lv.id,
                      child: Text('${lv.name} ×${lv.factor}'),
                    ),
                ],
                onChanged: (value) {
                  onChanged();
                  line.unitLevelId = value;
                  onUnitLevelChanged();
                },
              ),
            ),
          Row(children: [
            Expanded(
              child: TextField(
                controller: line.qty,
                focusNode: line.qtyFocus,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter()],
                decoration: InputDecoration(
                    // D-288: النجمة للإلزامي بلون النص نفسه.
                    label: requiredLabel(S.printQtyCol)),
                onChanged: (_) => onChanged(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: line.price,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  MoneyInputFormatter(minorUnits: currencyMinorUnits)
                ],
                decoration: InputDecoration(
                    labelText: S.ordersRefPriceOptional),
                onChanged: (_) => onChanged(),
              ),
            ),
          ]),
          if (line.itemId != null)
            Align(
              // س206: البداية العربية دائماً على العائلة الاتجاهية.
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                S.ordersBaseEquivalent(
                    groupMinorDigits(qtyBase),
                    baseUnitName,
                    line.priceSource != null
                        ? ' · ${line.priceSource}'
                        : ''),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Row(children: [
              Expanded(
                child: Text(
                  // س245 (D-262): قيمة السطر بعملته فلا رقم يتيم —
                  // محسوبة هنا بالبيت الموحد (م-0-1) بوحدات صغرى.
                  S.ordersRefLineValue(
                      '${formatMoneyMinor(_parsedQty() * parseMoneyMinor(line.price.text.trim(), currencyMinorUnits), currencyMinorUnits)}'
                      '${currencyCode.isEmpty ? '' : ' $currencyCode'}'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              TextButton.icon(
                onPressed: canRemove ? onRemove : null,
                icon: const Icon(Icons.delete_outline),
                label: Text(S.backupsDeleteAction),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  /// الكمية المقروءة من حقلها — أعداد صحيحة بوحداتها (05/س7).
  int _parsedQty() => parseGroupedInt(line.qty.text.trim());
}
