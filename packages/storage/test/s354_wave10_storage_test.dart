// اختبارات موجة م10 التخزينية (س354): ن-78 أرقام الفواتير الظاهرة
// بأخطاء محرك المطابقات (الصف يُقرأ من القاعدة فيحمل رقمه الحقيقي)،
// وCU-3 حارس خطأ الخانة لسعر الصرف اليدوي عند التخزين (الحارس الثاني
// بعد الواجهة — بئر القاعدة لا يُسَمَّم بخانة زائدة).
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:drift/drift.dart' show Variable;

void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> seededYear() async {
    final rows =
        await db.customSelect('SELECT name, state FROM fiscal_years').get();
    expect(rows, hasLength(1));
    return int.parse(rows.first.data['name'] as String);
  }

  Future<int> partyIdByNumber(String number) async {
    final rows = await db.customSelect(
      'SELECT id FROM parties WHERE number = ?',
      variables: [Variable.withString(number)],
    ).get();
    expect(rows, hasLength(1));
    return rows.first.data['id'] as int;
  }

  Future<int> invoiceNumberId(String number) async {
    final rows = await db.customSelect(
      'SELECT id FROM invoices WHERE number = ?',
      variables: [Variable.withString(number)],
    ).get();
    expect(rows, hasLength(1));
    return rows.first.data['id'] as int;
  }

  // ═════════════════════════════════════════════════════════════════
  // ن-78 (م10): أخطاء محرك المطابقات تحمل أرقام فواتيرها الظاهرة.
  // ═════════════════════════════════════════════════════════════════
  group('ن-78 — المحرك يقرأ رقم فاتورته من القاعدة', () {
    test('مطابقة على فاتورة لطرف آخر تذكر رقمها الظاهر', () async {
      final year = await seededYear();
      final date = '$year-03-15';
      final unitId = await db.insertUnit(name: 'قطعة');
      final itemId = await db.insertItem(
          sku: 'Z-354',
          name: 'زيت موجة عشرة',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 25000,
          salePriceMinor: 40000,
          priceCurrencyId: 1);
      final customerId = await db.insertParty(
          number: '0001', name: 'عميل الأمل', kind: 'customer',
          defaultCurrencyId: 1);
      final supplierId = await db.insertParty(
          number: '0002', name: 'مورد الشرق', kind: 'supplier',
          defaultCurrencyId: 1);
      final boxId = (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

      // مشترية آجلة للمورد — المشتريات بلا رصيد مطلوب فتُرحّل سليمة،
      // ورقم تسلسلها الظاهر هو مرمى رفض المحرك (ن-78).
      final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: date,
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [InvoiceLineDraft(
            itemId: itemId, unitId: unitId, qtyBase: 3, unitPriceMinor: 25000)],
      ));
      await db.postInvoice(purchaseId);
      final purchaseNumber = (await db.customSelect(
        'SELECT number FROM invoices WHERE id = ?',
        variables: [Variable.withInt(purchaseId)],
      ).getSingle()).data['number'] as String;
      final purchaseRowId = await invoiceNumberId(purchaseNumber);

      // قبض من العميل يطابق فاتورة المورد — الطرف خطأ فالرفض يذكر
      // رقم فاتورة المورد الظاهر لا معرفها الداخلي (ن-78).
      final draft = VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: date,
        partyId: customerId,
        cashBoxId: boxId,
        amountDocMinor: 30000,
        allocations: [
          VoucherAllocationDraft(
              invoiceId: purchaseRowId,
              appliedDocMinor: 30000,
              invoiceNumber: purchaseNumber),
        ],
      );
      try {
        await db.createVoucherDraft(draft);
        fail('كان يجب أن يُرفض السند — فاتورة طرف آخر');
      } on VoucherValidationException catch (e) {
        final wrong =
            e.errors.whereType<VoucherAllocationWrongParty>().single;
        // المحرك يعرف الفاتورة — رقمها الظاهر من صفها لا من المسودة.
        expect(wrong.invoiceNumber, purchaseNumber);
        expect(describeVoucherValidationError(wrong),
            contains('رقم $purchaseNumber'));
        expect(describeVoucherValidationError(wrong),
            isNot(contains('رقم $purchaseRowId')),
            reason: 'المعرف الداخلي لا يظهر حين حضر الرقم الظاهر');
      }
    });

    test('مطابقة على فاتورة مجهولة تعرض الرقم الذي ادّعته المسودة',
        () async {
      final year = await seededYear();
      final date = '$year-03-15';
      final customerId = await db.insertParty(
          number: '0003', name: 'عميل ثان', kind: 'customer',
          defaultCurrencyId: 1);
      final boxId = (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

      final draft = VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: date,
        partyId: customerId,
        cashBoxId: boxId,
        amountDocMinor: 10000,
        allocations: const [
          VoucherAllocationDraft(
              invoiceId: 999999,
              appliedDocMinor: 10000,
              invoiceNumber: '27000099'),
        ],
      );
      try {
        await db.createVoucherDraft(draft);
        fail('كان يجب أن يُرفض — الفاتورة غير موجودة');
      } on VoucherValidationException catch (e) {
        final unknown =
            e.errors.whereType<VoucherAllocationInvoiceUnknown>().single;
        expect(unknown.invoiceNumber, '27000099');
        expect(describeVoucherValidationError(unknown),
            contains('رقم 27000099'));
      }
    });
  });

  // ═════════════════════════════════════════════════════════════════
  // CU-3 (م10): بئر القاعدة يرفض خانة السعر الزائدة (15000 بدل 1500).
  // ═════════════════════════════════════════════════════════════════
  group('CU-3 — حارس خطأ الخانة عند تسجيل سعر الصرف', () {
    Future<int> usdId() async {
      final rows = await db.customSelect(
        "SELECT id FROM currencies WHERE code = 'USD'",
      ).get();
      expect(rows, hasLength(1));
      return rows.first.data['id'] as int;
    }

    test('خانة زائدة على آخر سعر تُرفض — والمغيرة دون العشرة تمر',
        () async {
      final id = await usdId();
      // 1500 لكل وحدة: سليم أول يوم.
      await db.exchangeRateRecord(
          currencyId: id, date: '2026-12-10', rateToBase: 1500000000);
      // 15000 بدل 1500 — خانة زائدة بعينها: الرفض بحارس الخانة.
      await expectLater(
        db.exchangeRateRecord(
            currencyId: id, date: '2026-12-11', rateToBase: 15000000000),
        throwsA(isA<StateError>()),
      );
      // 1350 — تغير حقيقي (÷1.11) ليس بخطأ خانة: يمر.
      await db.exchangeRateRecord(
          currencyId: id, date: '2026-12-12', rateToBase: 1350000000);
      // و1550 (×1.03) كذلك — السجل اليومي بلا انقطاع.
      await db.exchangeRateRecord(
          currencyId: id, date: '2026-12-13', rateToBase: 1550000000);
    });

    test('السقف المطلق: مليون لكل وحدة حدٌّ يمر وما فوقه يُرفض', () async {
      final id = await usdId();
      await db.exchangeRateRecord(
          currencyId: id,
          date: '2026-12-10',
          rateToBase: manualFxRateCeiling);
      await expectLater(
        db.exchangeRateRecord(
            currencyId: id,
            date: '2026-12-11',
            rateToBase: manualFxRateCeiling + 1),
        throwsA(isA<StateError>()),
      );
    });
  });
}
