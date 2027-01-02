/// اختبارات س501 (IT-1): تجميد هيكل الصنف بالتخزين — النوع والوحدة
/// الأساسية ومجموعة التعبئة لا تتغير بعد وجود مستندات أو حركات على
/// الصنف (كميات التاريخ كلها بمعنى الوحدة، وتحويل برصيدٍ إلى خدمة
/// يترك قيمته بلا مخزون، والمجموعة تبدّل مستويات الأسعار) — عرف
/// التجميد ذاته F-033/D-026، والواجهة تعطّل الحقول وهذا حرسها الثاني.
library;

import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  /// أرضية الجولة — وحدة وصنف ومستودع من البذر، وسنة ديناميكية.
  Future<(DiqqahDatabase, int, int, int, String)> seed() async {
    final db = DiqqahDatabase.inMemorySyncClose();
    addTearDown(db.close);
    final unitId = await db.insertUnit(name: 'قطعة');
    final otherUnitId = await db.insertUnit(name: 'كيلوغرام');
    final warehouseId = (await db.customSelect(
            'SELECT id FROM warehouses ORDER BY id LIMIT 1')
            .getSingle())
        .data['id'] as int;
    final itemId = await db.insertItem(
        sku: 'S501-1',
        name: 'صنف التجميد',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 1500,
        priceCurrencyId: 1);
    final year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String;
    return (db, itemId, otherUnitId, warehouseId, year);
  }

  Future<Item> itemOf(DiqqahDatabase db, int id) =>
      (db.select(db.items)..where((t) => t.id.equals(id))).getSingle();

  Future<void> purchaseLine(DiqqahDatabase db, int itemId, int warehouseId,
      int unitId, String year,
      {bool post = false}) async {
    final partyId = await db.insertParty(
        number: '0001',
        name: 'مورد التجميد',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final id = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-15',
      partyId: partyId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId, unitId: unitId, qtyBase: 2, unitPriceMinor: 1000),
      ],
    ));
    if (post) await db.postInvoice(id);
  }

  test('س501/IT-1: المسودة تسدّ التجميد كما الترحيل — سطر غير محذوف '
      'يكفي (مسودة شراء بكرتونة تعلّق بوحدتها)', () async {
    final (db, itemId, otherUnitId, warehouseId, year) = await seed();
    await purchaseLine(db, itemId, warehouseId,
        (await db.customSelect("SELECT id FROM units WHERE name = 'قطعة'")
                .getSingle())
            .data['id'] as int,
        year);
    final item = await itemOf(db, itemId);

    // تغيير الوحدة الأساسية فوق المستند — مرفوض بحرس التخزين.
    await expectLater(
      db.updateItemDetails(item,
          sku: item.sku,
          name: item.name,
          kind: item.kind,
          baseUnitId: otherUnitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 1500,
          priceCurrencyId: 1),
      throwsA(isA<ItemStructureFrozenException>()),
      reason: 'IT-1: كميات التاريخ كلها بمعنى الوحدة القديمة',
    );

    // والقيم ذاتها تمر — التعديل البريء (الاسم والسعر) لا يُحبس.
    await db.updateItemDetails(item,
        sku: item.sku,
        name: 'صنف التجميد معدل',
        kind: item.kind,
        baseUnitId: item.baseUnitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 1600,
        priceCurrencyId: 1);
    final after = await itemOf(db, itemId);
    expect(after.name, 'صنف التجميد معدل');
    expect(after.salePriceMinor, 1600);
  });

  test('س501/IT-1: الحركة المرحّلة كذلك — والمجموعة والنوع بالحرس نفسه',
      () async {
    final (db, itemId, otherUnitId, warehouseId, year) = await seed();
    final unitId = (await db
            .customSelect("SELECT id FROM units WHERE name = 'قطعة'")
            .getSingle())
        .data['id'] as int;
    await purchaseLine(db, itemId, warehouseId, unitId, year, post: true);
    final item = await itemOf(db, itemId);
    final groupId = await db.insertUnitGroup(name: 'مجموعة س501');

    // المجموعة تتجمد مع الحركات — مستويات الأسعار تتبدل بها.
    await expectLater(
      db.updateItemDetails(item,
          sku: item.sku,
          name: item.name,
          kind: item.kind,
          baseUnitId: item.baseUnitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 1500,
          priceCurrencyId: 1,
          unitGroupId: groupId),
      throwsA(isA<ItemStructureFrozenException>()),
    );

    // والنوع: تحويل برصيد إلى خدمة يترك قيمته بلا مخزون.
    final item2 = await itemOf(db, itemId);
    await expectLater(
      db.updateItemDetails(item2,
          sku: item2.sku,
          name: item2.name,
          kind: 'service',
          baseUnitId: item2.baseUnitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 1500,
          priceCurrencyId: 1),
      throwsA(isA<ItemStructureFrozenException>()),
    );

    // والوحدة ما تزال مقفلة بعد الترحيل (لا فرق مسودةً أم مرحّلة).
    final item3 = await itemOf(db, itemId);
    await expectLater(
      db.updateItemDetails(item3,
          sku: item3.sku,
          name: item3.name,
          kind: item3.kind,
          baseUnitId: otherUnitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 1500,
          priceCurrencyId: 1),
      throwsA(isA<ItemStructureFrozenException>()),
    );
  });

  test('س501/IT-1: بلا مستندات ولا حركات فالتغيير حر — بطاقة وُلدت '
      'بخطأٍ تُصحَّح (الوحدة والمجموعة والنوع)', () async {
    final (db, itemId, otherUnitId, warehouseId, year) = await seed();
    final groupId = await db.insertUnitGroup(name: 'مجموعة الحرة');
    final item = await itemOf(db, itemId);

    await db.updateItemDetails(item,
        sku: item.sku,
        name: item.name,
        kind: 'service',
        baseUnitId: otherUnitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 1500,
        priceCurrencyId: 1,
        unitGroupId: groupId);
    final after = await itemOf(db, itemId);
    expect(after.kind, 'service', reason: 'IT-1: بلا مستندات فلا تجميد');
    expect(after.baseUnitId, otherUnitId);
    expect(after.unitGroupId, groupId);
  });

  test('س501/IT-1: الوصفة تجمّد مكوّنها وصاحبها — كمياتها بمعنى الوحدة',
      () async {
    final (db, itemId, otherUnitId, warehouseId, year) = await seed();
    final unitId = (await db
            .customSelect("SELECT id FROM units WHERE name = 'قطعة'")
            .getSingle())
        .data['id'] as int;
    final bundleId = await db.insertItem(
        sku: 'S501-B',
        name: 'تجميعي س501',
        kind: 'bundle',
        baseUnitId: unitId,
        purchasePriceMinor: 0,
        salePriceMinor: 5000,
        priceCurrencyId: 1);
    await db.saveBundleRecipe(bundleId, [
      BundleComponentDraft(componentItemId: itemId, qtyBase: 2),
    ]);

    // المكون يتجمد بوصفته — والصنف الجديد بلا مستندات حر كما كان.
    final component = await itemOf(db, itemId);
    await expectLater(
      db.updateItemDetails(component,
          sku: component.sku,
          name: component.name,
          kind: component.kind,
          baseUnitId: otherUnitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 1500,
          priceCurrencyId: 1),
      throwsA(isA<ItemStructureFrozenException>()),
      reason: 'كمية الوصفة بوحدة المكون القديمة',
    );
  });
}
