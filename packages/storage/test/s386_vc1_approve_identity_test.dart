import 'dart:convert';

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

/// س386 — الدفعة الآلية للصلاحيات 3/4، بند VC-1: اعتماد التحصيل
/// المعلق كان بلا هوية (approveHeldVoucher بلا مستخدم) والواجهة لا
/// تقارن مقدّم التحصيل بمعتمده.
///
/// المنجز: الاعتماد صار بهوية المعتمِد كأخيه الرفض — حدث posted
/// بلقطة السند وبهويته معاً (by_user_*)، وصف القائمة يحمل مقدّم
/// التقديم (submitterUserId) فتقارن به الواجهة وجهياً — ومنع
/// الاعتماد الذاتي محروس بالمحرك من قبل (ن-28/س332: «المانح لا
/// يعتمد تحصيله هو»). وعمود user_id بحركات الصندوق باق NULL بعرف
/// المحرك المورد بخمسة مواضعه (قيد أجنبي) — مقر الهوية الحدث.
///
/// الاختبارات أمام التنفيذ أحمرُ عمداً (التوقيع بلا هوية أصلاً
/// فتعطل الترجمة) ثم خضرتها بالإصلاح.
void main() {
  late DiqqahDatabase db;
  var loginSeq = 0;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  /// مستخدم بدور قائم بصيغة معلومة وجلسته — نمط س332.
  Future<int> seedUserWithRole(String roleName, String stored) async {
    await db.setCurrentUserId(null);
    await db.customStatement(
        'UPDATE roles SET permissions = ? WHERE name = ?',
        [stored, roleName]);
    final roleId = (await db.customSelect(
      'SELECT id FROM roles WHERE name = ?',
      variables: [Variable.withString(roleName)],
    ).getSingle()).data['id'] as int;
    loginSeq++;
    final userId = await db.createUser(
      name: 'مستخدم $roleName',
      login: 'user-$roleName-$loginSeq',
      passwordHash: 'salt:hash',
    );
    await db.updateUserRole(userId, roleId);
    await db.setCurrentUserId(userId);
    return userId;
  }

  /// تحصيل معلق بيد المندوب الحالي — أرضية كل اختبارات البند.
  Future<int> seedHeldReceipt({int amount = 15000}) async {
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final customerId = await db.insertParty(
        number: '0001', name: 'عميل', kind: 'customer', defaultCurrencyId: 1);
    final year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String;
    final repId = await db.currentUserId();
    return db.createHeldVoucher(
      VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '$year-03-16',
        partyId: customerId,
        cashBoxId: boxId,
        amountDocMinor: amount,
      ),
      userId: repId!,
      userName: 'مندوب',
      roleName: 'مندوب',
    );
  }

  test('س386 VC-1-أ: الاعتماد بهويته — الحدث بلقطة السند وصاحبه '
      'معاً، وعمود الحركة بعرف المحرك', () async {
    await seedUserWithRole('مندوب',
        'parties,invoices,vouchers,vouchers.hold_receipts');
    final heldId = await seedHeldReceipt();

    // محاسب صاحب بوابة الاعتماد يعتمد بهويته الصادقة.
    final accId = await seedUserWithRole('محاسب',
        'parties,vouchers,ledger,vouchers.approve_receipts');
    await db.approveHeldVoucher(
      heldId,
      userId: accId,
      userName: 'محاسب القيد',
      roleName: 'محاسب',
    );

    final posted = await db.voucherById(heldId);
    expect(posted!.state, 'posted');

    // حدث posted: عمود الهوية صاحب الاعتماد والحمولة بهويته مع اللقطة.
    final event = await db.customSelect(
      "SELECT payload, user_id FROM events "
      "WHERE entity_type = 'voucher' AND entity_id = ? "
      "AND action = 'posted' ORDER BY id DESC LIMIT 1",
      variables: [Variable.withInt(heldId)],
    ).getSingle();
    expect(event.data['user_id'], accId,
        reason: 'VC-1: عمود الهوية بصاحب الاعتماد لا NULL');
    final payload = jsonDecode(
        await db.openLogText(event.data['payload'] as String))
        as Map<String, dynamic>;
    expect(payload['by_user_id'], accId);
    expect(payload['by_user_name'], 'محاسب القيد');
    expect(payload['by_role_name'], 'محاسب');
    // اللقطة الكاملة باقية مع الهوية — لا استبدال بل إضافة.
    expect(payload.containsKey('state'), isTrue,
        reason: 'لقطة السند باقية بحمولة الحدث');
    expect(payload['state'], 'posted');

    // عمود user_id بحركة الصندوق باق NULL بعرف المحرك الموحد بخمسة
    // مواضعه (قيد أجنبي على مستخدمين حقيقيين) — مقر هوية المعتمِد
    // الحدث ذاته الذي فُحص أعلاه (س386/VC-1).
    final movement = await db.customSelect(
      "SELECT user_id FROM cash_movements "
      "WHERE ref_doc_type = 'voucher' AND ref_doc_id = ?",
      variables: [Variable.withInt(heldId)],
    ).getSingle();
    expect(movement.data['user_id'], isNull,
        reason: 'عمود الحركة بعرف المحرك الموحد — الأثر بالحدث');
  });

  test('س386 VC-1-ب: صف القائمة يحمل مقدّم التقديم — والمباشر بلا '
      'مقدّم صادقاً null', () async {
    await seedUserWithRole('مندوب',
        'parties,invoices,vouchers,vouchers.hold_receipts');
    final repId = await db.currentUserId();
    await seedHeldReceipt();

    final held = await db.vouchersListReport(stateFilter: 'held');
    expect(held, hasLength(1));
    expect(held.single.submitterUserId, repId,
        reason: 'VC-1: الواجهة تقارن المقدّم بمعتمده وجهياً');

    // سند مباشر (لا تقديم معلق به) — مقدّمه null صادقاً لا مخترعاً.
    await db.setCurrentUserId(null);
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final customerId = await db.insertParty(
        number: '0002', name: 'عميل ثانٍ', kind: 'customer',
        defaultCurrencyId: 1);
    final year = (await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String;
    final directId = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: '$year-03-17',
      partyId: customerId,
      cashBoxId: boxId,
      amountDocMinor: 7000,
    ));
    await db.postVoucher(directId);
    final posted = await db.vouchersListReport(stateFilter: 'posted');
    final directRow = posted.firstWhere((r) => r.id == directId);
    expect(directRow.submitterUserId, isNull,
        reason: 'لا تقديم معلق به فلا مقدّم — قراءة صادقة');
  });

  test('س386 VC-1-ج: منع الاعتماد الذاتي باقٍ محركاً — والتقديم '
      'بحدثه هو الحكم', () async {
    // مندوب يحمل البوابتين معاً (فصل الأيدي بقاعدة ن-28).
    final bothId = await seedUserWithRole('مندوب',
        'parties,invoices,vouchers,vouchers.hold_receipts,'
        'vouchers.approve_receipts');
    final heldId = await seedHeldReceipt();
    await expectLater(
      db.approveHeldVoucher(
        heldId,
        userId: bothId,
        userName: 'مندوب',
        roleName: 'مندوب',
      ),
      throwsA(isA<StateError>().having(
          (e) => '$e', 'message', contains('المانح لا يعتمد'))),
      reason: 'VC-1: القرار الملازم باقٍ — والهوية الجديدة لا تفتح بابه',
    );
  });
}
