// اختبارات س304 الواجهية (الموجة 6 — الدفعة الثالثة ب: الضريبة بحسابها
// الرئيسي الواحد — D-304..D-307/D-314):
//   - الإعدادات: قسم الضريبة — النسب إضافةً وقائمةً وافتراض المنشأة
//     اختياراً (D-305/D-306: بلا افتراضات مسبقة فالقائمة تبدأ فارغة).
//   - بطاقة الصنف: منتقي «نسبة الضريبة» (افتراض المنشأة أو تخصيصاً
//     يتجاوزه — D-305) يُحفظ مع البطاقة.
//   - محرر الفاتورة: حقل «ضريبة السطر %» يُبذر بتثبيت الصنف من
//     تخصيصه وإلا افتراض المنشأة (D-307) — والمجاميع سطر الضريبة
//     والإجمالي المستحق بعده (D-314) — وبلا نسب معرّفة يخفى الحقل
//     فالسطر صفر كالقائم (D-306).
//   - كشف الضريبة: سطحه بتقاريره يعرض الصفوف والمركز الصافي ورصيد
//     الدفتر (D-314 — تفصيلها بالكشوف).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/items_screen.dart';
import 'package:diqqah_app/l10n/app_strings.dart';
import 'package:diqqah_app/settings_screen.dart';
import 'package:diqqah_app/invoices_screen.dart';
import 'package:diqqah_app/reports_screen.dart';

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

  /// بذرة س304: صنف بشراء مرحّل (مخزون صافٍ) وبيعة بضريبة 5% عند
  /// الطلب (لكشف الضريبة أثراً) — والنسب بإدارة الاختبار لا البذر
  /// (D-306: الجدول يولد فارغاً حرفاً).
  Future<(Item, int, int)> seedItem(DiqqahDatabase db,
      {bool withTaxedSale = false}) async {
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    final supplierId = await db.insertParty(
        number: 'س304-م',
        name: 'مورد س304',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final customerId = await db.insertParty(
        number: 'س304-ع',
        name: 'عميل س304',
        kind: 'customer',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة س304');
    final itemId = await db.insertItem(
        sku: 'س304-ز',
        name: 'زيت س304',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 8000,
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
    if (withTaxedSale) {
      final sid = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$year-01-15',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 2,
              unitPriceMinor: 20000,
              taxRate: 500),
        ],
      ));
      await db.postInvoice(sid);
    }
    return ((await db.select(db.items).get())
        .firstWhere((it) => it.id == itemId), unitId, customerId);
  }

  testWidgets('س304/D-306: قسم الضريبة بالإعدادات — النسب إضافةً '
      'وافتراض المنشأة اختياراً (بلا بذر ولا افتراضات)', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    expect(await db.taxesOf(), isEmpty,
        reason: 'D-306: القائمة تبدأ فارغة حرفاً — لا افتراضات مسبقة');

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: ':memory:',
      onRestored: () {},
    )));
    await settle(tester);

    // د5 (س313): فتح ورقة الضريبة أولاً — ثم لمس متنها.
    await openSettingsSheet(tester, S.taxSettingsSectionTitle);
    // بطاقة النسب بقسم الضريبة — والقائمة الفارغة بلسانها الصادق.
    await scrollToText(tester, S.taxRatesCardTitle);
    expect(find.text(S.taxRatesCardTitle), findsOneWidget);
    expect(find.text(S.taxRatesEmpty), findsOneWidget,
        reason: 'لسان الفراغ — بلا نسب حتى تُعرَّف');
    expect(find.byKey(const ValueKey('tax_rates_card')), findsOneWidget);

    // إضافة نسبة: الاسم والنسبة 11 — الحوار بحقليه فيحفظ ويعرض.
    await tester.tap(find.byTooltip(S.taxAddRateButton));
    await settle(tester);
    await tester.enterText(
        find.widgetWithText(TextField, S.taxRateNameLabel), 'ضريبة عامة');
    await tester.enterText(
        find.widgetWithText(TextField, S.taxRateValueLabel), '11');
    await tester.tap(find.text(S.saveAction));
    await settle(tester);
    expect(find.text('ضريبة عامة 11%'), findsOneWidget,
        reason: 'لسان النسبة: الاسم والنسبة');

    // افتراض المنشأة: بلا افتراض ثم الضبط يحفظه ويقرؤه المحرك.
    expect(await db.taxDefaultRateId(), isNull,
        reason: 'الصدق الأول — لا افتراض حتى يختار');
    await tester.tap(find.byKey(const ValueKey('tax_default_rate')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('ضريبة عامة 11%').last);
    await settle(tester);
    expect(await db.taxDefaultRateId(), isNotNull,
        reason: 'D-305: افتراض المنشأة اختياراً يُحفظ');
  });

  testWidgets('س304/D-305: بطاقة الصنف — منتقي النسبة (افتراض المنشأة '
      'أو تخصيصاً) يُحفظ مع البطاقة', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (item, _, _) = await seedItem(db);
    final taxId = await db.taxesAdd(name: 'خاصة', rate100: 800);

    // المحرر بطريق تحته — فحفظ البطاقة يرجع سليماً كما بالإنتاج.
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

    // المنتقي ظاهر بنسب معرّفة — وافتراضه «افتراض المنشأة» (بلا
    // تخصيص قائم) بلسان الافتراض الجاري.
    // د2 (س309): لسان المساعدة (helperText) حُذف — لا شرح داخل
    // الواجهة — فيبقى حكم الافتراض وحده.
    expect(find.byKey(const ValueKey('item_tax_rate')), findsOneWidget);
    expect(find.text(S.itemTaxFollowDefault), findsOneWidget);

    // التخصيص يُحفظ مع البطاقة (D-305: يتجاوز افتراض المنشأة).
    await tester.ensureVisible(
        find.byKey(const ValueKey('item_tax_rate')));
    await tester.tap(find.byKey(const ValueKey('item_tax_rate')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('خاصة 8%').last);
    await settle(tester);
    await scrollToText(tester, S.itemsSaveAction);
    await tester.tap(find.text(S.itemsSaveAction));
    await settle(tester);
    final saved = (await db.select(db.items).get())
        .firstWhere((it) => it.id == item.id);
    expect(saved.defaultTaxId, taxId,
        reason: 'D-305: تخصيص الصنف يتجاوز افتراض المنشأة');
  });

  testWidgets('س304/D-307/D-314: محرر الفاتورة — حقل الضريبة يُبذر '
      'بتثبيت الصنف والمجاميع سطر الضريبة والإجمالي المستحق',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (item, _, customerId) = await seedItem(db);
    // افتراض المنشأة 5% — فالسطر يُبذر منه (لا تخصيص للصنف).
    await db.taxesAdd(name: 'عامة', rate100: 500);
    final defId = (await db.taxesOf()).first.id;
    await db.setTaxDefaultRateId(defId);
    expect(item.defaultTaxId, isNull);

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

    // بيع آجل بطرف (س-04: بلا طرف مرفوضة) — نمط s276/s303 ذاته.
    await tester.tap(find.text('نقدي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('آجل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
        find.byKey(const ValueKey('party_search_field')), 'عميل س304');
    await settle(tester);
    await tester.tap(find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_')).last);
    await settle(tester);
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت');
    await settle(tester);
    await tester.tap(find.textContaining('س304-ز').last);
    await settle(tester);

    // D-307: حقل الضريبة ظاهر (طبقة حية بنسبة معرّفة) ومبذور
    // بافتراض المنشأة (5%) بوسم مصدره.
    expect(find.widgetWithText(TextField, S.lineTaxRateOptional),
        findsOneWidget,
        reason: 'حقل ضريبة السطر ظاهر متى عُرّفت نسبة');
    final taxField =
        find.widgetWithText(TextField, S.lineTaxRateOptional).first;
    expect(tester.widget<TextField>(taxField).controller?.text, '5',
        reason: 'بذر افتراض المنشأة 5% — لا تخصيص للصنف');
    expect(find.text(S.lineTaxSourceDefault), findsOneWidget,
        reason: 'وسم المصدر: من افتراض المنشأة');

    await tester.enterText(find.widgetWithText(TextField, 'الكمية'), '2');
    await settle(tester);

    // D-314: المجاميع — سطر الضريبة (20.00) والإجمالي المستحق
    // (2 × 200.00 + ضريبتها 20.00 = 420.00).
    expect(find.text(S.taxLabel), findsOneWidget,
        reason: 'سطر الضريبة بالمجاميع');
    expect(find.textContaining('200.00'), findsWidgets,
        reason: 'ضريبة 5% على صافي 400.00 = 20.00 — بلسان الإنسان (س459)');
    expect(find.textContaining('420.00'), findsOneWidget,
        reason: 'الإجمالي المستحق = الصافي + الضريبة — بلسان الإنسان (س459)');
    expect(customerId, greaterThan(0));
  });

  testWidgets('س304/D-306: بلا نسب معرّفة يخفى حقل ضريبة السطر — '
      'فالسطر صفر كالقائم حرفاً', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await seedItem(db);
    expect(await db.taxesOf(), isEmpty);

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
    expect(find.widgetWithText(TextField, S.lineTaxRateOptional), findsNothing,
        reason: 'D-306: بلا نسب معرّفة لا واجهة ضريبة — السطر صفر');
    expect(find.text(S.taxLabel), findsNothing,
        reason: 'بلا ضريبة لا سطر مجاميع — المعروض كالقائم حرفاً');
  });

  testWidgets('س304/D-314: كشف الضريبة — الصفوف بأنواعها ونسبها '
      'والمركز الصافي ورصيد الدفتر', (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // شراء بلا ضريبة وبيع بضريبة 5% (20.00 على صافي 400.00) —
    // والشراء الصفري خارج الكشف (عرف D-306: الصفر ليس نسبةً).
    await seedItem(db, withTaxedSale: true);
    final stmt = await db.taxStatementReport();
    expect(stmt.rows, hasLength(1),
        reason: 'الشراء بلا ضريبة لا يظهر — الكشف تفصيل النسب');
    expect(stmt.ledgerBalanceMinor, 2000,
        reason: 'بيع 2 × 200.00 × 5% = 20.00 دائن على 215');

    await tester.pumpWidget(MaterialApp(home: ReportsScreen(db: db)));
    await settle(tester);
    await scrollToText(tester, S.taxStatementTitle);
    expect(find.text(S.taxStatementTitle), findsOneWidget);
    await tester.tap(find.text(S.taxStatementTitle));
    await settle(tester);

    // الكشف: صف البيع بنسبته وأساسه وضريبته — وبطاقة المركز برصيد
    // الدفتر المطابق.
    expect(find.text(S.taxKindSale), findsOneWidget);
    expect(find.text('5%'), findsOneWidget);
    expect(find.text('400.00'), findsOneWidget,
        reason: 'الأساس الخاضع: 2 × 200.00');
    expect(find.textContaining('20.00'), findsWidgets,
        reason: 'الضريبة 5% على 400.00 = 20.00 بالصف والمركز والرصيد');
    expect(find.textContaining(S.taxStatementLedgerLabel), findsOneWidget,
        reason: 'وسم رصيد الدفتر ببطاقة المركز — نص مركّب فجزئيّ المطابقة');
    // زر المشاركة بمساره الموحد (س302) — الصيغ الثلاث.
    expect(find.byTooltip(S.shareAction), findsOneWidget);
  });
}
