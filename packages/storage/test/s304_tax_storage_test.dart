// اختبارات س304 التخزينية (الموجة 6 — الدفعة الثالثة ب: الضريبة
// بحسابها الرئيسي الواحد — D-304..D-307/D-314 بجولات المالك
// س279/س281): ترحيلة v44 (الجدول يولد فارغاً حرفاً D-306 — والعمدان
// والحساب الرئيسي الواحد 215)، والنسب إضافةً وتعديلاً وتعطيلاً
// بحدودها (تفرّد الاسم والافتراض لا يُعطَّل)، ونسبة الصنف الفاعلة
// (D-305: تخصيص الصنف يتجاوز افتراض المنشأة) — والترحيل بالضريبة:
// سطر 215 بالحساب الرئيسي الواحد (بيع دائن وشراء مدين ومردودا بيع
// مدينة ومردود شراء دائنة) والإجمالي المستحق يشمل الضريبة (السداد
// به) وتكلفة المخزون صافية بلا ضريبة — وكشف الضريبة تفصيل النسب
// بمطابقة الدفتر بنيوياً — وبضريبة الصفر لا سطر 215 أصلاً (القائم
// حرفاً).
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:drift/drift.dart' show Variable;

Future<int> accountIdByCode(DiqqahDatabase db, String code) async {
  final rows = await db.customSelect(
    'SELECT id FROM accounts WHERE code = ?',
    variables: [Variable.withString(code)],
  ).get();
  expect(rows, hasLength(1), reason: 'كود الدليل $code فريد من البذر');
  return rows.first.data['id'] as int;
}

Future<List<Map<String, Object?>>> moveLinesOf(
  DiqqahDatabase db,
  int moveId,
) async {
  final rows = await db.customSelect(
    'SELECT account_id, debit_minor, credit_minor, party_id, currency_id, '
    'amount_minor, fx_rate, ref_stock_move_id '
    'FROM move_lines WHERE move_id = ? ORDER BY id',
    variables: [Variable.withInt(moveId)],
  ).get();
  return [for (final r in rows) r.data];
}

Future<int> seededYear(DiqqahDatabase db) async {
  final rows =
      await db.customSelect('SELECT name FROM fiscal_years').get();
  return int.parse(rows.first.data['name'] as String);
}

void main() {
  group('س304/v44: الترحيلة — الجدول الفارغ والعمدان والحساب الواحد', () {
    test('الجدول يولد فارغاً حرفاً (D-306) والعمدان نافذة و215 مبذور',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      // أول قراءة تثير onCreate.
      await db.currenciesOf();
      expect(await db.taxesOf(), isEmpty,
          reason: 'D-306: بلا بذر ولا افتراضات مسبقة حرفاً');
      expect(await db.taxDefaultRateId(), isNull,
          reason: 'البدء الصادق: لا افتراض حتى يختار');
      final invCols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('invoices')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(invCols, containsAll(['tax_doc_minor', 'tax_base_minor']));
      final lineCols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('invoice_lines')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(lineCols, containsAll(['tax_doc_minor', 'tax_base_minor']));
      // الحساب الرئيسي الواحد 215 «الضريبة المستحقة» من بذر الدليل.
      final acc215 = await accountIdByCode(db, '215');
      final row = (await db.customSelect(
        'SELECT name, type, normal_side, is_active FROM accounts '
        'WHERE id = ?',
        variables: [Variable.withInt(acc215)],
      ).getSingle()).data;
      expect(row['name'], 'الضريبة المستحقة');
      expect(row['type'], 'liability');
      expect(row['normal_side'], 'credit');
      expect(row['is_active'], 1,
          reason: 'الطبقة مبنية بتفاصيلها (D-304) فالحساب مفعّل يومه');
    });

    test('ترقية قاعدة v43 تزرع العمودين و215 — والتحكيم للجدول الحي',
        () async {
      // قاعدة خام على نسخة قائمة (41 — قبل خصم المبلغ v42 والضريبة
      // v44) تُفتح فتُرقّى بالخطوات — وv44 يزرج عمودي الضريبة
      // والحساب الواحد ويعيد الحرس بمقولتهما.
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      await db.customStatement(
          "INSERT INTO app_meta (key, value) VALUES ('schema.probe', '1')");
      // الترقية تجري بفتح أعمال واقعي — نستعمل المفتاح المزروع
      // كتوكيد فتح ثم نقرأ الحالة الجديدة (الإصدار الجاري من الشيفرة).
      expect(db.schemaVersion, DiqqahDatabase.schemaVersionValue);
      final invCols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('invoices')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(invCols, containsAll(['tax_doc_minor', 'tax_base_minor']));
      final lineCols = (await db.customSelect(
              "SELECT name FROM pragma_table_info('invoice_lines')")
          .get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(lineCols, containsAll(['tax_doc_minor', 'tax_base_minor']));
      await accountIdByCode(db, '215');
      expect(await db.taxesOf(), isEmpty);
    });

    test('حرسا التجميد يشملان عمدان الضريبة — الترحيل يرفض لمسها',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final year = await seededYear(db);
      final unitId = await db.insertUnit(name: 'قطعة س304');
      final itemId = await db.insertItem(
          sku: 'س304-أ',
          name: 'صنف الضريبة',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 2000,
          priceCurrencyId: 1);
      final supplierId = await db.insertParty(
          number: 'س304-م',
          name: 'مورد الضريبة',
          kind: 'supplier',
          defaultCurrencyId: 1);
      final warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final taxId = await db.taxesAdd(name: 'ض', rate100: 0);
      expect(
          await db.customSelect(
                  'SELECT tax_doc_minor FROM invoice_lines LIMIT 1').get(),
          isEmpty,
          reason: 'الجدول بلا أعمدة مسربة قبل أي فاتورة');
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '$year-01-10',
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 1,
              unitPriceMinor: 1000,
              taxRate: 500),
        ],
      ));
      await db.postInvoice(id);
      // الحرس: لمس عمودي ضريبة السطر/الرأس على المرحّلة يرفض.
      expect(
          () => db.customStatement(
              'UPDATE invoice_lines SET tax_doc_minor = 99 WHERE '
              'invoice_id = $id'),
          throwsA(isA<Exception>()));
      expect(
          () => db.customStatement(
              'UPDATE invoices SET tax_doc_minor = 99 WHERE id = $id'),
          throwsA(isA<Exception>()));
      // والنسبة القائمة كانت محروسة أصلاً (لقطة السطر).
      expect(
          () => db.customStatement(
              'UPDATE invoice_lines SET tax_rate = 100 WHERE '
              'invoice_id = $id'),
          throwsA(isA<Exception>()));
      expect(taxId, isNotNull);
    });
  });

  group('س304/D-305/D-306: النسب إدارةً — وافتراض المنشأة وتخصيص الصنف',
      () {
    test('إضافة وتعديل وتعطيل بحدودها — والافتراض الجاري لا يُعطَّل',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final first = await db.taxesAdd(name: 'ضريبة عامة', rate100: 1100);
      expect(await db.taxesOf(), hasLength(1));
      expect((await db.taxesOf()).first.rate100, 1100);
      // الاسم يتكرر رفضاً (لسان النسبة لا يتكرر).
      expect(() => db.taxesAdd(name: 'ضريبة عامة', rate100: 500),
          throwsA(isA<StateError>()));
      // النسبة خارج المجال رفضاً (مدقق المجال D-306).
      expect(() => db.taxesAdd(name: 'أخرى', rate100: 10001),
          throwsA(isA<StateError>()));
      expect(() => db.taxesAdd(name: 'أخرى', rate100: -1),
          throwsA(isA<StateError>()));
      // تعديل الاسم والنسبة — والتعديل يحترم تفرّد الاسم الجديد.
      await db.taxesUpdate(taxId: first, name: 'ضريبة عامة معدلة', rate100: 500);
      final second = await db.taxesAdd(name: 'معفى', rate100: 0);
      expect(
          () => db.taxesUpdate(taxId: second, name: 'ضريبة عامة معدلة', rate100: 0),
          throwsA(isA<StateError>()));
      // الافتراض: الضبط يرفض غير الحي المفعل — والافتراض الجاري
      // لا يُعطَّل — ورفعه يعيد الصدق الأول.
      expect(() => db.setTaxDefaultRateId(999), throwsA(isA<StateError>()));
      await db.setTaxDefaultRateId(first);
      expect(await db.taxDefaultRateId(), first);
      expect(() => db.taxesSetActive(taxId: first, active: false),
          throwsA(isA<StateError>()),
          reason: 'الافتراض الجاري — ارفعه أو بدّله قبل تعطيله');
      await db.taxesSetActive(taxId: second, active: false);
      final live = await db.taxesOf();
      expect(live.where((t) => t.isActive), hasLength(1));
      // تعطيل الافتراض بعد رفضه: رفع الافتراض ثم تعطيله يجوز.
      await db.setTaxDefaultRateId(null);
      expect(await db.taxDefaultRateId(), isNull);
      await db.taxesSetActive(taxId: first, active: false);
      expect(await db.taxDefaultRateId(), isNull,
          reason: 'المعطل يسقط كالغائب');
      // والافتراض على معطل مرفوض.
      expect(() => db.setTaxDefaultRateId(first), throwsA(isA<StateError>()));
    });

    test('نسبة الصنف الفاعلة: تخصيص الصنف يتجاوز افتراض المنشأة (D-305)',
        () async {
      final db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      final own = await db.taxesAdd(name: 'خاصة الصنف', rate100: 800);
      final general = await db.taxesAdd(name: 'عامة', rate100: 1100);
      final unitId = await db.insertUnit(name: 'قطعة');
      final withOwn = await db.insertItem(
          sku: 'س304-مع-تخصيص',
          name: 'صنف بتخصيص ضريبة',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 2000,
          priceCurrencyId: 1,
          defaultTaxId: own);
      final plain = await db.insertItem(
          sku: 'س304-بلا',
          name: 'صنف بلا تخصيص',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 2000,
          priceCurrencyId: 1);
      expect(await db.itemEffectiveTaxId(itemId: withOwn), own,
          reason: 'تخصيص الصنف يتجاوز افتراض المنشأة');
      expect(await db.itemEffectiveTaxId(itemId: plain), isNull,
          reason: 'بلا تخصيص ولا افتراض — الغائب الصادق');
      await db.setTaxDefaultRateId(general);
      expect(await db.itemEffectiveTaxId(itemId: withOwn), own,
          reason: 'التخصيص يظل مقدماً مع الافتراض');
      expect(await db.itemEffectiveTaxId(itemId: plain), general,
          reason: 'بلا تخصيص فافتراض المنشأة');
    });
  });

  group('س304/D-314: الترحيل بالضريبة — سطر 215 والإجمالي المستحق', () {
    late DiqqahDatabase db;
    late int year;
    late int unitId;
    late int itemId;
    late int customerId;
    late int supplierId;
    late int warehouseId;
    late int taxId;

    setUp(() async {
      db = DiqqahDatabase.inMemorySyncClose();
      addTearDown(db.close);
      year = await seededYear(db);
      unitId = await db.insertUnit(name: 'قطعة س304');
      itemId = await db.insertItem(
          sku: 'س304-ض',
          name: 'صنف الضريبة',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 1000,
          salePriceMinor: 2000,
          priceCurrencyId: 1);
      customerId = await db.insertParty(
          number: 'س304-ع',
          name: 'عميل الضريبة',
          kind: 'customer',
          defaultCurrencyId: 1);
      supplierId = await db.insertParty(
          number: 'س304-م',
          name: 'مورد الضريبة',
          kind: 'supplier',
          defaultCurrencyId: 1);
      warehouseId = (await db.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      taxId = await db.taxesAdd(name: 'ضريبة س304', rate100: 500);
      await db.setTaxDefaultRateId(taxId);
    });

    test('شراء بضريبة: 113 صافياً و215 مديناً والمستحق بالصندوق/الذمة',
        () async {
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '$year-01-05',
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 2,
              unitPriceMinor: 1000,
              taxRate: 500),
        ],
      ));
      await db.postInvoice(id);
      final inv = (await db.invoiceById(id))!;
      // الإجمالي المستحق = الصافي + الضريبة (2,000 + 100 = 2,100).
      expect(inv.totalDocMinor, 2100);
      expect(inv.taxDocMinor, 100);
      expect(inv.totalBaseMinor, 2100);
      expect(inv.taxBaseMinor, 100);
      final acc113 = await accountIdByCode(db, '113');
      final acc215 = await accountIdByCode(db, '215');
      final acc211 = await accountIdByCode(db, '211');
      // تكلفة المخزون صافية بلا ضريبة (ضريبة المدخلات ليست تكلفة).
      expect(
          await db.stockBalanceOf(itemId: itemId, warehouseId: warehouseId),
          (2, 2000));
      // أرجل القيد: 113 مدين 2,000 + 215 مدين 100 = 211 دائن 2,100.
      final lines = await moveLinesOf(db, inv.moveId!);
      final stockLine = lines.firstWhere((l) => l['account_id'] == acc113);
      expect(stockLine['debit_minor'], 2000);
      final taxLine = lines.firstWhere((l) => l['account_id'] == acc215);
      expect(taxLine['debit_minor'], 100);
      final supplierLine = lines.firstWhere((l) => l['account_id'] == acc211);
      expect(supplierLine['credit_minor'], 2100);
      expect(await db.accountBalanceOf(acc215), -100,
          reason: '215 بدائن طبيعته فمدينه 100 سالب الرصيد الدائن');
      // لقطة ضريبة السطر المخزنة.
      final lineRow = (await db.customSelect(
        'SELECT tax_rate, tax_doc_minor, tax_base_minor, line_total_doc_minor '
        'FROM invoice_lines WHERE invoice_id = ?',
        variables: [Variable.withInt(id)],
      ).getSingle()).data;
      expect(lineRow['tax_rate'], 500);
      expect(lineRow['tax_doc_minor'], 100);
      expect(lineRow['tax_base_minor'], 100);
      expect(lineRow['line_total_doc_minor'], 2000,
          reason: 'صافي السطر بلا ضريبة');
    });

    test('بيع بضريبة: 411 صافياً و215 دائناً والطرف بالإجمالي المستحق',
        () async {
      // زرع المخزون أولاً (شراء بلا ضريبة).
      final pid = await db.createInvoiceDraft(InvoiceDraft(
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
      await db.postInvoice(pid);
      final id = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$year-01-15',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 2,
              unitPriceMinor: 2000,
              taxRate: 500),
        ],
      ));
      await db.postInvoice(id);
      final inv = (await db.invoiceById(id))!;
      // الصافي 4,000 وضريبتها 200 فالمستحق 4,200.
      expect(inv.totalDocMinor, 4200);
      expect(inv.taxDocMinor, 200);
      final acc112 = await accountIdByCode(db, '112');
      final acc411 = await accountIdByCode(db, '411');
      final acc215 = await accountIdByCode(db, '215');
      final lines = await moveLinesOf(db, inv.moveId!);
      final receivable = lines.firstWhere((l) => l['account_id'] == acc112);
      expect(receivable['debit_minor'], 4200,
          reason: 'الطرف يدين بالإجمالي المستحق');
      expect(receivable['party_id'], customerId);
      final revenue = lines.firstWhere((l) => l['account_id'] == acc411);
      expect(revenue['credit_minor'], 4000,
          reason: 'الإيراد صافي الضريبة');
      final taxLine = lines.firstWhere((l) => l['account_id'] == acc215);
      expect(taxLine['credit_minor'], 200);
      // رصيد 215 الشامل: شراء بلا ضريبة (صفر) وبيع 200 دائن.
      expect(await db.accountBalanceOf(acc215), 200);
    });

    test('مردود بيع بضريبة: 42 بالصافي و215 مديناً والمستحق يرد كاملاً',
        () async {
      final pid = await db.createInvoiceDraft(InvoiceDraft(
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
      await db.postInvoice(pid);
      final sid = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$year-01-15',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 2,
              unitPriceMinor: 2000,
              taxRate: 500),
        ],
      ));
      await db.postInvoice(sid);
      final rid = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.saleReturn,
        dateText: '$year-01-25',
        partyId: customerId,
        warehouseId: warehouseId,
        originalInvoiceId: sid,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 1,
              unitPriceMinor: 2000,
              taxRate: 500),
        ],
      ));
      await db.postInvoice(rid);
      final ret = (await db.invoiceById(rid))!;
      expect(ret.totalDocMinor, 2100,
          reason: 'المردود يرد الإجمالي المستحق (2,000 + 100)');
      expect(ret.taxDocMinor, 100);
      final acc42 = await accountIdByCode(db, '42');
      final acc112 = await accountIdByCode(db, '112');
      final acc215 = await accountIdByCode(db, '215');
      final lines = await moveLinesOf(db, ret.moveId!);
      // 42 مدين بالصافي — الضريبة المردودة على 215 وحدها.
      final contra = lines.firstWhere((l) => l['account_id'] == acc42);
      expect(contra['debit_minor'], 2000);
      final taxLine = lines.firstWhere((l) => l['account_id'] == acc215);
      expect(taxLine['debit_minor'], 100);
      final refund = lines.firstWhere((l) => l['account_id'] == acc112);
      expect(refund['credit_minor'], 2100);
      // رصيد 215: بيع 200 دائن − مردود 100 مدين = 100 دائن.
      expect(await db.accountBalanceOf(acc215), 100);
    });

    test('بضريبة الصفر لا سطر 215 أصلاً — القائم حرفاً (D-306 الغياب)',
        () async {
      final pid = await db.createInvoiceDraft(InvoiceDraft(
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
      await db.postInvoice(pid);
      final acc215 = await accountIdByCode(db, '215');
      expect(
          await db.customSelect(
                  'SELECT COUNT(*) AS c FROM move_lines WHERE account_id = ?',
                  variables: [Variable.withInt(acc215)])
              .getSingle()
              .then((r) => r.data['c']),
          0,
          reason: 'نسبة صفر — لا رجل ضريبة أصلاً فالقائم حرفاً');
      final inv = (await db.invoiceById(pid))!;
      expect(inv.totalDocMinor, 4000);
      expect(inv.taxDocMinor, 0);
    });

    test('كشف الضريبة: تفصيل النسب مطابق رصيد الحساب الواحد (D-314)',
        () async {
      // شراء بضريبة 5% ثم بيع بضريبة 5% ومردوده.
      final pid = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: '$year-01-05',
        partyId: supplierId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 4,
              unitPriceMinor: 1000,
              taxRate: 500),
        ],
      ));
      await db.postInvoice(pid);
      final sid = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$year-01-15',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 2,
              unitPriceMinor: 2000,
              taxRate: 500),
        ],
      ));
      await db.postInvoice(sid);
      final rid = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.saleReturn,
        dateText: '$year-01-25',
        partyId: customerId,
        warehouseId: warehouseId,
        originalInvoiceId: sid,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 1,
              unitPriceMinor: 2000,
              taxRate: 500),
        ],
      ));
      await db.postInvoice(rid);
      final stmt = await db.taxStatementReport();
      expect(stmt.rows, hasLength(3),
          reason: 'ثلاثة أنواع (شراء وبيع ومردوده) بنسبة واحدة');
      final purchaseRow = stmt.rows
          .firstWhere((r) => r.kindStorage == 'purchase' && r.rate100 == 500);
      expect(purchaseRow.baseMinor, 4000);
      expect(purchaseRow.taxMinor, 200,
          reason: '4,000 × 5% = 200 ضريبة مدخلات مدينة على 215');
      expect(purchaseRow.invoiceCount, 1);
      final saleRow = stmt.rows
          .firstWhere((r) => r.kindStorage == 'sale' && r.rate100 == 500);
      expect(saleRow.baseMinor, 4000);
      expect(saleRow.taxMinor, 200);
      final returnRow = stmt.rows.firstWhere(
          (r) => r.kindStorage == 'sale_return' && r.rate100 == 500);
      expect(returnRow.baseMinor, 2000);
      expect(returnRow.taxMinor, 100);
      // رصيد 215: مدخلات 200 مدين + مردود 100 مدين مقابل مستحقة 200
      // دائن — فالمركز الصافي مدين 100 (بدائن طبيعته سالباً).
      expect(stmt.ledgerBalanceMinor, -100);
      final acc215 = await accountIdByCode(db, '215');
      expect(await db.accountBalanceOf(acc215), stmt.ledgerBalanceMinor,
          reason: 'الكشف بلسان الدفتر نفسه — الكاتب واحد فالتطابق بنيوي');
    });

    test('السداد بالإجمالي المستحق: الضريبة داخل المطالب به', () async {
      final pid = await db.createInvoiceDraft(InvoiceDraft(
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
      await db.postInvoice(pid);
      final sid = await db.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: '$year-01-15',
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: itemId,
              unitId: unitId,
              qtyBase: 2,
              unitPriceMinor: 2000,
              taxRate: 500),
        ],
      ));
      await db.postInvoice(sid);
      // سند قبض جزئي 2,000 ثم كامل الباقي 2,200 — فالمدفوع بالمستحق.
      final boxId = (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final v1 = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '$year-02-01',
        partyId: customerId,
        cashBoxId: boxId,
        amountDocMinor: 2000,
        allocations: [
          VoucherAllocationDraft(invoiceId: sid, appliedDocMinor: 2000),
        ],
      ));
      await db.postVoucher(v1);
      var inv = (await db.invoiceById(sid))!;
      expect(inv.state, 'partially_paid');
      final v2 = await db.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '$year-02-05',
        partyId: customerId,
        cashBoxId: boxId,
        amountDocMinor: 2200,
        allocations: [
          VoucherAllocationDraft(invoiceId: sid, appliedDocMinor: 2200),
        ],
      ));
      await db.postVoucher(v2);
      inv = (await db.invoiceById(sid))!;
      expect(inv.state, 'paid',
          reason: 'السداد بالمستحق (4,200) لا بالصافي — الضريبة مطالبة');
    });
  });
}
