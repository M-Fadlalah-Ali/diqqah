// اختبارات س303 الواجهية (الموجة 6 — الدفعة الثالثة أ: الكلفة
// المشتقة الحية بآلية إعدادية — D-310/D-312):
//   - الإعدادات: منتقي «آلية الكلفة» بقسم سياسات البيع — من هناك
//     حصراً (D-312: لا زر إعادة احتساب بوجهٍ من الواجهات — لا شيء
//     يُعاد احتسابه أصلاً فالكلفة مشتقة حية وقت العرض D-310).
//   - بطاقة الصنف: حقل «الكلفة المشتقة» قراءةً حصراً — قيمتها بآلية
//     الإعدادات السارية والوسطي الافتراضي المعتمد (D-310 بحرفه)،
//     وتغيير الآلية بالإعدادات يغير قيمة البطاقة عند فتحها التالي
//     (جواب س280 النافذ: بآلية الكلفة السارية وقت العرض والمعطيات
//     القائمة حينه).
//   - كشف الربح: سطر «الآلية السارية من الإعدادات» تحت الترويسة
//     وأساسها عريضٌ تمييزاً (الأسس الأربعة كلها معروضة بحرف D-300).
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
    for (var i = 0; i < 16 && find.text(text).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -260));
      await tester.pump();
    }
    final f = find.text(text);
    if (f.evaluate().isNotEmpty) {
      await tester.ensureVisible(f.last);
      await tester.pump();
    }
  }

  /// بذرة س303 (عين بذرة س276 بحروفها): شراءان مرحّلان بأسعار مختلفة
  /// 10×6,000 ثم 30×10,000 — فالوسطي 9,000 وآخر شراء 10,000 وأقصاه
  /// 10,000 وأدناه 6,000 (وبطاقة الشراء 8,000 احتياطاً لا تُستعمل).
  Future<Item> seedItem(DiqqahDatabase db) async {
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    final supplierId = await db.insertParty(
        number: 'س303-م',
        name: 'مورد س303',
        kind: 'supplier',
        defaultCurrencyId: 1);
    await db.insertParty(
        number: 'س303-ع',
        name: 'عميل س303',
        kind: 'customer',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة س303');
    final itemId = await db.insertItem(
        sku: 'س303-ز',
        name: 'زيت س303',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 8000,
        salePriceMinor: 20000,
        priceCurrencyId: 1);
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    for (var i = 0; i < 2; i++) {
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '$year-01-${(5 + i).toString().padLeft(2, '0')}',
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: i == 0 ? 10 : 30,
              unitPriceMinor: i == 0 ? 6000 : 10000),
        ],
      ));
      await db.postInvoice(id);
    }
    return (await db.select(db.items).get())
        .firstWhere((it) => it.id == itemId);
  }

  testWidgets('س303/D-312: منتقي «آلية الكلفة» بالإعدادات حصراً — '
      'الوسطي الافتراضي المعتمد والتغيير يُحفظ (لا زر إعادة احتساب)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    // س386/SE-1: آلية الكلفة صارت سياسة حساسة بيد المدير — فالجلسة
    // مديرٌ وإلا فالقلم معطّل والاختبار يفقد موضوعه.
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 'h');
    await db.setCurrentUserId(managerId);

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(
      db: db,
      dbPath: ':memory:',
      onRestored: () {},
    )));
    await settle(tester);

    // د5 (س313): بطاقة الكلفة المشتقة بقسم سياسات البيع — فتح ورقته
    // أولاً ثم لمس المنتقي.
    await openSettingsSheet(tester, S.salesPoliciesTitle);
    // بطاقة الكلفة المشتقة بقسم سياسات البيع — المنتقي ظاهر
    // بالافتراضي المعتمد (الوسطي — D-310 بحرفه).
    await scrollToText(tester, S.costMechanismCardTitle);
    expect(find.text(S.costMechanismCardTitle), findsOneWidget,
        reason: 'بطاقة الكلفة المشتقة بالإعدادات');
    expect(find.text(S.costMechanismSettingLabel), findsOneWidget,
        reason: 'منتجّي الآلية بحقله');
    expect(find.text(S.profitBasisAverageLabel), findsOneWidget,
        reason: 'الوسطي الافتراضي المعتمد');
    // D-312: لا زر إعادة احتساب بوجهٍ من الواجهات — القاعدة بلسان
    // البطاقة موثقة ولا زر يحملها (لا FilledButton ولا ElevatedButton).
    expect(find.widgetWithText(FilledButton, 'إعادة احتساب'), findsNothing,
        reason: 'لا زر إعادة احتساب — الكلفة مشتقة حية وقت العرض');
    expect(find.widgetWithText(ElevatedButton, 'إعادة احتساب'), findsNothing);

    // التغيير يُحفظ فوراً — وآلية الكلفة تُقرأ نصاً كما كُتبت.
    await tester.tap(find.byKey(const ValueKey('cost_mechanism_setting')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(S.profitBasisLastPurchaseLabel).last);
    await settle(tester);
    expect(await db.costMechanismKey(), 'last',
        reason: 'الضبط من الإعدادات حصراً — القيمة النصية حرفاً');
    expect(find.text(S.profitBasisLastPurchaseLabel), findsOneWidget,
        reason: 'المنتجّي يعرض المختار');
  });

  testWidgets('س303/D-310: حقل «الكلفة المشتقة» ببطاقة الصنف — قيمته '
      'الحية بآلية الإعدادات السارية وقت الفتح (لا رقم مخزن)',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final item = await seedItem(db);

    // الافتراضي المعتمد: الوسطي المشتق حياً من الشراء = 9,000.
    await tester.pumpWidget(
        MaterialApp(home: ItemEditScreen(db: db, existing: item)));
    await settle(tester);
    expect(find.byKey(const ValueKey('item_derived_cost')), findsOneWidget,
        reason: 'D-310: الكلفة حقلاً بالبطاقة');
    expect(find.byKey(const ValueKey('item_derived_cost_value')),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('item_derived_cost')),
            matching: find.text('9,000')),
        findsOneWidget,
        reason: 'الوسطي (10×6,000 + 30×10,000) ÷ 40 = 9,000');
    expect(
        find.byKey(const ValueKey('item_derived_cost_mechanism')),
        findsOneWidget);
    expect(find.text(S.derivedCostByMechanism(S.profitBasisAverageLabel)),
        findsOneWidget,
        reason: 'بآلية الوسطي السارية');
    // حقل قراءة لا إدخال: لا لوحة أرقام بوجهه.
    expect(
        find
            .descendant(
                of: find.byKey(const ValueKey('item_derived_cost')),
                matching: find.byType(TextField))
            .evaluate()
            .length,
        0,
        reason: 'قراءة عرض حصراً — لا إدخال يدوي (D-310)');

    // D-310/D-312: الآلية تُعدّ بالإعدادات فتسري على الفتح التالي —
    // فاتورة القديم تُفتح بآلية الكلفة السارية وقت العرض لا بتاريخها.
    // (المفتاح الجديد يُجبر حالةً جديدة — إعادة ضخّ الشجرة بلا مفتاح
    // يعيد استخدام الحالة القائمة فلا إعادة قراءة البذرة).
    await db.setCostMechanismKey('last');
    await tester.pumpWidget(MaterialApp(
        home: ItemEditScreen(
            key: const ValueKey('item_edit_reopened'),
            db: db,
            existing: item)));
    await settle(tester);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('item_derived_cost')),
            matching: find.text('10,000')),
        findsOneWidget,
        reason: 'آخر شراء 10,000 بآليته السارية بعد التغيير');
    expect(find.text(S.derivedCostByMechanism(S.profitBasisLastPurchaseLabel)),
        findsOneWidget,
        reason: 'بآلية آخر شراء السارية');
  });

  testWidgets('س303/D-312: كشف الربح — سطر الآلية السارية تحت الترويسة '
      'وأساسها عريضٌ تمييزاً (الأسس الأربعة باقية بحرف D-300)',
      (tester) async {
    bigView(tester);
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final itemId = (await seedItem(db)).id;
    // آلية سارية مغايرة للافتراضي: آخر شراء — فالكشف يميز أساسها.
    await db.setCostMechanismKey('last');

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

    // بيع آجل بطرف (س-04: بلا طرف مرفوضة) — نمط s276 ذاته.
    await tester.tap(find.text('نقدي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('آجل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
        find.byKey(const ValueKey('party_search_field')), 'عميل س303');
    await settle(tester);
    await tester.tap(find.byWidgetPredicate((w) =>
        w.key is ValueKey &&
        (w.key as ValueKey).value.toString().startsWith('party_suggest_')).last);
    await settle(tester);
    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت');
    await settle(tester);
    await tester.tap(find.textContaining('س303-ز').last);
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'الكمية'), '2');
    await settle(tester);

    // الكشف مبني مكتوماً (D-299) — وسطر الآلية السارية تحت ترويسته
    // (سطر الملاحظة الجديد س303) وأساسه عريض.
    final lineReveal = find.byKey(ValueKey('line_profit_$itemId'));
    expect(lineReveal, findsOneWidget);
    expect(
        find.descendant(
            of: lineReveal,
            matching: find.text(S.profitActiveMechanismNote(
                S.profitBasisLastPurchaseLabel))),
        findsOneWidget,
        reason: 'الآلية السارية من الإعدادات: آخر شراء — تحت الترويسة');
    final lastRow = tester.widget<Text>(
        find.descendant(of: lineReveal, matching: find.byKey(const ValueKey('profit_basis_last'))));
    expect(lastRow.style?.fontWeight, FontWeight.w700,
        reason: 'أساس الآلية السارية عريض تمييزاً');
    final avgRow = tester.widget<Text>(
        find.descendant(of: lineReveal, matching: find.byKey(const ValueKey('profit_basis_avg'))));
    expect(avgRow.style?.fontWeight, isNull,
        reason: 'الأسس الأخرى باقية بوزنها القائم — الأربعة بحرف D-300');
    // والأسس الأربعة كلها معروضة (لا إخفاء لغير السارية).
    expect(
        find.descendant(
            of: lineReveal, matching: find.byKey(const ValueKey('profit_basis_high'))),
        findsOneWidget);
    expect(
        find.descendant(
            of: lineReveal, matching: find.byKey(const ValueKey('profit_basis_low'))),
        findsOneWidget);
  });
}
