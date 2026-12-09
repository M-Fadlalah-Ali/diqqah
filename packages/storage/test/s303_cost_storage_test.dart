// اختبارات س303 التخزينية (الموجة 6 — الدفعة الثالثة أ: الكلفة
// المشتقة الحية بآلية إعدادية — D-310/D-312): مفتاح آلية الكلفة
// بإعدادات المنشأة (app_meta — نمط ترتيب البحث ذاته: التخزين يحفظ
// النص ولا يفسّره) — والقراءة للصنف الواحد بمجاميع تاريخ الشراء
// (بطاقة الصنف تقرأ كلفيتها المشتقة لنفسها بلا مسح التاريخ كله —
// والغياب كل الأصناف كما كان لمحرر الفاتورة حرفاً).
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

void main() {
  /// بذرة س303: صنفان بشراءين مرحّلين بأسعار مختلفة — 10×6,000 ثم
  /// 30×10,000 للصنف الأول (الوسطي 9,000 وآخر 10,000 وأقصى 10,000
  /// وأدنى 6,000)، وصنف ثانٍ بشراء واحد 5×2,000 (الوسطي 2,000).
  Future<(int, int)> seedTwo(DiqqahDatabase db) async {
    final year = int.parse((await db
            .customSelect('SELECT name FROM fiscal_years')
            .get())
        .single
        .data['name'] as String)
        .toString();
    final supplierId = await db.insertParty(
        number: 'س303-م',
        name: 'مورد الكلفة',
        kind: 'supplier',
        defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة س303');
    final firstId = await db.insertItem(
        sku: 'س303-أ',
        name: 'صنف الكلفة الأول',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 8000,
        salePriceMinor: 20000,
        priceCurrencyId: 1);
    final secondId = await db.insertItem(
        sku: 'س303-ب',
        name: 'صنف الكلفة الثاني',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 3000,
        salePriceMinor: 5000,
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
              itemId: i == 0 ? firstId : secondId,
              unitId: unitId,
              qtyBase: i == 0 ? 10 : 5,
              unitPriceMinor: i == 0 ? 6000 : 2000),
        ],
      ));
      await db.postInvoice(id);
    }
    final id2 = await db.createInvoiceDraft(InvoiceDraft(
      kind: InvoiceKind.purchase,
      dateText: '$year-02-01',
      partyId: supplierId,
      warehouseId: warehouseId,
      lines: [
        InvoiceLineDraft(
            itemId: firstId,
            unitId: unitId,
            qtyBase: 30,
            unitPriceMinor: 10000),
      ],
    ));
    await db.postInvoice(id2);
    return (firstId, secondId);
  }

  group('س303/D-312: مفتاح آلية الكلفة بإعدادات المنشأة', () {
    test('الغياب null — ثم الكتابة والقراءة حرفاً كما كُتبت', () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      expect(await db.costMechanismKey(), isNull,
          reason: 'D-310: الغياب الوسطي الافتراضي المعتمد');
      await db.setCostMechanismKey('last');
      expect(await db.costMechanismKey(), 'last');
      await db.setCostMechanismKey('high');
      expect(await db.costMechanismKey(), 'high');
      await db.setCostMechanismKey('نص غريب');
      expect(await db.costMechanismKey(), 'نص غريب',
          reason: 'التخزين يحفظ ولا يفسّر — الغريب بيد المجال');
    });
  });

  group('س303/D-310: مجاميع تاريخ الشراء للصنف الواحد', () {
    test('قراءة الصنف الواحد عين مدخله من قراءة الكل — وبلا تاريخ فارغ',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final (firstId, secondId) = await seedTwo(db);

      final all = await db.purchaseHistoryTotalsByItem();
      expect(all.containsKey(firstId), isTrue);
      expect(all.containsKey(secondId), isTrue);

      final firstOnly =
          await db.purchaseHistoryTotalsByItem(itemId: firstId);
      expect(firstOnly.keys, containsAll(<int>[firstId]),
          reason: 'قراءة الصنف الواحد مدخله وحده');
      expect(firstOnly.containsKey(secondId), isFalse);
      expect(firstOnly[firstId]!.spendBaseMinor,
          all[firstId]!.spendBaseMinor,
          reason: 'المجموع الصافي (شراء يخصم مردوده) عين الكل');
      expect(firstOnly[firstId]!.qtyBase, all[firstId]!.qtyBase);
      expect(firstOnly[firstId]!.lastLineTotalBaseMinor,
          all[firstId]!.lastLineTotalBaseMinor,
          reason: 'آخر شراء عين الكل');
      expect(firstOnly[firstId]!.highestLineUnitCostBase,
          all[firstId]!.highestLineUnitCostBase);
      expect(firstOnly[firstId]!.lowestLineUnitCostBase,
          all[firstId]!.lowestLineUnitCostBase);

      // الأرقام الصادقة للصنف الأول: صافي الشراء 10×6,000 + 30×10,000
      // = 360,000 على 40 وحدة فالوسطي 9,000 — وآخر شراء 10,000 وأقصى
      // 10,000 وأدنى 6,000 (بالكسر الحقيقي يجمعها التخزين ويقرّب المجال).
      expect(firstOnly[firstId]!.spendBaseMinor, 360000);
      expect(firstOnly[firstId]!.qtyBase, 40);
      expect(firstOnly[firstId]!.lastLineTotalBaseMinor, 300000);
      expect(firstOnly[firstId]!.lastLineQtyBase, 30);
      expect(firstOnly[firstId]!.highestLineUnitCostBase, 10000.0);
      expect(firstOnly[firstId]!.lowestLineUnitCostBase, 6000.0);

      // صنف بلا تاريخ شراء — قراءته فارغة (لا بطاقة ولا تخمين).
      final noneId = await db.insertItem(
          sku: 'س303-ج',
          name: 'بلا تاريخ',
          kind: 'good',
          baseUnitId: (await db.customSelect(
            'SELECT id FROM units ORDER BY id LIMIT 1',
          ).getSingle()).data['id'] as int,
          purchasePriceMinor: 0,
          salePriceMinor: 0,
          priceCurrencyId: 1);
      final none = await db.purchaseHistoryTotalsByItem(itemId: noneId);
      expect(none, isEmpty,
          reason: 'بلا شراء مرحّل لا مجاميع — البطاقة وحدها احتياطاً');
    });
  });
}
