// م-0-2 — بطاقة السطر المشتركة بين محررات المستندات: عقد المكوّن.
//
// كُتب قبل التنفيذ (عرف الجولات: أحمر أولاً) — والمرحلة الأولى أحمر
// ترجمة: المكوّن document_line_card.dart لم يوجد بعد، فيعجز الاختبار
// عن التحميل حتى يُبنى. المرحلة الثانية سلوكية: البنية والحقول
// والأفعال بعقدها أدناه.
//
// البطاقة واحدة لمحررَي الأوامر والعروض (تكرارهما 87% بالجرد س379)
// — والمستقبل الفواتير على النواة بعد مرحلة المال بكلمة المالك.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart'
    show SearchResultOrder;
import 'package:diqqah_storage/diqqah_storage.dart' show Item;

import 'package:diqqah_app/document_line_card.dart';
import 'package:diqqah_app/item_search_field.dart';

/// سطر اختبار صرف — يحقق واجهة السطر المشتركة بحقول الشاشات عينها.
class _TestLine implements DocumentLineEditLine {
  @override
  int? itemId;
  @override
  int? unitLevelId;
  @override
  String? priceSource;
  @override
  final qty = TextEditingController();
  @override
  final price = TextEditingController();
  @override
  final itemQuery = TextEditingController();
  @override
  final qtyFocus = FocusNode();
}

Item _itemOf(int id) => Item(
      id: id,
      sku: 'Z-100',
      name: 'زيت محلي',
      kind: 'good',
      baseUnitId: 7,
      purchasePriceMinor: 0,
      salePriceMinor: 40000,
      priceCurrencyId: 1,
      priceAuto: true,
      quickCreated: false,
      isActive: true,
      uuid: 'test-uuid',
      createdAt: 0,
      updatedAt: 0,
      isDeleted: false,
    );

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

DocumentLineCard _card(
  _TestLine line, {
  bool canRemove = false,
  void Function()? onRemove,
  String Function(Item)? subtitle,
}) =>
    DocumentLineCard(
      line: line,
      items: const [],
      barcodesByItem: const {},
      searchOrder: SearchResultOrder.closest,
      searchIndex: null,
      itemSubtitleOf: subtitle ?? (_) => '',
      itemOf: (id) => id == null ? null : _itemOf(id),
      levelsOfItem: (_) => const [],
      baseUnitIdOf: (id) => id == null ? null : 7,
      unitNameOf: (id) => id == 7 ? 'قطعة' : '',
      qtyBase: 10,
      baseUnitName: 'قطعة',
      currencyCode: 'SYP',
      currencyMinorUnits: 2,
      onItemPicked: (_) {},
      onItemsPicked: (_) {},
      onQuickCreate: (_) async => null,
      onUnitLevelChanged: () {},
      onChanged: () {},
      canRemove: canRemove,
      onRemove: onRemove ?? () {},
    );

void main() {
  testWidgets('لا صنف مختاراً: بحث الصنف ظاهر والحذف معطول بسطر وحيد',
      (tester) async {
    final line = _TestLine();
    await tester.pumpWidget(_wrap(_card(line)));
    expect(find.byType(ItemSearchField), findsOneWidget);
    // الحذف معطول — onPressed لاغٍ حين canRemove زائف.
    final del = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'حذف'));
    expect(del.onPressed, isNull, reason: 'سطر وحيد فلا حذف');
  });

  testWidgets('حقل السعر موصول بالمنسّق الموحد بخانات عملته',
      (tester) async {
    final line = _TestLine();
    await tester.pumpWidget(_wrap(_card(line)));
    await tester.enterText(
        find.widgetWithText(TextField, 'السعر المرجعي (اختياري)'), '1.5');
    expect(line.price.text, '1.5',
        reason: 'الكسر مقبول بخانتيه — المنسّق الموحد موصول');
  });

  testWidgets('صنف مختار: بطاقته معروضة والمكافئ الأساسي بلسانه',
      (tester) async {
    final line = _TestLine()..itemId = 1;
    await tester.pumpWidget(_wrap(_card(line)));
    expect(find.textContaining('Z-100 زيت محلي'), findsOneWidget,
        reason: 'الصنف المختار معروض بكوده واسمه');
    expect(find.textContaining('المكافئ بالأساسية: 10 قطعة'), findsOneWidget,
        reason: 'المكافئ الأساسي يعرض بالمستدعي');
  });

  testWidgets('قيمة السطر محسوبة بالبيت الموحد بعملتها', (tester) async {
    final line = _TestLine()
      ..itemId = 1
      ..qty.text = '10';
    line.price.text = '400.00';
    await tester.pumpWidget(_wrap(_card(line)));
    expect(find.textContaining('قيمة السطر المرجعية: 4,000.00 SYP'),
        findsOneWidget,
        reason: 'الكمية 10 × السعر 400.00 بخانتين = 4,000.00 SYP');
  });

  testWidgets('الحذف نافذ بأمر السطر المتعدد', (tester) async {
    var removed = false;
    final line = _TestLine()..itemId = 1;
    await tester.pumpWidget(_wrap(_card(line,
        canRemove: true, onRemove: () => removed = true)));
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    expect(removed, isTrue, reason: 'canRemove صادق فالزر نافذ');
  });
}
