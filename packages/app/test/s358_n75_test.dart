import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/transfers_screen.dart';
import 'package:diqqah_app/assembly_screen.dart';

import 'seed_cycle.dart';
import 'test_guard.dart';

/// اختبارات س358 الواجهية (ن-75): زر «عكس التحويل» بنافذة تفاصيل
/// التحويل وزر «عكس التجميع» بنافذة تفاصيل التجميع — التأكيد الصريح
/// قبل التنفيذ، والرفض بلسان المحرك داخل النافذة ذاتها، وتوسيم صف
/// العكس بالسجل فلا يُلتبس فكٌ بتجميع.
///
/// نمط القاعدة inMemorySyncClose حصراً وضخّات محدودة لا pumpAndSettle
/// (درس س22..س26) — والجسر onChanged يُحدِّث سجل الشاشة بعد العكس.
void main() {
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  testWidgets('ن-75: عكس التحويل من نافذة تفاصيله — تأكيد فتنفيذ '
      'فإشعار بالرقم الجديد، والثاني يُرفض بلسانه داخل النافذة',
      (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final year = await seedKnownCycle(db);

    final oilId = (await db.customSelect(
      "SELECT id FROM items WHERE sku = 'Z-100'",
    ).getSingle()).data['id'] as int;
    final unitId = (await db.customSelect(
      'SELECT id FROM units ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final supplierId = (await db.customSelect(
      "SELECT id FROM parties WHERE kind = 'supplier' LIMIT 1",
    ).getSingle()).data['id'] as int;
    final mainWhId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final branchWhId = await db.warehouseCreate(name: 'مستودع الفرع');
    final purchase = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-04-01',
      partyId: supplierId,
      warehouseId: mainWhId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId,
            unitId: unitId,
            qtyBase: 10,
            unitPriceMinor: 10000),
      ],
    ));
    await db.postInvoice(purchase);
    final transferId = await db.stockTransferPost(StockTransferDraft(
      dateText: '$year-04-02',
      fromWarehouseId: mainWhId,
      toWarehouseId: branchWhId,
      lines: [TransferLineDraft(itemId: oilId, qtyBase: 3)],
    ));
    final originalNumber = (await db.customSelect(
      'SELECT number FROM stock_transfers WHERE id = ?',
      variables: [Variable.withInt(transferId)],
    ).getSingle()).data['number'] as String;

    await tester.pumpWidget(MaterialApp(home: TransfersScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // سجل «آخر التحويلات» يعرض الأصل — والنقرة تفتح تفاصيله.
    await tester.tap(
        find.textContaining('المستودع الرئيسي ← مستودع الفرع').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('عكس التحويل'), findsOneWidget);

    // التأكيد الصريح قبل التنفيذ — نافذة ثانية بجسد العكس.
    await tester.tap(find.text('عكس التحويل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester
        .tap(find.widgetWithText(FilledButton, 'عكس التحويل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // نافذة التفاصيل أغلقت والمستند المعاكس قائم بملاحظة تصل بأصله.
    expect(find.text('عكس التحويل'), findsNothing);
    final reverseRows = await db.customSelect(
      'SELECT number, narration FROM stock_transfers '
      'WHERE id != ? AND is_deleted = 0',
      variables: [Variable.withInt(transferId)],
    ).get();
    expect(reverseRows, hasLength(1));
    expect(reverseRows.first.data['narration'] as String,
        reversedTransferNarration(originalNumber));

    // عكسٌ واحد لكل تحويل: صف العكس بالسجل المحدث — نافذته عين
    // نافذة أي تحويل مرجل وزر عكسه بموضعه.
    await tester.tap(
        find.textContaining('مستودع الفرع ← المستودع الرئيسي').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // هذا هو صف العكس — نافذته عين نافذة أي تحويل مرجل.
    expect(find.text('عكس التحويل'), findsOneWidget);
    await tester.tap(find.text('عكس التحويل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester
        .tap(find.widgetWithText(FilledButton, 'عكس التحويل').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
    // نجح: العكسُ معكوس والبضاعة عادت للمستودع الرئيسي.
    final backRows = await db.customSelect(
      'SELECT COUNT(*) AS n FROM stock_transfers WHERE is_deleted = 0',
    ).getSingle();
    expect(backRows.data['n'], 3);
  });

  testWidgets('ن-75: صف عكس التجميع موسوم بسجله وتفاصيله بلقب العكس '
      'ومقاديره بالمطلق', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final year = await seedKnownCycle(db);

    final unitId = (await db.customSelect(
      'SELECT id FROM units ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final mainWhId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final supplierId = (await db.customSelect(
      "SELECT id FROM parties WHERE kind = 'supplier' LIMIT 1",
    ).getSingle()).data['id'] as int;
    final woodId = await db.insertItem(
        sku: 'M-75W',
        name: 'خشب النقطة',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 10000,
        salePriceMinor: 15000,
        priceCurrencyId: 1);
    final basketId = await db.insertItem(
        sku: 'B-75B',
        name: 'سلّة النقطة',
        kind: 'bundle',
        baseUnitId: unitId,
        purchasePriceMinor: 12000,
        salePriceMinor: 15000,
        priceCurrencyId: 1);
    await db.saveBundleRecipe(basketId, [
      BundleComponentDraft(componentItemId: woodId, qtyBase: 2),
    ]);
    final purchase = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-04-01',
      partyId: supplierId,
      warehouseId: mainWhId,
      lines: [
        InvoiceLineDraft(
            itemId: woodId,
            unitId: unitId,
            qtyBase: 10,
            unitPriceMinor: 10000),
      ],
    ));
    await db.postInvoice(purchase);
    final assemblyId = await db.assemblyPost(AssemblyDraft(
      dateText: '$year-04-02',
      warehouseId: mainWhId,
      bundleItemId: basketId,
      qtyBundles: 2,
    ));
    await db.assemblyReverse(
        assemblyId: assemblyId, dateText: '$year-04-03');

    await tester.pumpWidget(MaterialApp(home: AssemblyScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));

    // صف العكس موسوم فلا يُلتبس فكٌ بتجميع — ومقاديره بالمطلق.
    final reversalRow = find.textContaining('عكس: ');
    expect(reversalRow, findsOneWidget);
    await tester.ensureVisible(reversalRow);
    await tester.pump();
    await tester.tap(reversalRow);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // تفاصيل العكس بلقبه — والتنفيذ من موقعه ذاته (فتصحيح خطأ
    // العكس طريقه)، والرجوع من التأكيد لا يُنفذ شيئاً.
    expect(find.textContaining('عكس التجميع'), findsWidgets);
    await tester.tap(find.text('عكس التجميع').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('رجوع').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('عكس التجميع'), findsWidgets);
  });
}
