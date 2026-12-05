import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/app_theme.dart';
import 'package:diqqah_app/display_density.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/settings_screen.dart';

/// س274: اختبارات تنفيذ المتفق عليه من جلسة النقاش الخماسية
/// (D-293..D-295): معاملا كثافة العرض الثلاثة وثيمها بدرجة واحدة،
/// وبطاقة الكثافة بالإعدادات بثلاثتها والمتوازن مختاراً افتراضياً،
/// وقائمة تاريخ الأسعار كاملة بخمسة أسعار البذرة بلا سقف، وسطر
/// الربح التقديري بسطر البيع وتذييله — والمشتريات بلا عرض البتة.
void main() {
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

  /// بذرة التاريخ: شراء يغطي المبيع + خمس مبيعات مرحّلة بأسعار
  /// مختلفة لعميل واحد — فقائمة أسعار الطرف كاملة التاريخ جاهزة
  /// بالتحقق (كل التاريخ بD-293 — لا سقف «آخر ثلاثة» بعده).
  Future<int> seedHistory(DiqqahDatabase db) async {
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    final unitId = await db.insertUnit(name: 'قطعة س274');
    final supplierId = await db.insertParty(
        number: 'س274-م',
        name: 'مورد التاريخ',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final customerId = await db.insertParty(
        number: 'س274-ع',
        name: 'عميل التاريخ',
        kind: 'customer',
        defaultCurrencyId: 1);
    final itemId = await db.insertItem(
        sku: 'س274-ز',
        name: 'زيت التاريخ',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 8000,
        salePriceMinor: 20000,
        priceCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final purchase = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-05',
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 50,
            unitPriceMinor: 8000),
      ],
    ));
    await db.postInvoice(purchase);
    final prices = [11000, 12000, 13000, 14000, 15000];
    for (var i = 0; i < prices.length; i++) {
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$year-01-${11 + i}',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 1,
              unitPriceMinor: prices[i]),
        ],
      ));
      await db.postInvoice(id);
    }
    return itemId;
  }

  /// مسار البذرة المشترك: فاتورة بيع آجلة بطرفها وصنفها المختارَين
  /// حقاً (كتابة ثم اختيار من الصفوف) — فقائمة الأسعار تحت حقل
  /// السعر تظهر وبذرة الربح جاهزة (شراء 8,000 وبطاقة بيع 20,000).
  Future<void> selectPartyAndItem(WidgetTester tester) async {
    await tester.tap(find.text('نقدي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('آجل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
        find.byKey(const ValueKey('party_search_field')), 'عميل التاريخ');
    await settle(tester);
    await tester.tap(find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_')).last);
    await settle(tester);
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت');
    await settle(tester);
    await tester.tap(find.textContaining('س274-ز').last);
    await settle(tester);
  }

  test('D-295: معاملا الكثافة الثلاثة — والمتراص وحده بكثافة سالبة '
      'والمتوازن الافتراضي', () {
    expect(displayDensityScaleOf(kDensityCompact), 0.92);
    expect(displayDensityScaleOf(kDensityBalanced), 1.0);
    expect(displayDensityScaleOf(kDensityComfortable), 1.06);
    // المتراص وحده يضيّق المسافات بأثر مزدوج — والبقية كثافة الجهاز
    // التكيفية القائمة (لا يتغير سلوك بلا طلب).
    final compactDensity = displayDensityVisualOf(kDensityCompact)!;
    expect(compactDensity.horizontal, lessThan(0));
    expect(compactDensity.vertical, lessThan(0));
    expect(displayDensityVisualOf(kDensityBalanced), isNull);
    expect(displayDensityVisualOf(kDensityComfortable), isNull);
    expect(kDefaultDisplayDensityKey, kDensityBalanced);
    expect(appDisplayDensity.value, kDensityBalanced);
  });

  test('D-295: الثيم يطبق معامل الدرجة — والمتوازن بحاله حرفاً '
      'بالثيمين معاً', () {
    final base = buildLightTheme('Sahel');
    final balanced = buildLightTheme('Sahel',
        fontScale: displayDensityScaleOf(kDensityBalanced),
        visualDensity: displayDensityVisualOf(kDensityBalanced));
    final compact = buildLightTheme('Sahel',
        fontScale: displayDensityScaleOf(kDensityCompact),
        visualDensity: displayDensityVisualOf(kDensityCompact));
    final darkBase = buildDarkTheme('Sahel');
    final darkBalanced = buildDarkTheme('Sahel',
        fontScale: displayDensityScaleOf(kDensityBalanced),
        visualDensity: displayDensityVisualOf(kDensityBalanced));
    final darkCompact = buildDarkTheme('Sahel',
        fontScale: displayDensityScaleOf(kDensityCompact),
        visualDensity: displayDensityVisualOf(kDensityCompact));
    // الهندسة المعيارية M3 مرجع القياس — أسلوب الثيم الخام وارث بلا
    // حجم صريح (الهندسة تُدمج عند التثبيت بThemeData.localize) فلا
    // يقاس على فارغه بل على أصلها المعياري (14 لbodyMedium).
    const geo = Typography.englishLike2021;
    expect(balanced.textTheme.bodyMedium!.fontSize,
        base.textTheme.bodyMedium!.fontSize,
        reason: 'المتوازن = القائم حرفاً فلا يتغير سلوك بلا طلب');
    expect(compact.textTheme.bodyMedium!.fontSize!,
        lessThan(geo.bodyMedium!.fontSize!),
        reason: 'المتراص خط أصغر (D-295: معالجة الازدحام وتصغير الخط)');
    expect(darkCompact.textTheme.bodyMedium!.fontSize!,
        lessThan(geo.bodyMedium!.fontSize!),
        reason: 'الليل بالمتراص كذلك');
    expect(darkBalanced.textTheme.bodyMedium!.fontSize,
        darkBase.textTheme.bodyMedium!.fontSize,
        reason: 'الليل كذلك — المتوازن بحاله حرفاً بالوضعين معاً');
    // وكثافة المسافات بالمتراص وحده — والوضعان معاً بدرجة واحدة.
    expect(compact.visualDensity, displayDensityVisualOf(kDensityCompact));
    expect(balanced.visualDensity, base.visualDensity,
        reason: 'المتوازن كثافته كثافة الجهاز التكيفية القائمة');
  });

  testWidgets('D-295: بطاقة كثافة العرض بالإعدادات — ثلاثتها '
      'والمتوازن مختاراً افتراضياً والنقر يوقظ المنبّه', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'test-hash');
    await db.setCurrentUserId(managerId);
    appDisplayDensity.value = kDensityBalanced;
    addTearDown(() => appDisplayDensity.value = kDensityBalanced);

    await tester.pumpWidget(MaterialApp(
        home: SettingsScreen(
      db: db,
      dbPath: '/tmp/diqqah-s274-density.db',
      onRestored: () {},
    )));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // البطاقة الخامسة أسفل قسم العرض والمظهر — قائمة الإعدادات كسولة
    // البناء فالسحب يبنيها ويكشفها (نمط بطاقة المظهر س182).
    await tester.scrollUntilVisible(
      find.text(S.displayDensityTitle),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text(S.displayDensityTitle), findsOneWidget);

    // ثلاث رقاق — والمتوازن مختاراً افتراضياً (لا فرض بلا طلب).
    expect(find.byKey(const ValueKey('settings_density_compact')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('settings_density_balanced')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('settings_density_comfortable')),
        findsOneWidget);
    expect(
        tester
            .widget<ChoiceChip>(
                find.byKey(const ValueKey('settings_density_balanced')))
            .selected,
        isTrue);
    expect(appDisplayDensity.value, kDensityBalanced);

    // النقر يوقظ المنبّه فوراً — بلا إقلاع (نمط الخطوط D-104).
    // البطاقة الخامسة أسفل القسم تحت نافذة الاختبار — تمرير حتى
    // تظهر قبل النقر (درس D-098: النقر خارج النافذة يبتلع بلا تحذير).
    await tester.ensureVisible(find.text(S.densityCompact));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.densityCompact));
    await tester.pump();
    expect(appDisplayDensity.value, kDensityCompact);
  });

  testWidgets('D-293: قائمة تاريخ الأسعار كاملة بخمسة أسعار البذرة '
      'بلا سقف — الأحدث أولاً', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = await seedHistory(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);
    await selectPartyAndItem(tester);

    // الافتراضي سعر البطاقة (20,000) — لا اقتراض بلا خيار (D-287).
    final priceField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'سعر الوحدة بوحدة صغرى'));
    expect(priceField.controller!.text, '20,000');

    // كل التاريخ — أسعار البذرة الخمسة كلها بلا سقف (D-293).
    expect(
        find.byWidgetPredicate((w) =>
            w.key is ValueKey &&
            (w.key as ValueKey)
                .value
                .toString()
                .startsWith('price_history_${itemId}_')),
        findsNWidgets(5),
        reason: 'كل التاريخ بجواب المالك — لا سقف «آخر ثلاثة» بعده');

    // اختيار الأقدم (11,000) — القائمة كاملة حية حتى آخرها.
    await tester.tap(find.byKey(ValueKey('price_history_${itemId}_4')));
    await settle(tester);
    final picked = tester.widget<TextField>(
        find.widgetWithText(TextField, 'سعر الوحدة بوحدة صغرى'));
    expect(picked.controller!.text, '11,000',
        reason: 'أقدم أسعار البذرة حي بالاختيار — القائمة كاملة التاريخ');
  });

  testWidgets('D-294: سطر الربح التقديري تحت سعر سطر البيع وربح '
      'الفاتورة بالتذييل — والمشتريات بلا عرض البتة', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedHistory(db);

    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);
    await selectPartyAndItem(tester);

    // بلا كمية لا سطر ربح — لا تخمين بلا أرقام (D-294).
    expect(
        find.byWidgetPredicate((w) =>
            w.key is ValueKey &&
            (w.key as ValueKey).value.toString().startsWith('line_profit_')),
        findsNothing);

    await tester.enterText(find.widgetWithText(TextField, 'الكمية'), '2');
    await settle(tester);

    // سطر الربح تحت حقل السعر — الشراء 8,000 والربح 24,000 (ل.س):
    // إجمالي السطر (2 × 20,000) − الكمية × التكلفة (2 × 8,000).
    expect(find.text(S.lineProfitInfo('8,000', '24,000')), findsOneWidget);
    expect(
        find.byWidgetPredicate((w) =>
            w.key is ValueKey &&
            (w.key as ValueKey).value.toString().startsWith('line_profit_')),
        findsOneWidget);

    // وربح الفاتورة التقديري كله بذيل بطاقة المجاميع.
    expect(find.byKey(const ValueKey('invoice_estimated_profit')),
        findsOneWidget);
    expect(find.textContaining(S.invoiceProfitLabel), findsOneWidget);

    // والمشتريات جهة تكلفة لا ربح فيها — بلا عرض البتة. مفتاح جديد
    // يقلب الشاشة حالة كاملة: بلا مفتاح يعيد الجذر حالة البيع القائمة
    // (نوع واحد بموضع واحد فdidUpdateWidget — وinitialKind لا يقرأ
    // ثانياً) فيبقى الطرف مثبتاً والسطر معبأ وسطر الربح معروضاً.
    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(
            key: const ValueKey('s274_purchase_editor'),
            db: db,
            initialKind: InvoiceKind.purchase)));
    await settle(tester);
    expect(
        find.byWidgetPredicate((w) =>
            w.key is ValueKey &&
            (w.key as ValueKey).value.toString().startsWith('line_profit_')),
        findsNothing);
    expect(find.byKey(const ValueKey('invoice_estimated_profit')),
        findsNothing);
  });
}
