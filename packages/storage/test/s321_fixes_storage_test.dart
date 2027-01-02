// اختبارات س321 التخزينية (موجة «أولاً» من تصحيحات المراجعة المستقلة
// الموحدة v2.00 — عرف بوابات المستشار: اختبار فشل أولاً ثم إصلاح):
//   - ن-01 (حرجة): أرصدة الإقفال السنوي `_yearCloseBalancesUntil` كانت
//     تجمع أسطر المسودات والمؤرخ خارج النطاق والمحذوف ناعماً لأن شرطي
//     `m.state='posted'` و`m.date_text <= ?` واقعان داخل ON لـ LEFT
//     JOIN إلى moves فلا يرشّحان شيئاً — الافتتاحية كانت تحمل أرصدة
//     وهمية صامتة. البوابة هنا: المرحّل الصافي حصراً (posted + غير
//     محذوف + داخل النطاق) في المعاينة وفي أثر الإقفال كله.
//   - ن-04 (عالية): applyRestore كانت تحذف القاعدة الحية قبل نسخ
//     البديلة — فشل المنتصف (تلف/فقدان ملف النسخة بين التحقق
//     والاستبدال) يُسقط التطبيق لأول تشغيل بلا قاعدة. البوابة هنا:
//     البديل يُجهَّز أولاً ففشل النسخ يترك الحية كما كانت.
import 'dart:io';

import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:path/path.dart' as p;

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

import 'test_dirs_s496.dart';

void main() {
  late DiqqahDatabase db;
  late int yearId;
  late String yearName;
  late int nextYear;
  late int generalJournalId;
  late int cashAccount;
  late int revenueAccount;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    final yearRows = await db
        .customSelect('SELECT id, name FROM fiscal_years')
        .getSingle();
    yearId = yearRows.data['id'] as int;
    yearName = yearRows.data['name'] as String;
    nextYear = int.parse(yearName) + 1;
    generalJournalId = (await db.customSelect(
      "SELECT id FROM journals WHERE code = 'general'",
    ).getSingle()).data['id'] as int;

    Future<int> accountByCode(String code) async => (await db.customSelect(
      'SELECT id FROM accounts WHERE code = ?',
      variables: [Variable.withString(code)],
    ).getSingle()).data['id'] as int;

    cashAccount = await accountByCode('1111');
    revenueAccount = await accountByCode('411');
  });

  tearDown(() => db.close);

  /// قيد يدوي مرحّل: صندوق مدين / إيراد دائن.
  Future<void> postIncomeMove(int amount, String date) async {
    final draftId = await db.createMoveDraft(
      journalId: generalJournalId,
      dateText: date,
      narration: 'إيراد نقدي $amount',
      lines: [
        MoveLineDraft(accountId: cashAccount, debitMinor: amount),
        MoveLineDraft(accountId: revenueAccount, creditMinor: amount),
      ],
    );
    await db.postMove(draftId);
  }

  group('ن-01: أرصدة الإقفال السنوي من المرحّل الصافي حصراً', () {
    test('البوابة — المسودة لا تعبر الإقفال: مرحّل 100,000 + مسودة '
        '50,000 = نتيجة 100,000 لا 150,000', () async {
      await postIncomeMove(100000, '$yearName-06-10');
      // مسودة بقيت مسودة: لا ترحيل.
      await db.createMoveDraft(
        journalId: generalJournalId,
        dateText: '$yearName-06-15',
        narration: 'مسودة يجب ألا تدخل أرصدة الإقفال',
        lines: [
          MoveLineDraft(accountId: cashAccount, debitMinor: 50000),
          MoveLineDraft(accountId: revenueAccount, creditMinor: 50000),
        ],
      );

      final preview = await db.fiscalYearClosePreview(yearId);
      expect(preview.plan.incomeTotalMinor, 100000,
          reason: 'المسودة ليست قيداً مرحّلاً فلا تدخل أرصدة السنة');
      expect(preview.plan.netResultMinor, 100000);
    });

    test('المؤرخ خارج نطاق السنة (مرحّل بالسنة التالية) لا يدخل أرصدتها',
        () async {
      await postIncomeMove(100000, '$yearName-06-10');
      // بذر سنة تالية وفترة يناير مفتوحة (نمط بذر الإقفال نفسه).
      await db.customStatement(
          "INSERT INTO fiscal_years (name, start_date_text, end_date_text, "
          "state, uuid, created_at, updated_at) VALUES "
          "('$nextYear', '$nextYear-01-01', '$nextYear-12-31', 'open', "
          "'seed-$nextYear', 0, 0)");
      await db.customStatement(
          "INSERT INTO periods (fiscal_year_id, start_date_text, "
          "end_date_text, state, uuid, created_at, updated_at) VALUES "
          "((SELECT id FROM fiscal_years WHERE name = '$nextYear'), "
          "'$nextYear-01-01', '$nextYear-01-31', 'open', "
          "'seed-$nextYear-01', 0, 0)");
      await postIncomeMove(7000, '$nextYear-01-10');

      final preview = await db.fiscalYearClosePreview(yearId);
      expect(preview.plan.incomeTotalMinor, 100000,
          reason: 'قيد السنة التالية خارج نطاق أرصدة سنة $yearName');
    });

    test('القيد المرحّل المبطَل ناعماً (is_deleted) لا يدخل الأرصدة',
        () async {
      await postIncomeMove(100000, '$yearName-06-10');
      final draftId = await db.createMoveDraft(
        journalId: generalJournalId,
        dateText: '$yearName-07-01',
        narration: 'قيد سيُبطَل ناعماً',
        lines: [
          MoveLineDraft(accountId: cashAccount, debitMinor: 3000),
          MoveLineDraft(accountId: revenueAccount, creditMinor: 3000),
        ],
      );
      await db.postMove(draftId);
      // إبطال ناعم على رأس القيد (حارس التجميد يسمح بعمود is_deleted —
      // لا يدخل قائمة أعمدة التجميد DQ-0103).
      await db.customStatement(
        'UPDATE moves SET is_deleted = 1 WHERE id = ?',
        [draftId],
      );
      final movedId = (await db.customSelect(
        'SELECT id FROM moves WHERE is_deleted = 1',
      ).getSingle()).data['id'] as int;
      expect(movedId, draftId);

      final preview = await db.fiscalYearClosePreview(yearId);
      expect(preview.plan.incomeTotalMinor, 100000,
          reason: 'القيد المبطَل ناعماً ليس جزءاً من الدفتر الحي');
    });

    test('الإقفال الفعلي يحمل الافتتاحيةَ المرحّل الصافي حصراً — '
        'والمسودة تبقى مسودة بعد الإقفال', () async {
      await postIncomeMove(100000, '$yearName-06-10');
      await db.createMoveDraft(
        journalId: generalJournalId,
        dateText: '$yearName-06-15',
        narration: 'مسودة تعبر الإقفال خطأً',
        lines: [
          MoveLineDraft(accountId: cashAccount, debitMinor: 50000),
          MoveLineDraft(accountId: revenueAccount, creditMinor: 50000),
        ],
      );
      final periods = await db.ledgerPeriods();
      for (final period in periods) {
        await db.closePeriod(period.id, draftsConfirmed: true);
      }
      final result = await db.fiscalYearClose(yearId);
      expect(result.netResultMinor, 100000,
          reason: 'نتيجة السنة من المرحّل حصراً — لا من المسودة');

      // الافتتاحية: 1111 مدين 100,000 و331 دائن 100,000 لا غير.
      final openingLines = await db.customSelect(
        'SELECT a.code AS code, l.debit_minor AS d, l.credit_minor AS c '
        'FROM move_lines l JOIN moves m ON m.id = l.move_id '
        'JOIN accounts a ON a.id = l.account_id '
        'WHERE m.id = ? ORDER BY a.code',
        variables: [Variable.withInt(result.openingMoveId!)],
      ).get();
      final byCode = {
        for (final r in openingLines)
          r.data['code'] as String: (
            r.data['d'] as int,
            r.data['c'] as int,
          ),
      };
      expect(byCode['1111'], (100000, 0),
          reason: 'الافتتاحية تحمل رصيد المرحّل الصافي');
      expect(byCode['331'], (0, 100000));
      expect(byCode.containsKey('411'), isFalse,
          reason: 'الإيراد صُفّر بالكامل في الافتتاحية');

      // والميزان بعد الإقفال متوازن حرفاً.
      final (td, tc) = await db.trialBalanceTotalsOf();
      expect(td, tc);
    });
  });

  group('ن-04: الاستعادة تمس القاعدة الحية بعد تجهيز البديل فقط', () {
    test('البوابة — فشل نسخ البديل يترك القاعدة الحية سليمة', () async {
      final tempDir =
          Directory.systemTemp.createTempSync('diqqah_s321_n04_');
      addTearDown(() => deleteTempDirWithRetry(tempDir));
      final livePath = p.join(tempDir.path, 'live.db');

      // قاعدة حية بمحتوى مميز.
      final live = DiqqahDatabase(filePath: livePath);
      await live.insertUnit(name: 'وحدة حية');
      await live.close();

      // ملف نسخة صريح (قاعدة ثانية مختلفة المحتوى).
      final sourcePath = p.join(tempDir.path, 'source.db');
      final source = DiqqahDatabase(filePath: sourcePath);
      await source.insertUnit(name: 'وحدة النسخة');
      await source.close();
      final backupPath = p.join(tempDir.path, 'backup.db');
      File(sourcePath).copySync(backupPath);

      // المرشّح يمر التحقق كاملاً (فحص قبل أي لمس للحي — F-013).
      final candidate = await prepareRestore(
        backupPath,
        appSchemaVersion: DiqqahDatabase.schemaVersionValue,
      );

      // فتح الحية ثم فقدان ملف البديل بين التحقق والاستبدال —
      // محاكاة فشل المنتصف (ملف حُذف/تلف بعد اجتياز الفحص).
      final liveOpen = DiqqahDatabase(filePath: livePath);
      await liveOpen.insertUnit(name: 'عمل بعد التحقق');
      File(candidate.plainPath).deleteSync();

      await expectLater(
        applyRestore(
          db: liveOpen,
          candidate: candidate,
          currentDbPath: livePath,
        ),
        throwsA(anything),
        reason: 'البديل مفقود فالاستعادة تفشل',
      );

      // البوابة: القاعدة الحية باقية مكانها — لا حذف قبل التجهيز.
      expect(File(livePath).existsSync(), isTrue,
          reason: 'ن-04: الحذف قبل النسخ يُسقط التطبيق لأول إقلاس');

      // وتُفتح كما كانت بمحتواها (بما فيه ما بعد التحقق).
      final reopened = DiqqahDatabase(filePath: livePath);
      addTearDown(reopened.close);
      final units = await reopened.select(reopened.units).get();
      expect(units.map((u) => u.name), containsAll(['وحدة حية', 'عمل بعد التحقق']));
    });
  });

  group('ن-02: أعمار الذمم تحتسب تغطية السند المعلق (held)', () {
    test('البوابة — تحصيل معلق بمطابقة يخفض المفتوح في الأعمار '
        '(محرك المصالحة ذاته: posted+held)', () async {
      final db2 = DiqqahDatabase.inMemory();
      addTearDown(db2.close);
      final yearName = (await db2
              .customSelect('SELECT name FROM fiscal_years')
              .getSingle())
          .data['name'] as String;
      final date = '$yearName-03-15';
      final unitId = await db2.insertUnit(name: 'قطعة');
      final oilId = await db2.insertItem(
          sku: 'Z-100',
          name: 'زيت محلي',
          kind: 'good',
          baseUnitId: unitId,
          purchasePriceMinor: 25000,
          salePriceMinor: 15000,
          priceCurrencyId: 1);
      final customerId = await db2.insertParty(
          number: '0001', name: 'عميل الأمل', kind: 'customer',
          defaultCurrencyId: 1);
      final boxId = (await db2.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final warehouseId = (await db2.customSelect(
        'SELECT id FROM warehouses ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;
      final capitalId = (await db2.customSelect(
        "SELECT id FROM accounts WHERE code = '311'",
      ).getSingle()).data['id'] as int;

      // ضخ رأس مال 500,000.
      final capitalVoucher = await db2.createVoucherDraft(VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: date,
        directAccountId: capitalId,
        cashBoxId: boxId,
        amountDocMinor: 500000,
      ));
      await db2.postVoucher(capitalVoucher);

      // شراء آجل 10×10,000 = 100,000 (مخزون للبيع + ذمة مورد مقابلة).
      final purchaseId = await db2.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.purchase,
        dateText: date,
        partyId: (await db2.insertParty(
            number: '0002', name: 'مورد الشرق', kind: 'supplier',
            defaultCurrencyId: 1)),
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: oilId, unitId: unitId, qtyBase: 10, unitPriceMinor: 10000),
        ],
      ));
      await db2.postInvoice(purchaseId);

      // بيع آجل 6×15,000 = 90,000 — ذمة مدينة مفتوحة.
      final saleId = await db2.createInvoiceDraft(InvoiceDraft(
        kind: InvoiceKind.sale,
        dateText: date,
        partyId: customerId,
        warehouseId: warehouseId,
        lines: [
          InvoiceLineDraft(
              itemId: oilId, unitId: unitId, qtyBase: 6, unitPriceMinor: 15000),
        ],
      ));
      await db2.postInvoice(saleId);

      // تحصيل معلق 40,000 بمطابقة على فاتورة البيع — عهدة المندوب
      // (س104: المعلق يحجز ذمة الفاتورة كمثل المرحّل).
      await db2.createHeldVoucher(
        VoucherDraft(
          kind: VoucherKind.receipt,
          dateText: date,
          partyId: customerId,
          cashBoxId: boxId,
          amountDocMinor: 40000,
          allocations: [
            VoucherAllocationDraft(invoiceId: saleId, appliedDocMinor: 40000),
          ],
        ),
        userId: 1,
        userName: 'المالك',
        roleName: 'admin',
      );

      final report = await db2.agingReport(thresholds: [30, 60, 90, 120]);
      // مدينة أولاً (D-130): العميل ثم المورد.
      expect(report.parties, hasLength(2));
      final customer = report.parties.first;
      final supplier = report.parties.last;
      expect(customer.theyOweUs, isTrue);
      expect(supplier.theyOweUs, isFalse);
      // 90,000 − 40,000 تغطية المعلق = 50,000 (الأصل: 90,000 كاملة).
      expect(customer.invoices.single.remainingDocMinor, 50000,
          reason: 'ن-02: المعلق يحجز الذمة — الأعمار كانت تبالغ بها');
      expect(customer.totalMinor, 50000);
      // والمورد كاملة 100,000 لم يمسها التغيير.
      expect(supplier.totalMinor, 100000);
      expect(report.totalMinor, 150000);
    });
  });
}
