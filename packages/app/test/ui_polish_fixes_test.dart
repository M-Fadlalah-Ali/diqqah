import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/item_search_field.dart';
import 'package:diqqah_app/items_screen.dart';
import 'package:diqqah_app/orders_screen.dart';
import 'package:diqqah_app/quotations_screen.dart';

import 'test_guard.dart';

/// س273: اختبارات إصلاحات الواجهة — D-289..D-292.
///
/// D-289 عدد المحدد بذيل زر الإضافة نفسه (بلا السطر الباهت فوقه —
/// بلسان المالك «أبقِ العدد بذيل زر الإضافة نفسه بدل السطر الباهت فوقه»)،
/// وD-290 عملة السعر داخل التسميتين بإسقاط صف العملة المعطَّل كاملاً،
/// وD-291 النجمة بنيةً مستقلة بجوار نص مرن يُقص بـ«…» مع تسميات تاريخ
/// قصيرة وصيغتها تلميح داخل الحقل، وD-292 حرس الكمية بالطلبات والعروض
/// بلا إسقاط صامت (إجابة سؤال المالك «كيف يمكن تسليم بضاعة كميتها
/// صفر!!؟؟؟»: الفواتير كانت محروسة مرتين — والثغر كان هنا).
/// س430 (الخطوة 8-ب/4): مكتبات الواجهة الكبيرة قُسِّمت أجزاءً (part)
/// فالحارس يقرأ الملف الرئيسي مع كل أجزائه — يكتشف التوجيهات من نصه
/// نفسه (قراءة تلقائية: لا قائمة يدوية يفلت منها جزء جديد).
String _libWithParts(String f) {
  final main = File('lib/$f').readAsStringSync();
  final parts = RegExp(r"^part '([^']+)';$", multiLine: true)
      .allMatches(main)
      .map((m) => File('lib/${m.group(1)}').readAsStringSync())
      .join('\n');
  return parts.isEmpty ? main : '$main\n$parts';
}
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  void bigView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1600, 2800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  /// حلقة التمرير الموثقة (درس السرد الكسول س35/س36): القائمة تُبنى
  /// للظاهر حصراً فما تحت الطية لا يُبنى — فيُمرَّر إليه قبل لمسه.
  Future<void> scrollToText(WidgetTester tester, String text) async {
    for (var i = 0; i < 14 && find.text(text).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 100));
    if (find.text(text).evaluate().isNotEmpty) {
      await tester.ensureVisible(find.text(text).last);
      await tester.pump();
    }
  }

  /// بذرة طرف وصنفين لوحدتها الفريدة — أسماء مميزة لا تتصادم بسهل.
  Future<(int, int)> seedPartyAndItems(DiqqahDatabase db) async {
    final unitId = await db.insertUnit(name: 'قطعة س273');
    await db.insertParty(
        number: 'س273-ط',
        name: 'عميل س273',
        kind: 'customer',
        defaultCurrencyId: 1);
    final a = await db.insertItem(
      sku: 'Z-273-A',
      name: 'زيت س273 أ',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 10000,
      salePriceMinor: 20000,
      priceCurrencyId: 1,
    );
    final b = await db.insertItem(
      sku: 'Z-273-B',
      name: 'زيت س273 ب',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 11000,
      salePriceMinor: 21000,
      priceCurrencyId: 1,
    );
    return (a, b);
  }

  testWidgets('D-289: الزر يحمل العدد وحده — والسطر الباهت زال',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final unitId = await db.insertUnit(name: 'قطعة المنتقي');
    final ids = <int>[];
    for (var i = 1; i <= 12; i++) {
      ids.add(await db.insertItem(
        sku: 'P273-$i',
        name: 'صنف المنتقي رقم $i',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 9000,
        salePriceMinor: 1000,
        priceCurrencyId: 1,
      ));
    }
    final items = await db.select(db.items).get();

    await tester.pumpWidget(MaterialApp(
        home: ItemPickerSheet(
      items: items,
      barcodesByItem: const {},
      order: SearchResultOrder.closest,
      subtitleOf: (it) => '',
    )));
    await settle(tester);

    // صفر: تسمية «إضافة المحدد» وحدها والزر معطل — وبلا السطر الباهت.
    expect(find.text('إضافة المحدد'), findsOneWidget);
    expect(find.textContaining('المحدد:'), findsNothing,
        reason: 'D-289: سطر العدد الباهت حُذف — الزر يحمل العدد وحده');
    final btn0 = tester.widget<FilledButton>(find.ancestor(
        of: find.text('إضافة المحدد'),
        matching: find.byType(FilledButton)));
    expect(btn0.onPressed, isNull, reason: 'بلا محدد لا صبّ — الزر معطل');

    // الواحد ثم الاثنان بالتثنية العربية.
    await tester.longPress(find.byKey(ValueKey('item_picker_row_${ids[0]}')));
    await settle(tester);
    expect(find.text('إضافة المحدد — صنف واحد'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('item_picker_row_${ids[1]}')));
    await settle(tester);
    expect(find.text('إضافة المحدد — صنفان'), findsOneWidget);

    // تحديد الكل (12): مفرد منصوب «صنفًا» — والنقص إلى جمع «أصناف».
    await tester.tap(find.byKey(const ValueKey('item_picker_select_all')));
    await settle(tester);
    expect(find.text('إضافة المحدد — 12 صنفًا'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('item_picker_row_${ids[0]}')));
    await settle(tester);
    expect(find.text('إضافة المحدد — 11 صنفًا'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('item_picker_row_${ids[1]}')));
    await settle(tester);
    expect(find.text('إضافة المحدد — 10 أصناف'), findsOneWidget);
  });

  testWidgets('D-290: العملة بالتسميتين — وصف العملة المعطَّل زال',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.insertUnit(name: 'قطعة');

    await tester.pumpWidget(MaterialApp(home: ItemEditScreen(db: db)));
    await settle(tester);

    // التسميتان تحملان رمز العملة نفسها.
    expect(find.text('سعر الشراء (ل.س)'), findsOneWidget,
        reason: 'رمز العملة داخل التسمية — لا صف عملة مستقل');
    expect(find.text('سعر البيع (ل.س)'), findsOneWidget);
    // وصف العملة المعطَّل حُذف كاملاً — ربح صف كامل (درس الازدحام).
    expect(find.text('عملة السعر'), findsNothing,
        reason: 'D-290: صف العملة المعطَّل حُذف');
    expect(find.text('ليرة سورية (الأساسية)'), findsNothing);
    // والملاحظة بقيت سطراً صغيراً أسفل الحقلين.
    expect(find.textContaining('الأسعار بالليرة السورية'), findsOneWidget,
        reason: 'وعد العملات محفوظ بسطر صغير لا صف حقل كامل');
  });

  test('س273 (D-291): حرس المصدر — النجمة بنيةً مستقلة والصيغة بالتلميح',
      () {
    final ff = File('lib/form_feedback.dart').readAsStringSync();
    expect(ff.contains('Flexible('), isTrue,
        reason: 'النص مرن داخل الصف فيُقص بـ«…» فلا يلتف');
    expect(ff.contains('TextOverflow.ellipsis'), isTrue);
    expect(ff.contains('Text.rich'), isFalse,
        reason: 'لا نص غني تلحق النجمة بذيل التسمية فتضيع بالالتفاف');
    expect(ff.contains("Text(' *'"), isTrue,
        reason: 'النجمة عنصر مستقل بجوار النص — بنيةً لا نصاً');
    final inv = _libWithParts('invoices_screen.dart');
    expect(inv.contains('requiredLabel(S.dateLabel)'), isTrue,
        reason: 'تسمية التاريخ بالفاتورة قصيرة');
    expect(inv.contains('hintText: S.dateFormatHint'), isTrue,
        reason: 'الصيغة تلميح داخل الحقل');
    final ord = _libWithParts('orders_screen.dart');
    expect(ord.contains('requiredLabel(S.orderDateLabel)'), isTrue,
        reason: 'تسمية «تاريخ الأمر» قصيرة');
    expect(ord.contains('hintText: S.dateFormatHint'), isTrue);
    expect(ord.contains('S.ordersDateHint'), isFalse,
        reason: 'التسمية الطويلة زالت من الوجود');
  });

  testWidgets('D-292: أمر بسطر بضاعة بلا كمية — الحفظ يُرفض بلسان السطر '
      'بلا إسقاط صامت', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (a, b) = await seedPartyAndItems(db);
    expect(a, isNonZero);
    expect(b, isNonZero);

    await tester.pumpWidget(MaterialApp(
        home: OrderEditScreen(db: db, direction: OrderDirection.sale)));
    await settle(tester);

    // الطرف بأهليته (أمر بيع يطلب زبوناً).
    await tester.enterText(
        find.byKey(const ValueKey('party_search_field')), 'عميل س273');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final partyRow = find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_'));
    await tester.ensureVisible(partyRow.last);
    await tester.pump();
    await tester.tap(partyRow.last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // السطر الأول: صنف بكمية موجبة.
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت س273 أ');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('Z-273-A زيت س273 أ').last);
    await tester.pump();
    await tester.tap(find.text('Z-273-A زيت س273 أ').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(
        find.widgetWithText(TextField, 'الكمية').first, '5');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // السطر الثاني: صنف بكمية فارغة — الصبّ الجماعي يتركها هكذا (D-274).
    await scrollToText(tester, 'إضافة بند');
    await tester.tap(find.text('إضافة بند').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت س273 ب');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('Z-273-B زيت س273 ب').last);
    await tester.pump();
    await tester.tap(find.text('Z-273-B زيت س273 ب').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // الحفظ: الإشعار يسمّي السطر الثاني — لا إسقاط صامت يهرب بالأول وحده.
    await scrollToText(tester, 'حفظ كمسودة');
    await tester.tap(find.text('حفظ كمسودة').last);
    await settle(tester);
    expect(find.textContaining('تعذّر الحفظ: كمية السطر 2'), findsOneWidget,
        reason: 'D-292: بضاعة السطر تبقى بالمواصفة — لا إسقاط صامت');
    final orders = await db.customSelect('SELECT id FROM orders').get();
    expect(orders, isEmpty,
        reason: 'لا أمر محفوظ بسطر بضاعة بلا كمية — التسليم لا يكون بصفر');
  });

  testWidgets('D-292: عرض سعر بسطر بلا كمية — الرفض ذاته بلا إسقاط صامت',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (a, _) = await seedPartyAndItems(db);
    expect(a, isNonZero);

    await tester.pumpWidget(MaterialApp(
        home: QuotationEditScreen(
            db: db, direction: QuotationDirection.sale)));
    await settle(tester);

    await tester.enterText(
        find.byKey(const ValueKey('party_search_field')), 'عميل س273');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final partyRow = find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_'));
    await tester.ensureVisible(partyRow.last);
    await tester.pump();
    await tester.tap(partyRow.last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // سطر واحد بصنف بلا كمية — يكفي لإثبات الرفض بلسان سطره.
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت س273 أ');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.text('Z-273-A زيت س273 أ').last);
    await tester.pump();
    await tester.tap(find.text('Z-273-A زيت س273 أ').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await scrollToText(tester, 'حفظ كمسودة');
    await tester.tap(find.text('حفظ كمسودة').last);
    await settle(tester);
    expect(find.textContaining('تعذّر الحفظ: كمية السطر 1'), findsOneWidget,
        reason: 'D-292: العرض توأم الأمر — لا إسقاط صامت لسطر بضاعة');
    final quotes = await db.customSelect('SELECT id FROM quotations').get();
    expect(quotes, isEmpty, reason: 'لا عرض محفوظ بسطر بضاعة بلا كمية');
  });
}
