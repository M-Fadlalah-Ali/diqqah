// اختبارات س347 التخزينية (موجة م8 — دفعتها الثالثة والرابعة):
// ن-69 «تبنّي آخر سعر» المطفاة (بلا مردودات وبالتاريخ وبلسان العملة
// والوحدة) — وIC-11 تنفيذ الباركود بقالب الأصناف v2 — ون-51 رفض القيمة
// السالبة بإذن الإدخال على المحرك الموحد — ون-54 حرس الاستحقاق بطبقة
// التخزين (إنشاء المسودة ذاته يدين المدقق).
import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  late DiqqahDatabase db;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> accountIdByCode(String code) async {
    final rows = await db.customSelect(
      'SELECT id FROM accounts WHERE code = ?',
      variables: [Variable.withString(code)],
    ).get();
    expect(rows, hasLength(1), reason: 'كود الدليل $code من البذر');
    return rows.first.data['id'] as int;
  }

  Future<int> firstWarehouseId() async => (await db.customSelect(
          'SELECT id FROM warehouses WHERE is_deleted = 0 '
          'AND is_active = 1 ORDER BY id LIMIT 1')
      .getSingle())
      .data['id'] as int;

  Future<int> seededYearNumber() async => int.parse(
      (await db.customSelect('SELECT name FROM fiscal_years').getSingle())
          .data['name'] as String);

  List<int> itemsBytes(List<String> rows) => utf8.encode([
        'dq-import:items,2',
        'كود الصنف,الاسم,الوحدة,عملة السعر,سعر الشراء,سعر البيع,الباركود',
        ...rows,
      ].join('\n'));

  // ═══ ن-69: تبنّي آخر سعر — مطفأ D-287 ومصلحة بلا مردودات ═══════
  group('ن-69 — آخر سعر للطرف: بلا مردودات وبالتاريخ وبلسان العملة', () {
    late String date1;
    late String date2;
    late String date3;
    late String date4;
    late int oilId;
    late int customerId;

    setUp(() async {
      final year = await seededYearNumber();
      date1 = '$year-03-10';
      date2 = '$year-03-15';
      date3 = '$year-03-20';
      date4 = '$year-03-25';
      final unitId = await db.insertUnit(name: 'قطعة');
      oilId = await db.insertItem(
          sku: 'Z-100', name: 'زيت', kind: 'good', baseUnitId: unitId,
          purchasePriceMinor: 25000, salePriceMinor: 40000,
          priceCurrencyId: 1);
      customerId = await db.insertParty(
          number: '0001', name: 'عميل الأمل', kind: 'customer',
          defaultCurrencyId: 1);
      final boxId = (await db.customSelect(
              'SELECT id FROM cash_boxes ORDER BY id LIMIT 1')
          .getSingle())
          .data['id'] as int;
      final warehouseId = await firstWarehouseId();

      // تموين المخزون نقدياً: شراء 10×10,000 (لا طرف للنقدي — س-03).
      final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: date1,
        cashBoxId: boxId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: oilId, unitId: unitId,
              qtyBase: 10, unitPriceMinor: 10000),
        ],
      ));
      await db.postInvoice(purchaseId);

      // بيع آجل 2×15,000 (الأقدم) — ومردوده بسعر مميز 12,345
      // (لو تسرب للمرة القائمة لانكشف).
      final sale1 = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: date1,
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: oilId, unitId: unitId,
              qtyBase: 2, unitPriceMinor: 15000),
        ],
      ));
      await db.postInvoice(sale1);
      final ret = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.saleReturn,
        dateText: date2,
        partyId: customerId,
        warehouseId: warehouseId,
        originalInvoiceId: sale1,
        lines: [
          InvoiceLineDraft(
              itemId: oilId, unitId: unitId,
              qtyBase: 1, unitPriceMinor: 12345),
        ],
      ));
      await db.postInvoice(ret);

      // بيع دولاري لاحق بتاريخه — سعر 10.50 دولار بعامل أساسي 1.
      final usd = (await db.customSelect(
              "SELECT id FROM currencies WHERE code = 'USD'")
          .getSingle())
          .data['id'] as int;
      final saleUsd = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: date3,
        partyId: customerId,
        warehouseId: warehouseId,
        currencyId: usd,
        fxRate: 15000 * 1000000,
        lines: [
          InvoiceLineDraft(
              itemId: oilId, unitId: unitId,
              qtyBase: 1, unitPriceMinor: 1050),
        ],
      ));
      await db.postInvoice(saleUsd);

      // بيع لير أخير بتاريخ أحدث — فالترتيب بالتاريخ لا بالمعرف.
      final saleLast = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: date4,
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: oilId, unitId: unitId,
              qtyBase: 1, unitPriceMinor: 7777),
        ],
      ));
      await db.postInvoice(saleLast);
    });

    test('لا مردودات بالقائمة: سعر المردود 12,345 غائب أصلاً', () async {
      final suggestions =
          await db.lastPricesForParty(partyId: customerId, salesSide: true);
      final prices = suggestions[oilId]!.map((s) => s.priceMinor).toList();
      expect(prices, isNot(contains(12345)),
          reason: 'ن-69: سعر المردود سعرُ أصله المردود لا صفقة سعرة');
    });

    test('الأحدث بالتاريخ لا بالمعرف — ولسان كل قائمة معه', () async {
      final suggestions =
          await db.lastPricesForParty(partyId: customerId, salesSide: true);
      final list = suggestions[oilId]!;
      expect(list, hasLength(3), reason: 'بيعان ومردود مستثنى — ثلاثة');
      expect(list.first.priceMinor, 7777,
          reason: 'الأحدث تاريخاً أولاً ولو دخل قبله ما دخل');
      expect(list.first.date, date4);
      expect(list.first.currencyId, 1,
          reason: 'القائمة تحمل عملة مصدرها (ن-69)');
      expect(list.first.factor, 1, reason: 'سطر أساسي فعامله الواحد');
      expect(list[1].priceMinor, 1050);
      expect(list[1].currencyId, 2, reason: 'البيع الدولاري بلغته');
      expect(list[2].priceMinor, 15000);
    });

    test('جهة الشراء كذلك: لا شراء مردود في قائمة الشراء', () async {
      final suggestions =
          await db.lastPricesForParty(partyId: customerId, salesSide: false);
      expect(suggestions[oilId] ?? const [], isEmpty,
          reason: 'لم يشترِ العميل — وقائمة الشراء بلا مردوده أصلاً');
    });
  });

  // ═══ IC-11: تنفيذ الباركود بقالب الأصناف v2 ════════════════════
  group('IC-11 — الباركود بقالب الأصناف: إنشاء وإلحاق وحارس قائم', () {
    late int itemId;

    setUp(() async {
      await db.insertUnit(name: 'قطعة');
    });

    test('صنف جديد برمزه يُنشآن معاً — والرمز بالقاعدة بصاحبه', () async {
      final plan = await db.planItemsImportFromDb(
        parseItemsFile(itemsBytes(['K1,صنف جديد,قطعة,,1000,,5280'])),
        policy: ImportExistingPolicy.addNew,
      );
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      final result =
          await db.executeItemsImport(plan, eventBackupName: 'event.diqqah');
      expect(result.created, 1);
      final itemRow = (await db.customSelect(
              "SELECT id FROM items WHERE sku = 'K1' AND is_deleted = 0")
          .getSingle());
      itemId = itemRow.data['id'] as int;
      final barcodes = await db.customSelect(
        'SELECT b.barcode AS barcode FROM item_barcodes b '
        'JOIN items i ON i.id = b.item_id '
        'WHERE b.is_deleted = 0 AND i.is_deleted = 0',
      ).get();
      expect(barcodes, hasLength(1));
      expect(barcodes.single.data['barcode'], '5280');
    });

    test('رمز جديد على صنف قائم يُلحق بالتحديث — والقائم لغيره يُرفض '
        'صفه من المعاينة', () async {
      final create = await db.planItemsImportFromDb(
        parseItemsFile(itemsBytes(['K1,صنف جديد,قطعة,,1000,,5280'])),
        policy: ImportExistingPolicy.addNew,
      );
      await db.executeItemsImport(create, eventBackupName: 'event.diqqah');
      final itemIdRow = (await db.customSelect(
              "SELECT id FROM items WHERE sku = 'K1' AND is_deleted = 0")
          .getSingle());
      final createdItemId = itemIdRow.data['id'] as int;

      // إلحاق رمز جديد على الصنف القائم بقيمه (سطر بلا تغيير آخر —
      // الإلحاق عمل صالح وحده).
      final attach = await db.planItemsImportFromDb(
        parseItemsFile(itemsBytes(['K1,صنف جديد,قطعة,,1000,,7788'])),
        policy: ImportExistingPolicy.updateExisting,
      );
      expect(attach.errors, isEmpty, reason: '${attach.errors}');
      expect(attach.barcodeAttaches, hasLength(1));
      expect(attach.barcodeAttaches.single.itemId, createdItemId);
      expect(attach.barcodeAttaches.single.barcode, '7788');
      final result = await db.executeItemsImport(
          attach, eventBackupName: 'event.diqqah');
      expect(result.updated, 0, reason: 'لا تغيير وصفيّ — إلحاق وحده');
      final barcodes = await db.customSelect(
        'SELECT b.barcode AS barcode FROM item_barcodes b '
        'WHERE b.is_deleted = 0 ORDER BY b.barcode',
      ).get();
      expect(barcodes.map((r) => r.data['barcode']),
          unorderedEquals(['5280', '7788']));

      // رمز قائم لصنف آخر على سطر صنفٍ جديد: المعاينة ترفض صفه —
      // فهرس الباركود الحي محقون من القاعدة (IC-11).
      final conflict = await db.planItemsImportFromDb(
        parseItemsFile(itemsBytes(['K2,صنف آخر,قطعة,,1000,,5280'])),
        policy: ImportExistingPolicy.addNew,
      );
      expect(conflict.creates, isEmpty);
      expect(conflict.errors, hasLength(1));
      expect(conflict.errors.single.dqCode, dqImportConflictExisting);
      expect(conflict.errors.single.description, contains('صنف جديد'),
          reason: 'التقرير يسمي صاحب الرمز باسمه');
    });
  });

  // ═══ ن-51: القيمة السالبة بإذن الإدخال على المحرك الموحد ════════
  group('ن-51 — إذن الإدخال بقيمة سالبة يرفضه المحرك قبل أي كتابة', () {
    test('الترحيل بقيمة سالبة يُرفض — وبقيمة موجبة يمر', () async {
      final year = await seededYearNumber();
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'Z-100', name: 'زيت', kind: 'good', baseUnitId: unitId,
          purchasePriceMinor: 25000, salePriceMinor: 40000,
          priceCurrencyId: 1);
      final warehouseId = await firstWarehouseId();
      final acc43 = await accountIdByCode('43');

      Future<StockReceiptDraft> receipt(int? value) => Future.value(
            StockReceiptDraft(
              dateText: '$year-03-15',
              warehouseId: warehouseId,
              reason: 'بضاعة وجدت',
              counterAccountId: acc43,
              lines: [
                StockDocLineDraft(
                    itemId: itemId, qtyBase: 5, valueBaseMinor: value),
              ],
            ),
          );

      await expectLater(
        db.stockReceiptPost(await receipt(-5000)),
        throwsA(isA<StockDocValidationException>()),
        reason: 'القيمة السالبة تفسد التكلفة فلا تمر (ن-51)');
      await expectLater(
        db.stockReceiptPost(await receipt(0)),
        throwsA(isA<StockDocValidationException>()),
        reason: 'الصفر قيمة تاريخية لا معنى لها');
      final ok = await db.stockReceiptPost(await receipt(50000));
      expect(ok, greaterThan(0));
      final lines = await db.customSelect(
        'SELECT value_base_minor FROM stock_receipt_lines '
        'WHERE is_deleted = 0',
      ).get();
      expect(lines.single.data['value_base_minor'], 50000);
    });
  });

  // ═══ ن-54: الاستحقاق بطبقة التخزين — المسودة ذاتها تدين المدقق ═══
  group('ن-54 — إنشاء المسودة باستحقاق فاسد يُرفض (لا يُخزن نص)', () {
    test('«الجمعة القادمة» باستحقاق مسودة تُرفض برسالة الاستحقاق', () async {
      final year = await seededYearNumber();
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'Z-100', name: 'زيت', kind: 'good', baseUnitId: unitId,
          purchasePriceMinor: 25000, salePriceMinor: 40000,
          priceCurrencyId: 1);
      final customerId = await db.insertParty(
          number: '0001', name: 'عميل الأمل', kind: 'customer',
          defaultCurrencyId: 1);
      final warehouseId = await firstWarehouseId();

      await expectLater(
        db.createInvoiceDraft(InvoiceDraft(
          kind: InvoiceKind.sale,
          dateText: '$year-03-15',
          dueDateText: 'الجمعة القادمة',
          partyId: customerId,
          warehouseId: warehouseId,
          lines: [
            InvoiceLineDraft(
                itemId: itemId, unitId: unitId,
                qtyBase: 2, unitPriceMinor: 15000),
          ],
        )),
        throwsA(isA<InvoiceValidationException>()),
        reason: 'ن-54: أي نص لا يمر بطبقة التخزين — المسودة ذاتها');

      // ولا سطر استحقاق فاسد خُزن (الرفض قبل أي كتابة).
      final rows = await db.customSelect(
        "SELECT COUNT(*) AS n FROM invoices "
        "WHERE due_date IS NOT NULL AND due_date <> ''",
      ).getSingle();
      expect(rows.data['n'], 0);
    });
  });
}
