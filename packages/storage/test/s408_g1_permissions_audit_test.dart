import 'dart:io';

import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:test/test.dart';
import 'package:diqqah_storage/diqqah_storage.dart';
import 'package:diqqah_domain/diqqah_domain.dart';

import 'test_dirs_s496.dart';

/// اختبارات س408 (ج-1 — بأمر المالك «انتقل إلى تنفيذ ج-1»): الموجة ج
/// المرحلة الأولى من كتالوق الصلاحيات بالتخزين:
///
/// - الترحيلة v53: عمود علم القراءة فقط على صف الدور (is_read_only)
///   وجدول سجل الرقابة permission_audit_log (من/متى/ماذا/لمن — عرف
///   «يغلق فوراً»: إلحاقي بحارسين يمنعان التعديل والحذف).
/// - زرع دور «مراجع» النمطي بذرَ بيانٍ بعلم القراءة فقط (آمن التكرار
///   أي مسار وصول — والأدوار القائمة لا تُمسّ).
/// - سجل الرقابة: كل إنشاء دور أو تعديل أذوناته (مع علمه) أو تعيين
///   دور مستخدم يكتب حدثاً رقابياً صادقاً.
/// - إعادة تعيين كلمة المرور بيد المدير: هاش جديد وراية إلزام التغيير
///   وحدث موثق — بباب وحدة المستخدمين.
/// - المحرك يرفض كتابة الجلسات ذات الدور للقراءة فقط: بالحراس
///   القائمة وبمسارات مستندات الموجة (إنشاء/ترحيل الفاتورة والسند
///   والأمر والعرض والتحويل والتسوية) — والجلسة الخالية تمر بعرفها.
void main() {
  DiqqahDatabase newDb() =>
      DiqqahDatabase.inMemorySyncClose(passwordUpgradeIterations: 60);

  test('ج-1/ترحيلة v53: عمود القراءة فقط على الدور وجدول سجل الرقابة '
      'بأعمدته وحارسَيه الملحقيين', () async {
    final db = newDb();
    addTearDown(db.close);
    expect(DiqqahDatabase.schemaVersionValue, 63, reason: 'الرقم الحاكم من الشيفرة — س455 بعرف س387');
    final roleCols =
        await db.customSelect('SELECT name FROM pragma_table_info(\'roles\')').get();
    expect(roleCols.map((r) => r.data['name']), contains('is_read_only'),
        reason: 'علم القراءة فقط على صف الدور (عمود الدفعة)');
    final auditCols = await db.customSelect(
        "SELECT name FROM pragma_table_info('permission_audit_log')").get();
    expect(auditCols.map((r) => r.data['name']),
        containsAll(['id', 'at', 'actor_login', 'action', 'target', 'details']),
        reason: 'من (النص) ومتى (الزمن) وماذا (الفعل) ولمن (الهدف) — الجدول');
    // حارسا الإلحاق «يغلق فوراً» — حدث رقابي واحد أولاً (إنشاء دور
    // بجلسة خالية — يد الجهاز الواحد) ثم التعديل والحذف فوقه مرفوضان.
    await db.createRole(
        name: 'فحص الحارسين', permissions: 'items', readOnly: false);
    await expectLater(
        db.customStatement(
            "UPDATE permission_audit_log SET action = 'x' WHERE id = 1"),
        throwsA(isA<sqlite3.SqliteException>()));
    await expectLater(
        db.customStatement('DELETE FROM permission_audit_log WHERE id = 1'),
        throwsA(isA<sqlite3.SqliteException>()));
  });

  test('ج-1/زرع «مراجع»: بذر بيان بعلم القراءة فقط — آمن التكرار ولا '
      'يمس الأدوار القائمة', () async {
    final db = newDb();
    addTearDown(db.close);
    // الجهاز الواحد بلا جلسة يبذر (يد المدير بالواقع).
    await db.ensureRoleSeed(
        name: 'مراجع', permissions: kReviewerPermissionsSeed, readOnly: true);
    await db.ensureRoleSeed(
        name: 'مراجع', permissions: kReviewerPermissionsSeed, readOnly: true);
    final reviewer = (await db.customSelect(
      "SELECT permissions, is_read_only FROM roles WHERE name = 'مراجع'",
    ).getSingle());
    expect(reviewer.data['is_read_only'], 1,
        reason: 'دور القراءة فقط مزروع بعلمه');
    expect(RolePermissions(reviewer.data['permissions'] as String).keys,
        hasLength(15), reason: 'بذرة خمس عشرة وحدة');
    // والأدوار القائمة بأذوناتها لا تُمسّ.
    final accountant = (await db.customSelect(
      "SELECT is_read_only FROM roles WHERE name = 'محاسب'",
    ).getSingle());
    expect(accountant.data['is_read_only'], 0,
        reason: 'الأدوار القائمة لا تُمسّ — المحاسب كاتب كما كان');
  });

  test('ج-1/سجل الرقابة: إنشاء الدور وتعديل أذونه وعلمه وتعيين دور '
      'المستخدم — أحداث صادقة (من/متى/ماذا/لمن)', () async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);

    final roleId = await db.createRole(
        name: 'مخزون قارئ',
        permissions: 'items,reports',
        readOnly: true);
    await db.updateRolePermissions(roleId, 'items,reports,ledger',
        readOnly: true);
    await db.updateRolePermissions(roleId, 'items,reports,ledger',
        readOnly: false);

    // مستخدم بدور «مستخدم» ثم تعيين الدور الجديد له — حدث رابع.
    await db.setCurrentUserId(null);
    final userId = await db.createUser(
        name: 'سامي', login: 'sami', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);
    await db.updateUserRole(userId, roleId);

    final rows = await db.customSelect(
        'SELECT actor_login, action, target, details FROM permission_audit_log '
        'ORDER BY id',
    ).get();
    expect(rows, hasLength(4),
        reason: 'إنشاء وثلاث تعديلين (الأذون فعلميه) وتعيين');
    final created = rows[0];
    expect(created.data['actor_login'], 'owner', reason: 'من: صاحب الجلسة');
    expect(created.data['action'], 'role_created');
    expect(created.data['target'], 'مخزون قارئ');
    expect(created.data['details'], contains('items,reports'));
    expect(rows[1].data['action'], 'role_permissions_updated');
    expect(rows[1].data['details'], contains('from'), reason: 'قبل/بعد صادقة');
    expect(rows[1].data['details'], contains('read_only'), reason: 'العلم يوثق قبل/بعد');
    expect(rows[2].data['details'], contains('false'),
        reason: 'نزول العلم الثاني موثق');
    final assigned = rows.last;
    expect(assigned.data['action'], 'user_role_assigned');
    expect(assigned.data['target'], contains('sami'),
        reason: 'لمن: المستخدم المُعيَّن له');
    expect(assigned.data['details'], contains('مخزون قارئ'),
        reason: 'ماذا: الدور الجديد باسمه');
  });

  test('ج-1/إعادة التعيين: هاش جديد وراية إلزام التغيير وحدث موثق — '
      'بباب وحدة المستخدمين حصراً', () async {
    final db = newDb();
    addTearDown(db.close);
    final managerId = await db.createManager(
        name: 'المالك', login: 'owner', passwordHash: 's:h');
    await db.setCurrentUserId(managerId);
    await db.setCurrentUserId(null);
    final userId = await db.createUser(
        name: 'أبو يزن', login: 'yaz', passwordHash: 'old-hash');
    await db.setCurrentUserId(managerId);

    await db.resetUserPassword(userId: userId, newPasswordHash: 'new-hash');
    final user = (await db.customSelect(
      "SELECT password_hash, must_change_password FROM app_users WHERE id = $userId",
    ).getSingle());
    expect(user.data['password_hash'], 'new-hash', reason: 'الكلمة الجديدة تُضبط');
    expect(user.data['must_change_password'], 1,
        reason: 'إلزام التغيير عند أول دخول — راية س211 القائمة');

    final events = await db.customSelect(
        "SELECT COUNT(*) AS n FROM events WHERE action = 'user_password_reset'",
    ).getSingle();
    expect(events.data['n'], 1, reason: 'حدث موثق بنظام الأحداث');

    // وبلا وحدة المستخدمين — الرفض صريح (حرس بجلسة حية).
    final roleId = await db.createRole(
        name: 'بلا وحدة مستخدمين', permissions: 'items', readOnly: false);
    final noUsersId = await db.createUser(
        name: 'ناقص', login: 'no-users', passwordHash: 's:h');
    await db.updateUserRole(noUsersId, roleId);
    await db.setCurrentUserId(noUsersId);
    await expectLater(
        db.resetUserPassword(
            userId: userId, newPasswordHash: 'x-hash'),
        throwsA(isA<StateError>()));
  });

  test('ج-1/القراءة فقط بالمحرك: حراس الوحدات القائمة يرفضون — والجلسة '
      'الخالية تمر بعرف الجهاز الواحد', () async {
    final db = newDb();
    addTearDown(db.close);
    // بلا جلسة: يمر (الجهاز الواحد بلا أبواب).
    final partyId = await db.insertParty(
        number: '0009', name: 'زبون الجلسة الخالية', kind: 'customer',
        defaultCurrencyId: 1);
    expect(partyId, greaterThan(0));

    // مستخدم بدور قارئ (علم القراءة فقط) يحمل الأطراف والأصناف:
    await db.setCurrentUserId(null);
    final roleId = await db.createRole(
        name: 'قارئ أطراف', permissions: 'parties,items,roles', readOnly: true);
    final readerId = await db.createUser(
        name: 'القارئ', login: 'reader', passwordHash: 's:h');
    await db.updateUserRole(readerId, roleId);
    await db.setCurrentUserId(readerId);

    await expectLater(
        db.insertParty(
            number: '0010', name: 'محاولة كتابة', kind: 'customer',
            defaultCurrencyId: 1),
        throwsA(isA<ReadOnlySessionException>()
            .having((e) => e.actionLabel, 'التسمية', contains('إنشاء طرف'))));
    await expectLater(
        db.updateRolePermissions(roleId, 'parties', readOnly: true),
        throwsA(isA<ReadOnlySessionException>()));
    // وبلا علم — الكتابة تمضي كما كانت.
    await db.setCurrentUserId(null);
    final writerId = await db.createManager(
        name: 'كاتب', login: 'writer', passwordHash: 's:h');
    await db.setCurrentUserId(writerId);
    final okId = await db.insertParty(
        number: '0011', name: 'كتابة سليمة', kind: 'customer',
        defaultCurrencyId: 1);
    expect(okId, greaterThan(0));
  });

  test('ج-1/القراءة فقط بمسارات المستندات: إنشاء الفاتورة والسند والأمر '
      'والعرض والتحويل والتسوية والقوالب والصندوق ترفض — والخالية تمر',
      () async {
    final db = newDb();
    addTearDown(db.close);
    // الجلسة الخالية تمر — إنشاء الصندوق والقالب أولاً لصالح الفحوص.
    final boxId = await db.createCashBox(name: 'صندوق الفحص', currencyId: 1);
    expect(boxId, greaterThan(0));

    await db.setCurrentUserId(null);
    final roleId = await db.createRole(
        name: 'مراجع فحص', permissions: 'items,parties,vouchers,invoices,'
        'orders,quotations,boxes', readOnly: true);
    final readerId = await db.createUser(
        name: 'قارئ مستندات', login: 'doc-reader', passwordHash: 's:h');
    await db.updateUserRole(readerId, roleId);
    await db.setCurrentUserId(readerId);

    await expectLater(
        db.createInvoiceDraft(InvoiceDraft(
            kind: InvoiceKind.purchase,
            dateText: '2026-12-26',
            warehouseId: null,
            lines: const [])),
        throwsA(isA<ReadOnlySessionException>()));
    await expectLater(
        db.createVoucherDraft(VoucherDraft(
            kind: VoucherKind.receipt,
            dateText: '2026-12-26',
            cashBoxId: boxId,
            amountDocMinor: 100)),
        throwsA(isA<ReadOnlySessionException>()));
    await expectLater(
        db.createOrderDraft(OrderDraft(
            direction: OrderDirection.sale,
            orderDate: '2026-12-26',
            partyId: null)),
        throwsA(isA<ReadOnlySessionException>()));
    await expectLater(
        db.createQuotationDraft(QuotationDraft(
            direction: QuotationDirection.sale,
            quoteDate: '2026-12-26',
            validUntil: '2027-01-10',
            partyId: null,
            currencyId: 1,
            lines: const [])),
        throwsA(isA<ReadOnlySessionException>()));
    await expectLater(
        db.createVoucherTemplate(VoucherTemplateDraft(
            door: VoucherTemplateDoor.receipts,
            name: 'قالب فحص',
            cashBoxId: boxId)),
        throwsA(isA<ReadOnlySessionException>()));
    await expectLater(
        db.createCashBox(name: 'صندوق ممنوع', currencyId: 1),
        throwsA(isA<ReadOnlySessionException>()));
  });

  test('ج-1/الترقية: قاعدة ملف بترحيلاتها الكاملة تخفض إلى v52 فترقّ '
      'إلى v53 بعمود الدور وجدول السجل وحارسيه', () async {
    final tmp = Directory.systemTemp.createTempSync('diqqah_j1');
    addTearDown(() => deleteTempDirWithRetry(tmp));
    final path = '${tmp.path}/j1_upgrade.db';
    {
      final db = DiqqahDatabase(filePath: path);
      await db.customSelect('SELECT 1').get();
      await db.close();
    }
    // محاكاة قاعدة إصدار أقدم: تخفيض user_version إلى 52.
    {
      final raw = sqlite3.sqlite3.open(path);
      try {
        raw.execute('PRAGMA user_version = 52');
      } finally {
        raw.close();
      }
    }
    final db = DiqqahDatabase(filePath: path);
    await db.customSelect('SELECT 1').get();
    addTearDown(db.close);
    expect(db.schemaVersion, 63, reason: 'الترقية جرت بالفتح — س421 (ب) بعرف س387 ثم v63 بس463 (جدول سجل الشيكات)');
    // حدث رقابي واحد بعد الترقية (بجلسة خالية — الجهاز الواحد)
    // ثم حارس الحذف فوقه.
    await db.createRole(
        name: 'فحص الترقية', permissions: 'items', readOnly: false);
    final roleCols = (await db.customSelect(
            "SELECT name FROM pragma_table_info('roles')")
        .get())
        .map((r) => r.data['name'] as String);
    expect(roleCols, contains('is_read_only'));
    final auditExists = (await db.customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name = 'permission_audit_log'")
        .get());
    expect(auditExists, isNotEmpty, reason: 'جدول السجل زار بالترحيلة');
    await expectLater(
        db.customStatement('DELETE FROM permission_audit_log'),
        throwsA(isA<Exception>().having(
            (e) => e.toString(), 'الرسالة', contains('DQ-1128'))),
        reason: 'حارس الحذف قائم بعد الترقية — يغلق فوراً (وعبر عزل الخلفية يغلف الدرِفت الرمز ذاته)');
  });
}
