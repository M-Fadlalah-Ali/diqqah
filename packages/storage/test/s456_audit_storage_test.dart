import 'package:test/test.dart';

import 'frozen_year.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

/// اختبارات س456 (سجل التدقيق — الوحدة السابعة من موجة الوحدات):
/// محرك عارض الأحداث — الأحداث الإلحاقية بالأحدث أولاً وحمولات
/// الوحدات الجديدة (الأصل والاستحقاق) مختومة تُفتح للعرض.
void main() {
  late DiqqahDatabase db;

  setUp(() async {
    db = DiqqahDatabase.inMemory();
    // س484: شراء الأصل وشهر الاستحقاق بتاريخين ثابتين (يناير/كانون
    // الأول) لا يقعان مستقبلاً في أوائل السنة فتُضاف سنة 2026 بفتراتها
    // وتصير أرضية الملف (درس رأس السنة).
    await ensureFrozenYear(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('العارض: يقرأ الأحدث أولاً ويفتح الحمولة المختومة للعرض',
      () async {
    // قاعدة جديدة بلا عمل — السجل فارغ صدقاً (يبنى بالعمل).
    expect(await db.auditEventsOf(), isEmpty);

    // عملٌ بالوحدات الجديدة: أصل فاستحقاق — فكلٌّ يسجل حدثه.
    final year = '2026'; // س484: سنة الأرضية الثابتة المضافة بالعُدة.
    final boxId = (await db.customSelect(
            'SELECT id FROM cash_boxes ORDER BY id LIMIT 1')
        .getSingle()).data['id'] as int;
    final capitalId = (await db.customSelect(
            "SELECT id FROM accounts WHERE code = '311'")
        .getSingle()).data['id'] as int;
    final v = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: '$year-01-10',
      directAccountId: capitalId,
      cashBoxId: boxId,
      amountDocMinor: 5000000000,
    ));
    await db.postVoucher(v);

    await db.createFixedAsset(FixedAssetDraft(
      name: 'سيارة تدقيق',
      purchaseDateText: '$year-01-15',
      costMinor: 100000000,
      usefulLifeMonths: 3,
      cashBoxId: boxId,
    ));
    await db.createRecurringAccrual(RecurringAccrualDraft(
      name: 'رواتب للفحص',
      expenseAccountCode: '541',
      monthText: '$year-12-01',
      amountMinor: 50000000,
    ));

    final events = await db.auditEventsOf();
    // الأحدث أولاً: الاستحقاق آخر عمل فأول صف.
    expect(events, isNotEmpty);
    expect(events.first.entityType, 'recurring_accrual',
        reason: 'س456: الأحدث أولاً');
    expect(events.first.action, 'created');
    // القائمة بلا فك تشفير (درس س456) — المقطع مختوم كما خُزّن
    // ببادئة الغلاف الدالة على الختم.
    expect(events.first.payloadExcerpt, startsWith('dq3log1:'),
        reason: 'س456: القائمة تعرض المقطع المختوم كما خُزّن');
    // الفتح عند المسّ حصراً: auOpenEventPayload يفتح لسانها.
    final opened = await db.openAuditEventPayload(events.first);
    expect(opened, contains('رواتب للفحص'),
        reason: 'س456: الحمولة المختومة تُفتح عند المسّ للعرض');
    // وحدث الأصل موجود كذلك بحمولته المفتوحة عند المسّ.
    final assetEvent = events.firstWhere(
        (e) => e.entityType == 'fixed_asset' && e.action == 'created');
    expect(await db.openAuditEventPayload(assetEvent),
        contains('سيارة تدقيق'));
    // وحد الدفع حاضر (سند القبض سجل حدثه بالمسار القائم).
    expect(events.where((e) => e.entityType == 'voucher').length,
        greaterThanOrEqualTo(1));
  });

  test('القراءة صرفة: لا كتابة فوق السجل الإلحاقي أبداً', () async {
    // العارض دالة قراءة وحيدة — لا معطيات كتابة أصلاً (السجل الأثر
    // لا الأداة — عرف س408) — والبرهان: استدعاء لا يعدّ العدادات.
    final before = (await db.customSelect(
            'SELECT COUNT(*) AS n FROM events')
        .getSingle()).data['n'] as int;
    await db.auditEventsOf();
    await db.auditEventsOf(limit: 5);
    final after = (await db.customSelect(
            'SELECT COUNT(*) AS n FROM events')
        .getSingle()).data['n'] as int;
    expect(after, before, reason: 'س456: القراءة الصرفة لا تكتب شيئاً');
  });
}
