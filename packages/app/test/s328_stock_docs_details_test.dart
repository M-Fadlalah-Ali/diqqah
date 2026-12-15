import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_app/stock_docs_screen.dart';
import 'package:diqqah_app/transfers_screen.dart';
import 'package:diqqah_app/warehouses_screen.dart';
import 'package:diqqah_app/reports_screen.dart' show formatMinorAmount;
import 'package:diqqah_app/l10n/app_strings.dart';

import 'test_guard.dart';

/// اختبارات س328 — تتميم الدفعة الثانية من مسار التجربة الموحد (بسؤال
/// المالك «كيف سأستعرضها؟» وأمره «تابع إلى الدفعة 2» 2026-12-15):
/// «عرض الإذن المرحّل» — الخيار المؤجل بس37 يفتح بكلمته الآن.
///
/// مستندات المخزون الأربعة نماذج إدخال لا سجلات (س327 — بلا قائمة
/// ولوحة بقالب العمودين) — لكن المرحّل منها يُستعرض: التحويلات بسجل
/// شاشة المستودعات والجرد بسجل جلساته وكلاهما بنقرة تفاصيل كاملة —
/// فكانت الثغرة إذني الإدخال/الإخراج وحدهما: قائمة ملخص بلا نقرة —
/// والآن نقرتهما تفتحان تفاصيلهما بأسطرهما (نمط نافذة التحويل
/// والجلسة القائم حرفاً — عقد D-246: الافتراضي نقر البطاقة عرض
/// التفاصيل)، وقائمة «آخر التحويلات» بنموذجها تلتحق بالنمط ذاته.
///
/// نمط القاعدة `inMemorySyncClose` حصراً وضخّات محدودة لا pumpAndSettle
/// (درس س22..س26) — ودرس السرد الكسلي للدفعة 26 (س35/س36): قفزة
/// ensureVisible بلا زخم بعد التمدد للأسفل.
void main() {
  // المهلة الحارسة 120ث قبل أي تسجيل اختبار (test_guard.dart).
  installTestTimeoutGuard();
  EditableText.debugDeterministicCursor = true;

  /// بذرة الأرض المشتركة — مخزون بالرئيسي: 10 زيت × 25000 = 250000
  /// (نمط batch26 القائم حرفاً: شراء مرحّل يؤسس الرصيد).
  Future<(int, int, String)> _seedGround(DiqqahDatabase db) async {
    final yearRows =
        await db.customSelect('SELECT name FROM fiscal_years').get();
    final year = int.parse(yearRows.single.data['name'] as String);
    final date = '$year-03-15';
    final unitId = await db.insertUnit(name: 'قطعة');
    final oilId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        category: 'زيوت',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final supplierId = await db.insertParty(
        number: '0001',
        name: 'مورد الشرق',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final mainId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final purchase = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: supplierId,
      warehouseId: mainId,
      lines: [
        InvoiceLineDraft(
            itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: 25000),
      ],
    ));
    await db.postInvoice(purchase);
    final accounts = await db.allLedgerAccounts();
    final acc43 = accounts
        .firstWhere((a) => a.code == '43' && a.isActive && a.isLeaf)
        .id;
    final acc596 = accounts
        .firstWhere((a) => a.code == '596' && a.isActive && a.isLeaf)
        .id;
    return (oilId, mainId, '$acc43|$acc596|$date');
  }

  /// ترحيل إذن إدخال مباشرة بالتخزين — الأرض زيت 10 والهدية 5.
  Future<int> _postReceipt(DiqqahDatabase db, String date, int warehouseId,
      int oilId, int acc43) async {
    return db.stockReceiptPost(StockReceiptDraft(
      dateText: date,
      warehouseId: warehouseId,
      reason: 'هدية مورد',
      counterAccountId: acc43,
      lines: [
        StockDocLineDraft(itemId: oilId, qtyBase: 5),
      ],
    ));
  }

  Future<void> _settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// درس الدفعة 26 (س35/س36): السرد الكسول يبني الظاهر حصراً —
  /// التمدد بمضخة طويلة قبل الفحص ثم قفزة ensureVisible فورية.
  Future<void> _scrollTo(WidgetTester tester, String label) async {
    for (var i = 0; i < 12; i++) {
      if (find.text(label).evaluate().isNotEmpty) break;
      await tester.drag(find.byType(ListView).last, const Offset(0, -300));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.ensureVisible(find.text(label));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('س328-1: نقرة إذن الإدخال بقائمة «آخر إذون الإدخال» تفتح '
      'تفاصيله بأسطره — الكمية والقيمة أمام العين', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (oilId, mainId, tail) = await _seedGround(db);
    final parts = tail.split('|');
    final acc43 = int.parse(parts[0]);
    final date = parts[2];
    final docId = await _postReceipt(db, date, mainId, oilId, acc43);
    final lines = await db.stockReceiptLinesOf(docId);
    expect(lines, isNotEmpty, reason: 'بذرة الإذن المرحّل بأسطره');

    await tester.pumpWidget(
        MaterialApp(home: StockDocScreen(db: db, direction: StockDocDirection.receipt)));
    await _settle(tester);

    await _scrollTo(tester, S.stockDocsLastInPermits);
    await tester.tap(find.byKey(ValueKey('stock_doc_row_$docId')));
    await _settle(tester);

    expect(
        find.text(S.stockDocsInPermitOf((await db.stockReceiptsOf())
            .firstWhere((d) => d.id == docId)
            .number)),
        findsOneWidget,
        reason: 'عنوان النافذة بالنوع والرقم');
    expect(find.text('زيت محلي (Z-100)'), findsOneWidget,
        reason: 'سطر الإذن بصنفه');
    expect(
        find.text(S.warehousesQtyValueLine(
            lines.first.qtyBase, formatMinorAmount(lines.first.valueBaseMinor))),
        findsOneWidget,
        reason: 'كمية السطر وقيمته كما رُحّلا');
    expect(
        find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining('هدية مورد')),
        findsOneWidget,
        reason: 'سبب الإذن بتفاصيله');

    await tester.tap(find.text(S.homeCloseAction));
    await _settle(tester);
    expect(find.text('زيت محلي (Z-100)'), findsNothing,
        reason: 'الإغلاق يرد النافذة');
  });

  testWidgets('س328-2: نقرة إذن الإخراج بقائمته تفتح تفاصيله بأسطره — '
      'بعد الإدخال رصيد يكفي', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (oilId, mainId, tail) = await _seedGround(db);
    final parts = tail.split('|');
    final acc43 = int.parse(parts[0]);
    final acc596 = int.parse(parts[1]);
    final date = parts[2];
    await _postReceipt(db, date, mainId, oilId, acc43);
    final docId = await db.stockIssuePost(StockIssueDraft(
      dateText: date,
      warehouseId: mainId,
      reason: 'تالف بالتخزين',
      counterAccountId: acc596,
      lines: [
        StockDocLineDraft(itemId: oilId, qtyBase: 2),
      ],
    ));
    final lines = await db.stockIssueLinesOf(docId);

    await tester.pumpWidget(
        MaterialApp(home: StockDocScreen(db: db, direction: StockDocDirection.issue)));
    await _settle(tester);

    await _scrollTo(tester, S.stockDocsLastOutPermits);
    await tester.tap(find.byKey(ValueKey('stock_doc_row_$docId')));
    await _settle(tester);

    expect(
        find.text(S.stockDocsOutPermitOf((await db.stockIssuesOf())
            .firstWhere((d) => d.id == docId)
            .number)),
        findsOneWidget,
        reason: 'عنوان نافذة الإخراج بالنوع والرقم');
    expect(
        find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining('تالف بالتخزين')),
        findsOneWidget,
        reason: 'سبب الإذن بتفاصيله');
    expect(
        find.text(S.warehousesQtyValueLine(
            lines.first.qtyBase, formatMinorAmount(lines.first.valueBaseMinor))),
        findsOneWidget,
        reason: 'كمية السطر وقيمته كما رُحّلا');
  });

  testWidgets('س328-3: نقرة تحويل مرحّل بقائمة «آخر التحويلات» بنموذج '
      'التحويل تفتح تفاصيله بأسطره', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (oilId, mainId, tail) = await _seedGround(db);
    final date = tail.split('|')[2];
    final secondId = await db.warehouseCreate(name: 'مستودع الفرع');
    final transferId = await db.stockTransferPost(StockTransferDraft(
      dateText: date,
      fromWarehouseId: mainId,
      toWarehouseId: secondId,
      lines: [
        TransferLineDraft(itemId: oilId, qtyBase: 3),
      ],
    ));
    final lines = await db.stockTransferLinesOf(transferId);

    await tester.pumpWidget(MaterialApp(home: TransfersScreen(db: db)));
    await _settle(tester);

    await _scrollTo(tester, S.transfersRecentList);
    await tester.tap(find.byKey(ValueKey('stock_transfer_row_$transferId')));
    await _settle(tester);

    expect(
        find.text(S.warehousesTransferOf((await db.stockTransfersOf())
            .firstWhere((t) => t.id == transferId)
            .number)),
        findsOneWidget,
        reason: 'عنوان نافذة التحويل برقمه — النمط القائم ذاته');
    expect(
        find.text(S.warehousesQtyValueLine(
            lines.first.qtyBase, formatMinorAmount(lines.first.valueBaseMinor))),
        findsOneWidget,
        reason: 'سطر التحويل بكميته وقيمته');
  });

  testWidgets('س328-4: سجل التحويلات بشاشة المستودعات بنقرته القائمة — '
      'التفاصيل ذاتها بعد توحيد المصدر', (tester) async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final (oilId, mainId, tail) = await _seedGround(db);
    final date = tail.split('|')[2];
    final secondId = await db.warehouseCreate(name: 'مستودع الفرع');
    final transferId = await db.stockTransferPost(StockTransferDraft(
      dateText: date,
      fromWarehouseId: mainId,
      toWarehouseId: secondId,
      lines: [
        TransferLineDraft(itemId: oilId, qtyBase: 3),
      ],
    ));
    final lines = await db.stockTransferLinesOf(transferId);

    await tester.pumpWidget(MaterialApp(home: WarehousesScreen(db: db)));
    await _settle(tester);

    final transferNumber = (await db.stockTransfersOf())
        .firstWhere((t) => t.id == transferId)
        .number;
    await _scrollTo(tester, S.warehousesTransfersLog);
    // البطاقة عنوانها «الرقم — من ← إلى» فالرقم علامتها قبل أي نافذة.
    await tester.tap(find.textContaining(transferNumber));
    await _settle(tester);

    expect(find.byType(AlertDialog), findsOneWidget,
        reason: 'نافذة التفاصيل تفتح من سجل المستودعات كما كانت');
    expect(
        find.text(S.warehousesQtyValueLine(
            lines.first.qtyBase, formatMinorAmount(lines.first.valueBaseMinor))),
        findsOneWidget,
        reason: 'سطر التحويل بكميته وقيمته — المصدر الموحد ذاته');
  });
}
