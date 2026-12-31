// اختبارات س312 الواجهية (د4 — طابور ما بعد الهوية المعتمد 2026-12-10):
//   - قسم الضريبة: زر «إدراج البذور الشائعة» — الثلاث يُدرجن والناقص
//     حصراً (التكرار لا يزيد) وبلا مساس بولادة الجدول الفارغ.
//   - قسم الشرائح: الزر ذاته — الخمس بألسنتها، والتكرار صفر، والافتراض
//     لا يُلمس (الصدق الأول قائم).
//   - ديالوج الشريحة: خطوة التقريب الحرة واتجاهه المختار تُحفظان مع
//     الشريحة (القراءة من التخزين تردّهما).
//   - «افتراضي» بدل نسبة الشريحة الافتراضية: بقائمة القسم وبمنتقي
//     ترويسة الفاتورة وبكتلة أسعار الشرائح — وعلامة ✅ يمين سعرها
//     بالبطاقة.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/items_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/settings_screen.dart';
import 'package:diqqah_app/invoices_screen.dart';

import 'settings_sheets_helper.dart';
import 'test_guard.dart';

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

  Future<void> scrollToText(WidgetTester tester, String text) async {
    for (var i = 0; i < 24 && find.text(text).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
      await tester.pump();
    }
    final f = find.text(text);
    if (f.evaluate().isNotEmpty) {
      await tester.ensureVisible(f.last);
      await tester.pump();
    }
  }

  /// بذرة س312: صنف بشراء مرحّل (مخزون صافٍ) — نمط س305 ذاته.
  Future<int> seedItem(DiqqahDatabase db) async {
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    final supplierId = await db.insertParty(
        number: 'س312-م',
        name: 'مورد س312',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة س312');
    final itemId = await db.insertItem(
        sku: 'س312-ز',
        name: 'زيت س312',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 10000,
        salePriceMinor: 20000,
        priceCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final pid = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-05',
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 4,
            unitPriceMinor: 10000),
      ],
    ));
    await db.postInvoice(pid);
    return itemId;
  }

  testWidgets('س312/د4: بذور النسب الشائعة بقسم الضريبة — الناقص حصراً',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    expect(await db.taxesOf(), isEmpty,
        reason: 'عرف D-306 قائم: الجدول يولد فارغاً حرفاً');

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: ':memory:',
      onRestored: () {},
    )));
    await settle(tester);

    // د5 (س313): فتح ورقة الضريبة أولاً — ثم لمس متنها.
    await openSettingsSheet(tester, S.taxSettingsSectionTitle);
    await scrollToText(tester, S.taxRatesCardTitle);
    // الزر أيقونة بتلميحه — فعل مالكٍ اختياري لا بذر ترحيلة.
    await tester.tap(find.byKey(const ValueKey('tax_rate_seeds')));
    await settle(tester);
    expect(find.text('ضريبة القيمة المضافة 15%'), findsOneWidget,
        reason: 'البذور الثلاث بألسنتها ونسبها');
    expect(find.text('ضريبة مخفضة 5%'), findsOneWidget);
    expect(find.text('معفى 0%'), findsOneWidget);
    expect(await db.taxDefaultRateId(), isNull,
        reason: 'البذر لا يلمس افتراض المنشأة');

    // التكرار صفر: الناقص حصراً.
    await tester.tap(find.byKey(const ValueKey('tax_rate_seeds')));
    await settle(tester);
    final rates = await db.taxesOf();
    expect(rates, hasLength(3), reason: 'لا تكرار ولا تبديل');
  });

  testWidgets('س312/د4: بذور الشرائح الخمس بقسم الشرائح — والافتراض'
      ' لا يُلمس', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    expect(await db.tiersOf(), isEmpty);

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: ':memory:',
      onRestored: () {},
    )));
    await settle(tester);

    // د5 (س313): فتح ورقة الشرائح أولاً.
    await openSettingsSheet(tester, S.priceTiersSettingsSectionTitle);
    await scrollToText(tester, S.priceTiersCardTitle);
    await tester.tap(find.byKey(const ValueKey('price_tier_seeds')));
    await settle(tester);
    expect(find.text('مفرق 100%'), findsOneWidget,
        reason: 'الخمس بألسنتها ونسبها من سعر الأساس');
    expect(find.text('جملة 90%'), findsOneWidget);
    expect(find.text('نصف جملة 95%'), findsOneWidget);
    expect(find.text('خاص 110%'), findsOneWidget);
    expect(find.text('عرض خاص 85%'), findsOneWidget);
    expect(await db.priceTierDefaultId(), isNull,
        reason: 'الصدق الأول قائم: بلا شريحة افتراض حتى يختار بيده');

    // التكرار صفر.
    await tester.tap(find.byKey(const ValueKey('price_tier_seeds')));
    await settle(tester);
    expect(await db.tiersOf(), hasLength(5));
  });

  testWidgets('س312/د4: ديالوج الشريحة — خطوة التقريب الحرة واتجاهه'
      ' المختار تُحفظان', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: ':memory:',
      onRestored: () {},
    )));
    await settle(tester);

    // د5 (س313): فتح ورقة الشرائح أولاً.
    await openSettingsSheet(tester, S.priceTiersSettingsSectionTitle);
    await scrollToText(tester, S.priceTiersCardTitle);
    await tester.tap(find.byTooltip(S.priceTierAddButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, S.priceTierNameLabel), 'جملة');
    await tester.enterText(
        find.widgetWithText(TextField, S.priceTierRateLabel), '90');
    // س472: الخطوة بلسان الإنسان (5.00 = 500 وحدة صغرى).
    await tester.enterText(
        find.widgetWithText(TextField, S.priceTierRoundStepLabel), '5');
    // اتجاه التقريب المختار: أقرب.
    await tester.tap(find.text(S.priceTierRoundModeNone));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(S.priceTierRoundModeNearest).last);
    await settle(tester);
    await tester.tap(find.text(S.saveAction));
    await settle(tester);
    expect(find.text('جملة 90%'), findsOneWidget,
        reason: 'الشريحة حاضرة بقائمة القسم');

    final rows = await db.tiersOf();
    expect(rows, hasLength(1));
    expect(rows.first.roundStepMinor, 500,
        reason: 'الخطوة الحرة بوحدات الصغرى تُحفظ مع الشريحة');
    expect(rows.first.roundMode, 1, reason: 'الاتجاه المختار: أقرب');
  });

  testWidgets('س312/د4: «افتراضي» بدل نسبة الافتراضية بقائمة القسم',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await db.tiersInsertCommonSeeds();
    final mafreqId = (await db.tiersOf())
        .firstWhere((t) => t.name == 'مفرق')
        .id;

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: ':memory:',
      onRestored: () {},
    )));
    await settle(tester);

    // د5 (س313): فتح ورقة الشرائح أولاً.
    await openSettingsSheet(tester, S.priceTiersSettingsSectionTitle);
    await scrollToText(tester, S.priceTiersCardTitle);
    // ضبط الافتراضية (مفرق) من المنتقي — نمط س305 ذاته.
    await tester.tap(find.byKey(const ValueKey('price_tier_default')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('مفرق 100%').last);
    await settle(tester);
    expect(await db.priceTierDefaultId(), mafreqId);

    // الافتراضية بلسان «افتراضي» بدل نسبتها — والبقية بنسبها. اللسان
    // حاضر مرتين: سطر القائمة ورأس المنتقي المغلق (يعرض مختاره).
    await scrollToText(tester, 'مفرق ${S.priceTierDefaultBadge}');
    expect(find.text('مفرق ${S.priceTierDefaultBadge}'), findsNWidgets(2),
        reason: 'د4: عرض «افتراضي» بدل نسبة الشريحة الافتراضية — '
            'بالسطر وبرأس المنتقي المغلق');
    expect(find.text('جملة 90%'), findsOneWidget,
        reason: 'غير الافتراضية بنسبتها كما كانت');
  });

  testWidgets('س312/د4: بطاقة الصنف — علامة ✅ يمين سعر الافتراضية'
      ' ولسانها بدل نسبتها', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await seedItem(db);
    await db.tiersInsertCommonSeeds();
    final mafreqId = (await db.tiersOf())
        .firstWhere((t) => t.name == 'مفرق')
        .id;
    await db.setPriceTierDefaultId(mafreqId);

    final item =
        (await db.select(db.items).get()).firstWhere((it) => it.id == itemId);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (ctx) => FilledButton(
                      onPressed: () => Navigator.of(ctx).push(
                          MaterialPageRoute(
                              builder: (_) => ItemEditScreen(
                                  db: db, existing: item))),
                      child: const Text('افتح البطاقة'),
                    )))));
    await settle(tester);
    await tester.tap(find.text('افتح البطاقة'));
    await settle(tester);

    await scrollToText(tester, S.itemTierPricesTitle);
    // الافتراضية (مفرق) بلسان «افتراضي» بدل نسبتها — وسعرها بعلامة ✅
    // يمينه (المشتق 100% من 200.00 = 200.00).
    expect(find.text('مفرق ${S.priceTierDefaultBadge}'), findsOneWidget);
    expect(
        find.text(
            '${S.itemTierDerivedFromBase}: 200.00 ✅'),
        findsOneWidget,
        reason: 'د4: علامة ✅ يمين سعر الشريحة الافتراضية');
    // غير الافتراضية بنسبتها وبلا علامة.
    expect(find.text('جملة 90%'), findsOneWidget);
    expect(
        find.text('${S.itemTierDerivedFromBase}: 180.00'),
        findsOneWidget,
        reason: 'سعر غير الافتراضية بلا علامة');
  });

  testWidgets('س312/د4: منتقي الشريحة بترويسة الفاتورة — الافتراضية'
      ' بلسان «افتراضي» بدل نسبتها', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedItem(db);
    await db.tiersInsertCommonSeeds();
    final mafreqId = (await db.tiersOf())
        .firstWhere((t) => t.name == 'مفرق')
        .id;
    await db.setPriceTierDefaultId(mafreqId);

    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (ctx) => FilledButton(
                      onPressed: () => Navigator.of(ctx).push(
                          MaterialPageRoute(
                              builder: (_) => InvoiceEditScreen(
                                  db: db,
                                  initialKind: InvoiceKind.sale))),
                      child: const Text('افتح المحرر'),
                    )))));
    await settle(tester);
    await tester.tap(find.text('افتح المحرر'));
    await settle(tester);

    expect(find.byKey(const ValueKey('invoice_price_tier')), findsOneWidget,
        reason: 'منتقي الشريحة بترويسة البيع قائم');
    expect(find.text('مفرق ${S.priceTierDefaultBadge}'), findsOneWidget,
        reason: 'د4: الافتراضية المبذورة بلسان «افتراضي» بدل نسبتها — '
            'والمنتج المغلق يعرض مختاره حصراً (نمط س305)');
  });
}
