/// اختبارات س501 (موجة الأصناف الأولى — بأمر المالك «تابع التنفيذ إلى
/// البنود المتبقية»): هيكل الصنف (النوع والوحدة والمجموعة) يتجمّد بعد
/// وجود مستندات بحقول معطلة وحرس محركي (IT-1 — الحرس التخزيني مختبر
/// بحزمته)، والباركود مسودة تُطبَّق عند الحفظ فالإلغاء يتراجع عنه
/// (IT-3)، والتعطيل قرار مسمّى بحوار يحذر من الرصيد القائم (IT-8)،
/// ومدخل المسح لا يضيف صنفاً بتطابق جزئي بصمت (IT-4 — الوظيفة
/// والحقل).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/items_screen.dart' show ItemEditScreen;
import 'package:diqqah_app/item_search_field.dart';

/// ضخّات محدودة لا pumpAndSettle — عرف الشاشة الموثق (المؤشر الوامض).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 100));
}

Future<int> seedItem(DiqqahDatabase db) async {
  final unitId = await db.insertUnit(name: 'قطعة');
  return db.insertItem(
      sku: 'S501-A',
      name: 'صنف الموجة',
      kind: 'good',
      baseUnitId: unitId,
      purchasePriceMinor: 1000,
      salePriceMinor: 1500,
      priceCurrencyId: 1);
}

Future<int> warehouseOf(DiqqahDatabase db) async => (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1')
    .getSingle())
    .data['id'] as int;

Future<int> unitOf(DiqqahDatabase db) async => (await db.customSelect(
        "SELECT id FROM units WHERE name = 'قطعة'")
    .getSingle())
    .data['id'] as int;

Future<String> yearOf(DiqqahDatabase db) async => (await db
        .customSelect('SELECT name FROM fiscal_years')
        .getSingle())
    .data['name'] as String;

Future<int> barcodeCountOf(DiqqahDatabase db, int itemId) async =>
    (await db.customSelect(
            'SELECT COUNT(*) AS c FROM item_barcodes WHERE item_id = $itemId')
            .getSingle())
        .data['c'] as int;

void main() {
  EditableText.debugDeterministicCursor = true;

  // ═════════ IT-1: هيكل الصنف يتجمّد بعد المستندات ═════════

  testWidgets('س501/IT-1: صنف له فاتورة مسودة — النوع مقفول وسطر التجميد '
      'ظاهر والنقر لا يقلبه', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await seedItem(db);
    final unitId = await unitOf(db);
    final warehouseId = await warehouseOf(db);
    final year = await yearOf(db);
    final partyId = await db.insertParty(
        number: '0001',
        name: 'مورد س501',
        kind: 'supplier',
        defaultCurrencyId: 1);
    await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-15',
      partyId: partyId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId, unitId: unitId, qtyBase: 2, unitPriceMinor: 1000),
      ],
    ));
    final item = await (db.select(db.items)..where((t) => t.id.equals(itemId)))
        .getSingle();

    await tester.pumpWidget(
        MaterialApp(home: ItemEditScreen(db: db, existing: item)));
    await settle(tester);
    await settle(tester);

    // سطر التجميد ظاهر بحقلَي الوحدة والمجموعة — والشرح معروض.
    expect(find.text(S.itemsStructureFrozenHint), findsAtLeastNWidgets(1),
        reason: 'IT-1: القفل مع شرحه — لا عجزٍ بلا سبب');

    // النقر على «خدمة» لا يقلب — ومحاولة الحفظ تبقي النوع كما كان.
    await tester.tap(find.text('خدمة'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('حفظ'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await settle(tester);
    final after =
        await (db.select(db.items)..where((t) => t.id.equals(itemId)))
            .getSingle();
    expect(after.kind, 'good',
        reason: 'IT-1: الحقول المقفولة لا تتغير ولا يمر الحفظ بقلبها');
  });

  testWidgets('س501/IT-1: صنف بلا مستندات — النوع حر وسطر التجميد غائب',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await seedItem(db);
    final item = await (db.select(db.items)..where((t) => t.id.equals(itemId)))
        .getSingle();

    await tester.pumpWidget(
        MaterialApp(home: ItemEditScreen(db: db, existing: item)));
    await settle(tester);
    await settle(tester);

    expect(find.text(S.itemsStructureFrozenHint), findsNothing,
        reason: 'IT-1: بطاقة وُلدت بخطأ النوع تُصحَّح بلا حرس');
    await tester.tap(find.text('خدمة'));
    await settle(tester);
    await tester.scrollUntilVisible(find.text('حفظ'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await settle(tester);
    final after =
        await (db.select(db.items)..where((t) => t.id.equals(itemId)))
            .getSingle();
    expect(after.kind, 'service', reason: 'IT-1: بلا مستندات فالتصحيح حر');
  });

  // ═════════ IT-3: الباركود مسودة تُطبَّق عند الحفظ ═════════

  testWidgets('س501/IT-3: إضافة باركود بوضع التعديل معلقة — القاعدة لا '
      'تعرفها قبل الحفظ، والحفظ يطبّقها مع الحذف معاً', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await seedItem(db);
    await db.insertItemBarcode(itemId: itemId, barcode: '6221000000017');
    final item = await (db.select(db.items)..where((t) => t.id.equals(itemId)))
        .getSingle();

    await tester.pumpWidget(
        MaterialApp(home: ItemEditScreen(db: db, existing: item)));
    await settle(tester);
    await settle(tester);

    // إضافة رمز جديد — يظهر معلقاً والقاعدة لم تعرفه بعد.
    final barcodeField = find.byWidgetPredicate((w) =>
        w is TextField &&
        (w.decoration?.labelText ?? '') == S.itemsBarcodeField);
    await tester.scrollUntilVisible(barcodeField, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.enterText(barcodeField, '6221000000024');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.text('6221000000024'), findsOneWidget,
        reason: 'IT-3: المعلق ظاهر ببصمته');
    expect(await barcodeCountOf(db, itemId), 1,
        reason: 'IT-3: لا كتابة قبل الحفظ — الإضافة مسودة');

    // حذف القائم — يختفي من العرض والقاعدة ما زالت تحمله.
    await tester.tap(find.byTooltip(S.itemsDeleteCode));
    await settle(tester);
    expect(find.text('6221000000017'), findsNothing,
        reason: 'IT-3: المحذوف يختفي من العرض');
    expect(await barcodeCountOf(db, itemId), 1,
        reason: 'IT-3: الحذف علامة لا كتابة');

    // الحفظ يطبّق المسودتين معاً: القديم يُحذف والجديد يُدرج.
    await tester.scrollUntilVisible(find.text('حفظ'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(find.text('حفظ'));
    await settle(tester);
    await settle(tester);
    expect(await barcodeCountOf(db, itemId), 1,
        reason: 'IT-3: حذف واحد وإضافة واحدة');
    final kept = await db.customSelect(
        'SELECT barcode FROM item_barcodes WHERE item_id = $itemId').getSingle();
    expect(kept.data['barcode'], '6221000000024',
        reason: 'IT-3: الحفظ يطابق المرئي — القديم ذهب والجديد قام');
  });

  testWidgets('س501/IT-3: إلغاء التحرير يتراجع عن مسودة الباركود — '
      '«تجاهل والمغادرة» تبقي القاعدة كما كانت', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await seedItem(db);
    await db.insertItemBarcode(itemId: itemId, barcode: '6221000000017');
    final item = await (db.select(db.items)..where((t) => t.id.equals(itemId)))
        .getSingle();

    // الطريق الثاني ليكون للبطاقة زر رجوع يفتح بوابة الفقد.
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => TextButton(
          key: const ValueKey('open-card'),
          onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(
              builder: (_) => ItemEditScreen(db: db, existing: item))),
          child: const Text('open-card'),
        ),
      ),
    ));
    await tester.tap(find.text('open-card'));
    await settle(tester);
    await settle(tester);

    // مسودة: إضافة معلقة وحذف القائم.
    final barcodeField = find.byWidgetPredicate((w) =>
        w is TextField &&
        (w.decoration?.labelText ?? '') == S.itemsBarcodeField);
    await tester.scrollUntilVisible(barcodeField, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.enterText(barcodeField, '6221000000024');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    await tester.tap(find.byTooltip(S.itemsDeleteCode));
    await settle(tester);

    // الرجوع بحوار التراجع — والمغادرة تُبقي القاعدة كما افتُتحت بها.
    await tester.tap(find.byType(BackButtonIcon));
    await settle(tester);
    expect(find.text(S.discardEditsTitle), findsOneWidget,
        reason: 'IT-3: بوابة فقد المسودة تسأل عن رموز البطاقة أيضاً');
    await tester.tap(find.text(S.discardAndLeaveAction));
    await settle(tester);
    expect(await barcodeCountOf(db, itemId), 1,
        reason: 'IT-3: الإلغاء يتراجع عن الحذف والإضافة معاً');
    final kept = await db.customSelect(
        'SELECT barcode FROM item_barcodes WHERE item_id = $itemId').getSingle();
    expect(kept.data['barcode'], '6221000000017');
  });

  // ═════════ IT-8: التعطيل قرار مسمّى بحوار — والرصيد القائم يحذَّر ═══

  testWidgets('س501/IT-8: تعطيل صنف برصيد قائم — الحوار يحذر برصيده '
      'والإلغاء لا يمس والتنفيذ يعطّل', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await seedItem(db);
    final warehouseId = await warehouseOf(db);
    await db.customStatement(
        "INSERT INTO stock_balances (item_id, warehouse_id, qty_base, "
        'total_value_minor, uuid, created_at, updated_at, is_deleted) '
        "VALUES ($itemId, $warehouseId, 12, 12000, 'sb-s501', 0, 0, 0)");
    final item = await (db.select(db.items)..where((t) => t.id.equals(itemId)))
        .getSingle();

    await tester.pumpWidget(
        MaterialApp(home: ItemEditScreen(db: db, existing: item)));
    await settle(tester);
    await settle(tester);

    await tester.scrollUntilVisible(find.text(S.itemsDisableItem), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(find.text(S.itemsDisableItem));
    await settle(tester);

    expect(find.text(S.itemsDeactivateConfirm('صنف الموجة')), findsOneWidget);
    expect(find.text(S.itemsDisableHasStock), findsOneWidget,
        reason: 'IT-8: الرصيد القائم يظهر بتحذيره — القرار بعلم لا عمى');
    await tester.tap(find.byKey(const ValueKey('item_toggle_cancel')));
    await settle(tester);
    var row =
        await (db.select(db.items)..where((t) => t.id.equals(itemId)))
            .getSingle();
    expect(row.isActive, isTrue, reason: 'IT-8: الإلغاء لا يعطّل');

    await tester.tap(find.text(S.itemsDisableItem));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('item_toggle_confirm')));
    await settle(tester);
    row = await (db.select(db.items)..where((t) => t.id.equals(itemId)))
        .getSingle();
    expect(row.isActive, isFalse, reason: 'IT-8: التأكيد ينفّذ');
  });

  // ═════════ IT-4: مدخل المسح لا يضيف بتطابق جزئي ═════════

  test('س501/IT-4: قلب المسح — أرقام خالصة بطول ≥ 8 حصراً', () {
    expect(queryLooksLikeBarcode('6221041100017'), isTrue,
        reason: 'رقم مسح كامل');
    expect(queryLooksLikeBarcode('12345678'), isTrue);
    expect(queryLooksLikeBarcode('1234567'), isFalse, reason: 'أقصر من مسح');
    expect(queryLooksLikeBarcode('زيت 12345678'), isFalse, reason: 'اسم بكلمته');
    expect(queryLooksLikeBarcode('SKU-123456'), isFalse, reason: 'كود بحروف');
  });

  testWidgets('س501/IT-4: رقم مسح يطابق كود صنف وحيد جزئياً — Enter يفتح '
      'المنتقي لا أن يضيفه بصمت', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final unitId = await db.insertUnit(name: 'قطعة');
    await db.insertItem(
        sku: 'X6221041100017',
        name: 'صنف كوده يشبه المسح',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 1500,
        priceCurrencyId: 1);
    final items = await db.select(db.items).get();
    var selected = 0;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ItemSearchField(
          controller: TextEditingController(),
          items: items,
          barcodesByItem: const {},
          order: SearchResultOrder.closest,
          subtitleOf: (_) => '',
          onSelected: (_, __) => selected++,
          onMultiSelected: (_) {},
          onQueryChanged: () {},
        ),
      ),
    ));
    await settle(tester);

    await tester.enterText(find.byType(TextField), '6221041100017');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);

    expect(selected, 0,
        reason: 'IT-4: المسح غير المرتبط لا يضيف صنفاً بتطابق جزئي بصمت');
    expect(find.text(S.quickSearchNameCodeBarcode), findsOneWidget,
        reason: 'IT-4: المرشح معروض بالمنتقي فيختاره صاحبه بعينه');
  });

  testWidgets('س501/IT-4: كلمة يدوية مطابقة وحيدة — Enter يضيفها كما كان '
      '(لا يكسر المسار السليم)', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final unitId = await db.insertUnit(name: 'قطعة');
    await db.insertItem(
        sku: 'OIL-1',
        name: 'زيت القمح',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 1500,
        priceCurrencyId: 1);
    final items = await db.select(db.items).get();
    var selected = 0;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ItemSearchField(
          controller: TextEditingController(),
          items: items,
          barcodesByItem: const {},
          order: SearchResultOrder.closest,
          subtitleOf: (_) => '',
          onSelected: (_, __) => selected++,
          onMultiSelected: (_) {},
          onQueryChanged: () {},
        ),
      ),
    ));
    await settle(tester);

    await tester.enterText(find.byType(TextField), 'زيت القمح');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);

    expect(selected, 1,
        reason: 'IT-4: المطابق الوحيد لاسمٍ مكتوب يدوياً يضاف كما كان');
  });
}
