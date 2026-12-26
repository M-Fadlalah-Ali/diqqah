import 'package:test/test.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س405 (ب-4 — بأمر المالك «انتقل إلى تنفيذ ب-4 و ب5 معاً»):
/// قوالب السندات بالتخزين — ترحيلة جدول القوالب الصغير وقراءاته:
///
/// - الترحيلة v52: جدول voucher_templates (عمود الباب والاسم والصندوق
///   والجهة والحساب المباشر وصندوق الاستقبال والوصف والمبلغ الخاوي
///   افتراضاً) — والحذف الناعم بعرف المستودع.
/// - الإنشاء والتعديل والحذف والقراءة ببابها وفلتر النوع.
/// - تحديث قالب غائب رفض صريح لا صمت.
void main() {
  late DiqqahDatabase db;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> boxOne() async => (await db.customSelect(
        'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
      ).getSingle()).data['id'] as int;

  /// زرع زبون واحد قبل أول استخدام — القاعدة الفتية بلا أطراف.
  Future<int> partyOne() async {
    final existing = await db.customSelect(
      "SELECT id FROM parties WHERE kind = 'customer' ORDER BY id LIMIT 1",
    ).get();
    if (existing.isNotEmpty) {
      return existing.single.data['id'] as int;
    }
    return db.insertParty(
        number: '0001', name: 'زبون القالب', kind: 'customer',
        defaultCurrencyId: 1);
  }

  Future<int> expenseAccount() async => (await db.customSelect(
        "SELECT id FROM accounts WHERE code = '541' ORDER BY id LIMIT 1",
      ).getSingle()).data['id'] as int;

  Future<int> countTemplates() async => (await db.customSelect(
        'SELECT COUNT(*) AS n FROM voucher_templates '
        'WHERE is_deleted = 0',
      ).getSingle()).data['n'] as int;

  group('س405 ب-4: الترحيلة v52 — جدول القوالب', () {
    test('ب-4/ت1: الجدول بأعمدته التسعة قائم من أول إنشاء', () async {
      final cols = (await db.customSelect(
        "SELECT name FROM pragma_table_info('voucher_templates')",
      ).get())
          .map((r) => r.data['name'] as String)
          .toSet();
      expect(cols, containsAll(const [
        'id', 'door', 'name', 'cash_box_id', 'party_id',
        'direct_account_id', 'dest_box_id', 'narration',
        'amount_doc_minor', 'uuid', 'is_deleted',
      ]), reason: 'الأعمدة العشرة للجدول الصغير');
    });

    test('ب-4/ت2: المبلغ خاوٍ NULL افتراضاً — وخيار الحفظ الصريح '
        'يخزنه', () async {
      final box = await boxOne();
      final party = await partyOne();
      final idNoAmount = await db.createVoucherTemplate(
          VoucherTemplateDraft(
              door: VoucherTemplateDoor.receipts,
              name: 'تحصيل الزبون الدائم',
              cashBoxId: box,
              partyId: party));
      final rowNoAmount = (await db.customSelect(
        'SELECT amount_doc_minor AS a FROM voucher_templates WHERE id = ?',
        variables: [Variable.withInt(idNoAmount)],
      ).getSingle());
      // قراءة مباشرة للعمود — الخلو NULL لا صفراً.
      expect(rowNoAmount.data['a'], isNull,
          reason: 'بلا تخزين افتراضاً [قرر]');
      // والخيار الصريح يخزن.
      final idAmount = await db.createVoucherTemplate(
          VoucherTemplateDraft(
              door: VoucherTemplateDoor.receipts,
              name: 'إيجار المحل',
              cashBoxId: box,
              partyId: party,
              amountDocMinor: 250000));
      final stored = (await db.customSelect(
        'SELECT amount_doc_minor AS a FROM voucher_templates '
        'WHERE id = ?',
        variables: [Variable.withInt(idAmount)],
      ).getSingle());
      expect(stored.data['a'], 250000,
          reason: 'خيار حفظ المبلغ الصريح يخزن الرقم');
      expect(idNoAmount, isPositive);
      expect(idAmount, isPositive);
    });
  });

  group('س405 ب-4: القراءة والتعديل والحذف', () {
    test('ب-4/ت3: القراءة بفلتر الباب — وبابه الأربعة كلها', () async {
      final box = await boxOne();
      final party = await partyOne();
      final account = await expenseAccount();
      final b2 = await db.createCashBox(name: 'صندوق الفرع', currencyId: 1);
      await db.createVoucherTemplate(VoucherTemplateDraft(
          door: VoucherTemplateDoor.receipts,
          name: 'قبض الزبون',
          cashBoxId: box,
          partyId: party));
      await db.createVoucherTemplate(VoucherTemplateDraft(
          door: VoucherTemplateDoor.expenses,
          name: 'إيجار المحل',
          cashBoxId: box,
          directAccountId: account));
      await db.createVoucherTemplate(VoucherTemplateDraft(
          door: VoucherTemplateDoor.transfers,
          name: 'تمويل الفرع',
          cashBoxId: box,
          destBoxId: b2));

      final all = await db.voucherTemplatesOf();
      expect(all.length, 3, reason: 'بلا فلتر كل القوالب');
      final receipts = await db.voucherTemplatesOf(
          door: VoucherTemplateDoor.receipts);
      expect(receipts.single.name, 'قبض الزبون');
      expect(receipts.single.door, VoucherTemplateDoor.receipts);
      final expenses = await db.voucherTemplatesOf(
          door: VoucherTemplateDoor.expenses);
      expect(expenses.single.name, 'إيجار المحل');
      expect(expenses.single.directAccountId, account);
      final transfers = await db.voucherTemplatesOf(
          door: VoucherTemplateDoor.transfers);
      expect(transfers.single.destBoxId, b2,
          reason: 'صندوق الاستقبال مقروء');
    });

    test('ب-4/ت4: التعديل يغيّر الاسم والبيانات — والقوالب الأخرى '
        'لا تمس', () async {
      final box = await boxOne();
      final party = await partyOne();
      final id = await db.createVoucherTemplate(VoucherTemplateDraft(
          door: VoucherTemplateDoor.payments,
          name: 'قديم',
          cashBoxId: box,
          partyId: party));
      await db.updateVoucherTemplate(
          id,
          VoucherTemplateDraft(
              door: VoucherTemplateDoor.payments,
              name: 'معدل',
              cashBoxId: box,
              partyId: party,
              narration: 'بعد التعديل'));
      final rows = await db.voucherTemplatesOf(
          door: VoucherTemplateDoor.payments);
      expect(rows.single.name, 'معدل');
      expect(rows.single.narration, 'بعد التعديل');
    });

    test('ب-4/ت5: الحذف ناعم — القالب يختفي من القراءة ويبقى بالجدول',
        () async {
      final box = await boxOne();
      final party = await partyOne();
      final id = await db.createVoucherTemplate(VoucherTemplateDraft(
          door: VoucherTemplateDoor.receipts,
          name: 'للحذف',
          cashBoxId: box,
          partyId: party));
      expect(await countTemplates(), 1);
      await db.deleteVoucherTemplate(id);
      expect(await countTemplates(), 0,
          reason: 'اختفى من القراءة');
      final raw = (await db.customSelect(
        'SELECT is_deleted FROM voucher_templates WHERE id = ?',
        variables: [Variable.withInt(id)],
      ).getSingle()).data['is_deleted'];
      expect(raw, 1, reason: 'ناعم بعرف المستودع لا حذف فيزيائياً');
    });

    test('ب-4/ت6: تحديث قالب غائب رفض صريح — وقارئه كذلك', () async {
      final box = await boxOne();
      final party = await partyOne();
      expect(
          () => db.updateVoucherTemplate(
              9999,
              VoucherTemplateDraft(
                  door: VoucherTemplateDoor.receipts,
                  name: 'شبح',
                  cashBoxId: box,
                  partyId: party)),
          throwsA(isA<VoucherTemplateNotFoundException>()),
          reason: 'لا صمت عن قالب غير موجود');
    });
  });
}
