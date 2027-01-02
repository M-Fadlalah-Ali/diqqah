import 'package:test/test.dart';
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

/// س272: اختبارات تخزين موجة توحيد البحث والاختيار — خيارا الإعدادات
/// (D-283 الترتيب الموحد وD-287 تبنّي آخر سعر) وD-286 وسم العجالة
/// وعدّادا المتابعة وD-287 قائمة آخر ثلاثة أسعار لكل صنف مع الطرف
/// (بموافقة المالك: «يمكن عرض آخر 3 أسعار مع كمياتها وتواريخها فقط»).
void main() {
  late DiqqahDatabase db;
  late String year;
  late int unitId;
  late int itemId;
  late int partyId;
  late int supplierId;
  late int warehouseId;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    unitId = await db.insertUnit(name: 'قطعة س272');
    supplierId = await db.insertParty(
        number: 'س272-م',
        name: 'مورد الأسعار',
        kind: 'supplier',
        defaultCurrencyId: 1);
    itemId = await db.insertItem(
        sku: 'س272-زيت',
        name: 'زيت الأسعار',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 1000,
        salePriceMinor: 2000,
        priceCurrencyId: 1);
    partyId = await db.insertParty(
        number: 'س272-ع',
        name: 'عميل الأسعار',
        kind: 'customer',
        defaultCurrencyId: 1);
    warehouseId = (await db.customSelect(
      'SELECT id FROM warehouses ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    // بذرة مخزون تغطي مبيعات الاختبار (منع السالب F-042).
    final seedPurchase = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-01-05',
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 100,
            unitPriceMinor: 1000),
      ],
    ));
    await db.postInvoice(seedPurchase);
  });

  tearDown(() => db.close);

  Future<void> postSaleAt(int priceMinor, String onDate) async {
    final id = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.sale,
      dateText: onDate,
      partyId: partyId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: itemId,
            unitId: unitId,
            qtyBase: 1,
            unitPriceMinor: priceMinor),
      ],
    ));
    await db.postInvoice(id);
  }

  group('D-283: خيار ترتيب نتائج البحث الموحد', () {
    test('الغائب أقرب مطابقة (الافتراضي) والكتابة تثبت حرفاً', () async {
      expect(await db.searchResultOrderKey(), isNull);
      await db.setSearchResultOrderKey('name');
      expect(await db.searchResultOrderKey(), 'name');
      await db.setSearchResultOrderKey('number');
      expect(await db.searchResultOrderKey(), 'number');
      await db.setSearchResultOrderKey('closest');
      expect(await db.searchResultOrderKey(), 'closest');
    });
  });

  group('D-287: خيار تبنّي آخر سعر للطرف', () {
    test('الافتراضي مطفأ (سعر البطاقة دوماً بكلمة المالك)', () async {
      expect(await db.adoptLastPartyPrice(), isFalse,
          reason: 'الافتراضي المعتمد سعر البطاقة دائماً');
      await db.setAdoptLastPartyPrice(true);
      expect(await db.adoptLastPartyPrice(), isTrue);
      await db.setAdoptLastPartyPrice(false);
      expect(await db.adoptLastPartyPrice(), isFalse);
    });
  });

  group('D-296 (س275): سقف «آخر ثلاثة» لعرض أسعار الطرف', () {
    test('خمسة أسعار مرحّلة فلا تُجمع إلا آخر ثلاثة أحدثها أولاً', () async {
      // خمسة أسعار مرحّلة متفاوتة — والعرض بسقف «آخر ثلاثة» (D-287
      // بس272 عاد بس275/D-296 ناسخاً فتح D-293 بس274: «كل التاريخ» كان
      // جواب المالك عن احتساب أسعار الشراء لا عن عرض أسعار البيع تحت
      // السطر — «فهذا قتل للشاشة وهدر للوظيفة التي وضعت لأجلها»).
      final prices = [11000, 12000, 13000, 14000, 15000];
      for (var i = 0; i < prices.length; i++) {
        await postSaleAt(prices[i], '$year-01-${11 + i}');
      }
      final map =
          await db.lastPricesForParty(partyId: partyId, salesSide: true);
      final list = map[itemId]!;
      expect(list.length, 3, reason: 'سقف «آخر ثلاثة» للعرض (D-296/س275)');
      expect(list[0].priceMinor, 15000, reason: 'الأحدث أولاً');
      expect(list[1].priceMinor, 14000);
      expect(list[2].priceMinor, 13000, reason: 'الأقدم المعروض آخراً');
      expect(list[0].qty, 1, reason: 'الكمية بوحدة الإدخال (D-278)');
      expect(list[0].date, '$year-01-15', reason: 'تاريخ المستند صريح (أحدث أسعار الخمسة)');
      expect(list[0].docLabel, contains('الكمية'),
          reason: 'لسان المصدر كمية وتاريخ (D-278 حرفه)');
      expect(list[0].docLabel, contains('$year-01-15'));
    });
  });

  group('D-286: وسم العجالة وعدّادا متابعة البطاقات', () {
    test('الإدراج الموسوم يُعدّ والفتح والحفظ يسقط الوسم', () async {
      final quickItemId = await db.insertItem(
          sku: 'س272-عجلة',
          name: 'صنف العجالة',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 0,
          salePriceMinor: 500,
          priceCurrencyId: 1,
          quickCreated: true);
      final quickPartyId = await db.insertParty(
          number: 'س272-طرف',
          name: 'طرف العجالة',
          kind: 'customer',
          defaultCurrencyId: 1,
          quickCreated: true);
      expect(await db.incompleteItemCardsCount(), 1);
      expect(await db.incompletePartyCardsCount(), 1);
      // من شاشته (بلا وسم) لا يُعدّ.
      await db.insertItem(
          sku: 'س272-شاشة',
          name: 'صنف الشاشة',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 0,
          salePriceMinor: 700,
          priceCurrencyId: 1);
      expect(await db.incompleteItemCardsCount(), 1);
      // الفتح والحفظ يسقط الوسم — «بقلم من أكملها بيده».
      final item = (await db.select(db.items).get())
          .firstWhere((i) => i.id == quickItemId);
      await db.updateItemDetails(
        item,
        sku: item.sku,
        name: item.name,
        kind: item.kind,
        baseUnitId: item.baseUnitId,
        purchasePriceMinor: 400,
        salePriceMinor: 600,
        priceCurrencyId: item.priceCurrencyId,
      );
      expect(await db.incompleteItemCardsCount(), 0);
      final party = (await db.select(db.parties).get())
          .firstWhere((p) => p.id == quickPartyId);
      await db.updatePartyDetails(
        party,
        number: party.number,
        name: party.name,
        kind: party.kind,
        defaultCurrencyId: party.defaultCurrencyId,
      );
      expect(await db.incompletePartyCardsCount(), 0);
    });
  });

  group('D-286: الترحيلة v41 — عمودا وسم العجالة', () {
    test('المخطط 41 والعمودان بالقاعدة الجديدة', () async {
      final itemCols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('items')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(itemCols.contains('quick_created'), isTrue);
      final partyCols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('parties')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(partyCols.contains('quick_created'), isTrue);
    });
  });
}
