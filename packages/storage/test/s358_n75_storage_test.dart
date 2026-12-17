// اختبارات ن-75 التخزينية (س358): عكس التحويل المرحَّل (مستند معاكس
// كامل الأركان بحراس المحرك وحرس المرة الواحدة) وعكس التجميع المرحَّل
// («المرآة النسبية»: الجاهز يخرج بمتوسطه الجاري والمكونات تعود بحصص
// متناسبة فثابت 113 محفوظ حرفاً) والإغلاق الجزئي لأمر نُفِّذ بعضه.
import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  late DiqqahDatabase db;
  late String year;
  late String date;
  late int unitId;
  late int oilId;
  late int woodId;
  late int ropeId;
  late int basketId;
  late int customerId;
  late int supplierId;
  late int mainWhId;
  late int branchWhId;

  /// رصيد (كمية، قيمة) صف المستودع أو الأصفار عند الغياب.
  Future<(int, int)> balanceOf(int itemId, int warehouseId) async {
    final rows = await db.customSelect(
      'SELECT qty_base, total_value_minor FROM stock_balances '
      'WHERE item_id = ? AND warehouse_id = ?',
      variables: [Variable.withInt(itemId), Variable.withInt(warehouseId)],
    ).get();
    if (rows.isEmpty) return (0, 0);
    return (
      rows.first.data['qty_base'] as int,
      rows.first.data['total_value_minor'] as int,
    );
  }

  /// مجموع قيمة المخزون الكلية (ثابت 113 — F-178).
  Future<int> totalStockValue() async {
    final rows = await db.customSelect(
      'SELECT COALESCE(SUM(total_value_minor), 0) AS v '
      'FROM stock_balances',
    ).get();
    return rows.first.data['v'] as int;
  }

  /// شراء آجل بذر مخزون (نمط batch24).
  Future<void> purchase(
      int itemId, int qty, int price, int warehouseId) async {
    final id = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: date,
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: qty,
            unitPriceMinor: price),
      ],
    ));
    await db.postInvoice(id);
  }

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    year = (await db.customSelect('SELECT name FROM fiscal_years').getSingle())
        .data['name'] as String;
    date = '$year-03-15';
    unitId = await db.insertUnit(name: 'قطعة');
    oilId = await db.insertItem(
        sku: 'Z-75',
        name: 'زيت النقطة',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    woodId = await db.insertItem(
        sku: 'M-WOOD',
        name: 'خشب',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 10000,
        salePriceMinor: 15000,
        priceCurrencyId: 1);
    ropeId = await db.insertItem(
        sku: 'M-ROPE',
        name: 'حبل',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 2000,
        salePriceMinor: 3000,
        priceCurrencyId: 1);
    basketId = await db.insertItem(
        sku: 'B-75',
        name: 'سلّة النقطة',
        kind: 'bundle',
        baseUnitId: unitId,
        purchasePriceMinor: 12000,
        salePriceMinor: 15000,
        priceCurrencyId: 1);
    await db.saveBundleRecipe(basketId, [
      BundleComponentDraft(componentItemId: woodId, qtyBase: 2),
      BundleComponentDraft(componentItemId: ropeId, qtyBase: 1),
    ]);
    customerId = await db.insertParty(
        number: '0001', name: 'عميل الأمل', kind: 'customer',
        defaultCurrencyId: 1);
    supplierId = await db.insertParty(
        number: '0002', name: 'مورد الشرق', kind: 'supplier',
        defaultCurrencyId: 1);
    mainWhId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    branchWhId = await db.warehouseCreate(name: 'مستودع الفرع');
  });

  tearDown(() async {
    await db.close();
  });

  group('ن-75 — عكس التحويل المرحَّل', () {
    test('العكس يعيد الأرصدة لما كانت عليه والملاحظة تصل بأصلها',
        () async {
      await purchase(oilId, 10, 25000, mainWhId);
      final beforeTotal = await totalStockValue();
      final transferId = await db.stockTransferPost(StockTransferDraft(
        dateText: date,
        fromWarehouseId: mainWhId,
        toWarehouseId: branchWhId,
        lines: [TransferLineDraft(itemId: oilId, qtyBase: 3)],
      ));
      final originalNumber = (await db.customSelect(
        'SELECT number FROM stock_transfers WHERE id = ?',
        variables: [Variable.withInt(transferId)],
      ).getSingle()).data['number'] as String;

      final reverseId = await db.stockTransferReverse(
          transferId: transferId, dateText: date);

      // الأرصدة عادت لما كانت عليه قبل التحويل حرفاً.
      expect(await balanceOf(oilId, mainWhId), (10, 250000));
      expect(await balanceOf(oilId, branchWhId), (0, 0));
      expect(await totalStockValue(), beforeTotal,
          reason: 'ثابت 113 محفوظ (F-178)');

      // مستند العكس: ملاحظته تصل بأصله واتجاهه معكوس.
      final reverse = (await db.stockTransfersOf())
          .firstWhere((t) => t.id == reverseId);
      expect(reverse.fromWarehouseId, branchWhId);
      expect(reverse.toWarehouseId, mainWhId);
      expect(reverse.narration, reversedTransferNarration(originalNumber));

      // حدث «reversed» على الأصل بمعاملة العكس ذاتها.
      final events = await db.customSelect(
        "SELECT COUNT(*) AS n FROM events WHERE entity_type = 'stock_transfer' "
        "AND entity_id = ? AND action = 'reversed' AND is_deleted = 0",
        variables: [Variable.withInt(transferId)],
      ).getSingle();
      expect(events.data['n'], 1);
    });

    test('عكسٌ واحد لكل تحويل — والثاني يُرفض بلسان رقمه', () async {
      await purchase(oilId, 10, 25000, mainWhId);
      final transferId = await db.stockTransferPost(StockTransferDraft(
        dateText: date,
        fromWarehouseId: mainWhId,
        toWarehouseId: branchWhId,
        lines: [TransferLineDraft(itemId: oilId, qtyBase: 3)],
      ));
      await db.stockTransferReverse(transferId: transferId, dateText: date);
      try {
        await db.stockTransferReverse(
            transferId: transferId, dateText: date);
        fail('كان يجب أن يُرفض العكس الثاني');
      } on StockTransferValidationException catch (e) {
        final err = e.errors
            .whereType<StockTransferReverseAlreadyReversed>()
            .single;
        expect(err.number, isNotEmpty);
      }
    });

    test('عكس العكس جائز — فتصحيح خطأ العكس طريقه', () async {
      await purchase(oilId, 10, 25000, mainWhId);
      final transferId = await db.stockTransferPost(StockTransferDraft(
        dateText: date,
        fromWarehouseId: mainWhId,
        toWarehouseId: branchWhId,
        lines: [TransferLineDraft(itemId: oilId, qtyBase: 3)],
      ));
      final reverseId = await db.stockTransferReverse(
          transferId: transferId, dateText: date);
      // عكس وثيقة العكس: النقل يعود — والبضاعة بالفرع من جديد.
      final reverseOfReverseId = await db.stockTransferReverse(
          transferId: reverseId, dateText: date);
      expect(reverseOfReverseId, greaterThan(reverseId));
      expect(await balanceOf(oilId, mainWhId), (7, 175000));
      expect(await balanceOf(oilId, branchWhId), (3, 75000));
      expect(await totalStockValue(), 250000);
    });

    test('رصيد المستلِم لا يكفي: العكس يُرفض بمنع السالب الصريح',
        () async {
      await purchase(oilId, 10, 25000, mainWhId);
      final transferId = await db.stockTransferPost(StockTransferDraft(
        dateText: date,
        fromWarehouseId: mainWhId,
        toWarehouseId: branchWhId,
        lines: [TransferLineDraft(itemId: oilId, qtyBase: 10)],
      ));
      // نُقل جزء من الفرع ثانيةً فلم يعد يكفي رصيده لعكس الكل.
      await db.stockTransferPost(StockTransferDraft(
        dateText: date,
        fromWarehouseId: branchWhId,
        toWarehouseId: mainWhId,
        lines: [TransferLineDraft(itemId: oilId, qtyBase: 4)],
      ));
      try {
        await db.stockTransferReverse(
            transferId: transferId, dateText: date);
        fail('كان يجب أن يُرفض العكس لقصور رصيد المستلِم');
      } on StockTransferValidationException catch (e) {
        expect(e.errors.whereType<StockTransferStockInsufficient>(),
            hasLength(1));
      }
      // ولا شيء كُتب: رصيد الفرع كما كان بعد التحويلين.
      expect(await balanceOf(oilId, branchWhId), (6, 150000));
    });

    test('تحويل غائب لا يُعكس — والعكس بلا أثر', () async {
      try {
        await db.stockTransferReverse(
            transferId: 999999, dateText: date);
        fail('كان يجب أن يُرفض عكس تحويل غائب');
      } on StockTransferValidationException catch (e) {
        expect(e.errors.whereType<StockTransferReverseTargetMissing>(),
            hasLength(1));
      }
      expect((await db.stockTransfersOf()), isEmpty);
    });
  });

  group('ن-75 — عكس التجميع المرحَّل (المرآة النسبية)', () {
    test('العكس يفكّ الجاهز ويعيد المكونات بقيمها فثابت 113 محفوظ',
        () async {
      await purchase(woodId, 10, 10000, mainWhId);
      await purchase(ropeId, 10, 2000, mainWhId);
      final beforeTotal = await totalStockValue();
      final assemblyId = await db.assemblyPost(AssemblyDraft(
        dateText: date,
        warehouseId: mainWhId,
        bundleItemId: basketId,
        qtyBundles: 2,
      ));
      // تجميع: خشب -4 (-40,000) وحبل -2 (-4,000) وسلة (2, 44,000).
      expect(await balanceOf(basketId, mainWhId), (2, 44000));

      final reverseId = await db.assemblyReverse(
          assemblyId: assemblyId, dateText: date);

      // المكونات عادت بقيمها الأصلية حرفاً (المجموع عين قيمة الخروج).
      expect(await balanceOf(basketId, mainWhId), (0, 0));
      expect(await balanceOf(woodId, mainWhId), (10, 100000));
      expect(await balanceOf(ropeId, mainWhId), (10, 20000));
      expect(await totalStockValue(), beforeTotal,
          reason: 'ثابت 113 محفوظ (F-178)');

      // مستند العكس مرآة سالبة: رأسه وأسطره بإشارات معاكسة.
      final reversal =
          (await db.assembliesOf()).firstWhere((a) => a.id == reverseId);
      expect(reversal.qtyBase, -2);
      expect(reversal.totalValueMinor, -44000);
      final reverseLines = await db.assemblyLinesOf(reverseId);
      expect(reverseLines, hasLength(2));
      expect(reverseLines.first.qtyBase, 4);
      expect(reverseLines.first.valueBaseMinor, 40000);

      // حدثا العكس: «posted» للجديد و«reversed» على الأصل.
      final reversedCount = (await db.customSelect(
        "SELECT COUNT(*) AS n FROM events WHERE entity_type = 'assembly' "
        "AND entity_id = ? AND action = 'reversed' AND is_deleted = 0",
        variables: [Variable.withInt(assemblyId)],
      ).getSingle()).data['n'] as int;
      expect(reversedCount, 1);
    });

    test('عكسٌ واحد لكل مستند — والثاني يُرفض بلسان رقمه', () async {
      await purchase(woodId, 10, 10000, mainWhId);
      await purchase(ropeId, 10, 2000, mainWhId);
      final assemblyId = await db.assemblyPost(AssemblyDraft(
        dateText: date,
        warehouseId: mainWhId,
        bundleItemId: basketId,
        qtyBundles: 2,
      ));
      await db.assemblyReverse(assemblyId: assemblyId, dateText: date);
      try {
        await db.assemblyReverse(assemblyId: assemblyId, dateText: date);
        fail('كان يجب أن يُرفض العكس الثاني');
      } on AssemblyValidationException catch (e) {
        expect(e.errors.whereType<AssemblyReverseAlreadyReversed>(),
            hasLength(1));
      }
    });

    test('عكس العكس: إعادة تجميع بمتوسطات اليوم فتعود الحالة مجمَّعة',
        () async {
      await purchase(woodId, 10, 10000, mainWhId);
      await purchase(ropeId, 10, 2000, mainWhId);
      final assemblyId = await db.assemblyPost(AssemblyDraft(
        dateText: date,
        warehouseId: mainWhId,
        bundleItemId: basketId,
        qtyBundles: 2,
      ));
      final reverseId = await db.assemblyReverse(
          assemblyId: assemblyId, dateText: date);
      // عكس العكس: المكونات تُسحب بمتوسطها الجاري والجاهز يعود
      // بمجموعها — عين منطق التجميع القائم.
      final reassemblyId =
          await db.assemblyReverse(assemblyId: reverseId, dateText: date);
      final reassembly =
          (await db.assembliesOf()).firstWhere((a) => a.id == reassemblyId);
      expect(reassembly.qtyBase, 2);
      expect(reassembly.totalValueMinor, 44000);
      expect(await balanceOf(basketId, mainWhId), (2, 44000));
      expect(await balanceOf(woodId, mainWhId), (6, 60000));
      expect(await balanceOf(ropeId, mainWhId), (8, 16000));
      expect(await totalStockValue(), 120000);
    });

    test('جاهز لا يكفي لعكسه: بيعناه فرفض العكس بمنع السالب', () async {
      await purchase(woodId, 10, 10000, mainWhId);
      await purchase(ropeId, 10, 2000, mainWhId);
      final assemblyId = await db.assemblyPost(AssemblyDraft(
        dateText: date,
        warehouseId: mainWhId,
        bundleItemId: basketId,
        qtyBundles: 2,
      ));
      // بيع السلتين فلم يعد في المخزون جاهز يُفك.
      final saleId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: date,
        partyId: customerId,
        warehouseId: mainWhId,
        lines: [
          InvoiceLineDraft(
              itemId: basketId,
              unitId: unitId,
              qtyBase: 2,
              unitPriceMinor: 15000),
        ],
      ));
      await db.postInvoice(saleId);
      try {
        await db.assemblyReverse(assemblyId: assemblyId, dateText: date);
        fail('كان يجب أن يُرفض عكس تجميع جاهزه مبيعة');
      } on AssemblyValidationException catch (e) {
        final err =
            e.errors.whereType<AssemblyReverseBundleInsufficient>().single;
        expect(err.neededQty, 2);
        expect(err.onHandQty, 0);
      }
    });

    test('قيمة الخروج تتوزع بأوزان أسطر الأصل لا بوصفة اليوم', () async {
      // تجميع أول بمكونات رخيصة ثم شراء أغلى وتجميع ثانٍ فصار
      // متوسط الجاهز أعلى — عكس الأول يوزع قيمة الخروج الحالية
      // على مكوناته بنسب قيمه الأصلية (المرآة النسبية روح D-199).
      await purchase(woodId, 10, 10000, mainWhId);
      await purchase(ropeId, 10, 2000, mainWhId);
      final firstId = await db.assemblyPost(AssemblyDraft(
        dateText: date,
        warehouseId: mainWhId,
        bundleItemId: basketId,
        qtyBundles: 2,
      ));
      await purchase(woodId, 10, 30000, mainWhId);
      final secondId = await db.assemblyPost(AssemblyDraft(
        dateText: date,
        warehouseId: mainWhId,
        bundleItemId: basketId,
        qtyBundles: 1,
      ));
      // خشب (16, 400,000) → وفق (14, 315,000) بعد الثاني، وسلة (3, 91,000).
      expect(await balanceOf(basketId, mainWhId), (3, 91000));
      expect(await balanceOf(woodId, mainWhId), (14, 315000));
      expect(await balanceOf(ropeId, mainWhId), (7, 14000));
      final beforeTotal = await totalStockValue();

      await db.assemblyReverse(assemblyId: firstId, dateText: date);

      // خروج الجاهز 2× بمتوسطه: wac(91,000, 3) × 2 = 60,667.
      // حصة الخشب: 40,000/44,000 × 60,667 = 55,152 وحصة الحبل 5,515
      // (بأوزان أسطر الأول — لا بأسعار اليوم).
      expect(await balanceOf(basketId, mainWhId), (1, 30333));
      expect(await balanceOf(woodId, mainWhId), (18, 370152));
      expect(await balanceOf(ropeId, mainWhId), (9, 19515));
      expect(await totalStockValue(), beforeTotal,
          reason: 'ثابت 113 محفوظ حرفاً (F-178)');
      // والثاني لم يُمس: عكسه باقٍ بابه.
      final events = await db.customSelect(
        "SELECT COUNT(*) AS n FROM events WHERE entity_type = 'assembly' "
        "AND entity_id = ? AND action = 'reversed' AND is_deleted = 0",
        variables: [Variable.withInt(secondId)],
      ).getSingle();
      expect(events.data['n'], 0);
    });

    test('تجميع بلا قيمة مكونات وجاهزه اكتسب قيمة: رفضٌ صادق لا تسريب',
        () async {
      // خشب مسعّر صفراً يدخل بإذن إدخال بلا قيمة (D-186: صفر بلا
      // مرجعين فلا سطر قيد) — فتجميع السلة العارية منه بلا قيمة، ثم
      // تتغير الوصفة وتجتمع سلة ثانية بخشب مسعّر فارتفع متوسط الجاهز
      // — فعكس الأول توزيعٌ على أوزان صفر يفسد الثابت فيُرفض صراحةً.
      final woodZeroId = await db.insertItem(
          sku: 'M-ZERO',
          name: 'خشب بلا سعر',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 0,
          salePriceMinor: 0,
          priceCurrencyId: 1);
      final bareId = await db.insertItem(
          sku: 'B-BARE',
          name: 'سلة عارية',
          kind: 'bundle',
          baseUnitId: unitId,
          purchasePriceMinor: 12000,
          salePriceMinor: 15000,
          priceCurrencyId: 1);
      await db.saveBundleRecipe(bareId, [
        BundleComponentDraft(componentItemId: woodZeroId, qtyBase: 2),
      ]);
      final account43 = (await db.customSelect(
        "SELECT id FROM accounts WHERE code = '43'",
      ).getSingle()).data['id'] as int;
      await db.stockReceiptPost(StockReceiptDraft(
        dateText: date,
        warehouseId: mainWhId,
        reason: 'بضاعة عارية بلا مرجع سعر',
        counterAccountId: account43,
        lines: [StockDocLineDraft(itemId: woodZeroId, qtyBase: 10)],
      ));
      expect(await balanceOf(woodZeroId, mainWhId), (10, 0));

      final firstId = await db.assemblyPost(AssemblyDraft(
        dateText: date,
        warehouseId: mainWhId,
        bundleItemId: bareId,
        qtyBundles: 1,
      ));
      expect(await balanceOf(bareId, mainWhId), (1, 0));

      // الوصفة تتغير (والتجميع يتبع مستنده لا وصفة اليوم) — فسلة
      // ثانية من الخشب المسعّر ترفع متوسط الجاهز فوق الصفر.
      await db.saveBundleRecipe(bareId, [
        BundleComponentDraft(componentItemId: woodId, qtyBase: 2),
      ]);
      await purchase(woodId, 10, 10000, mainWhId);
      final secondId = await db.assemblyPost(AssemblyDraft(
        dateText: date,
        warehouseId: mainWhId,
        bundleItemId: bareId,
        qtyBundles: 1,
      ));
      expect(await balanceOf(bareId, mainWhId), (2, 20000));
      final beforeTotal = await totalStockValue();

      try {
        await db.assemblyReverse(assemblyId: firstId, dateText: date);
        fail('كان يجب أن يُرفض عكس تجميع أوزانه صفر وقيمة جاهزه قائمة');
      } on AssemblyValidationException catch (e) {
        expect(e.errors.whereType<AssemblyReverseZeroValueConflict>(),
            hasLength(1));
      }
      // وبلا أي كتابة: الأرصدة لم تُمس والثابت بحرفه.
      expect(await balanceOf(bareId, mainWhId), (2, 20000));
      expect(await totalStockValue(), beforeTotal);
      final secondLines = await db.assemblyLinesOf(secondId);
      expect(secondLines.first.valueBaseMinor, 20000);
    });

    test('تجميع غائب لا يُعكس', () async {
      try {
        await db.assemblyReverse(assemblyId: 999999, dateText: date);
        fail('كان يجب أن يُرفض عكس تجميع غائب');
      } on AssemblyValidationException catch (e) {
        expect(e.errors.whereType<AssemblyReverseTargetMissing>(),
            hasLength(1));
      }
      expect((await db.assembliesOf()), isEmpty);
    });
  });

  group('ن-75 — الإغلاق الجزئي لأمر نُفِّذ بعضه', () {
    test('أمر مؤكد نُفِّظ بعضه: الكامل يرفض والجزئي يعفي المتبقي',
        () async {
      await purchase(oilId, 10, 25000, mainWhId);
      final orderId = await db.createOrderDraft(OrderDraft(
        direction: OrderDirection.sale,
        orderDate: date,
        partyId: customerId,
        warehouseId: mainWhId,
        lines: [
          OrderLineDraft(
              itemId: oilId,
              unitId: unitId,
              qty: 10,
              qtyBase: 10,
              unitPriceMinor: 40000),
        ],
      ));
      await db.confirmOrder(orderId);
      // تنفيذ جزئي: فاتورة بيع أربعة من العشرة بمرجع الأمر.
      final invoiceId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: date,
        partyId: customerId,
        warehouseId: mainWhId,
        orderId: orderId,
        lines: [
          InvoiceLineDraft(
              itemId: oilId,
              unitId: unitId,
              qtyBase: 4,
              unitPriceMinor: 40000),
        ],
      ));
      await db.postInvoice(invoiceId);

      // الإغلاق الكامل يُرفض (DQ-0706 القائم لم يُمس).
      try {
        await db.closeOrder(orderId);
        fail('كان يجب أن يُرفض الإغلاق الكامل والمتبقي قائم');
      } on OrderValidationException catch (e) {
        expect(e.errors.whereType<OrderCloseIncomplete>(), hasLength(1));
      }

      // الإغلاق الجزئي يعفي المتبقي صراحةً بحدثه الموثق.
      await db.closeOrderPartially(orderId);
      final row = (await db.customSelect(
        'SELECT state FROM orders WHERE id = ?',
        variables: [Variable.withInt(orderId)],
      ).getSingle());
      expect(row.data['state'], 'closed');
      final events = await db.customSelect(
        "SELECT COUNT(*) AS n FROM events WHERE entity_type = 'order' "
        "AND entity_id = ? AND action = 'closed_partial' AND is_deleted = 0",
        variables: [Variable.withInt(orderId)],
      ).getSingle();
      expect(events.data['n'], 1);
      // والفاتورة المنفذة لم يُمس قيدها بشيء.
      final postedInvoice = (await db.customSelect(
        'SELECT state FROM invoices WHERE id = ?',
        variables: [Variable.withInt(invoiceId)],
      ).getSingle());
      expect(postedInvoice.data['state'], 'posted');
    });

    test('أمر مؤكد لم يُنفَّذ منه شيء: الجزئي يرفض فالإلغاء طريقه',
        () async {
      final orderId = await db.createOrderDraft(OrderDraft(
        direction: OrderDirection.sale,
        orderDate: date,
        partyId: customerId,
        warehouseId: mainWhId,
        lines: [
          OrderLineDraft(
              itemId: oilId,
              unitId: unitId,
              qty: 10,
              qtyBase: 10,
              unitPriceMinor: 40000),
        ],
      ));
      await db.confirmOrder(orderId);
      try {
        await db.closeOrderPartially(orderId);
        fail('كان يجب أن يُرفض الإغلاق الجزئي بلا تنفيذ');
      } on OrderValidationException catch (e) {
        expect(e.errors.whereType<OrderPartialCloseNothingFulfilled>(),
            hasLength(1));
      }
      final row = (await db.customSelect(
        'SELECT state FROM orders WHERE id = ?',
        variables: [Variable.withInt(orderId)],
      ).getSingle());
      expect(row.data['state'], 'confirmed');
    });

    test('أمر مسودة أو مغلق: الجزئي يُرفض بآلة الحالات', () async {
      final draftId = await db.createOrderDraft(OrderDraft(
        direction: OrderDirection.sale,
        orderDate: date,
        partyId: customerId,
        warehouseId: mainWhId,
        lines: [
          OrderLineDraft(
              itemId: oilId,
              unitId: unitId,
              qty: 10,
              qtyBase: 10,
              unitPriceMinor: 40000),
        ],
      ));
      try {
        await db.closeOrderPartially(draftId);
        fail('كان يجب أن يُرفض إغلاق مسودة جزئياً');
      } on OrderValidationException catch (e) {
        expect(e.errors.whereType<OrderTransitionInvalid>(), hasLength(1));
      }
    });
  });
}
