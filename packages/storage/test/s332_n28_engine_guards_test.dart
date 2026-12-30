import 'dart:io';

import 'package:drift/drift.dart' show Variable;
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';

import 'package:diqqah_domain/diqqah_domain.dart';
import 'package:diqqah_storage/diqqah_storage.dart';

/// اختبارات س332 — ن-28 من م7 قبل المزامنة (بأمر المالك «إن كان بإمكانك
/// تنفيذ كشف الصندوق والمستودع وم7 قبل المزامنة دون تعارضات مع بناء
/// النسخة 0.314 فافعل»): إنفاذ الصلاحيات صار محركياً بهوية الجلسة بعد
/// أن كان واجهياً حصراً — والبوابات بمعرّفات لا أسماء.
///
/// **الحرس المحركي**: البوابات الحساسة (السندات المعلقة وإدارة
/// المستخدمين والقيد اليدوي والاستعادة) تفحص دور مستخدم الجلسة
/// بالقاعدة ذاتها لا بالواجهة وحدها — والجلسة الخالية تمر (الجهاز
/// الواحد بيد من يمسكه — عرف 07 §0 بعينه، فالإقلاع الأول والاستعادة
/// التأسيسية والاختبارات بلا جلسة).
///
/// **بوابات بمعرّفات لا أسماء**: بوابتا القبض المعلق مفتاحان صريحان
/// على صف الدور (vouchers.hold_receipts وvouchers.approve_receipts)
/// — كانتا تُقرآن بأسماء الأدوار — والترحيلة v49 تلحق الأدوار القائمة
/// بواباتها بعقد سلوكها القديم نفسه.
///
/// كُتبت قبل التنفيذ فحالت دون الترجمة دونها (الحرس والترحيلة لم
/// يكونا موجودين) — نمط بوابات المستشار القائم.

void main() {
  late DiqqahDatabase db;
  var loginSeq = 0;

  setUp(() {
    db = DiqqahDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  /// المدير وجلسته — البذر الأول ثم إحالة الجلسة إليه.
  Future<int> seedManagerAndSession() async {
    final managerId = await db.createManager(
        name: 'المدير',
        login: 'boss',
        passwordHash: 'salt:hash');
    await db.setCurrentUserId(managerId);
    return managerId;
  }

  /// مستخدم بدور قائم (من أدوار البذر) بصيغة صلاحيات معلومة — وجلسته.
  /// التأسيس بلا جلسة (يد المدير بالواقع — الجهاز الواحد) ثم الإحالة
  /// إليه، فالإنشاء والتعيين محرسان ببوابة الجلسة.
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

  test('س332-أ: القيد اليدوي بجلسة بلا وحدة الدفتر مرفوض — وبالمدير '
      'يمر — وبلا جلسة يمر (الجهاز الواحد)', () async {
    // بلا جلسة: يمر كعرف الجهاز الواحد.
    final journalId = (await db.customSelect(
      "SELECT id FROM journals WHERE code = 'general'",
    ).getSingle()).data['id'] as int;
    final acc1111 = (await db.customSelect(
      'SELECT id FROM accounts WHERE code = ?',
      variables: [Variable.withString('1111')],
    ).getSingle()).data['id'] as int;
    final acc311 = (await db.customSelect(
      'SELECT id FROM accounts WHERE code = ?',
      variables: [Variable.withString('311')],
    ).getSingle()).data['id'] as int;
    final noSession = await db.createMoveDraft(
      journalId: journalId,
      dateText: '2026-03-15',
      lines: [
        MoveLineDraft(
            accountId: acc1111, debitMinor: 100, currencyId: 1),
        MoveLineDraft(
            accountId: acc311, creditMinor: 100, currencyId: 1),
      ],
    );
    expect(noSession, greaterThan(0));

    // جلسة المدير (النجمة): يمر.
    await seedManagerAndSession();
    final byManager = await db.createMoveDraft(
      journalId: journalId,
      dateText: '2026-03-15',
      lines: [
        MoveLineDraft(
            accountId: acc1111, debitMinor: 200, currencyId: 1),
        MoveLineDraft(
            accountId: acc311, creditMinor: 200, currencyId: 1),
      ],
    );
    expect(byManager, greaterThan(0));

    // جلسة أمين المستودع (بلا الدفتر): مرفوض برسالة الوحدة.
    await seedUserWithRole('أمين مستودع', 'items,reports');
    expect(
      () => db.createMoveDraft(
        journalId: journalId,
        dateText: '2026-03-15',
        lines: [
          MoveLineDraft(
              accountId: acc1111, debitMinor: 300, currencyId: 1),
          MoveLineDraft(
              accountId: acc311, creditMinor: 300, currencyId: 1),
        ],
      ),
      throwsA(isA<StateError>().having(
          (e) => '$e', 'message', contains('دليل الحسابات'))),
    );
  });

  test('س332-ب: إنشاء مستخدم وتعطيله ببوابة الجلسة — لا بالواجهة '
      'وحدها', () async {
    await seedManagerAndSession();
    final targetId = await db.createUser(
      name: 'وليد',
      login: 'newborn',
      passwordHash: 'salt:hash',
    );
    expect(targetId, greaterThan(0));

    // جلسة بلا بوابة users.deactivate (بائع): التعطيل مرفوض.
    await seedUserWithRole('بائع', 'parties,invoices,vouchers');
    expect(
      () => db.setUserActive(targetId, false),
      throwsA(isA<StateError>().having(
          (e) => '$e', 'message', contains('تعطيل مستخدم'))),
    );
    // وإنشاء مستخدم جديد بلا بوابة users.create كذلك مرفوض.
    expect(
      () => db.createUser(
          name: 'آخر', login: 'another', passwordHash: 'salt:hash'),
      throwsA(isA<StateError>().having(
          (e) => '$e', 'message', contains('إنشاء مستخدم'))),
    );
    // وتعديل الصلاحيات بغير وحدة الأدوار مرفوض.
    expect(
      () => db.updateRolePermissions(1, 'items'),
      throwsA(isA<StateError>().having(
          (e) => '$e', 'message', contains('الصلاحيات'))),
    );

    // بالمدير: التعطيل يمر (المدير نفسه لا يُعطَّل — فالمستهدف غيره).
    await db.setCurrentUserId(
        (await db.customSelect('SELECT id FROM app_users WHERE login = ?',
                variables: [Variable.withString('boss')]).getSingle())
            .data['id'] as int);
    await db.setUserActive(targetId, false);
    final target = await db.customSelect(
        'SELECT is_active FROM app_users WHERE id = ?',
        variables: [Variable.withInt(targetId)]).getSingle();
    expect(target.data['is_active'], 0);
  });

  test('س332-ج: بوابة القبض المعلق محركية — حاملها لا يرحّل قبضه '
      'مباشرة، وغير الحامل لا يحفظ معلقاً', () async {
    // أرضية: صندوق وعميل وضخ رأس مال بلا جلسة.
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final customerId = await db.insertParty(
        number: '0001', name: 'عميل', kind: 'customer', defaultCurrencyId: 1);
    final year = int.parse((await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String);
    final acc311 = (await db.customSelect(
      'SELECT id FROM accounts WHERE code = ?',
      variables: [Variable.withString('311')],
    ).getSingle()).data['id'] as int;
    final capitalId = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: '$year-03-15',
      directAccountId: acc311,
      cashBoxId: boxId,
      amountDocMinor: 500000,
    ));
    await db.postVoucher(capitalId);

    // سند قبض طرفي مسودة — بجلسة المندوب (حامل بوابة التعليق): الترحيل
    // المباشر مرفوض برسالة الباب المعلق.
    await seedUserWithRole('مندوب',
        'parties,invoices,vouchers,vouchers.hold_receipts');
    final receiptId = await db.createVoucherDraft(VoucherDraft(
      kind: VoucherKind.receipt,
      dateText: '$year-03-16',
      partyId: customerId,
      cashBoxId: boxId,
      amountDocMinor: 20000,
    ));
    // س408 (ج-1 — بسند س408 بعرف س387): تأكيدات هذه الجولة أُعيدت من
    // نمط «expect بغلاف دالة» إلى الانتظار الحتمي — فالغلاف كان يتراكض
    // مع ما بعده بالاختبار (الترحيل المباشر آخراً) عند أول await في
    // مسار الحرس (القراءة فقط) فتقرأ حالة السند بعد ترحيله —
    // والانتظار الفوري يفحص الحالة الصحيحة حرفياً كما كان.
    Object? postDenied;
    try {
      await db.postVoucher(receiptId);
    } catch (e) {
      postDenied = e;
    }
    expect('$postDenied', contains('معلقاً'),
        reason: 'حامل البوابة لا يرحّل قبضه مباشرة');

    // وغير الحامل لا يحفظ تحصيلاً معلقاً (بائع).
    await seedUserWithRole('بائع', 'parties,invoices,vouchers');
    Object? holdDenied;
    try {
      await db.createHeldVoucher(
        VoucherDraft(
          kind: VoucherKind.receipt,
          dateText: '$year-03-16',
          partyId: customerId,
          cashBoxId: boxId,
          amountDocMinor: 20000,
        ),
        userId: 2,
        userName: 'بائع',
        roleName: 'بائع',
      );
    } catch (e) {
      holdDenied = e;
    }
    expect('$holdDenied', contains('بوابة التعليق'),
        reason: 'غير الحامل لا يحفظ معلقاً');

    // بلا جلسة: الترحيل المباشر يمر (الجهاز الواحد — والاختبارات
    // القائمة كلها بلا جلسة فلا تُكسر).
    await db.setCurrentUserId(null);
    final direct = await db.postVoucher(receiptId);
    expect(direct, greaterThan(0));
  });

  test('س332-د: الاعتماد ببوابة دوره — والمانح لا يعتمد تحصيله هو',
      () async {
    // أرضية: مندوب يحفظ تحصيلاً معلقاً (بجلسته ثم تُخلى).
    await seedUserWithRole('مندوب',
        'parties,invoices,vouchers,vouchers.hold_receipts');
    final boxId = (await db.customSelect(
      'SELECT id FROM cash_boxes ORDER BY id LIMIT 1',
    ).getSingle()).data['id'] as int;
    final customerId = await db.insertParty(
        number: '0001', name: 'عميل', kind: 'customer', defaultCurrencyId: 1);
    final year = int.parse((await db.customSelect('SELECT name FROM fiscal_years')
            .getSingle())
        .data['name'] as String);
    final repUserId = await db.currentUserId();
    final heldId = await db.createHeldVoucher(
      VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '$year-03-16',
        partyId: customerId,
        cashBoxId: boxId,
        amountDocMinor: 15000,
      ),
      userId: repUserId!,
      userName: 'مندوب',
      roleName: 'مندوب',
    );

    // المندوب نفسه (لا يحمل بوابة الاعتماد): مرفوض بالبوابة.
    expect(
      () => db.approveHeldVoucher(heldId,
          userId: 99, userName: 'مختبر', roleName: 'دور الاختبار'),
      throwsA(isA<StateError>().having(
          (e) => '$e', 'message', contains('بوابة'))),
    );

    // جلسة محاسب (بوابة الاعتماد): الاعتماد يمر — مندوب آخر قدّمه.
    await seedUserWithRole('محاسب',
        'parties,vouchers,ledger,vouchers.approve_receipts');
    await db.approveHeldVoucher(heldId,
        userId: 5, userName: 'محاسب', roleName: 'محاسب');
    final approved = await db.customSelect(
        'SELECT state FROM vouchers WHERE id = ?',
        variables: [Variable.withInt(heldId)]).getSingle();
    expect(approved.data['state'], 'posted');

    // وسند قدمه من يحمل البوابتين معاً (مندوب منح الاعتماد بكلمة
    // المالك — فصل الأيدي): لا يعتمد تحصيله هو — فالقاعدة أن من
    // يحمل بوابة التعليق يحفظ معلقاً، وإن حمل الاعتماد كذلك فتحصيله
    // هو فوق يديه.
    final bothId = await seedUserWithRole('مندوب',
        'parties,invoices,vouchers,vouchers.hold_receipts,'
        'vouchers.approve_receipts');
    final held2 = await db.createHeldVoucher(
      VoucherDraft(
        kind: VoucherKind.receipt,
        dateText: '$year-03-17',
        partyId: customerId,
        cashBoxId: boxId,
        amountDocMinor: 5000,
      ),
      userId: bothId,
      userName: 'مندوب',
      roleName: 'مندوب',
    );
    expect(
      () => db.approveHeldVoucher(held2,
          userId: 99, userName: 'مختبر', roleName: 'دور الاختبار'),
      throwsA(isA<StateError>().having(
          (e) => '$e', 'message', contains('المانح لا يعتمد'))),
    );
  });

  test('س332-هـ: الاستعادة بجلسة غير كاملة الوحدات مرفوضة محركياً — '
      'حرسها أول سطر بapplyRestore فلا عمل ملف قبله', () async {
    await seedUserWithRole('محاسب',
        'parties,vouchers,ledger,vouchers.approve_receipts');
    // حرس الاستعادة ذاته الذي تستدعيه applyRestore أول سطر (تأسيس
    // الجهاز الأول بلا جلسة يمر — عرف الجهاز الواحد).
    expect(
      db.requireSessionAllModules('الاستعادة'),
      throwsA(isA<StateError>().having(
          (e) => '$e', 'message', contains('كامل الوحدات'))),
    );
    // وبلا جلسة يمر (الإقلاع الأول والاستعادة التأسيسية).
    await db.setCurrentUserId(null);
    await db.requireSessionAllModules('الاستعادة');
  });

  test('س332-و: الترحيلة v49 تلحق الأدوار القائمة بواباتها بعقد سلوكها '
      'القديم — والنجمة والبائع بلا مساس', () async {
    expect(DiqqahDatabase.schemaVersionValue, 59); // س453: v59 (قبله س441: v58) بعرف س387
    // س408 (ج-1 — بسند س408 بعرف س387): v53 — عمود القراءة فقط
    // وجدول سجل الرقابة permission_audit_log بحارسيه.
    // (كانت v52 بسند س405: جدول القوالب voucher_templates.)
    // أدوار بالصيغة القديمة (قاعدة قائمة قبل v49): المندوب بلا بوابة
    // تعليقه والمحاسب والدور المخصص «صندوقي» بلا بوابة اعتمادهم.
    await db.customStatement(
        "UPDATE roles SET permissions = 'parties,invoices,vouchers' "
        "WHERE name = 'مندوب'");
    await db.customStatement(
        "UPDATE roles SET permissions = "
        "'parties,items,invoices,vouchers,boxes,reports,ledger,settings' "
        "WHERE name = 'محاسب'");
    await db.customStatement(
        "INSERT INTO roles (name, permissions, uuid, created_at, "
        "updated_at, is_deleted) VALUES "
        "('صندوقي', 'parties,vouchers,boxes', 'r-cash', 0, 0, 0)");
    final dir = Directory.systemTemp.createTempSync('s332');
    final path = '${dir.path}/v49.db';
    await db.customStatement("VACUUM INTO '$path'");
    await db.close();
    // تخفيض الإصدار الخام إلى 48 (نمط س215: قاعدة المالك القائمة)
    // فالفتح يمر بالترحيلة 48→49 ويلحق البوابات.
    final raw = sqlite3.sqlite3.open(path);
    try {
      raw.execute('PRAGMA user_version = 48');
    } finally {
      raw.close();
    }
    final upgraded = DiqqahDatabase(filePath: path);
    addTearDown(upgraded.close);
    expect(upgraded.schemaVersion, 59); // س453: v59 — بسند س453 بعرف س387 س441 بعرف س387
    Future<String> permsOf(String name) async => (await upgraded
            .customSelect('SELECT permissions FROM roles WHERE name = ?',
                variables: [Variable.withString(name)])
            .getSingle())
        .data['permissions'] as String;
    // المندوب: أُلحقت بوابة التعليق (كان يعلق بالاسم).
    // س366: بعد فتح قاعدة v48 تمر الترحيلات 48→49→50 فتُلحق بوابة
    // كشف حساب الطرف كذلك (جد v50) — والمندوب يملك الأطراف.
    expect(await permsOf('مندوب'),
        'parties,invoices,vouchers,vouchers.hold_receipts,'
        'parties.statement');
    // المحاسب: أُلحقت بوابة الاعتماد (كان يعتمد بلا اسم بيعي).
    expect(await permsOf('محاسب'), contains('vouchers.approve_receipts'));
    // الدور المخصص صاحب السندات: يعتمد كذلك (لا اسم يحكم).
    expect(await permsOf('صندوقي'), contains('vouchers.approve_receipts'));
    // البائع: لم يكن يعتمد فلا تُلحق بوابة الاعتماد — وس366 ألحقت
    // بوابة كشف حساب الطرف (يحمل الأطراف) بالجد لا بالاعتماد.
    expect(await permsOf('بائع'),
        'parties,invoices,vouchers,parties.statement');
    // والمدير: النجمة كما هي (تشمل البوابات كلها).
    expect(await permsOf('مدير'), allModulesToken);
  });
}
