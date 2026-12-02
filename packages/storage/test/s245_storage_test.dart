// اختبارات س245 — مدى التاريخ بقائمة الطلبات (D-261: «اليوم» الافتراض
// بكلمة المالك «أطلب منك تعيين اليوم ليكون الافتراضي في سجل الفواتير
// والطلبات وعروض الأسعار»): listOrders بمعاملي dateFrom/dateTo بعقد مدى
// الفواتير ذاته — الفارغان معاً فلا فلتر، والمدى مقفل الطرفين نصياً
// على الصيغة المخزنة YYYY-MM-DD، والفاسد والمقلوب يرميهما مدقق
// التقارير بلسانه لا بصمت (D-077: المدقق حرس أول).
import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:test/test.dart';

void main() {
  /// بذر مصغر بنمط اختبارات الطلبات القائمة: وحدة وصنف وزبون وسنة
  /// مفتوحة — والمعاملات بالقيم نفسها فلا اختلاق.
  Future<(DiqqahDatabase, String, int, int)> seed() async {
    final db = DiqqahDatabase.inMemorySyncClose();
    await db.deviceId();
    final year = int.parse(
        (await db.customSelect('SELECT name FROM fiscal_years').get())
            .first
            .data['name'] as String);
    final unitId = await db.insertUnit(name: 'قطعة');
    final oilId = await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final customerId = await db.insertParty(
        number: '0001',
        name: 'عميل الأمل',
        kind: 'customer',
        defaultCurrencyId: 1);
    return (db, '$year', oilId, customerId);
  }

  test('D-261: المدى مقفل الطرفين ويحكم القائمة — والفارغان فلا فلتر',
      () async {
    final (db, year, oilId, customerId) = await seed();
    addTearDown(db.close);

    OrderLineDraft line() => OrderLineDraft(
        itemId: oilId,
        unitId: 1,
        qty: 2,
        qtyBase: 2,
        unitPriceMinor: 1000);
    final early = await db.createOrderDraft(OrderDraft(
        direction: OrderDirection.sale,
        orderDate: '$year-06-01',
        partyId: customerId,
        lines: [line()]));
    final late = await db.createOrderDraft(OrderDraft(
        direction: OrderDirection.sale,
        orderDate: '$year-06-15',
        partyId: customerId,
        lines: [line()]));
    expect(early, greaterThan(0));
    expect(late, greaterThan(0));

    // الفارغان معاً فلا فلتر — القائمة الكاملة.
    final all = await db.listOrders();
    expect(all, hasLength(2), reason: 'بلا مدى فلا حكم على التاريخ');

    // المدى مقفل الطرفين: البداية والنهاية داخلتان حرفاً.
    final window = await db.listOrders(
        dateFrom: '$year-06-01', dateTo: '$year-06-10');
    expect(window, hasLength(1),
        reason: 'الأول داخل النافذة والثاني بعدها');
    expect(window.first.orderDate, '$year-06-01');

    final singleDay = await db.listOrders(
        dateFrom: '$year-06-15', dateTo: '$year-06-15');
    expect(singleDay, hasLength(1), reason: 'يوم واحد مقفل الطرفين يدخل');

    // طرف واحد بلا صاحبه يرفضه المدقق — عقد الزوج السليم القائم
    // (الفواتير ذاتها: الشريط لا يرسل نصف زوج — كلاهما فارغان أو
    // كلاهما تاريخان سليمان، فنصف الزوج خطأُ إدخال لا مدى).
    expect(
      () => db.listOrders(dateFrom: '$year-06-15'),
      throwsA(isA<ReportValidationException>()),
      reason: 'بداية بلا نهاية خطأ إدخال — عرف مدى الفواتير حرفاً',
    );
    expect(
      () => db.listOrders(dateTo: '$year-06-14'),
      throwsA(isA<ReportValidationException>()),
      reason: 'نهاية بلا بداية خطأ إدخال — عرف مدى الفواتير حرفاً',
    );
  });

  test('D-261: المدى الفاسد والمقلوب يرميهما مدقق التقارير — لا صمت',
      () async {
    final (db, year, oilId, customerId) = await seed();
    addTearDown(db.close);

    await db.createOrderDraft(OrderDraft(
        direction: OrderDirection.sale,
        orderDate: '$year-06-01',
        partyId: customerId,
        lines: [
          OrderLineDraft(
              itemId: oilId,
              unitId: 1,
              qty: 1,
              qtyBase: 1,
              unitPriceMinor: 1000)
        ]));

    expect(
      () => db.listOrders(dateFrom: '$year-13-99'),
      throwsA(isA<ReportValidationException>()),
      reason: 'تاريخ فاسد — الصيغة YYYY-MM-DD ميلادية حصراً',
    );
    expect(
      () => db.listOrders(dateFrom: '$year-06-15', dateTo: '$year-06-01'),
      throwsA(isA<ReportValidationException>()),
      reason: 'مدى مقلوب: البداية بعد النهاية',
    );
    // الفارغان معاً لا يمران على المدقق أصلاً — فلا رمي بلا مدى.
    expect(await db.listOrders(), hasLength(1));
  });
}
