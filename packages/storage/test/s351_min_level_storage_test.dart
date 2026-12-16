// اختبارات س351 التخزينية (بقايا موجة م8 — خاتمة IC-11 بكلمة المالك):
// تنفيذ عمود «الحد الأدنى» بقالب الأصناف v3 — الإنشاء يحمله مع صنفه
// (بحرس الموجب القائم د6)، والتحديث يضبطه وحده عملاً صالحاً، والصفر
// يزيل الحد القائم، والفراغ لا يمسه، والمساوي ليس تغييراً (IC-10).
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

  List<int> itemsBytes(List<String> rows) => utf8.encode([
        'dq-import:items,3',
        'كود الصنف,الاسم,الوحدة,عملة السعر,سعر الشراء,سعر البيع,الباركود,'
        'الحد الأدنى',
        ...rows,
      ].join('\n'));

  Future<int?> storedMin(int itemId) async {
    final row = await db.customSelect(
      'SELECT min_qty FROM items WHERE id = ?',
      variables: [Variable.withInt(itemId)],
    ).get();
    return row.single.data['min_qty'] as int?;
  }

  Future<int> unitOf() async => await db.insertUnit(name: 'قطعة');

  group('س351 — تنفيذ الحد الأدنى بقالب v3', () {
    test('الإنشاء يحمل الحد مع صنفه — والصفر كالفراغ بلا حد', () async {
      final unitId = await unitOf();
      final plan = await db.planItemsImportFromDb(
        parseItemsFile(itemsBytes([
          'K1,صنف أ,قطعة,,100,,,12',
          'K2,صنف ب,قطعة,,100,,,0',
          'K3,صنف ج,قطعة,,100,,,',
        ])),
        policy: ImportExistingPolicy.addNew,
      );
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      final result = await db.executeItemsImport(
        plan,
        eventBackupName: 'event.diqqah',
      );
      expect(result.created, 3);
      final ids = await db.customSelect(
          "SELECT id, sku FROM items WHERE is_deleted = 0 "
          "ORDER BY id").get();
      final bySku = {
        for (final r in ids) r.data['sku'] as String: r.data['id'] as int,
      };
      expect(await storedMin(bySku['K1']!), 12,
          reason: 'الموجب يُخزَّن بوحدة الأساسية');
      expect(await storedMin(bySku['K2']!), isNull,
          reason: 'الصفر «بلا حد بلا معنى» بحرس التخزين القائم (د6)');
      expect(await storedMin(bySku['K3']!), isNull,
          reason: 'الفراغ بلا حد على الجديد');
      expect(unitId, greaterThan(0));
    });

    test('ضبط الحد وحده على صنف قائم: تحديث صالح يعتمد بذاته', () async {
      final unitId = await unitOf();
      final itemId = await db.insertItem(
          sku: 'K101', name: 'زيت', kind: 'good',
          baseUnitId: unitId, purchasePriceMinor: 100000,
          salePriceMinor: 125000, priceCurrencyId: 1);
      final plan = await db.planItemsImportFromDb(
        parseItemsFile(itemsBytes(['K101,زيت,قطعة,,1000,1250,,20'])),
        policy: ImportExistingPolicy.updateExisting,
      );
      expect(plan.errors, isEmpty, reason: '${plan.errors}');
      expect(plan.updates, hasLength(1),
          reason: 'تغير الحد وحده عمل صالح — بقية الصف كقيمه القائمة');
      expect(plan.updates.single.newMinQty, 20);
      final diff =
          plan.differences.firstWhere((d) => d.columnKey == 'min_qty');
      expect(diff.oldValue, '—');
      expect(diff.newValue, '20');
      final result = await db.executeItemsImport(
        plan,
        eventBackupName: 'event.diqqah',
      );
      expect(result.updated, 1);
      expect(await storedMin(itemId), 20);
    });

    test('الصفر يزيل الحد القائم — والفراغ لا يمسه', () async {
      final unitId = await unitOf();
      final itemId = await db.insertItem(
          sku: 'K101', name: 'زيت', kind: 'good',
          baseUnitId: unitId, purchasePriceMinor: 100000,
          salePriceMinor: 125000, priceCurrencyId: 1,
          minQty: 12);

      // الصفر إزالة صريحة.
      var plan = await db.planItemsImportFromDb(
        parseItemsFile(itemsBytes(['K101,زيت,قطعة,,1000,1250,,0'])),
        policy: ImportExistingPolicy.updateExisting,
      );
      expect(plan.updates.single.newMinQty, 0);
      expect(
          plan.differences
              .firstWhere((d) => d.columnKey == 'min_qty')
              .newValue,
          '—');
      await db.executeItemsImport(plan, eventBackupName: 'event.diqqah');
      expect(await storedMin(itemId), isNull,
          reason: 'الإزالة تخزّن null كما بطاقة الصنف سواء (د6)');

      // أعد ضبط الحد ثم جرّب الفراغ على بقية تغيير — الحد باقٍ.
      final itemRow = await (db.select(db.items)
            ..where((t) => t.id.equals(itemId)))
          .getSingle();
      await db.updateItemDetails(
        itemRow,
        sku: 'K101', name: 'زيت', kind: 'good', baseUnitId: unitId,
        purchasePriceMinor: 100000, salePriceMinor: 125000,
        priceCurrencyId: 1, minQty: 12,
      );
      plan = await db.planItemsImportFromDb(
        parseItemsFile(itemsBytes(['K101,زيت,قطعة,,1000,1400,,'])),
        policy: ImportExistingPolicy.updateExisting,
      );
      expect(plan.updates.single.newMinQty, isNull,
          reason: 'فراغ الخانة «لا مساس» بالحد القائم');
      await db.executeItemsImport(plan, eventBackupName: 'event.diqqah');
      expect(await storedMin(itemId), 12,
          reason: 'الحد القائم لم يُمسّ بتغيير السعر وحده');
    });

    test('المساوي للقائم ليس تغييراً — الصف يتخطى (IC-10 عينه)',
        () async {
      final unitId = await unitOf();
      final itemId = await db.insertItem(
          sku: 'K101', name: 'زيت', kind: 'good',
          baseUnitId: unitId, purchasePriceMinor: 100000,
          salePriceMinor: 125000, priceCurrencyId: 1,
          minQty: 12);
      final plan = await db.planItemsImportFromDb(
        parseItemsFile(itemsBytes(['K101,زيت,قطعة,,1000,1250,,12'])),
        policy: ImportExistingPolicy.updateExisting,
      );
      expect(plan.updates, isEmpty);
      expect(plan.skipped, hasLength(1));
      expect(
          plan.differences.where((d) => d.columnKey == 'min_qty'), isEmpty,
          reason: 'المساوي لا فرق له أصلاً');
      await db.executeItemsImport(plan, eventBackupName: 'event.diqqah');
      expect(await storedMin(itemId), 12);
    });
  });
}
