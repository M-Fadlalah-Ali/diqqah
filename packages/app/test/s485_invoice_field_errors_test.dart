import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'package:diqqah_app/invoices_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س485 (IS-13/IS-15 من مراجعة 0.311 — شطر الفاتورة): وسم
/// أخطاء خصم السطر وضريبته وخصم الرأس بحقولها، ومبالغ حوار الائتمان
/// بعملتها، وتلميح «المتاح» بلحظة اختيار الصنف لا لقطة فتح الشاشة.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> _pump(WidgetTester tester, DiqqahDatabase db) async {
    await tester.pumpWidget(MaterialApp(
        home: InvoiceEditScreen(db: db, initialKind: InvoiceKind.sale)));
    await settle(tester);
    await settle(tester);
  }

  testWidgets('س485/IS-13: خصم سطر فوق قيمة سطره — الخطأ تحت حقل الخصم '
      'لا بشريط عام بلا تمييز', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db);

    await _pump(tester, db);

    // بيع آجل بطرف الدورة — ثم سطر بضاعة بخصم فوق قيمته.
    await tester.enterText(
        find.widgetWithText(TextField, 'التاريخ'), '2026-03-15');
    await tester.tap(find.text('نقدي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('آجل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(
        find.byKey(const ValueKey('party_search_field')), 'عميل');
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

    await tester.enterText(
        find.byKey(const ValueKey('item_search_field')), 'زيت محلي');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.ensureVisible(find.textContaining('Z-100 زيت محلي').last);
    await tester.pump();
    await tester.tap(find.textContaining('Z-100 زيت محلي').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.widgetWithText(TextField, 'الكمية'), '2');
    await tester.pump();

    // الخصم فوق قيمة السطر (سعر البطاقة 400 × 2 = 800 — خصم 900 فوقه).
    final discField = find.widgetWithText(TextField, 'خصم السطر');
    await tester.scrollUntilVisible(discField, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(discField, '900');
    await tester.pump();

    // الحفظ يُمسك الخطأ ويوسم حقل الخصم نفسه.
    await tester.scrollUntilVisible(find.text('حفظ كمسودة'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('حفظ كمسودة'));
    await settle(tester);
    await settle(tester);
    // عودة لحقله بعد الحفظ المرفوض (السرد كسول — الحقل فوق الطية).
    for (var i = 0;
        i < 20 && discField.evaluate().isEmpty;
        i++) {
      await tester.drag(
          find.byType(Scrollable).first, const Offset(0, 300));
      await tester.pump(const Duration(milliseconds: 200));
    }

    final decoration = tester.widget<TextField>(discField).decoration;
    expect(decoration?.errorText, isNotNull,
        reason: 'س485/IS-13: خطأ خصم السطر تحت حقل الخصم — كأخطاء '
            'الكمية والسعر لا بشريط عام');
  });

  testWidgets('س485/IS-15: تلميح «المتاح» يتجدد باختيار الصنف — بيع من '
      'شاشة أخرى لا يظهر رصيداً قديماً', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    await freezeFiscalYear(db);
    await seedKnownCycle(db);

    await _pump(tester, db);

    await tester.enterText(
        find.widgetWithText(TextField, 'التاريخ'), '2026-03-15');

    // بيع من «شاشة أخرى» قبل أي اختيار — مباشرة بالمحرك (نفس أثر
    // جهاز ثانٍ): الشاشة فُتحت قبل البيع فلقطتها القديمة 4.
    final customerId = (await db.customSelect(
      "SELECT id FROM parties WHERE number = '0001'",
    ).getSingle()).data['id'] as int;
    final itemId = (await db.customSelect(
      "SELECT id FROM items WHERE sku = 'Z-100'",
    ).getSingle()).data['id'] as int;
    final unitId = (await db.customSelect(
      "SELECT id FROM units WHERE name = 'قطعة'",
    ).getSingle()).data['id'] as int;
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses WHERE is_active = 1 AND is_deleted = 0 '
      'ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final sale = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: '2026-03-16',
      partyId: customerId,
      warehouseId: warehouseId,
      cashBoxId: boxId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId, unitId: unitId, qtyBase: 3, unitPriceMinor: 15000),
      ],
    ));
    await db.postInvoice(sale);

    // دخول حقل الصنف = استشارة المخزون — فالمتاح يتجدد لحظتها (س485).
    final itemField = find
        .byKey(const ValueKey('item_search_field'))
        .first;
    await tester.ensureVisible(itemField);
    // س496 (TS-4): التمرير انتقالة — على مشغّل ويندوز الأبطأ كانت الضخّة
    // الواحدة تلحق الانزلاق فتمتص نقرتها طبقة التمرير المتحركة (تحذير
    // «would not hit test» فالفحص لم يستشر المخزون). الاستقرار قبل
    // النقر عرفٌ واحد للمنصتين.
    await tester.pumpAndSettle();
    await tester.tap(itemField);
    await settle(tester);
    await tester.enterText(itemField, 'زيت');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('المتاح: 1'), findsWidgets,
        reason: 'س485/IS-15: المتاح لحظة دخول حقل الصنف (4-3=1) — لا '
            'لقطة فتح الشاشة القديمة');
    expect(find.textContaining('المتاح: 4'), findsNothing,
        reason: 'الرصيد القديم زال من اللوحة');
  });
}
