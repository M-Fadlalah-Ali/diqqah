// اختبارات س305 الواجهية (الموجة 6 — الدفعة الثالثة ج: الشرائح
// السعرية — D-308 بجولات المالك س279/س281):
//   - الإعدادات: قسم الشرائح — القائمة تبدأ فارغة حرفاً (عرف D-306
//     للضريبة عينه) والشريحة الافتراضية اختياراً («وتحديد الافتراضي
//     من الإعدادات»).
//   - بطاقة الصنف: كتلة أسعار الشرائح — المشتق من سعر الأساس حياً
//     والتجاوز المطلق يُحفظ مع البطاقة («والبطاقة تتجاوز بسعر مطلق
//     لصنفٍ بعينه»).
//   - محرر الفاتورة: منتقي الشريحة بترويسة البيع مبذوراً بالافتراض —
//     وتثبيت الصنف يبذر سعر شريحته بوسم مصدره — وتبديلها بالترويسة
//     يعيد تسعير الأسطر («مع إمكانية تغييره في الفاتورة من الترويسة»).
//   - الصدق بالعرض: الشراء ببطاقته لا منتقي له — وبلا شرائح معرّفة
//     أصلاً يخفى المنتقي (جهة البيع كذلك).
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

  /// بذرة س305: صنف بشراء مرحّل (مخزون صافٍ) وعميل — والشرائح بإدارة
  /// الاختبار لا البذر (عرف D-306: الجدول يولد فارغاً حرفاً).
  Future<(Item, int)> seedItem(DiqqahDatabase db) async {
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    final supplierId = await db.insertParty(
        number: 'س305-م',
        name: 'مورد س305',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final customerId = await db.insertParty(
        number: 'س305-ع',
        name: 'عميل س305',
        kind: 'customer',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة س305');
    final itemId = await db.insertItem(
        sku: 'س305-ز',
        name: 'زيت س305',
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
    return (
      (await db.select(db.items).get()).firstWhere((it) => it.id == itemId),
      customerId
    );
  }

  testWidgets('س305/D-308: قسم الشرائح بالإعدادات — الشرائح إضافةً '
      'والشريحة الافتراضية اختياراً (بلا بذر ولا افتراضات)',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    expect(await db.tiersOf(), isEmpty,
        reason: 'عرف D-306 عينه: القائمة تبدأ فارغة حرفاً');

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: ':memory:',
      onRestored: () {},
    )));
    await settle(tester);

    // د5 (س313): فتح ورقة الشرائح أولاً — ثم لمس متنها.
    await openSettingsSheet(tester, S.priceTiersSettingsSectionTitle);
    // بطاقة الشرائح بقسمها — والقائمة الفارغة بلسانها الصادق.
    await scrollToText(tester, S.priceTiersCardTitle);
    expect(find.text(S.priceTiersCardTitle), findsOneWidget);
    expect(find.text(S.priceTiersEmpty), findsOneWidget,
        reason: 'لسان الفراغ — بلا شرائح حتى تُعرَّف');
    expect(find.byKey(const ValueKey('price_tiers_card')), findsOneWidget);

    // إضافة شريحة: الاسم والنسبة 90 (من سعر الأساس) — الحوار بحقليه.
    await tester.tap(find.byTooltip(S.priceTierAddButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, S.priceTierNameLabel), 'جملة');
    await tester.enterText(
        find.widgetWithText(TextField, S.priceTierRateLabel), '90');
    await tester.tap(find.text(S.saveAction));
    await settle(tester);
    expect(find.text('جملة 90%'), findsOneWidget,
        reason: 'لسان الشريحة: الاسم والنسبة من سعر الأساس');

    // الشريحة الافتراضية: بلا شريحة ثم الضبط يحفظه ويقرؤه المحرك.
    expect(await db.priceTierDefaultId(), isNull,
        reason: 'الصدق الأول — لا شريحة افتراضية حتى يختار');
    await tester.tap(find.byKey(const ValueKey('price_tier_default')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('جملة 90%').last);
    await settle(tester);
    expect(await db.priceTierDefaultId(), isNotNull,
        reason: 'D-308: تحديد الافتراضي من الإعدادات يُحفظ');
  });

  testWidgets('س305/D-308: بطاقة الصنف — المشتق حياً والتجاوز المطلق '
      'يُحفظ مع البطاقة', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (item, _) = await seedItem(db);
    final tierId = await db.tiersAdd(name: 'جملة', rate100: 9000);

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

    // الكتلة ظاهرة بشريحتها — والمشتق من سعر الأساس (20,000 × 90% =
    // 18,000) حياً — بمطابقة النص الدقيق (جسم الكتلة يحمل اللفظ
    // أيضاً فالمطابقة الجزئية تزدوج).
    await scrollToText(tester, S.itemTierPricesTitle);
    expect(find.text(S.itemTierPricesTitle), findsOneWidget);
    expect(find.text('جملة 90%'), findsOneWidget);
    expect(find.text('${S.itemTierDerivedFromBase}: 18,000'), findsOneWidget,
        reason: '20,000 × 90% = 18,000 المشتق المعروض بالنص الكامل');

    // التجاوز المطلق لهذا الصنف يُحفظ مع البطاقة.
    await tester.enterText(
        find.byKey(ValueKey('item_tier_override_$tierId')), '17000');
    await settle(tester);
    await scrollToText(tester, S.itemsSaveAction);
    await tester.tap(find.text(S.itemsSaveAction));
    await settle(tester);
    final overrides = await db.itemTierPriceOverridesOf(itemId: item.id);
    expect(overrides[tierId], 17000,
        reason: 'D-308: البطاقة تتجاوز بسعر مطلق لصنفٍ بعينه');
  });

  testWidgets('س305/D-308: محرر الفاتورة — الشريحة بالترويسة مبذوراً '
      'بالافتراض وتثبيت الصنف بسعرها وتبديلها يعيد التسعير',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (item, customerId) = await seedItem(db);
    final wholeId = await db.tiersAdd(name: 'جملة', rate100: 9000);
    final retailId = await db.tiersAdd(name: 'مفرق', rate100: 10000);
    await db.setPriceTierDefaultId(wholeId);
    expect(item.salePriceMinor, 20000);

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

    // المنتقي بالترويسة مبذوراً بالشريحة الافتراضية (جملة 90%).
    expect(find.byKey(const ValueKey('invoice_price_tier')), findsOneWidget,
        reason: 'D-308: شريحة التسعير بترويسة الفاتورة');
    // د4 (س312): الافتراضية بلسان «افتراضي» بدل نسبتها بالمنتقي —
    // تصويب اختبار قائم بحدّ الدفعة (عرف س311 ذاته).
    expect(find.text('جملة ${S.priceTierDefaultBadge}'), findsOneWidget,
        reason: 'البذر بالشريحة الافتراضية — ولسان الافتراضية بدل '
            'نسبتها بقرار الطابور المعتمد');

    // بيع آجل بطرف (س-04) — نمط s304/s305 ذاته.
    await tester.tap(find.text('نقدي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('آجل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
        find.byKey(const ValueKey('party_search_field')), 'عميل س305');
    await settle(tester);
    await tester.tap(find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_')).last);
    await settle(tester);
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت');
    await settle(tester);
    await tester.tap(find.textContaining('س305-ز').last);
    await settle(tester);

    // تثبيت الصنف يبذر سعر شريحته (20,000 × 90% = 18,000) بوسم مصدره.
    final priceField =
        find.widgetWithText(TextField, S.unitPriceMinorUnit).first;
    expect(tester.widget<TextField>(priceField).controller?.text, '18,000',
        reason: 'بذر سعر الشريحة: جملة 90% من 20,000');
    expect(find.text(S.linePriceSourceTier('جملة')), findsOneWidget,
        reason: 'وسم مصدر السعر: من شريحة «جملة»');

    // التبديل بالترويسة إلى المفرق يعيد تسعير السطر (20,000).
    await tester.tap(find.byKey(const ValueKey('invoice_price_tier')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('مفرق 100%').last);
    await settle(tester);
    expect(tester.widget<TextField>(priceField).controller?.text, '20,000',
        reason: 'D-308: التبديل بالترويسة يعيد التسعير — 100% من 20,000');
    expect(find.text(S.linePriceSourceTier('مفرق')), findsOneWidget,
        reason: 'وسم المصدر بعد التبديل: من شريحة «مفرق»');
    expect(retailId, isNotNull);
    expect(customerId, greaterThan(0));
  });

  testWidgets('س305/D-308: الشراء ببطاقته لا منتقي شريحة له',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedItem(db);
    await db.tiersAdd(name: 'جملة', rate100: 9000);

    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (ctx) => FilledButton(
                      onPressed: () => Navigator.of(ctx).push(
                          MaterialPageRoute(
                              builder: (_) => InvoiceEditScreen(
                                  db: db,
                                  initialKind: InvoiceKind.purchase))),
                      child: const Text('افتح المحرر'),
                    )))));
    await settle(tester);
    await tester.tap(find.text('افتح المحرر'));
    await settle(tester);
    // الشريحة أساس البيع حصراً (D-308) — الشراء ببطاقته.
    expect(find.byKey(const ValueKey('invoice_price_tier')), findsNothing,
        reason: 'الشراء ببطاقته لا شريحة له — بطاقة الشراء ليست شريحة');
  });

  testWidgets('س305/D-306 عرفه: بلا شرائح معرّفة يخفى منتقي الشريحة',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    expect(await db.tiersOf(), isEmpty);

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
    expect(find.byKey(const ValueKey('invoice_price_tier')), findsNothing,
        reason: 'بلا شرائح معرّفة أصلاً — لا منتقي (عرف D-306: الصدق)');
  });
}
