import 'package:test/test.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

/// س373 — الموجة المجمّعة دفعة الصقل نقطة 6: استعلام الثِّقال —
/// قراءة الصف الواحد بمفتاحه لا بالجدول كاملاً.
///
/// العلة المُوثّقة من مراجعة المالك: بلاطات التعديل بأوراق التفرّع
/// وجسم كشف حساب الطرف كانت تقرأ جدول الأصناف أو الأطراف كاملاً
/// لانتقاء صف واحد — فعلى بيانات كبيرة ثقلٌ محسوس عند كل نقرة.
///
/// القراءة بالمفتاح تُسلَّم من طبقة التخزين بنمط القراءات القائمة
/// (invoiceById وwarehouseById): صفٌّ واحد بجملة واحدة بمفتاح الصف
/// حصراً — والمفقود معدوم لا استثناء (فالندرة حالة طبيعية: حذف من
/// جلسة أخرى بين الفتح والنقر — عرف س372).
void main() {
  late DiqqahDatabase db;
  late int unitId;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    final unitRows = await db.customSelect('SELECT id FROM units LIMIT 1').get();
    // القاعدة الجديدة تولّد وحدة قطعة افتراضياً؛ وإلا فتُزرع.
    if (unitRows.isEmpty) {
      unitId = await db.insertUnit(name: 'قطعة');
    } else {
      unitId = unitRows.first.data['id'] as int;
    }
  });

  tearDown(() async => db.close());

  test('س373-ت1: itemById يقرأ صف الصنف بمفتاحه — الموجود يُرجع صفه '
      'والمفقود معدوم', () async {
    final id = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final found = await db.itemById(id);
    expect(found, isNotNull, reason: 'الصف موجود فمفتاحه يبلغه');
    expect(found!.id, id);
    expect(found.name, 'زيت محلي');
    expect(found.sku, 'Z-100');
    expect(await db.itemById(id + 1000), isNull,
        reason: 'المفتاح المفقود معدوم لا استثناء');
  });

  test('س373-ت2: itemById يقرأ آخر حالته حيّةً — لا نسخة مأسورة', () async {
    final firstId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final secondId = await db.insertItem(
        sku: 'Z-200',
        name: 'سكر ناعم',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 10000,
        salePriceMinor: 15000,
        priceCurrencyId: 1);
    final first = await db.itemById(firstId);
    final second = await db.itemById(secondId);
    expect(first!.name, 'زيت محلي');
    expect(second!.name, 'سكر ناعم',
        reason: 'كل مفتاح يبلغ صفه لا صفَّ غيره');
  });

  test('س373-ت3: partyById يقرأ صف الطرف بمفتاحه — الموجود يُرجع صفه '
      'والمفقود معدوم', () async {
    final id = await db.insertParty(
        number: '0001',
        name: 'عميل الأمل',
        kind: 'customer',
        defaultCurrencyId: 1);
    final found = await db.partyById(id);
    expect(found, isNotNull, reason: 'الصف موجود فمفتاحه يبلغه');
    expect(found!.id, id);
    expect(found.name, 'عميل الأمل');
    expect(found.number, '0001');
    expect(await db.partyById(id + 1000), isNull,
        reason: 'المفتاح المفقود معدوم لا استثناء');
  });
}
