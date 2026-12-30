// اختبارات س305 التخزينية (الموجة 6 — الدفعة الثالثة ج: الشرائح
// السعرية — D-308 بجولات المالك س279/س281): ترحيلة v45 (الجدولان
// يولدان فارغين حرفاً — عين عرف D-306 — وعمود invoices.price_tier_id
// سجلّ لا حساب)، والشرائح إضافةً وتعديلاً وتعطيلاً بحدودها (تفرّد
// الاسم والافتراض لا يُعطَّل) والشريحة الافتراضية app_meta (ضبطاً
// ورفعاً ورفض غير الحي) — وتجاوز الصنف المطلق (الوضع المختلط:
// «والبطاقة تتجاوز بسعر مطلق لصنفٍ بعينه») والسعر الفاعل (تجاوز أولى
// وإلا اشتقاق سعر الأساس بالنسبة) — والمسودة تحمل شريحتها (D-308:
// «مع إمكانية تغييره في الفاتورة من الترويسة») وحارس التجميد يحميها
// بعد الترحيل.
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:drift/drift.dart' show Variable;

Future<int> seededYear(DiqqahDatabase db) async {
  final rows =
      await db.customSelect('SELECT name FROM fiscal_years').get();
  return int.parse(rows.first.data['name'] as String);
}

void main() {
  group('س305/v45: الترحيلة — الجدولان الفارغان والعمود الجديد', () {
    test('الجدولان يولدان فارغين حرفاً والعمود نافذ والمخطط 46',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // أول قراءة تثير onCreate.
      await db.currenciesOf();
      expect(await db.tiersOf(), isEmpty,
          reason: 'D-308 بعرف D-306: بلا بذر ولا افتراضات مسبقة حرفاً');
      expect(await db.priceTierDefaultId(), isNull,
          reason: 'البدء الصادق: لا شريحة افتراضية حتى يختار');
      final invCols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('invoices')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(invCols, contains('price_tier_id'),
          reason: 'D-308: سجلُّ المستند أيَّ شريحة سعّرته');
      expect(DiqqahDatabase.schemaVersionValue, 60); // س454: v60 (قبله س453: v59) بعرف س387
    // س408 (ج-1 — بسند س408 بعرف س387): v53 — عمود القراءة فقط
    // وجدول سجل الرقابة permission_audit_log بحارسيه.
    // (كانت v52 بسند س405: جدول القوالب voucher_templates.)
      final tierCols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('price_tiers')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(tierCols,
          containsAll(['id', 'name', 'rate_100', 'is_active', 'is_deleted']));
      final overrideCols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('item_tier_prices')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(overrideCols,
          containsAll(['item_id', 'tier_id', 'price_minor', 'is_deleted']));
    });

    test('المسودة تحمل شريحتها والتجميد يحميها بعد الترحيل', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final year = await seededYear(db);
      final unitId = await db.insertUnit(name: 'قطعة س305');
      final itemId = await db.insertItem(
          sku: 'س305-أ',
          name: 'صنف الشرائح',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 20000,
          priceCurrencyId: 1);
      final supplierId = await db.insertParty(
          number: 'س305-م',
          name: 'مورد الشرائح',
          kind: 'supplier',
          defaultCurrencyId: 1);
      final customerId = await db.insertParty(
          number: 'س305-ع',
          name: 'عميل الشرائح',
          kind: 'customer',
          defaultCurrencyId: 1);
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      // مخزون البذرة — شراء مرحّل قبل البيع (اكتفاء حارس المحرك:
      // البيع لا يتجاوز رصيد المستودع).
      final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '$year-01-05',
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 4,
              unitPriceMinor: 1000),
        ],
      ));
      await db.postInvoice(purchaseId);
      final tierId = await db.tiersAdd(name: 'جملة', rate100: 9000);
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$year-01-10',
        partyId: customerId,
        warehouseId: warehouseId,
        priceTierId: tierId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 2,
              unitPriceMinor: 18000),
        ],
      ));
      final storedTier = (await db.customSelect(
              'SELECT price_tier_id FROM invoices WHERE id = ?',
              variables: [Variable.withInt(id)])
          .getSingle())
          .data['price_tier_id'] as int?;
      expect(storedTier, tierId,
          reason: 'D-308: المسودة تسجل شريحتها المختارة من الترويسة');
      await db.postInvoice(id);
      // الحرس: لمس شريحة المرحّلة يرفض — سجلُّها المجمد بعرف DQ-0204.
      expect(
          () => db.customStatement(
              'UPDATE invoices SET price_tier_id = NULL WHERE id = $id'),
          throwsA(isA<Exception>()));
      // والمسودة بلا شريحة — null الصادق (سعر البطاقة كما كان).
      final plainId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$year-01-15',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 1,
              unitPriceMinor: 20000),
        ],
      ));
      final plainTier = (await db.customSelect(
              'SELECT price_tier_id FROM invoices WHERE id = ?',
              variables: [Variable.withInt(plainId)])
          .getSingle())
          .data['price_tier_id'];
      expect(plainTier, isNull,
          reason: 'بلا شريحة مختارة — null الصادق لا صفر');
    });
  });

  group('س305/D-308: الشرائح إدارةً — والشريحة الافتراضية', () {
    test('إضافة وتعديل وتفرّد الاسم — والافتراض لا يُعطَّل', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      final whole =
          await db.tiersAdd(name: 'جملة', rate100: 9000);
      final retail =
          await db.tiersAdd(name: 'مفرق', rate100: 10000);
      expect(
          () => db.tiersAdd(name: 'جملة', rate100: 8000),
          throwsA(isA<StateError>()),
          reason: 'لسان الشريحة لا يتكرر — عرف الدليل D-074');
      await db.tiersUpdate(tierId: whole, name: 'نصف جملة', rate100: 9500);
      final rows = await db.tiersOf();
      expect(rows, hasLength(2));
      expect(rows.map((t) => t.name), containsAll(['نصف جملة', 'مفرق']));
      expect(rows.firstWhere((t) => t.id == whole).rate100, 9500);
      expect(rows.firstWhere((t) => t.id == retail).isActive, isTrue);
      // الافتراض الجاري لا يُعطَّل — يرفع أولاً أو يبدَّل.
      await db.setPriceTierDefaultId(retail);
      expect(await db.priceTierDefaultId(), retail);
      expect(
          () => db.tiersSetActive(tierId: retail, active: false),
          throwsA(isA<StateError>()),
          reason: 'الشريحة الافتراضية الجارية — ارفع أو بدّل أولاً');
      // وغير الافتراض يُعطَّل ويعود.
      await db.tiersSetActive(tierId: whole, active: false);
      expect(
          (await db.tiersOf())
              .firstWhere((t) => t.id == whole)
              .isActive,
          isFalse);
      await db.tiersSetActive(tierId: whole, active: true);
      expect(whole, isNotNull);
    });

    test('الافتراض رفعاً وضبطاً — وغير الحي مرفوض صراحة', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      expect(await db.priceTierDefaultId(), isNull);
      final tierId = await db.tiersAdd(name: 'جملة', rate100: 9000);
      await db.setPriceTierDefaultId(tierId);
      expect(await db.priceTierDefaultId(), tierId);
      // رفعه — رجوع الصدق الأول.
      await db.setPriceTierDefaultId(null);
      expect(await db.priceTierDefaultId(), isNull);
      // وضع غير حي مرفوض صراحة.
      expect(
          () => db.setPriceTierDefaultId(tierId + 100),
          throwsA(isA<StateError>()),
          reason: 'لا شريحة حية مفعلة بهذا المعرف');
    });
  });

  group('س305/D-308: تجاوز الصنف والسعر الفاعل (الوضع المختلط)', () {
    test('تجاوز مطلق أولى — وإلا اشتقاق سعر الأساس بالنسبة', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      final unitId = await db.insertUnit(name: 'قطعة س305-تجاوز');
      final itemId = await db.insertItem(
          sku: 'س305-ب',
          name: 'صنف التجاوز',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 8000,
          salePriceMinor: 20000,
          priceCurrencyId: 1);
      final tierId = await db.tiersAdd(name: 'جملة', rate100: 9000);
      // بلا تجاوز — الاشتقاق من سعر الأساس بالنسبة (محرك المجال).
      expect(
          await db.itemTierPriceMinor(itemId: itemId, tierId: tierId),
          18000,
          reason: '20,000 × 90% = 18,000 آلياً (نسبة الشريحة من الأساس)');
      // التجاوز المطلق أولى — «والبطاقة تتجاوز بسعر مطلق لصنفٍ بعينه».
      await db.setItemTierPrice(
          itemId: itemId, tierId: tierId, priceMinor: 17000);
      expect(
          await db.itemTierPriceMinor(itemId: itemId, tierId: tierId),
          17000,
          reason: 'تجاوز الصنف المطلق يتجاوز الاشتقاق');
      final overrides =
          await db.itemTierPriceOverridesOf(itemId: itemId);
      expect(overrides[tierId], 17000);
      // الكل — خريطة itemId ← (tierId ← سعر) للمحرر.
      final all = await db.itemTierPriceOverrides();
      expect(all[itemId]?[tierId], 17000);
      // المحو — الصفر والفراغ يعيدان الاشتقاق.
      await db.setItemTierPrice(
          itemId: itemId, tierId: tierId, priceMinor: 0);
      expect(
          await db.itemTierPriceMinor(itemId: itemId, tierId: tierId),
          18000,
          reason: 'محو التجاوز يعيد الاشتقاق من سعر الأساس');
      expect(
          (await db.itemTierPriceOverridesOf(itemId: itemId)),
          isEmpty,
          reason: 'المحو يمسح التجاوز من القراءة');
      // شريحة غائبة — null الصادق (لا تخمين).
      expect(
          await db.itemTierPriceMinor(
              itemId: itemId, tierId: tierId + 100),
          isNull,
          reason: 'شريحة غائبة — null الصادق');
    });

    test('السعر الفاعل بصنف بلا سعر أساس — null لا تخمين', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.currenciesOf();
      final unitId = await db.insertUnit(name: 'قطعة س305-بلاسعر');
      final itemId = await db.insertItem(
          sku: 'س305-ج',
          name: 'صنف بلا سعر',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 0,
          salePriceMinor: 0,
          priceCurrencyId: 1);
      final tierId = await db.tiersAdd(name: 'جملة', rate100: 9000);
      expect(
          await db.itemTierPriceMinor(itemId: itemId, tierId: tierId),
          isNull,
          reason: 'بلا سعر أساس لا شريحة تسعّر — «بلا سعر بعد» عرف س6');
      // والتجاوز المطلق يعمل حتى بلا سعر أساس — السعر الصريح صاحبه.
      await db.setItemTierPrice(
          itemId: itemId, tierId: tierId, priceMinor: 5000);
      expect(
          await db.itemTierPriceMinor(itemId: itemId, tierId: tierId),
          5000,
          reason: 'التجاوز المطلق لا يحتاج سعر الأساس');
    });
  });
}
