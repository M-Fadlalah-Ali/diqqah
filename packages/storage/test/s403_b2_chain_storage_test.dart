import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'frozen_year.dart';

/// اختبارات س403 (ب-2 — بأمر المالك «انتقل إلى تنفيذ ب-2»): ترحيل سلسلة
/// السندات بالمحرك — كل سطر سند تام بفحوصه الكاملة، والحفظ الذرّ (كله
/// أو لا شيء بالترحيل)، وفحص رصيد الصندوق على المجموع مرة واحدة
/// (س392 (هـ))، ووعقد س104 للتوزيع على الفواتير يسري لكل سطر بذاته
/// (البثرة التراكمية بين أسطر السلسلة الواحدة).
void main() {
  late DiqqahDatabase db;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    // س484: تواريخ الأرضية الثابتة (2026-03-15) فتُضاف سنتها بفتراتها
    // بجوار سنة الساعة (درس رأس السنة).
    await ensureFrozenYear(db);
  });

  tearDown(() async {
    await db.close();
  });

  /// أرضية ب-1 القائمة: صندوق ممول 500,000 وطرفا الأعمال (عميل ومورد).
  Future<int> fundedBox() async {
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    await db.insertParty(
        number: '0001', name: 'عميل الأمل', kind: 'customer', defaultCurrencyId: 1);
    await db.insertParty(
        number: '0002', name: 'مورد الشرق', kind: 'supplier', defaultCurrencyId: 1);
    final unitId = await db.insertUnit(name: 'قطعة');
    await db.insertItem(
        sku: 'Z-100',
        name: 'زيت محلي',
        kind: 'good',
        baseUnitId: unitId,
        purchasePriceMinor: 25000,
        salePriceMinor: 40000,
        priceCurrencyId: 1);
    final capitalId = (await db.customSelect(
      "SELECT id FROM accounts WHERE code = '311'",
    ).getSingle()).data['id'] as int;
    final id = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: '2026-03-15',
      directAccountId: capitalId,
      cashBoxId: boxId,
      amountDocMinor: 500000,
    ));
    await db.postVoucher(id);
    return boxId;
  }

  Future<int> partyId(String kind) async => (await db.customSelect(
        'SELECT id FROM parties WHERE kind = ?',
        variables: [Variable.withString(kind)],
      ).getSingle()).data['id'] as int;

  Future<int> countVouchers() async => (await db.customSelect(
        "SELECT COUNT(*) AS n FROM vouchers WHERE is_deleted = 0",
      ).getSingle()).data['n'] as int;

  Future<int> lastSequence(String key) async => (await db.customSelect(
        'SELECT COALESCE(MAX(last_number), 0) AS n FROM sequences '
        'WHERE kind = ?',
        variables: [Variable.withString(key)],
      ).getSingle()).data['n'] as int;

  group('س403 ب-2: الترحيل الذرّ وسندات مستقلة متتالية', () {
    test('سلسلة قبض من زبونين: سندان برقمين متتاليين ومجموعها بصندوقها',
        () async {
      final boxId = await fundedBox();
      final customerId = await partyId('customer');

      final out = await db.postVoucherChain([
        VoucherDraft(
          kind: VoucherKind.receipt,
          dateText: '2026-03-16',
          partyId: customerId,
          cashBoxId: boxId,
          amountDocMinor: 20000,
        ),
        VoucherDraft(
          kind: VoucherKind.receipt,
          dateText: '2026-03-16',
          partyId: customerId,
          cashBoxId: boxId,
          amountDocMinor: 30000,
        ),
      ]);

      expect(out.count, 2, reason: 'كل سطر سند تام مستقل');
      expect(out.voucherIds, hasLength(2));
      expect(out.lastNumber.compareTo(out.firstNumber), 1,
          reason: 'أرقام متتالية فالآخر أكبر من الأول');
      expect(await countVouchers(), 3,
          reason: 'ضخ رأس المال بالبذرة + سطرا السلسلة');
      // رصيد الصندوق: 500,000 + (20,000 + 30,000).
      final balance = (await db.customSelect(
        'SELECT COALESCE(opening_balance_base_minor, 0) + '
        "(SELECT COALESCE(SUM(CASE WHEN kind = 'in' THEN amount_base_minor "
        "WHEN kind = 'out' THEN -amount_base_minor ELSE 0 END), 0) "
        'FROM cash_movements WHERE cash_box_id = ? AND is_deleted = 0) '
        'AS balance FROM cash_boxes WHERE id = ?',
        variables: [Variable.withInt(boxId), Variable.withInt(boxId)],
      ).getSingle()).data['balance'] as int;
      expect(balance, 550000);
    });

    test('الحفظ الذرّ: سطر معطوب يهدم السلسلة كلها بلا أثر ولا رقم يهدر',
        () async {
      final boxId = await fundedBox();
      final customerId = await partyId('customer');

      await expectLater(
        () => db.postVoucherChain([
          VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: '2026-03-16',
            partyId: customerId,
            cashBoxId: boxId,
            amountDocMinor: 20000,
          ),
          VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: '2026-03-16',
            partyId: customerId,
            cashBoxId: boxId,
            amountDocMinor: 0,
          ),
        ]),
        throwsA(isA<VoucherChainException>()),
      );

      expect(await countVouchers(), 1,
          reason: 'كله أو لا شيء بالترحيل — لم يبق إلا ضخ البذرة وحده');
      expect(await lastSequence('voucher_receipt'), 1,
          reason: 'التراجع أعاد العدّاد فلا رقم يهدر (07 §1.9) — عدّاد '
              'القبض عند ضخ البذرة وحده ولم يتقدم');
      final moves = (await db.customSelect(
        'SELECT COUNT(*) AS n FROM cash_movements WHERE is_deleted = 0',
      ).getSingle()).data['n'] as int;
      expect(moves, 1, reason: 'حركة ضخ رأس المال وحدها — لا حركة سلسلة');
    });

    test('رفض السلسلة يسمّي السطر المعطوب بأسطره — لا سكوت عن موضع الخطأ',
        () async {
      final boxId = await fundedBox();
      final customerId = await partyId('customer');

      VoucherChainException? caught;
      try {
        await db.postVoucherChain([
          VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: '2026-03-16',
            partyId: customerId,
            cashBoxId: boxId,
            amountDocMinor: 20000,
          ),
          VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: '2026-03-16',
            partyId: customerId,
            cashBoxId: boxId,
            amountDocMinor: 0,
          ),
        ]);
      } on VoucherChainException catch (e) {
        caught = e;
      }
      expect(caught, isNotNull);
      expect(caught!.lineErrors, hasLength(1));
      expect(caught.lineErrors.single.line, 1,
          reason: 'السطر الثاني المعطوب بموضعه');
      expect(
          caught.lineErrors.single.errors
              .whereType<VoucherAmountInvalid>(),
          isNotEmpty,
          reason: 'فحوص السند القائمة للسطر نفسه');
    });

    test('سطر يخالف مشترك السلسلة (الصندوق) مرفوض قبل أي كتابة', () async {
      final boxId = await fundedBox();
      final customerId = await partyId('customer');
      final secondBox = await db.createCashBox(name: 'صندوق الفرع', currencyId: 1);

      await expectLater(
        () => db.postVoucherChain([
          VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: '2026-03-16',
            partyId: customerId,
            cashBoxId: boxId,
            amountDocMinor: 20000,
          ),
          VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: '2026-03-16',
            partyId: customerId,
            cashBoxId: secondBox,
            amountDocMinor: 30000,
          ),
        ]),
        throwsA(isA<VoucherChainException>().having(
            (e) => e.chainErrors.whereType<VoucherChainSharedMismatch>(),
            'sharedMismatch', isNotEmpty)),
      );
      expect(await countVouchers(), 1, reason: 'ضخ البذرة وحده — لا سلسلة');
    });
  });

  group('س403 ب-2: فحص الرصيد على المجموع مرة واحدة', () {
    test('مجموع سلسلة الدفع يتجاوز رصيد الصندوق فترفض السلسلة كلها', () async {
      final boxId = await fundedBox();
      final supplierId = await partyId('supplier');

      await expectLater(
        () => db.postVoucherChain([
          VoucherDraft(
            kind: VoucherKind.payment,
            dateText: '2026-03-16',
            partyId: supplierId,
            cashBoxId: boxId,
            amountDocMinor: 300000,
          ),
          VoucherDraft(
            kind: VoucherKind.payment,
            dateText: '2026-03-16',
            partyId: supplierId,
            cashBoxId: boxId,
            amountDocMinor: 300000,
          ),
        ]),
        throwsA(isA<VoucherChainException>().having(
            (e) => e.chainErrors.whereType<VoucherChainBoxInsufficient>(),
            'insufficient', isNotEmpty)),
      );
      expect(await countVouchers(), 1,
          reason: 'لا كتابة قبل صلاح المجموع — ضخ البذرة وحده');
    });

    test('كل سطر وحده دون الرصيد ومجموعها فوقه — الفحص للمجموع لا للأسطر',
        () async {
      final boxId = await fundedBox();
      final supplierId = await partyId('supplier');

      // 300,000 + 300,000 = 600,000 > 500,000 — كل سطر صالح وحده.
      await expectLater(
        () => db.postVoucherChain([
          VoucherDraft(
            kind: VoucherKind.payment,
            dateText: '2026-03-16',
            partyId: supplierId,
            cashBoxId: boxId,
            amountDocMinor: 300000,
          ),
          VoucherDraft(
            kind: VoucherKind.payment,
            dateText: '2026-03-16',
            partyId: supplierId,
            cashBoxId: boxId,
            amountDocMinor: 300000,
          ),
        ]),
        throwsA(isA<VoucherChainException>()),
      );
      expect(await countVouchers(), 1, reason: 'ضخ البذرة وحده');
    });

    test('سلسلة القبض لا تحرس رصيداً — المال داخل لا خارج', () async {
      final boxId = await fundedBox();
      final customerId = await partyId('customer');

      final out = await db.postVoucherChain([
        VoucherDraft(
          kind: VoucherKind.receipt,
          dateText: '2026-03-16',
          partyId: customerId,
          cashBoxId: boxId,
          amountDocMinor: 4000000,
        ),
        VoucherDraft(
          kind: VoucherKind.receipt,
          dateText: '2026-03-16',
          partyId: customerId,
          cashBoxId: boxId,
          amountDocMinor: 2000000,
        ),
      ]);
      expect(out.count, 2, reason: 'القبض لا يفحص رصيد الصندوق');
    });
  });

  group('س403 ب-2: عقد س104 لكل سطر بذاته — التراكم بين الأسطر', () {
    test('سطرا قبض على الفاتورة ذاتها يتراكمان حتى تغطيتها — بلا فيض',
        () async {
      final boxId = await fundedBox();
      final customerId = await partyId('customer');
      final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '2026-03-15',
        partyId: await partyId('supplier'),
        warehouseId: (await db.customSelect(
          'SELECT id FROM warehouses ORDER BY id LIMIT 1',
        ).getSingle()).data['id'] as int,
        lines: [
          InvoiceLineDraft(
            itemId: (await db.customSelect(
              'SELECT id FROM items ORDER BY id LIMIT 1',
            ).getSingle()).data['id'] as int,
            unitId: (await db.customSelect(
              'SELECT id FROM units ORDER BY id LIMIT 1',
            ).getSingle()).data['id'] as int,
            qtyBase: 10,
            unitPriceMinor: 10000,
          ),
        ],
      ));
      await db.postInvoice(purchaseId);
      final saleId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-03-15',
        partyId: customerId,
        warehouseId: (await db.customSelect(
          'SELECT id FROM warehouses ORDER BY id LIMIT 1',
        ).getSingle()).data['id'] as int,
        lines: [
          InvoiceLineDraft(
            itemId: (await db.customSelect(
              'SELECT id FROM items ORDER BY id LIMIT 1',
            ).getSingle()).data['id'] as int,
            unitId: (await db.customSelect(
              'SELECT id FROM units ORDER BY id LIMIT 1',
            ).getSingle()).data['id'] as int,
            qtyBase: 4,
            unitPriceMinor: 25000,
          ),
        ],
      ));
      await db.postInvoice(saleId);
      // فاتورة 100,000 — أسطر السلسلة تغطيها نصفاً نصفاً.
      final out = await db.postVoucherChain([
        VoucherDraft(
          kind: VoucherKind.receipt,
          dateText: '2026-03-16',
          partyId: customerId,
          cashBoxId: boxId,
          amountDocMinor: 50000,
          allocations: [
            VoucherAllocationDraft(invoiceId: saleId, appliedDocMinor: 50000),
          ],
        ),
        VoucherDraft(
          kind: VoucherKind.receipt,
          dateText: '2026-03-16',
          partyId: customerId,
          cashBoxId: boxId,
          amountDocMinor: 50000,
          allocations: [
            VoucherAllocationDraft(invoiceId: saleId, appliedDocMinor: 50000),
          ],
        ),
      ]);
      expect(out.count, 2);
      final state = (await db.customSelect(
        'SELECT state FROM invoices WHERE id = ?',
        variables: [Variable.withInt(saleId)],
      ).getSingle()).data['state'] as String;
      expect(state, 'paid', reason: 'الأسطر تراكمت فغطت الفاتورة كاملة');
    });

    test('أسطر تفيض على الفاتورة تُرفض بموضع السطر الفائض — ولا فيض',
        () async {
      final boxId = await fundedBox();
      final customerId = await partyId('customer');
      final purchaseId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '2026-03-15',
        partyId: await partyId('supplier'),
        warehouseId: (await db.customSelect(
          'SELECT id FROM warehouses ORDER BY id LIMIT 1',
        ).getSingle()).data['id'] as int,
        lines: [
          InvoiceLineDraft(
            itemId: (await db.customSelect(
              'SELECT id FROM items ORDER BY id LIMIT 1',
            ).getSingle()).data['id'] as int,
            unitId: (await db.customSelect(
              'SELECT id FROM units ORDER BY id LIMIT 1',
            ).getSingle()).data['id'] as int,
            qtyBase: 10,
            unitPriceMinor: 10000,
          ),
        ],
      ));
      await db.postInvoice(purchaseId);
      final saleId = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '2026-03-15',
        partyId: customerId,
        warehouseId: (await db.customSelect(
          'SELECT id FROM warehouses ORDER BY id LIMIT 1',
        ).getSingle()).data['id'] as int,
        lines: [
          InvoiceLineDraft(
            itemId: (await db.customSelect(
              'SELECT id FROM items ORDER BY id LIMIT 1',
            ).getSingle()).data['id'] as int,
            unitId: (await db.customSelect(
              'SELECT id FROM units ORDER BY id LIMIT 1',
            ).getSingle()).data['id'] as int,
            qtyBase: 4,
            unitPriceMinor: 25000,
          ),
        ],
      ));
      await db.postInvoice(saleId);

      VoucherChainException? caught;
      try {
        // 60,000 ثم 60,000 = 120,000 على فاتورة 100,000 — السطر الثاني
        // هو الفائض (التراكم يحرسه بموضعه).
        await db.postVoucherChain([
          VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: '2026-03-16',
            partyId: customerId,
            cashBoxId: boxId,
            amountDocMinor: 60000,
            allocations: [
              VoucherAllocationDraft(invoiceId: saleId, appliedDocMinor: 60000),
            ],
          ),
          VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: '2026-03-16',
            partyId: customerId,
            cashBoxId: boxId,
            amountDocMinor: 60000,
            allocations: [
              VoucherAllocationDraft(invoiceId: saleId, appliedDocMinor: 60000),
            ],
          ),
        ]);
      } on VoucherChainException catch (e) {
        caught = e;
      }
      expect(caught, isNotNull);
      expect(caught!.lineErrors.single.line, 1,
          reason: 'السطر الثاني موضع الفيض بتراكم الأسطر');
      expect(await countVouchers(), 1,
          reason: 'الذرّ هدم السلسلة كلها — ضخ البذرة وحده');
    });
  });

  group('س403 ب-2: حارس الفترة وبوابة القبض المعلق', () {
    test('تاريخ السلسلة بإقفال الفترة يرفض أسطرها بحارسها القائم', () async {
      final boxId = await fundedBox();
      final customerId = await partyId('customer');
      await expectLater(
        () => db.postVoucherChain([
          VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: '2025-12-31',
            partyId: customerId,
            cashBoxId: boxId,
            amountDocMinor: 10000,
          ),
        ]),
        throwsA(isA<VoucherChainException>().having(
            (e) => e.lineErrors.single.errors,
            'lineErrors', isNotEmpty)),
      );
      expect(await countVouchers(), 1, reason: 'ضخ البذرة وحده');
    });
  });
}
